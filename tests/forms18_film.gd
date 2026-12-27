extends SceneTree
## Render the six real C03 skins. Use --resolution 1440x600, -- path [motion].
const Rig := preload("res://modules/art/studio_rig.gd")
const TRIBES := [&"human",&"lepus",&"draconid"]
var cam := Camera3D.new()
var holder := Node3D.new()
var actors: Array[Rig] = []
var folder := ""
var frame := 0
var caption := Label.new()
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
			var style := {"sex":"f" if women or second else "m","bust":.5}
			var armor := {"back":"bag.field","chest":"armor.cuirass_leather" if leather else "armor.cuirass_iron"}
			r.configure(shape,style,armor if fitting and (not women or second) else {},"creator")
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

func subtitle(title: String) -> void:
	if not caption.is_inside_tree():
		root.content_scale_size = root.size
		root.add_child(caption)
		caption.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		caption.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		caption.vertical_alignment = VERTICAL_ALIGNMENT_BOTTOM
		caption.offset_bottom = -4.
		caption.add_theme_font_size_override("font_size",18)
		caption.add_theme_color_override("font_color",Color("dcc9a6"))
		caption.add_theme_color_override("font_outline_color",Color("27273b"))
		caption.add_theme_constant_override("outline_size",4)
	caption.text = title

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
	wardrobe(false,false)
	view(0)
	await shot("default")
	for yaw: int in [0,75,154,180]:
		view(yaw,true)
		await shot("close%d"%yaw)
	view(-40)
	await shot("diagonal")
	for r in actors:
		r.reshape(1,1.26,1)
	await shot("wide")
	if "motion" in OS.get_cmdline_user_args():
		for r in actors:
			r.reshape(0,1,.5)
		var actions := {"walk":"Шаг","run":"Бег","crouch":"Приседание","rest":"Отдых","mine":"Добыча","build":"Строительство"}
		for clip: String in actions:
			subtitle("%s    ·    Человек      /      Lepus      /      Драконид"%actions[clip])
			for r in actors:
				var tool := "pick" if clip=="mine" else ("hammer" if clip=="build" else "fists")
				assert(r.select(tool,clip))
			for i in 24:
				view(-60+240*smoothstep(.0,143.,frame))
				for r in actors:
					r.player.advance(r.player.current_animation_length/24.)
				await shot()
	caption.text = ""
	wardrobe(true,true)
	view(-61)
	for i in 3:
		var b:=i*.5
		for r in actors:
			r.reshape(.0,1.,b)
		await shot("slider%d"%i)
	if "motion" in OS.get_cmdline_user_args():
		for r in actors:
			r.reshape(.0,1.,.0)
		for i in 72:
			var fullness := smoothstep(36,71,i)
			var bust := smoothstep(0,35,i)
			subtitle("Туника  /  Сталь     ·     Объём груди   %.2f     ·     Телосложение   %.2f"%[bust,fullness])
			for r in actors:
				r.reshape(fullness,1.,bust)
				r.player.advance(.033)
			view(-61+36*smoothstep(32,71,i))
			await shot()
		wardrobe(true,true,true)
		subtitle("Туника  /  Кожа     ·     Объём груди   1.00     ·     Телосложение   1.00")
		for r in actors:
			r.reshape(1.,1.,1.)
			assert(r.select("fists","walk"))
		for i in 24:
			view(-25+74*smoothstep(0,23,i))
			for r in actors:
				r.player.advance(r.player.current_animation_length/24.)
			await shot()
	print("Forms18 frames ",frame)
	quit()
