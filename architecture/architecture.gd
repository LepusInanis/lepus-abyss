extends RefCounted
## Architecture adapter. Game Core supplies the parent, transform and shared opaque material.
var base: String = get_script().resource_path.get_base_dir()
var rooms: String = base.path_join("rooms/")
var exteriors: Array = JSON.parse_string(FileAccess.get_file_as_string(rooms + "exteriors.json"))
var catalog: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(rooms + "manifest.json"))
var zones: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(rooms + "district.json"))


func protected_at(local_point: Vector3) -> bool:
	for area in zones.areas:
		if area.natural_harvest:
			continue
		var polygon := PackedVector2Array()
		for v in area.polygon_xz:
			polygon.append(Vector2(v[0], v[1]))
		if Geometry2D.is_point_in_polygon(Vector2(local_point.x, local_point.z), polygon):
			return true
	return false


func make_floor(parent: Node3D, id: String, level: int, material: Material) -> Node3D:
	var home: Dictionary = catalog.homes[id]
	var plan: Dictionary = home.floors[level]
	var scene: PackedScene = load(base.path_join(catalog.modules[plan.asset].path))
	var floor_node: Node3D = scene.instantiate()
	floor_node.name = "Storey" + str(level)
	parent.add_child(floor_node)
	floor_node.position.y = home.base + plan.offset
	for obj in floor_node.find_children("*", "MeshInstance3D"):
		obj.material_override = material
		if "_Detail" in obj.name:
			obj.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	for station in plan.stations:
		var point := Marker3D.new()
		point.name = station.id
		point.position = Vector3(station.anchor[0], station.anchor[1], station.anchor[2])
		point.set_meta("profession", station.profession)
		point.set_meta("radius", station.radius)
		floor_node.add_child(point)
	return floor_node


func sync(kit: Dictionary, level: int, detail: bool, material: Material):
	if not kit.inside:
		return
	var parent: Node3D = kit.inside
	parent.visible = level >= 0
	if level < 0:
		for node in parent.get_children():
			node.free()
		return
	if parent.get_child_count() == 0:
		make_floor(parent, kit.id, 0, material)
	if level == 1 and parent.get_child_count() == 1:
		make_floor(parent, kit.id, 1, material)
	elif level == 0 and parent.get_child_count() > 1:
		parent.get_child(1).free()
	for storey in parent.get_children():
		for obj in storey.get_children():
			if obj is MeshInstance3D:
				obj.visible = (
					("_Flight" in obj.name or storey.get_index() == level)
					and (detail or "_Detail" not in obj.name)
				)


# Optional physical proxies for a CharacterBody3D consumer. Only call once per floor.
func solid(parent: Node3D, center: Vector3, size: Vector3) -> CollisionShape3D:
	var box := BoxShape3D.new()
	box.size = size
	var node := CollisionShape3D.new()
	node.shape = box
	node.position = center
	parent.add_child(node)
	return node


func make_collision(parent: Node3D, id: String, level: int) -> StaticBody3D:
	var body := StaticBody3D.new()
	parent.add_child(body)
	var home: Dictionary = catalog.homes[id]
	var plan: Dictionary = home.floors[level]
	var w: float = home.width
	var d: float = home.depth
	var h: float = plan.ceiling
	var gap: float = home.door if level == 0 else 0.
	body.position.y = home.base + plan.offset
	for side in [-1, 1]:
		solid(body, Vector3(side * w / 2, h / 2, 0), Vector3(.24, h, d))
		solid(body, Vector3(side * (w + gap) / 4, h / 2, d / 2), Vector3((w - gap) / 2, h, .24))
	solid(body, Vector3(0, h / 2, -d / 2), Vector3(w, h, .24))
	if gap > 0:
		solid(body, Vector3(0, (h + home.lintel) / 2, d / 2), Vector3(gap, h - home.lintel, .24))
	for item in plan.solids:
		var r: Array = item.rect
		solid(body, Vector3(r[0], .6, r[1]), Vector3(r[2], 1.2, r[3]))
	if level == 0:
		solid(body, Vector3(0, -.08, 0), Vector3(w, .16, d))
	else:
		var land: float = home.stairs.landing
		solid(body, Vector3(-.86, -.08, 0), Vector3(w - 1.72, .16, d))
		for s in [-1, 1]:
			solid(body, Vector3(w / 2 - .86, -.08, s * (d - land) / 2), Vector3(1.72, .16, land))
	if home.has("stairs"):
		var st: Dictionary = home.stairs
		var run: float = st.front - st.back
		if level == 0:
			var angle := atan2(st.rise, run)
			var ramp := solid(
				body,
				Vector3(st.x, st.rise * .5 - .054, 0),
				Vector3(st.width, .075, Vector2(run, st.rise).length())
			)
			ramp.rotation.x = angle
			for side in [-1, 1]:
				# Vertical guards stop at the landing instead of extending beyond the slope.
				solid(
					body,
					Vector3(st.x + side * .686, (st.rise + 1.) * .5, 0),
					Vector3(.096, st.rise + 1., run)
				)
		else:
			solid(body, Vector3(st.x, .45, st.front), Vector3(1.61, .9, .11))
	return body


# Field provider v1. Accept only namespaced IDs, so older 2 m housing remains untouched.
var shared_material: Material


func visual_path(kind: String, style: float) -> String:
	if not kind.begins_with("arch."):
		return ""
	var key := kind.trim_prefix("arch.")
	if key == "roof":
		key = "roof_coast" if style < .5 else "roof_frost"
	var path: String
	if catalog.modules.has(key) and catalog.modules[key].kind == "kit":
		path = catalog.modules[key].path
	elif exteriors.has(key.trim_suffix(".far")):
		path = "models/" + key.trim_suffix(".far") + ("_far" if key.ends_with(".far") else "_near") + ".glb"
	else:
		return ""
	return base.path_join(path)


func create_visual(kind: String, style: float) -> Node3D:
	var path := visual_path(kind, style)
	if path.is_empty():
		return null
	return instantiate_visual(load(path))


# Game Core owns the queue, sector lifetime and the per-frame instantiation budget.
func request_visual(kind: String, style: float) -> String:
	var path := visual_path(kind, style)
	if not path.is_empty() and ResourceLoader.load_threaded_request(path, "PackedScene") == OK:
		return path
	return ""


func poll_visual(ticket: String) -> Node3D:
	if (
		ticket.is_empty()
		or ResourceLoader.load_threaded_get_status(ticket) != ResourceLoader.THREAD_LOAD_LOADED
	):
		return null
	return instantiate_visual(ResourceLoader.load_threaded_get(ticket))


func instantiate_visual(scene: PackedScene) -> Node3D:
	var root: Node3D = scene.instantiate()
	if shared_material:
		for mesh in root.find_children("*", "MeshInstance3D"):
			mesh.material_override = shared_material
	return root


func port(key: String, index: int) -> Transform3D:
	var coords: Array = catalog.modules[key].sockets[index]
	return Transform3D(Basis(Vector3.UP, deg_to_rad(coords[3])), Vector3(coords[0], coords[1], coords[2]))


func join(
	previous: Transform3D, from_id: String, exit_port: int, to_id: String, entry_port: int
) -> Transform3D:
	return (
		previous
		* port(from_id, exit_port)
		* Transform3D(Basis(Vector3.UP, PI), Vector3.ZERO)
		* port(to_id, entry_port).affine_inverse()
	)


# A renderer can consume these hints without taking control of the gameplay camera.
func camera_hint(
	id: String, level: int, feet: Vector3, heading: float, tilt: float, size: float
) -> Dictionary:
	return {
		"version": 1,
		"building": id,
		"floor": level,
		"feet_world": feet,
		"yaw_deg": heading,
		"pitch_deg": tilt,
		"orthographic_height_m": size,
		"inside": id != ""
	}
