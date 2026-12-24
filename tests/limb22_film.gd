extends SceneTree
## Keep the camera, light and real production rig identical across revisions.
## --resolution 480x480 -- path, optional "motion" for a 1440x600 strip.
const Rig := preload("res://modules/art/studio_rig.gd")
var cam := Camera3D.new()
var holder := Node3D.new()
var folder: String

func _initialize() -> void:
	run.call_deferred()

func show_frame(label: String) -> void:
	await process_frame
	await RenderingServer.frame_post_draw
	assert(root.get_texture().get_image().save_jpg(folder.path_join(label+".jpg"),.96)==OK)

func rig(race: StringName, sex:String, boots:bool) -> Rig:
	var r := Rig.new()
	var look := VDRaces.default_appearance(race)
	look.covering=1
	r.configure(look,{"sex":sex,"layers":true},{"feet":"boots"} if boots else {},"creator")
	assert(r.build(holder,0,"fists","idle"))
	r.player.callback_mode_process=AnimationMixer.ANIMATION_CALLBACK_MODE_PROCESS_MANUAL
	r.player.advance(.3)
	return r

func detail(r:Rig,bone:String,angle:Vector3,size:float,name:String,offset:=Vector3.ZERO) -> void:
	var sk:=Rig.Studio.skeleton(r.model)
	sk.force_update_all_bone_transforms()
	var p:=sk.to_global(sk.get_bone_global_pose(sk.find_bone(bone)).origin)+offset
	cam.size=size
	cam.position=p+angle.normalized()*1.8
	cam.look_at(p)
	await show_frame(name)

func run() -> void:
	folder=OS.get_cmdline_user_args()[0]
	DirAccess.make_dir_recursive_absolute(folder)
	root.content_scale_size=root.size
	root.add_child(holder)
	cam.projection=Camera3D.PROJECTION_ORTHOGONAL
	root.add_child(cam)
	var env:=Environment.new()
	env.background_mode=Environment.BG_COLOR
	env.background_color=Color("282339")
	env.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color=Color("f2edff")
	env.ambient_light_energy=.62
	cam.environment=env
	for n in 2:
		var sun:=DirectionalLight3D.new()
		root.add_child(sun)
		sun.rotation_degrees=Vector3(-38,-26,0) if n==0 else Vector3(-18,120,0)
		sun.light_energy=1.18 if n==0 else .87
		sun.light_color=Color("ffedd8") if n==0 else Color("b4c6ff")
	for race:StringName in [&"human",&"lepus",&"draconid"]:
		for sex:String in ["m","f"]:
			var r := rig(race,sex,false)
			var key:=String(race)+"_"+sex+"_"
			var scale:=1.14 if race==&"draconid" else 1.
			await detail(r,"grip_r",Vector3(-1,.02,.58),.31*scale,key+"hand")
			await detail(r,"foot_r",Vector3(-.84,.42,1.3),.46*scale,key+"paw",Vector3(0,.045,.056))
			assert(r.select("axe","chop"))
			r.player.advance(.5*r.player.current_animation_length)
			await detail(r,"grip_r",Vector3(-1,.2,.74),.31*scale,key+"grip")
			r.model.free()
			r=rig(race,sex,true)
			await detail(r,"foot_r",Vector3(-.84,.42,1.3),.46*scale,key+"boot",Vector3(0,.045,.056))
			r.model.free()
	quit()
