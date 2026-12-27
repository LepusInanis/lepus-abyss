extends SceneTree
# Bake transparent animation strips from the same Studio rig and grips as
# Expedition. No live SubViewport, sound or AnimationPlayer during playback.
const Rig:=preload("res://modules/art/studio_rig.gd")
const S:=Rig.Studio
const MOTION:={"axe":"chop","pick":"mine","hammer":"build","rod":"fish_reel","hoe":"hoe","skinning_knife":"interact","sword":"slash_1h","shield":"block_hit","spear":"thrust_spear","bow":"bow_release","maul":"smash_2h","dagger":"stab","rest":"rest","idle":"idle","walk":"walk_free","give":"interact","plant":"plant","dodge":"dodge_back","shop":"wave"}
const SIZE:=224
var stage:=SubViewport.new()
func _initialize()->void:run.call_deferred()

func run()->void:
	stage.size=Vector2i(SIZE,SIZE)
	stage.transparent_bg=true
	stage.own_world_3d=true
	stage.render_target_update_mode=SubViewport.UPDATE_ALWAYS
	root.add_child(stage)
	var camera:=Camera3D.new()
	stage.add_child(camera)
	camera.projection=Camera3D.PROJECTION_ORTHOGONAL
	camera.size=3.10
	camera.position=Vector3(0,2.4,8)
	camera.look_at(Vector3(0,1.30,0))
	for i in 2:
		var light:=DirectionalLight3D.new()
		stage.add_child(light)
		light.rotation_degrees=Vector3(-36,38 if not i else -126,0)
		light.light_energy=1.48 if not i else 1.12
		light.light_color=Color("fff1dc" if not i else "d3c8ff")
	var env:=Environment.new()
	env.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color=Color(.81,.8,.89)
	env.ambient_light_energy=.89
	camera.environment=env
	for subject:String in MOTION.keys()+["deer","wolf","rabbit","boar","fox","sentinel"]:
		var holder:=Node3D.new()
		stage.add_child(holder)
		var player:AnimationPlayer
		var rig:=Rig.new()
		if subject in MOTION:
			var trade:=subject=="shop"
			var clothes:={"chest":"armor.cuirass_leather","feet":"boots","legs":"armor.greaves_iron"}
			if trade:clothes={"chest":"armor.apron","head":"armor.hood","feet":"boots"}
			rig.configure(VDRaces.default_appearance(&"human" if trade else &"lepus"),{"sex":"m"},clothes,"world")
			var equipment:=subject if subject in S.TOOLS or subject in S.WEAPONS else "fists"
			if not rig.build(holder,0,equipment,MOTION[subject]):
				print("FAIL ",subject)
				holder.free()
				continue
			holder.rotation.y=-1.24 if trade else 1.24
			player=rig.player
		else:
			var creature:=S.asset(subject,0)
			holder.add_child(creature)
			holder.rotation.y=-1.23
			player=creature.find_child("AnimationPlayer",true,false)
			if not S.play(creature,"idle"):player.play(player.get_animation_list()[0])
		player.callback_mode_process=AnimationMixer.ANIMATION_CALLBACK_MODE_PROCESS_MANUAL
		var sheet:=Image.create(SIZE*4,SIZE*4,false,Image.FORMAT_RGBA8)
		print("TAKE ",subject," ",player.current_animation)
		for frame in 16:
			player.seek(player.current_animation_length*(frame/16.),true)
			await RenderingServer.frame_post_draw
			var img:=stage.get_texture().get_image()
			if img.get_format()!=Image.FORMAT_RGBA8:img.convert(Image.FORMAT_RGBA8)
			sheet.blit_rect(img,Rect2i(0,0,SIZE,SIZE),Vector2i(frame%4,frame/4)*SIZE)
		assert(sheet.save_webp("res://modules/ui/reels/"+subject+".webp",true)==OK)
		holder.free()
	stage.free()
	quit()
