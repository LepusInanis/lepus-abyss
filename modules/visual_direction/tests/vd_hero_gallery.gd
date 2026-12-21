extends SceneTree
## Hero races gallery (TASK-ART-010): renders Lepus / Human / Draconid in several appearances,
## face close-ups and LODs, and prints triangle counts.
##   godot --path <sandbox> --rendering-driver opengl3 --resolution 1600x900 \
##     --script res://modules/visual_direction/tests/vd_hero_gallery.gd -- --out=<dir> [--shots=lineup,faces,lods,poses,gear,gear_back,gear_drawn]

var env: Environment


func _initialize() -> void:
	var args := {"out": "user://shots", "shots": "lineup,faces,lods,poses"}
	for a in OS.get_cmdline_user_args():
		var kv := a.trim_prefix("--").split("=")
		args[kv[0]] = kv[1] if kv.size() > 1 else "1"
	DirAccess.make_dir_recursive_absolute(args.out)
	for race in VDRaces.IDS:
		var app := VDRaces.default_appearance(race)
		var t := []
		for lod in 3:
			t.append(VDHeroBuilder.triangles(VDHeroBuilder.build(app, lod)))
		print("tris %s %s" % [race, t])
	var stage := Node3D.new()
	root.add_child(stage)
	_light(stage)
	var cam := Camera3D.new()
	stage.add_child(cam)
	cam.current = true
	for shot in String(args.shots).split(","):
		for c in stage.get_children():
			if c is VDHero or c.name == "Ground":
				c.free()
		_ground(stage)
		match shot:
			"lineup":
				var x := -3.6
				for race in VDRaces.IDS:
					for k in 3:
						var a := VDRaces.default_appearance(race) if k == 0 else VDRaces.random_appearance(race, 11 + k * 7 + VDRaces.IDS.find(race) * 3)
						_hero(stage, a, Vector3(x, 0, 0), 0.25)
						x += 0.82
					x += 0.35
				cam.fov = 30
				_look(cam, Vector3(0, 1.0, 8.4), Vector3(0, 0.95, 0))
			"faces":
				var x := -0.9
				for race in VDRaces.IDS:
					_hero(stage, VDRaces.default_appearance(race), Vector3(x, 0, 0), 0.35)
					x += 0.9
				cam.fov = 22
				_look(cam, Vector3(0, 1.62, 2.6), Vector3(0, 1.5, 0))
			"lods":
				var x := -2.6
				for race in VDRaces.IDS:
					for lod in 3:
						var h := _hero(stage, VDRaces.default_appearance(race), Vector3(x, 0, 0), 0.5)
						for i in h.lod_meshes.size():
							h.lod_meshes[i].visible = i == lod
							h.lod_meshes[i].visibility_range_end = 0.0
							h.lod_meshes[i].visibility_range_begin = 0.0
						x += 0.62
					x += 0.25
				cam.fov = 30
				_look(cam, Vector3(0, 1.1, 7.4), Vector3(0, 0.95, 0))
			"poses":
				var clips := [&"walk", &"run", &"chop", &"sit", &"fish_wait", &"wave"]
				var x := -3.4
				for i in clips.size():
					var race: StringName = VDRaces.IDS[i % 3]
					var h := _hero(stage, VDRaces.random_appearance(race, 40 + i), Vector3(x, 0, 0), 0.6)
					h.do_action(clips[i], 0.0) if clips[i] not in [&"walk", &"run"] else h.play(clips[i], 0.0)
					h.player.seek(0.35 * h.player.current_animation_length, true)
					x += 1.35
				cam.fov = 30
				_look(cam, Vector3(0, 1.6, 9.0), Vector3(0, 0.85, 0))
			"gear", "gear_back", "gear_drawn":
				# the six demo kits (VDGear.KITS) on alternating races, weapons stowed / drawn
				var kits := VDGear.KITS.keys()
				var x := -3.4
				for i in kits.size():
					var race: StringName = VDRaces.IDS[(i + 2) % 3]   # cloak on a draconid, helmet on a lepus
					var h := _hero(stage, VDRaces.random_appearance(race, 60 + i), Vector3(x, 0, 0), 0.45 if shot != "gear_back" else PI - 0.5)
					h.wear(VDGear.KITS[kits[i]])
					h.set_weapons(VDGear.KIT_WEAPONS.get(kits[i], []), shot == "gear_drawn")
					if shot == "gear_drawn":
						h.play(&"idle", 0.0)
					x += 1.36
					var g := 0
					for mi in h.gear_meshes:
						g = VDGear.triangles(mi.mesh) if g == 0 else g
					print("gear %s %s lod0 %d tris, %d g" % [kits[i], race, g, VDGear.grams(VDGear.KITS[kits[i]])])
				cam.fov = 30
				_look(cam, Vector3(0, 1.5, 8.6), Vector3(0, 0.9, 0))
		for i in 6:
			await process_frame
		for h in stage.get_children():
			if h is VDHero:
				var hh := h as VDHero
				hh.player.advance(0.0)
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png("%s/heroes_%s.png" % [args.out, shot])
		print("shot heroes_", shot)
	quit()


func _hero(stage: Node3D, app: Dictionary, p: Vector3, yaw: float) -> VDHero:
	var h := VDHero.new()
	h.look = app
	h.pause_offscreen = false
	stage.add_child(h)
	h.position = p
	h.rotation.y = yaw
	return h


func _look(cam: Camera3D, from: Vector3, to: Vector3) -> void:
	cam.look_at_from_position(from, to)


func _ground(stage: Node3D) -> void:
	var g := MeshInstance3D.new()
	g.name = "Ground"
	var pm := PlaneMesh.new()
	pm.size = Vector2(30, 30)
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color("6f7a4e")
	mat.roughness = 1.0
	pm.material = mat
	g.mesh = pm
	stage.add_child(g)


func _light(stage: Node3D) -> void:
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-42, -35, 0)
	sun.light_color = Color("ffe8c8")
	sun.light_energy = 1.25
	sun.shadow_enabled = true
	stage.add_child(sun)
	env = Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color("b9cfd2")
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color("9fb6cf")
	env.ambient_light_energy = 0.55
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	env.tonemap_white = 6.0
	var we := WorldEnvironment.new()
	we.environment = env
	stage.add_child(we)
