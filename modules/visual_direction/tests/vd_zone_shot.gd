extends SceneTree
## One small patch per natural zone (VDZone), built only from the public parts of the library, so
## it doubles as the shortest integration example: VDGround + VDZone + VDAtmosphere + VDLightBudget.
##   godot --path <sandbox> --rendering-driver opengl3 --resolution 1000x562 \
##     --script res://modules/visual_direction/tests/vd_zone_shot.gd -- --out=<dir> [--zones=autumn,snow]
##     [--style=C] [--dusk=1] [--q=2] [--place=cave]

const SIZE := Vector2(34, 30)
const WATER := -0.3


static func pond(x: float, z: float) -> float:
	return Vector2((x - 8.0) / 5.5, (z - 3.5) / 4.2).length() * (1.0 + 0.09 * sin(atan2(z - 3.5, x - 8.0) * 3.0))


static func height(x: float, z: float) -> float:
	var h := 0.22 * sin(x * 0.35 + 1.0) * cos(z * 0.3) + 0.08 * sin(x * 0.9 - z * 0.7) + 1.6 * smoothstep(4.0, 15.0, -z)
	return lerpf(-1.7, h, smoothstep(0.1, 1.35, pond(x, z)))


static func trail(x: float, z: float) -> float:
	return absf(z - 1.2 * sin(x * 0.35) - 1.0) if x < 3.0 else 9.0


## Adds a zone patch to `parent`. Returns the number of plants (tests compare it with the forest).
static func build(parent: Node3D, zone: StringName, preset: Dictionary, seed_value := 5) -> int:
	var st := VDZone.style(zone)
	var def := VDZone.get_def(zone)
	var set := VDMaterials.get_set(st)
	var g := VDGround.new(Rect2(-SIZE * 0.5, SIZE), preset.terrain_step)
	g.build(height, func(x: float, z: float, y: float, slope: float) -> Array:
		var n := VDMesh.noise3(Vector3(x, 0, z) * 0.22, 3.0) * 0.5 + 0.5
		var n2 := VDMesh.noise3(Vector3(x, 5, z) * 0.6, 7.0) * 0.5 + 0.5
		var earth := maxf(float(def.earth) * (0.6 + n2), 1.0 - smoothstep(0.25, 1.15, trail(x, z)))
		var sand := maxf(1.0 - smoothstep(1.0, 1.3, pond(x, z)), float(def.get("sand", 0.0)) * (0.55 + n))
		var wet := 0.5 * smoothstep(WATER + 0.16, WATER, y) + 0.5 * smoothstep(WATER, WATER - 1.0, y)
		return [VDZone.floor_color(zone, n), Vector4(earth, sand, maxf(float(def.rock) * 1.5 * n2, smoothstep(0.1, 0.3, slope)), wet), 1.0])
	_mesh(parent, g.mesh(set.terrain), Transform3D.IDENTITY, false)
	# water: the same grid, only where it is wet
	var w := VDMesh.new(1)
	for j in 29:
		for i in 33:
			var ids := []
			for c: Vector2 in [Vector2(0, 0), Vector2(1, 0), Vector2(0, 1), Vector2(1, 1)]:
				var x := 0.0 + (i + c.x) * 0.5
				var z := -3.0 + (j + c.y) * 0.5
				var d := WATER - height(x, z)
				w.pos.append(Vector3(x, WATER, z))
				w.nrm.append(Vector3.UP)
				w.col.append(Color.WHITE)
				w.uv.append(Vector2(clampf(d / 1.4, 0, 1), maxf(d, 0.0) * 2.2))
				ids.append(w.vcount() - 1)
			if WATER - height(i * 0.5 + 0.25, -2.75 + j * 0.5) > -0.3 and pond(i * 0.5 + 0.25, -2.75 + j * 0.5) < 1.5:
				w.tri(ids[0], ids[1], ids[2])
				w.tri(ids[1], ids[3], ids[2])
	_mesh(parent, w.commit(null, set.water), Transform3D.IDENTITY, false)
	# plants: the forest's numbers times the zone's share
	var r := RandomNumberGenerator.new()
	r.seed = seed_value
	var spots := {}
	var count := 0
	for e: Array in [[&"tree", 26], [&"grass", int(900 * float(preset.grass))], [&"flowers", 36], [&"bush", 12], [&"rock", 8], [&"mushrooms", 6], [&"fern", 10], [&"reeds", 12], [&"lily", 4]]:
		var share := VDZone.amount(zone, e[0] if e[0] != &"fern" else &"bush")
		for i in int(e[1]):
			var p := Vector2(r.randf_range(-16, 16), r.randf_range(-14, 14))
			var kind: StringName = e[0]
			var v := r.randi() % 3
			var roll := r.randf()
			var tint := Color(r.randf_range(0.93, 1.07), r.randf_range(0.93, 1.07), 1.0)
			if r.randf() >= share:
				continue
			var y := 0.0
			if kind == &"reeds" or kind == &"lily":
				var a := r.randf_range(2.2, 5.6)
				p = Vector2(8.0, 3.5) + Vector2(cos(a) * 5.5, sin(a) * 4.2) * (1.0 if kind == &"reeds" else 0.72)
				y = WATER + 0.03 if kind == &"lily" else height(p.x, p.y) - 0.04
			else:
				if pond(p.x, p.y) < 1.3 or trail(p.x, p.y) < 0.9:
					continue
				if kind == &"tree":
					if p.y > -3.0 and absf(p.x) < 13.0:
						continue
					kind = VDZone.pick_tree(zone, roll)
				y = height(p.x, p.y) - 0.04
			var key := [kind, v]
			if not spots.has(key):
				spots[key] = []
			spots[key].append([Transform3D(Basis(Vector3.UP, roll * TAU).scaled(Vector3.ONE * (0.85 + 0.35 * r.randf())), Vector3(p.x, y, p.y)), tint])
			count += 1
	for key: Array in spots:
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.use_colors = true
		mm.use_custom_data = key[0] in VDNature.TREE_KINDS
		mm.mesh = VDZone.mesh(zone, key[0], key[1], int(preset.lod) if key[0] in VDNature.TREE_KINDS else mini(int(preset.lod), 1))
		mm.instance_count = spots[key].size()
		for i in mm.instance_count:
			mm.set_instance_transform(i, spots[key][i][0])
			mm.set_instance_color(i, spots[key][i][1])
		var mi := MultiMeshInstance3D.new()
		mi.multimesh = mm
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF if key[0] in [&"grass", &"flowers", &"lily"] else GeometryInstance3D.SHADOW_CASTING_SETTING_ON
		parent.add_child(mi)
	var air := VDZone.air(zone, preset)
	if air:
		air.position = Vector3(0, 3, 0)
		parent.add_child(air)
	return count


static func _mesh(parent: Node3D, m: Mesh, xf: Transform3D, shadow: bool) -> void:
	var mi := MeshInstance3D.new()
	mi.mesh = m
	mi.transform = xf
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if shadow else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(mi)


func _initialize() -> void:
	var args := {"out": "user://zones", "zones": ",".join(VDZone.DEFS.keys()), "style": "B", "dusk": "0", "q": "2", "place": "surface"}
	for a in OS.get_cmdline_user_args():
		var kv := a.trim_prefix("--").split("=")
		args[kv[0]] = kv[1] if kv.size() > 1 else "1"
	DirAccess.make_dir_recursive_absolute(args.out)
	await process_frame
	var preset := VDQuality.get_preset(int(args.q))
	var abyss := 1.0 if args.style == "C" else 0.0
	var atmo := VDAtmosphere.new()
	root.add_child(atmo)
	atmo.setup(int(args.q))
	atmo.apply(&"B", abyss, float(args.dusk), StringName(args.place))
	var lights := VDLightBudget.new()
	root.add_child(lights)
	lights.setup([], int(args.q), height)
	lights.add_source({"id": "lamp", "kind": &"lantern", "pos": Vector3(-6, 1.8, 2.6), "ground": height(-6, 2.6)})
	lights.set_look(float(args.dusk), abyss)
	var cam := Camera3D.new()
	cam.fov = 32
	root.add_child(cam)
	cam.look_at_from_position(Vector3(4, 19, 21), Vector3(0.5, 0, -1.5))
	for z in String(args.zones).split(","):
		var n := Node3D.new()
		root.add_child(n)
		var count := build(n, StringName(z), preset)
		VDMaterials.configure_look(&"B", atmo.light, abyss, float(args.dusk), preset)
		for i in 5:
			await process_frame
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png("%s/zone_%s.png" % [args.out, z])
		print("shot %s plants=%d draw=%d tris=%d" % [z, count, Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME), Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME)])
		n.queue_free()
		await process_frame
	quit()
