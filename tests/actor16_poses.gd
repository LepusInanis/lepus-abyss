extends SceneTree
const Rig := preload("res://modules/art/studio_rig.gd")
func _initialize() -> void:
	if DisplayServer.get_name()=="headless" or not OS.get_cmdline_user_args():
		print("Render the six profiles with --resolution 1620x675 -s tests/actor16_poses.gd -- OUTPUT_DIR")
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
	var actors:Array[Rig]=[]
	for kit in [0,1]:
		for race in [&"human",&"lepus",&"draconid"]:
			for sex in ["m","f"]:
				var r:=Rig.new()
				r.configure(VDRaces.default_appearance(race),{"sex":sex},{'chest':'armor.cuirass_iron','belt_l':'bag.pouch','extra':'bag.satchel','back':'bag.frame'} if kit else {},"creator")
				assert(r.build(holder,0,"fists","idle"))
				r.model.position.x=(actors.size()-2.5)*.87
				r.player.advance(0)
				r.player.pause()
				actors.append(r)
		for i in 5:
			for r in actors:
				r.model.rotation_degrees.y=[0,90,180,-55,85][i]
				if i>=3:
					assert(r.Studio.play(r.model,'run_free' if i==3 else 'pickup',.18 if i==3 else .55))
					r.player.advance(0)
					r.player.pause()
			await process_frame
			await RenderingServer.frame_post_draw
			assert(root.get_texture().get_image().save_jpg(d+'/%s_%s.jpg'%[kit,i],.96)==OK)
		if kit==0:
			for pair in 3:
				for index in actors.size():
					var r := actors[index]
					r.model.visible = index/2==pair
					if not r.model.visible:
						continue
					r.model.rotation.y = .21 if index%2==0 else -.21
					r.select("fists","idle",0,true)
					r.player.advance(.19)
					r.player.pause()
					var sk := Rig.Studio.skeleton(r.model)
					var face := sk.get_bone_global_pose(sk.find_bone("head")).origin
					r.model.position = Vector3(-.28 if index%2==0 else .28,-face.y-.16,0)
				cam.size = .51
				cam.position = Vector3(0,0,7)
				await process_frame
				await RenderingServer.frame_post_draw
				assert(root.get_texture().get_image().save_jpg(d+"/faces%d.jpg"%pair,.96)==OK)
			cam.size = 2.45
			cam.position = Vector3(0,1.14,7)
		for r in actors:r.model.free()
		actors.clear()
	quit()
