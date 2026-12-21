extends SceneTree
## Renders character-library screenshots (needs a display or xvfb-run).
##   godot --path <project> --script res://modules/character_library/tests/cl_shot.gd -- <out_dir> [shot,shot...]
## Shots: lineup, actions, actions2, tools, animals, animals_actions, birds_fish, closeup

const SHOTS := ["lineup", "actions", "actions2", "tools", "animals", "animals_actions", "birds_fish", "closeup"]

var out_dir := "user://"
var world: Node3D
var cam: Camera3D


func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	if args.size() > 0:
		out_dir = args[0]
	var list := SHOTS
	if args.size() > 1:
		list = Array(args[1].split(","))
	_run.call_deferred(list)


func _env() -> void:
	world = Node3D.new()
	root.add_child(world)
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color(0.62, 0.76, 0.86)
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.62, 0.68, 0.78)
	env.ambient_light_energy = 0.55
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	var we := WorldEnvironment.new()
	we.environment = env
	world.add_child(we)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-52, -35, 0)
	sun.light_energy = 1.05
	sun.light_color = Color(1.0, 0.95, 0.86)
	sun.shadow_enabled = true
	world.add_child(sun)
	var ground := MeshInstance3D.new()
	var pm := PlaneMesh.new()
	pm.size = Vector2(80, 80)
	var gm := StandardMaterial3D.new()
	gm.albedo_color = Color(0.34, 0.43, 0.26)
	gm.roughness = 0.95
	pm.material = gm
	ground.mesh = pm
	world.add_child(ground)
	cam = Camera3D.new()
	cam.fov = 35
	world.add_child(cam)
	cam.current = true


func _label(text: String, pos: Vector3) -> void:
	var l := Label3D.new()
	l.text = text
	l.font_size = 40
	l.pixel_size = 0.004
	l.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	l.outline_size = 10
	l.position = pos
	world.add_child(l)


func _pose(a: CLActor, clip: StringName, t: float) -> void:
	a.play(clip, 0.0)
	a.player.seek(t, true)
	a.set_process(false)  # freeze the pose for the screenshot


func _run(list: Array) -> void:
	DisplayServer.window_set_size(Vector2i(1600, 900))
	for shot in list:
		_env()
		await _build(String(shot))
		for i in 4:
			await process_frame
		await RenderingServer.frame_post_draw
		var img := root.get_texture().get_image()
		var path := out_dir.path_join("cl_%s.png" % shot)
		img.save_png(path)
		var info := "%-16s draw_calls=%d objects=%d primitives=%d" % [shot, RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME), RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_OBJECTS_IN_FRAME), RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME)]
		print(info)
		world.queue_free()
		await process_frame
	print("cache: ", CharacterLibrary.cache_stats())
	quit()


func _build(shot: String) -> void:
	match shot:
		"lineup":
			var looks := [&"traveler", &"farmer", &"miner", &"fisher", &"abyss"]
			for i in looks.size():
				var c := CharacterLibrary.create_character(looks[i])
				c.position = Vector3((i - 2) * 1.1, 0, 0)
				world.add_child(c)
				_pose(c, &"idle", 0.4)
				_label(String(looks[i]), c.position + Vector3(0, 2.0, 0))
			for i in 6:
				var c := CharacterLibrary.create_character(100 + i)
				c.position = Vector3((i - 2.5) * 1.0, 0, -2.2)
				world.add_child(c)
				_pose(c, &"idle", 1.1)
			cam.position = Vector3(0, 2.4, 6.8)
			cam.look_at(Vector3(0, 0.8, -0.8))
		"actions", "actions2":
			var acts := [[&"walk", 0.2], [&"run", 0.15], [&"chop", 0.4], [&"mine", 0.43], [&"dig", 0.5], [&"hoe", 0.45]] if shot == "actions" else [[&"build", 0.25], [&"plant", 0.5], [&"water", 0.8], [&"fish_cast", 0.5], [&"fish_wait", 0.5], [&"sit", 0.5], [&"rest", 0.5], [&"sleep", 0.5], [&"wave", 0.8]]
			for i in acts.size():
				var c := CharacterLibrary.create_character(&"traveler" if i % 2 == 0 else &"farmer")
				var col := i % 5
				var row := i / 5
				c.position = Vector3((col - 2) * 1.5, 0, -row * 2.2)
				c.rotation_degrees.y = 35
				world.add_child(c)
				if acts[i][0] in [&"walk", &"run"]:
					c.play(acts[i][0], 0.0)
				else:
					c.do_action(acts[i][0], 0.0)
				c.player.seek(float(acts[i][1]) * c.player.current_animation_length, true)
				c.set_process(false)
				_label(String(acts[i][0]), c.position + Vector3(0, 2.0, 0))
			cam.position = Vector3(0, 3.0, 7.5)
			cam.look_at(Vector3(0, 0.7, -1.0))
		"tools":
			for i in CLTools.TOOLS.size():
				for tier in 5:
					var mi := MeshInstance3D.new()
					mi.mesh = CLTools.get_mesh(CLTools.TOOLS[i], tier, 0)
					mi.position = Vector3((tier - 2) * 0.5, 0.25, -i * 0.5 + 1.5)
					mi.rotation_degrees = Vector3(0, 90, -70)
					world.add_child(mi)
			cam.position = Vector3(0, 4.8, 3.2)
			cam.look_at(Vector3(0, 0, -0.2))
		"closeup":
			var c := CharacterLibrary.create_character(&"traveler")
			world.add_child(c)
			_pose(c, &"idle", 0.1)
			var c2 := CharacterLibrary.create_character(&"abyss")
			c2.position = Vector3(0.9, 0, -0.4)
			c2.rotation_degrees.y = -30
			world.add_child(c2)
			_pose(c2, &"idle", 1.3)
			cam.position = Vector3(0.6, 1.4, 2.6)
			cam.look_at(Vector3(0.4, 0.95, 0))
		_:
			if has_method("_build_" + shot):
				await call("_build_" + shot)


func _build_animals() -> void:
	var sp := CharacterLibrary.list_species(&"quadruped")
	for i in sp.size():
		for v in 4:
			var a := CharacterLibrary.create_animal(sp[i], v)
			a.position = Vector3((v - 1.5) * 1.3, 0, -i * 1.25 + 2.2)
			a.rotation_degrees.y = 70
			world.add_child(a)
			_pose(a, &"idle", 0.3 + v * 0.7)
		_label(String(sp[i]), Vector3(-3.1, 0.6, -i * 1.25 + 2.2))
	cam.position = Vector3(0, 4.6, 6.8)
	cam.look_at(Vector3(0, 0.2, -0.3))


func _build_animals_actions() -> void:
	var sp := CharacterLibrary.list_species(&"quadruped")
	var states := [[&"walk", 0.3], [&"run", 0.25], [&"eat", 0.4], [&"sleep", 0.3], [&"alert", 0.25]]
	for i in sp.size():
		for j in states.size():
			var a := CharacterLibrary.create_animal(sp[i], i)
			a.position = Vector3((j - 2) * 1.4, 0, -i * 1.25 + 2.2)
			a.rotation_degrees.y = 90
			world.add_child(a)
			a.play(states[j][0], 0.0)
			a.player.seek(float(states[j][1]) * a.player.current_animation_length, true)
			a.set_process(false)
			if i == 0:
				_label(String(states[j][0]), Vector3((j - 2) * 1.4, 0.7, 2.9))
	cam.position = Vector3(0, 4.6, 6.8)
	cam.look_at(Vector3(0, 0.2, -0.3))


func _build_animals_close() -> void:
	var rows := [[&"fox", 0], [&"deer", 0], [&"wolf", 3], [&"boar", 0], [&"rabbit", 0]]
	var states := [[&"idle", 0.2], [&"walk", 0.3], [&"run", 0.2], [&"run", 0.6]]
	for i in rows.size():
		for j in states.size():
			var a := CharacterLibrary.create_animal(rows[i][0], rows[i][1])
			a.position = Vector3((j - 1.5) * 1.3, 0, -i * 1.1 + 1.6)
			a.rotation_degrees.y = 90
			world.add_child(a)
			a.play(states[j][0], 0.0)
			a.player.seek(float(states[j][1]) * a.player.current_animation_length, true)
			a.set_process(false)
	cam.position = Vector3(0, 3.6, 5.4)
	cam.look_at(Vector3(0, 0.2, -0.6))


func _build_birds_fish() -> void:
	var birds := CharacterLibrary.list_species(&"bird")
	var bstates := [[&"idle", 0.3], [&"walk", 0.25], [&"fly", 0.1], [&"fly", 0.55], [&"eat", 0.18], [&"sleep", 0.3]]
	for i in birds.size():
		for j in bstates.size():
			var a := CharacterLibrary.create_animal(birds[i], j % 3)
			a.position = Vector3((j - 2.5) * 0.62, 0.0 if bstates[j][0] != &"fly" else 0.25, -i * 0.55 + 1.0)
			a.rotation_degrees.y = 60
			world.add_child(a)
			a.play(bstates[j][0], 0.0)
			a.player.seek(float(bstates[j][1]) * a.player.current_animation_length, true)
			a.set_process(false)
		_label(String(birds[i]), Vector3(-2.2, 0.25, -i * 0.55 + 1.0))
	var fish := CharacterLibrary.list_species(&"fish")
	for i in fish.size():
		for j in 3:
			var f := CharacterLibrary.create_animal(fish[i], j)
			var st: StringName = [&"walk", &"eat", &"flop"][j]
			f.position = Vector3((j - 1) * 0.75 + 0.6, 0.35 if st != &"flop" else 0.04, -i * 0.5 - 1.3)
			f.rotation_degrees.y = 90
			world.add_child(f)
			f.play(st, 0.0)
			f.player.seek(0.3 * f.player.current_animation_length, true)
			f.set_process(false)
		_label(String(fish[i]), Vector3(-0.9, 0.4, -i * 0.5 - 1.3))
	var school := CharacterLibrary.create_fish_school(&"perch", 14, 0.9)
	school.position = Vector3(2.6, 0.35, -2.3)
	world.add_child(school)
	cam.position = Vector3(0.2, 3.2, 3.6)
	cam.look_at(Vector3(0.2, 0.1, -1.0))
