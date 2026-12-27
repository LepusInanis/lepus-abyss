extends SceneTree
## 1440x480. Same fitted meshes, idle sample and camera on both tags.
const Rig := preload("res://modules/art/studio_rig.gd")
const MOODS := ["cute","neutral","serious","grim","intimidating"]
var cam := Camera3D.new()
var holder := Node3D.new()
var folder: String

func _initialize() -> void:
	if DisplayServer.get_name()=="headless" or not OS.get_cmdline_user_args():
		quit(2)
		return
	run.call_deferred()

func shoot(path:String, race:StringName, kit:Dictionary, angles:Array, size:float, face:=false, diverse:=false) -> void:
	cam.size=size
	for i in angles.size():
		var r:=Rig.new()
		var shape:=VDRaces.default_appearance(race)
		var sex:="f" if (race==&"human" and face) or i%2 else "m"
		var mood:String=MOODS[i%5] if race==&"human" else "neutral"
		if diverse:
			shape.hair=i%4
			shape.covering=i%5
			shape.hair_color=i%6
			shape.face=i%3
			shape.eyes=i%5
			shape.horns=i%4
		r.configure(shape,{"layers":true,"sex":sex,"bust":.5,"mood":mood},kit,"creator")
		assert(r.build(holder,0,"fists","idle"))
		r.player.callback_mode_process=AnimationMixer.ANIMATION_CALLBACK_MODE_PROCESS_MANUAL
		r.player.advance(0.)
		var sk:=Rig.Studio.skeleton(r.model)
		var base:=sk.get_bone_global_rest(sk.find_bone("head")).origin.y
		r.model.rotation_degrees.y=angles[i]
		r.model.position=Vector3((i-.5*(angles.size()-1))*size*3./angles.size(),-base-.15 if face else -1.09,0)
	await process_frame
	await RenderingServer.frame_post_draw
	assert(root.get_texture().get_image().save_jpg(folder.path_join(path+".jpg"),.97)==OK)
	for n in holder.get_children():
		n.free()

func run() -> void:
	root.add_child(holder)
	folder=OS.get_cmdline_user_args()[0]
	DirAccess.make_dir_recursive_absolute(folder)
	if "--creator" in OS.get_cmdline_user_args():
		cam.free()
		await creator()
		return
	cam.projection=Camera3D.PROJECTION_ORTHOGONAL
	root.add_child(cam)
	cam.position=Vector3(0,0,6.)
	var env:=Environment.new()
	env.background_mode=Environment.BG_COLOR
	env.background_color=Color("27253a")
	env.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color=Color.WHITE
	env.ambient_light_energy=.61
	cam.environment=env
	for i in 2:
		var sun:=DirectionalLight3D.new()
		root.add_child(sun)
		sun.rotation_degrees=Vector3(-30,31,0) if i==0 else Vector3(-36,-137,0)
		sun.light_energy=.89 if i==0 else .85
		sun.light_color=Color("ffefed") if i==0 else Color("c0caff")
	await shoot("mood",&"human",{},[0,0,0,0,0],.51,true)
	await shoot("profile",&"human",{},[-26,40,85,7,-58],.625,true,true)
	await shoot("crest",&"draconid",{},[0,-30,70,107],.75,true,true)
	await shoot("drape",&"draconid",{},[0,-21,88,152],2.30)
	await shoot("vest",&"draconid",{"outfit":"shirt"},[0,-21,88,152],2.30)
	await shoot("kit",&"draconid",{"chest":"armor.cuirass_iron","shoulders":"armor.pauldrons_leather","feet":"boots"},[0,-21,88,152],2.30)
	await shoot("cloth",&"lepus",{},[0,-21,88,152],2.30)
	await shoot("cloak",&"draconid",{"chest":"armor.cuirass_leather","head":"armor.hood","cloak":"armor.cloak"},[0,-21,88,152],2.30)
	await shoot("liner",&"human",{},[0,-21,88,152],2.30)
	print("FACES22 OK")
	quit()

# The game's creation widget, with its own lighting, SubViewport and UI.
func creator()->void:
	var c:=preload("res://modules/ui/creator.gd").new()
	c.nickname.text="Лира"
	root.add_child(c)
	await process_frame
	for i in 4:
		var shape:=VDRaces.default_appearance(&"human" if i<2 else &"draconid")
		shape.hair_color=0
		if i==1:
			shape.hair=3
			shape.covering=3
		c.details={"sex":"m" if i==2 else "f","layers":true,"bust":.5,"tail":1.,"mood":"cute" if not i else "neutral"}
		c.set_look(shape)
		await process_frame
		c.close_up=i!=3
		c._face_button.button_pressed=c.close_up
		c._yaw_target=-18. if i%2==0 else 25.
		c.portrait.player.pause()
		c.portrait.player.seek(0,true)
		c._process(1.)
		await process_frame
		await RenderingServer.frame_post_draw
		assert(root.get_texture().get_image().save_jpg(folder.path_join("ui%d.jpg"%i),.96)==OK)
	print("CREATOR22 OK")
	c.free()
	await process_frame
	quit()
