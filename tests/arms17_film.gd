extends SceneTree
const Rig := preload("res://modules/art/studio_rig.gd")
func _initialize() -> void:
	if DisplayServer.get_name()=="headless" or not OS.get_cmdline_user_args():
		print("Render three grip profiles with --resolution 1440x510 -s tests/arms17_film.gd -- OUTPUT_DIR")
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
	cam.size=1.55
	cam.position=Vector3(0,1.12,7)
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
	var kit:=OS.get_cmdline_user_args()
	var race:=StringName(kit[1] if kit.size()>1 else "human")
	var sex:=kit[2] if kit.size()>2 else "m"
	for i in 3:
		var r:=Rig.new()
		r.configure(VDRaces.default_appearance(race),{"sex":sex},{"arms":"armor.bracers","chest":"armor.cuirass_leather"} if i==2 else {},"world")
		assert(r.build(holder,1,["fists","sword","axe"][i],"idle"))
		r.model.position.x=(i-1)*1.17
		r.player.callback_mode_process = AnimationMixer.ANIMATION_CALLBACK_MODE_PROCESS_MANUAL
		r.player.advance(0)
		actors.append(r)
	var frame:=0
	for clip: String in ["idle","walk","run","idle","action","run","walk","idle"]:
		var count:=32 if clip!="idle" else 14
		for i in 3:
			var cmd:String = ["wave","slash_1h","chop"][i] if clip=="action" else clip
			assert(actors[i].select(actors[i].item,cmd))
		for k in count:
			for i in 3:
				var r:=actors[i]
				r.model.rotation_degrees.y = 68*sin(.031*frame+.2)
				r.player.advance(r.player.current_animation_length/count if clip!="idle" else 1.0/24)
			if kit.size()<4 or frame in [4,20,28,34,45,51,56,62,67,79,91,99,107,122,133]:
				await process_frame
				await RenderingServer.frame_post_draw
				assert(root.get_texture().get_image().save_jpg(d.path_join("f%03d.jpg"%frame),.93)==OK)
			frame+=1
	print("Rendered ",frame," frames")
	quit()
