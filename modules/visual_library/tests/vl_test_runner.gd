extends SceneTree
## Headless test-suite for the visual library.
##   godot --headless --path <project> --script res://modules/visual_library/tests/vl_test_runner.gd
## Exit code 0 = all checks passed. Prints a triangle budget table (LOD0 / LOD1 / LOD2).
##
## Checks per asset (variants 0..2, every LOD, two biomes):
##   * generator produces geometry and commits to a valid ArrayMesh with materials
##   * determinism: identical fingerprint on repeated builds; different variants differ
##   * LOD monotonicity: triangles(lod n+1) <= triangles(lod n)
##   * triangle budget per category (LOD0)
##   * bounding box sanity (no NaN, height within 3x the declared height)
##   * ground contact: every asset touches y = 0 (origin = ground contact point), see NOT_GROUNDED

const BUDGET := {
	"tree": 1800, "bush": 700, "plant": 700, "grass": 60, "flower": 200, "mushroom": 450,
	"rock": 450, "ore": 800, "deadwood": 700, "decor": 300, "surface": 4000, "building": 1600, "prop": 1800,
}

# assets whose origin is deliberately not at their lowest point
const NOT_GROUNDED := {
	"lantern_hanging": "hangs below its hook at the origin",
	"water_plane": "flat surface",
	"lily_pad": "floats on the water surface at y = 0",
	"terrain_patch": "heightfield around y = 0",
}

var failures: PackedStringArray = []
var checks := 0


func _initialize() -> void:
	var t0 := Time.get_ticks_msec()
	var ids := VisualLibrary.list_assets()
	print("VisualLibrary %s - %d assets, %d categories" % [VisualLibrary.VERSION, ids.size(), VisualLibrary.list_categories().size()])
	print("%-22s %-9s %7s %7s %7s  %s" % ["asset", "category", "LOD0", "LOD1", "LOD2", "ms(LOD0)"])
	for sid in ids:
		_test_asset(StringName(sid))
	_test_palettes()
	_test_create_nodes()
	_test_materials()
	_test_provider()
	var dt := Time.get_ticks_msec() - t0
	print("----")
	print("checks: %d, failures: %d, time: %d ms" % [checks, failures.size(), dt])
	for f in failures:
		printerr("FAIL: " + f)
	quit(0 if failures.is_empty() else 1)


func _check(cond: bool, msg: String) -> void:
	checks += 1
	if not cond:
		failures.append(msg)


func _test_asset(id: StringName) -> void:
	var info := VisualLibrary.get_info(id)
	var lods := VisualLibrary.lod_count(id)
	var tris := []
	var ms := 0.0
	for lod in lods:
		var worst := 0
		for v in mini(3, int(info.variants)):
			for biome in [&"meadow", &"tundra"]:
				var t := Time.get_ticks_usec()
				var b1 := VisualLibrary.build(id, v, lod, biome)
				if lod == 0 and v == 0 and biome == &"meadow":
					ms = (Time.get_ticks_usec() - t) / 1000.0
				var b2 := VisualLibrary.build(id, v, lod, biome)
				_check(not b1.is_empty(), "%s v%d lod%d %s: empty geometry" % [id, v, lod, biome])
				_check(b1.fingerprint() == b2.fingerprint(), "%s v%d lod%d: non-deterministic" % [id, v, lod])
				worst = maxi(worst, b1.triangle_count())
				if v == 0 and biome == &"meadow":
					var mesh := b1.commit(VLMaterials.materials_for(VLPalette.preset(biome)))
					_check(mesh.get_surface_count() > 0, "%s lod%d: no surfaces" % [id, lod])
					for si in mesh.get_surface_count():
						_check(mesh.surface_get_material(si) != null, "%s lod%d surface %s: no material" % [id, lod, mesh.surface_get_name(si)])
					var aabb := mesh.get_aabb()
					_check(not (is_nan(aabb.size.x) or is_nan(aabb.size.y) or is_nan(aabb.size.z)), "%s lod%d: NaN AABB" % [id, lod])
					var h: float = info.height
					if not NOT_GROUNDED.has(String(id)):
						for vv in int(info.variants):
							var low := VisualLibrary.build(id, vv, lod, biome).commit({}).get_aabb().position.y if vv > 0 else aabb.position.y
							_check(low <= 0.02 and low >= -0.6, "%s v%d lod%d: not on the ground (lowest point y = %.2f)" % [id, vv, lod, low])
					if h > 0.05:
						_check(aabb.end.y <= h * 3.0 + 0.5, "%s lod%d: too tall (%.2f > 3x %.2f)" % [id, lod, aabb.end.y, h])
		tris.append(worst)
	if int(info.variants) > 1:
		var a := VisualLibrary.build(id, 0, 0).fingerprint()
		var c := VisualLibrary.build(id, 1, 0).fingerprint()
		_check(a != c or info.category == "surface", "%s: variants 0 and 1 are identical" % id)
	for i in range(1, tris.size()):
		_check(tris[i] <= tris[i - 1], "%s: LOD%d has more triangles (%d) than LOD%d (%d)" % [id, i, tris[i], i - 1, tris[i - 1]])
	var budget: int = BUDGET.get(info.category, 1500)
	_check(tris[0] <= budget, "%s: LOD0 %d tris over %s budget %d" % [id, tris[0], info.category, budget])
	var cols := []
	for i in 3:
		cols.append(str(tris[i]) if i < tris.size() else "-")
	print("%-22s %-9s %7s %7s %7s  %.1f" % [id, info.category, cols[0], cols[1], cols[2], ms])


func _test_palettes() -> void:
	for p in VLPalette.list_presets():
		var pal := VLPalette.preset(StringName(p))
		_check(pal.biome_id == StringName(p), "palette %s: wrong id" % p)
		for k in VLPalette.BASE:
			var c := pal.c(k)
			_check(c != Color.MAGENTA, "palette %s: key %s missing" % [p, k])


func _test_create_nodes() -> void:
	var root := Node3D.new()
	get_root().add_child(root)
	for id in [&"tree_oak", &"campfire", &"chest_wood", &"wall_wood_door", &"lantern_post", &"fence_gate"]:
		var n := VisualLibrary.create(id, 1, &"meadow")
		root.add_child(n)
		_check(n.get_child_count() > 0, "create(%s): no children" % id)
		var lod0 := n.get_node_or_null("LOD0") as MeshInstance3D
		_check(lod0 != null or VLQuality.get_setting("max_lod") > 0, "create(%s): missing LOD0" % id)
	_check(root.get_node("chest_wood/lid") != null, "chest: missing lid part")
	_check(root.get_node("wall_wood_door/door") != null, "wall_wood_door: missing door part")
	_check(root.get_node("campfire/Fire") != null, "campfire: missing Fire attachment")
	_check(root.get_node("lantern_post/Light") != null, "lantern_post: missing Light attachment")
	_check(root.get_node("fence_gate/gate") != null, "fence_gate: missing gate part")
	# cache behaviour
	var m1 := VisualLibrary.get_mesh(&"rock_boulder", 2, 0, &"forest")
	var m2 := VisualLibrary.get_mesh(&"rock_boulder", 2, 0, &"forest")
	_check(m1 == m2, "mesh cache: same key returned different meshes")
	var cs := VisualLibrary.make_collision_shape(&"tree_oak")
	_check(cs != null and cs.shape is CylinderShape3D, "collision hint for tree_oak")
	if cs:
		cs.free()
	_check(VisualLibrary.make_collision_shape(&"grass_tuft") == null, "grass must not have collision")
	root.queue_free()


func _test_materials() -> void:
	VLMaterials.set_wind(Vector3(1, 0, 1), 2.0)
	VLMaterials.set_wetness(0.5)
	VLMaterials.set_snow(0.3)
	var m := VLMaterials.get_material(&"foliage", VLPalette.preset(&"meadow")) as ShaderMaterial
	_check(is_equal_approx(float(m.get_shader_parameter(&"wind_strength")), 0.24), "wind not applied to foliage")
	var p := VLMaterials.get_material(&"prop", VLPalette.preset(&"meadow")) as ShaderMaterial
	_check(is_equal_approx(float(p.get_shader_parameter(&"wetness")), 0.5), "wetness not applied to props")
	VLMaterials.set_wind(Vector3(1, 0, 0.3), 1.0)
	VLMaterials.set_wetness(0.0)
	VLMaterials.set_snow(0.0)
	for k in [&"prop", &"metal", &"glass", &"foliage", &"leaf", &"grass", &"glow", &"fire", &"water", &"terrain"]:
		var mat := VLMaterials.get_material(k) as ShaderMaterial
		_check(mat != null and mat.shader != null, "material %s has no shader" % k)
	_check(VLMaterials.noise_texture().get_width() == 256, "noise texture size")


## Merged AABB of every finest-LOD mesh below `node`, in node space (works outside the tree).
func _tree_aabb(node: Node, xf := Transform3D.IDENTITY, acc: Array = []) -> AABB:
	for ch in node.get_children():
		if ch is Node3D:
			var cxf: Transform3D = xf * (ch as Node3D).transform
			if ch is MeshInstance3D and (ch as MeshInstance3D).visibility_range_begin <= 0.0 and (ch as MeshInstance3D).mesh:
				var a: AABB = cxf * (ch as MeshInstance3D).mesh.get_aabb()
				if acc.is_empty():
					acc.append(a)
				else:
					acc[0] = (acc[0] as AABB).merge(a)
			_tree_aabb(ch, cxf, acc)
	return acc[0] if not acc.is_empty() else AABB()


func _has_type(node: Node, cls: String) -> bool:
	for ch in node.get_children():
		if ch.is_class(cls) or _has_type(ch, cls):
			return true
	return false


## Game provider contract (VLFieldProvider): new parentless node, identity root, contract sizes,
## ground contact, no collisions, no scripts on static kinds, null for unsupported kinds.
func _test_provider() -> void:
	var prov := VLFieldProvider.new()
	_check(prov.create_visual("traveler", 0.0) == null, "provider: traveler must fall back (null)")
	_check(prov.create_visual("no_such_kind", 0.5) == null, "provider: unknown kind must be null")
	for kind in VLFieldProvider.KINDS:
		for style in [0.0, 0.3, 0.62, 0.999, 1.0]:
			var n := prov.create_visual(kind, style)
			_check(n != null, "provider %s %.2f: null" % [kind, style])
			if n == null:
				continue
			_check(n.get_parent() == null, "provider %s: has a parent" % kind)
			_check(n.transform == Transform3D.IDENTITY, "provider %s: root transform must be identity" % kind)
			_check(not _has_type(n, "CollisionObject3D"), "provider %s: must not create collisions" % kind)
			var a := _tree_aabb(n)
			_check(a.size.length() > 0.1, "provider %s %.2f: empty" % [kind, style])
			var low := a.position.y
			match kind:
				"tree":
					_check(absf(a.end.y - VLFieldProvider.TREE_HEIGHT) < 0.02, "provider tree %.2f: height %.2f" % [style, a.end.y])
				"stone":
					_check(absf(maxf(a.size.x, a.size.z) - VLFieldProvider.STONE_DIAMETER) < 0.02, "provider stone %.2f: width %.2f" % [style, maxf(a.size.x, a.size.z)])
				"camp":
					_check(maxf(a.size.x, a.size.z) <= VLFieldProvider.CAMP_DIAMETER + 0.02, "provider camp: width %.2f" % maxf(a.size.x, a.size.z))
					_check(absf(a.get_center().x) < 0.1 and absf(a.get_center().z) < 0.1, "provider camp: not centred")
				"wall", "door", "door_open", "window":
					_check(absf(a.end.y - VLFieldProvider.WALL_HEIGHT) < 0.08, "provider %s: wall top %.2f" % [kind, a.end.y])
				"roof":
					low = a.position.y - VLFieldProvider.ROOF_EAVE_Y
					_check(absf(low) < 0.05, "provider roof: eave at %.2f" % a.position.y)
				"base", "floor":
					_check(absf(a.end.y - float(VLFieldProvider.FLOOR_TOP[kind])) < 0.03, "provider %s: top %.2f" % [kind, a.end.y])
					low = 0.0
			if kind not in ["camp", "fire"]:
				_check(not _has_type(n, "Light3D") and not _has_type(n, "GPUParticles3D") and not _has_type(n, "CPUParticles3D"), "provider %s: static kind with FX" % kind)
			_check(low <= 0.03 and low >= -0.4, "provider %s %.2f: lowest point %.2f" % [kind, style, low])
			n.free()
	# determinism: same style -> same shared meshes
	var m1 := _first_mesh(prov.create_visual("tree", 0.4))
	var m2 := _first_mesh(prov.create_visual("tree", 0.4))
	_check(m1 != null and m1 == m2, "provider: same style must reuse the same mesh")
	var door := prov.create_visual("door_open", 0.0)
	var closed := prov.create_visual("door", 0.0)
	_check(door.get_child(0).get_node_or_null("door") != null, "provider: door_open has a door leaf")
	_check(not (door.get_child(0).get_node("door") as Node3D).transform.is_equal_approx((closed.get_child(0).get_node("door") as Node3D).transform), "provider: door_open must differ from door")
	door.free()
	closed.free()


func _first_mesh(n: Node) -> Mesh:
	var out: Mesh = null
	for ch in n.find_children("*", "MeshInstance3D", true, false):
		out = (ch as MeshInstance3D).mesh
		break
	n.free()
	return out
