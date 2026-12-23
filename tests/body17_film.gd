extends SceneTree
const Rig := preload("res://modules/art/studio_rig.gd")
func _initialize() -> void:
	if DisplayServer.get_name()=="headless" or not OS.get_cmdline_user_args():
		print("Render the six profiles with --resolution 1200x500 -s tests/body17_film.gd -- OUTPUT_DIR")
		quit()
		return
	run.call_deferred()

func run() -> void:
	var holder:=Node3D.new()
	root.add_child(holder)
	var d:=OS.get_cmdline_user_args()[0]
	DirAccess.make_dir_recursive_absolute(d)
	var cam:=Camera3D.new()
	cam.projection=Camera3D.PROJECTION_ORTHOGONAL
	cam.size=2.45
	cam.position=Vector3(0,1.14,7)
	root.add_child(cam)
	var env:=Environment.new()
	env.background_mode=Environment.BG_COLOR
	env.background_color=Color("27273b")
	env.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color=Color.WHITE
	env.ambient_light_energy=.68
	cam.environment=env
	for n in 2:
		var sun:=DirectionalLight3D.new()
		root.add_child(sun)
		sun.rotation_degrees=Vector3(-26,32,0) if n==0 else Vector3(-35,-141,0)
		sun.light_energy=1.1 if n==0 else .65
		sun.light_color=Color("ffedd8") if n==0 else Color("88bbff")
	for setup in 3:
		var actors: Array[Rig] = []
		for race: StringName in [&"human",&"lepus",&"draconid"]:
			for second in 2:
				var r := Rig.new()
				var shape := VDRaces.default_appearance(race)
				var style := {"sex": "m" if setup==0 and not second else "f"}
				if setup:
					style.bust = float(second)
				if setup==2:
					shape.build = float(second)
				var armor := {"back":"bag.field","chest":"armor.cuirass_iron" if race!=&"lepus" else "armor.cuirass_leather"}
				r.configure(shape,style,armor if setup==2 and second else {},"creator")
				assert(r.build(holder,0,"fists","idle"))
				r.model.position.x = (actors.size()-2.5)*.87
				r.player.callback_mode_process = AnimationMixer.ANIMATION_CALLBACK_MODE_PROCESS_MANUAL
				r.player.advance(0)
				actors.append(r)
		if setup<2:
			for r in actors:
				r.model.rotation_degrees.y = -58 if setup else 0
			await snapshot(d.path_join("setup%d.jpg"%setup))
		else:
			var frame := 0
			for pose: String in ["walk","run","pickup"]:
				for r in actors:
					assert(r.select("fists",pose))
				for i in 24:
					for r in actors:
						r.model.rotation_degrees.y = -62.0*cos(PI*frame/71.0)
						r.player.advance(r.player.current_animation_length/24.0)
					await snapshot(d.path_join("f%03d.jpg"%frame))
					frame += 1
		for r in actors:
			r.model.free()
	print("Body17 film · 2 stills and 72 motion frames")
	quit()

func snapshot(path: String) -> void:
	await process_frame
	await RenderingServer.frame_post_draw
	assert(root.get_texture().get_image().save_jpg(path,.96)==OK)
