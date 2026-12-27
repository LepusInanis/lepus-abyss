extends SceneTree
const Main := preload("res://main.gd")
const Settings := preload("res://modules/core/settings.gd")
const Guard := preload("res://modules/core/render_guard.gd")

func _initialize() -> void:
	run.call_deferred()

func run() -> void:
	var cfg := Settings.new()
	var path := "user://guard-%d"%randi()
	var g := Guard.new(path)
	var sub := SubViewport.new()
	sub.size = Vector2i(480,270)
	root.add_child(sub)
	VDRenderTarget.apply(sub,1.0,2,false,true)
	VDRenderTarget.apply(sub,0.75,2,true,true,g.trace)
	assert(g.changes[0].phase=="before_msaa" and g.changes[2].phase=="before_scale")
	assert(g.changes.back().current.internal_px_est==[360,202])
	VDRenderTarget.apply(sub,0.75,2,true,true,g.trace)
	assert(g.changes.size()==4)
	for level in 4:
		cfg.quality = level
		cfg.apply(sub,g.trace,true)
		assert(sub.msaa_3d==0 and is_equal_approx(sub.scaling_3d_scale,[0.62,0.76,0.9,1.0][level]))
	assert(VDRenderTarget.samples(4,1,true,true)==0 and VDRenderTarget.samples(4,1,false,true)==4)
	cfg.choose_quality(true)
	assert(cfg.quality==3 and cfg.restart_quality==0 and cfg.write(path)==OK)
	var boot := Guard.new(path)
	cfg.read(path)
	boot.boot(cfg,path)
	cfg.read(path)
	assert(cfg.quality==0 and cfg.restart_quality==-1 and boot.pending)
	boot.tracking = true
	boot.foreground(true,cfg)
	boot.foreground(false,cfg)
	var clean := Guard.new(path)
	clean.boot(cfg,path)
	assert(not clean.recovered)
	boot.foreground(true,cfg)
	for i in 160:
		boot.tick(0.1,cfg,null)
	assert(not boot.pending)
	cfg.choose_quality(true)
	assert(cfg.write(path)==OK)
	var retry := Guard.new(path)
	retry.boot(cfg,path)
	cfg.read(path)
	cfg.apply(sub,retry.trace,true)
	assert(retry.recovered and cfg.safe_target and cfg.restart_quality==-1)
	assert(sub.scaling_3d_scale==1 and sub.msaa_3d==0 and not retry.last_crash.is_empty())
	sub.queue_free()
	VDQuality.simulate_mobile = true
	var app := Main.new()
	root.add_child(app)
	app.set_physics_process(false)
	app.settings.detailed = true
	app.settings.safe_target = false
	var game := Main.Journey.new("Луна",3,true)
	game.guide.configure(false)
	game.clock = 0.04
	var state := Main.SaveSlot.serialize(game)
	for level in 4:
		app.settings.quality = level
		app.settings.apply(root,g.trace,true)
		app.show_world(game)
		var world := app.scene
		var rid := world.sun.get_base()
		var shadows := world.sun.shadow_enabled
		var air := world.climate.atmosphere
		assert(not air.preset.glow)
		for style in 2:
			world.style_mode = style
			for enabled in [true,false,true]:
				air.preset.sun = enabled
				world.lighting()
				assert(world.sun.visible and world.sun.get_base()==rid and world.sun.shadow_enabled==shadows)
				assert((world.sun.light_energy>0)==enabled and not world.sky.glow_enabled)
				assert(world.light_budget()<=VDLightBudget.cap_for(level,true))
				assert(root.msaa_3d==0)
				await process_frame
				if not enabled and DisplayServer.get_name()!="headless":
					await RenderingServer.frame_post_draw
					var image:=root.get_texture().get_image()
					image.resize(112,64)
					var min_l:=1.0
					var max_l:=0.0
					for y in image.get_height():
						for x in image.get_width():
							var l:=image.get_pixel(x,y).get_luminance()
							min_l=minf(min_l,l)
							max_l=maxf(max_l,l)
					assert(max_l-min_l>0.02)
					print("Night · ",world.active_style()," · ",level," · no moon · ",min_l,"…",max_l)
		assert(world.find_children("*","DirectionalLight3D",true,false).size()==1)
		if level==3 and DisplayServer.get_name()!="headless":
			await world.preheat(g.trace)
			await process_frame
		assert(Main.SaveSlot.serialize(game)==state)
	app.scene.safe_day = true
	app.scene.lighting()
	assert(app.scene.climate.atmosphere.time_of_day==0.5 and game.clock==0.04)
	var report := g.report(cfg,app.scene)
	assert(report.target_changes.size()<=16 and report.current.sun_visible)
	app.queue_free()
	await process_frame
	VDQuality.simulate_mobile = false
	for suffix in ["",".targets",".ok",".failed",".crash"]:
		if FileAccess.file_exists(path+suffix):
			DirAccess.remove_absolute(ProjectSettings.globalize_path(path+suffix))
	print("G01.2 restart, resume, late interruption, targets, night B/C x4, stable light RID and game state OK")
	await create_timer(.22).timeout
	quit()
