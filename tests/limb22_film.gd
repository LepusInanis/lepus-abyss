extends SceneTree
## Keep the camera, light and real production rig identical across revisions.
## --resolution 480x480 -- path, optional "motion" for a 1440x600 strip.
const Rig := preload("res://modules/art/studio_rig.gd")
var cam := Camera3D.new()
var holder := Node3D.new()
var folder: String
var sheet:Image
var column:=0
const ROWS:=["face","hand","grip","paw","boot"]

func _initialize() -> void:
	run.call_deferred()

func show_frame(label: String) -> void:
	await process_frame
	await RenderingServer.frame_post_draw
	var frame:=root.get_texture().get_image()
	assert(frame.save_jpg(folder.path_join(label+".jpg"),.96)==OK)
	if "sheet" in OS.get_cmdline_user_args():
		var row:=ROWS.find(label.get_slice("_",2))
		if row<0:return
		if not sheet:
			sheet=Image.create_empty(frame.get_width()*6,frame.get_height()*5,false,frame.get_format())
		sheet.blit_rect(frame,Rect2i(Vector2i.ZERO,frame.get_size()),Vector2i(column,row)*frame.get_size())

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
	if "motion" in OS.get_cmdline_user_args():
		await motion()
		quit()
		return
	for race:StringName in [&"human",&"lepus",&"draconid"]:
		for sex:String in ["m","f"]:
			var r := rig(race,sex,false)
			var key:=String(race)+"_"+sex+"_"
			var scale:=1.14 if race==&"draconid" else 1.
			if "sheet" in OS.get_cmdline_user_args():
				var framing:=.571 if race==&"draconid" else .45
				await detail(r,"head",Vector3(-.44,.05,1.),framing,key+"face",Vector3(0,.146,.043))
			await detail(r,"grip_r",Vector3(-1,.02,.58),.31*scale,key+"hand")
			await detail(r,"foot_r",Vector3(-.84,.42,1.3),.46*scale,key+"paw",Vector3(0,.045,.056))
			assert(r.select("axe","chop"))
			r.player.advance(.5*r.player.current_animation_length)
			await detail(r,"grip_r",Vector3(-1,.2,.74),.31*scale,key+"grip")
			if "extra" in OS.get_cmdline_user_args():
				await detail(r,"grip_r",Vector3(-1,.0,-.35),.31*scale,key+"rear")
				await detail(r,"grip_l",Vector3(.4,.22,1.),.31*scale,key+"lead")
			r.model.free()
			r=rig(race,sex,true)
			await detail(r,"foot_r",Vector3(-.84,.42,1.3),.46*scale,key+"boot",Vector3(0,.045,.056))
			r.model.free()
			column+=1
	if sheet:assert(sheet.save_jpg(folder.path_join("sheet.jpg"),.945)==OK)
	quit()

# One uninterrupted production-rig session. Manual advance and explicit
# playback lengths keep all six in phase at 12 fps even during slow capture.
func motion()->void:
	var actors:Array[Rig]=[]
	for race:StringName in [&"human",&"lepus",&"draconid"]:
		for sex:String in ["m","f"]:
			var r:=rig(race,sex,sex=="f")
			r.model.position.x=(actors.size()-2.5)*1.25
			actors.append(r)
	cam.size=3.12
	cam.position=Vector3(0,1.09,5)
	var tag:=Label.new()
	root.add_child(tag)
	tag.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	tag.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
	tag.vertical_alignment=VERTICAL_ALIGNMENT_BOTTOM
	tag.offset_bottom=-13.
	tag.add_theme_font_size_override("font_size",21)
	tag.add_theme_color_override("font_color",Color("e3d3ff"))
	var frame:=0
	var previous:=.0
	for job:Array in [
		["fists","idle",15,.0,"Стойка"],["fists","walk",18,-.79,"Шаг"],
		["fists","run",15,-1.43,"Бег"],["fists","turn_left",10,-2.1,"Поворот"],
		["fists","crouch",12,-2.92,"Приседание"],["fists","rest",16,-3.72,"Отдых"],
		["fists","dodge_back",11,-4.65,"Уклонение"],["shield","block_hold",13,-5.78,"Блок"],
		["sword","slash_1h",14,-6.32,"Атака"],["axe","chop",16,-6.94,"Рубка"],
		["pick","mine",15,-6.62,"Кирка"],["hammer","build",16,-6.05,"Молоток"],
		["rod","fish_cast",15,-5.9,"Заброс"],["fists","pickup",12,-6.08,"Подбор"],
		["fists","idle",12,-TAU,"Стойка"]
	]:
		tag.text=job[4]
		var duration:float=job[2]/12.
		for r in actors:
			assert(r.select(job[0],job[1],duration,true))
		for k in job[2]:
			for r in actors:
				r.model.rotation.y=lerpf(previous,job[3],smoothstep(0.,1.,(k+1.)/job[2]))
				r.player.advance(1./12.)
			await show_frame("m%04d"%frame)
			frame+=1
		previous=job[3]
		print(job[1]," ",frame)
