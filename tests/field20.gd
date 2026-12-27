extends SceneTree
## Use --resolution 960x480 --fixed-fps 10 --script tests/field20.gd -- /tmp/new-folder
const Main := preload("res://main.gd")
var app := Main.new()
func _initialize() -> void:
	run.call_deferred()

func run() -> void:
	if DisplayServer.get_name()=="headless" or not OS.get_cmdline_user_args():
		quit(2)
		return
	var folder := OS.get_cmdline_user_args()[0]
	assert(DirAccess.make_dir_recursive_absolute(folder)==OK)
	VDQuality.simulate_mobile = true
	root.add_child(app)
	app.set_physics_process(false)
	app.settings.quality = 3
	app.settings.style_mode = 2
	app.settings.views[0] = Vector3(-10,31,6.4)
	app.settings.weather = 1
	app.settings.apply(root,Callable(),true)
	for race:StringName in VDRaces.IDS:
		for sex:String in ["f","m"]:
			var g:=Main.Journey.new("Ступени",4,true)
			g.guide.configure(false)
			var look:=VDRaces.default_appearance(race)
			look.outfit=3
			var style:={"sex":sex,"bust":1.0,"tail":1.0,"mood":"serious"}
			assert(g.identity.restore({"name":"Мира","race":String(race),"look":look,"style":style}))
			assert(g.origin.begin(g,"wayfarer"))
			app.start(g)
			for theme in ["B","C"]:
				g.clock=.5 if theme=="B" else 0.
				for i in 4:
					app.scene.update_view(.1,i>=2)
					app.refresh_hud()
					await process_frame
					await RenderingServer.frame_post_draw
				assert(app.screen=="play" and app.scene.active_style()==theme and root.msaa_3d==0)
				var shot:=root.get_texture().get_image()
				assert(shot.save_jpg(folder.path_join("%s-%s-%s.jpg"%[race,sex,theme]),.96)==OK)
			app.command("break/open")
			for i in 3:await RenderingServer.frame_post_draw
			assert(root.get_texture().get_image().save_jpg(folder.path_join("%s-%s-hero.jpg"%[race,sex]),.96)==OK)
			app.command("resume")
			print("Field20 ",race," ",sex," day / night / overview")
	app.free()
	await create_timer(.22).timeout
	quit()
