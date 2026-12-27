extends SceneTree
## 1440x600. Pass a fresh output directory. Append "before" to the path for the short baseline.
const Rig := preload("res://modules/art/studio_rig.gd")
const TRIBES := [&"human",&"lepus",&"draconid"]
var cam := Camera3D.new()
var holder := Node3D.new()
var actors: Array[Rig] = []
var folder := ""
var frame := 0

func _initialize() -> void:
	if DisplayServer.get_name()=="headless" or not OS.get_cmdline_user_args():
		quit(2)
		return
	run.call_deferred()

func wardrobe(fitting: bool, women: bool, leather: bool=false) -> void:
	for r in actors:
		r.model.free()
	actors.clear()
	for race: StringName in TRIBES:
		for second in 2:
			var r := Rig.new()
			var shape := VDRaces.default_appearance(race)
			var style := {"sex":"f" if second else "m","bust":.5}
			style.layers = women or fitting
			shape.outfit = 3
			var armor := {"feet":"boots","back":"bag.field","chest":"armor.cuirass_leather" if leather else "armor.cuirass_iron"}
			r.configure(shape,style,armor if fitting else {},"creator")
			assert(r.build(holder,0,"fists","idle"))
			r.player.callback_mode_process = AnimationMixer.ANIMATION_CALLBACK_MODE_PROCESS_MANUAL
			r.player.advance(0)
			actors.append(r)

func view(yaw: float, close: bool=false) -> void:
	cam.size=1.46 if close else 2.48
	cam.position=Vector3(0,.91 if close else 1.13,7)
	var i := 0
	for r in actors:
		r.model.rotation_degrees.y = yaw
		if close:
			var sk:=Rig.Studio.skeleton(r.model)
			var hip:=sk.get_bone_global_rest(sk.find_bone("hips")).origin
			r.model.position.y=.91-hip.y
			r.model.position.x = (i-2.5)*.56
		else:
			r.model.position=Vector3((i-2.5)*.88,0,0)
		i+=1

func shot(label: String="") -> void:
	await process_frame
	await RenderingServer.frame_post_draw
	var name := "f%03d"%frame if label.is_empty() else label
	assert(root.get_texture().get_image().save_jpg(folder.path_join(name+".jpg"),.96)==OK)
	if label.is_empty():
		frame += 1

func run() -> void:
	root.add_child(holder)
	folder=OS.get_cmdline_user_args()[0]
	DirAccess.make_dir_recursive_absolute(folder)
	cam.projection=Camera3D.PROJECTION_ORTHOGONAL
	root.add_child(cam)
	var env:=Environment.new()
	env.background_mode=Environment.BG_COLOR
	env.background_color=Color("27273b")
	env.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color=Color.WHITE
	env.ambient_light_energy=.7
	cam.environment=env
	for n in 2:
		var sun:=DirectionalLight3D.new()
		root.add_child(sun)
		sun.rotation_degrees=Vector3(-26,32,0) if n==0 else Vector3(-35,-141,0)
		sun.light_energy=1.08 if n==0 else .7
		sun.light_color=Color("ffedd8") if n==0 else Color("99bbff")

	for step in (1 if folder.ends_with("before") else 3):
		wardrobe(step==2,step!=1,true)
		for pose in [[0.,0.],[.5,.5],[1.,1.],[0.,1.],[1.,0.]]:
			for r in actors:r.reshape(pose[0],1.,pose[1])
			for angle:int in [0,41,90,180]:
				if folder.ends_with("before") and (pose!=[0.,1.] or angle==180):continue
				view(angle,true)
				cam.position.y+=.25
				await shot("cloth%d-%d-%d-%d"%[step,roundi(10*pose[0]),roundi(10*pose[1]),angle])
		if folder.ends_with("before"):break
		for r in actors:
			r.reshape(0.,1.,.95)
			r.select("fists","walk")
		for i in 48:
			view(i*7.5)
			for r in actors:r.player.advance(1./16)
			await shot()
	print("SILHOUETTE21 OK ",frame)
	quit()
