extends SceneTree
## Run with a disposable XDG_DATA_HOME. Optional arguments -- <tier> <directory>.
## Each tier starts its own process to exercise the real cold-start target path.
const Main := preload("res://main.gd")
const Settings := Main.Settings
const Guard := preload("res://modules/core/render_guard.gd")

func _initialize() -> void:
	run.call_deferred()

func recovery() -> void:
	var path := "user://trial18-%d"%randi()
	var cfg := Settings.new()
	var g := Guard.new(path)
	cfg.quality = 3
	cfg.weather = 4
	cfg.cap = 60
	cfg.style_mode = 1
	assert(cfg.write(path)==OK)
	g.tracking = true
	g.foreground(true,cfg)
	assert(g.begin(cfg))
	g.foreground(false,cfg)
	g.tick(8,cfg,null)
	var stopped := Guard.new(path)
	stopped.boot(cfg,path)
	assert(not stopped.recovered and not FileAccess.file_exists(path+".pending"))
	g.foreground(true,cfg)
	var retry := Guard.new(path)
	retry.boot(cfg,path)
	assert(retry.recovered and cfg.safe_target and cfg.safe_reason=="trial")
	assert(cfg.selected_quality()==3 and cfg.quality==0 and not cfg.detailed and cfg.weather==1)
	assert(cfg.graphics_note().contains("Безопасный") and cfg.graphics_note().contains("проверка"))
	cfg = Settings.new()
	cfg.read(path)
	assert(cfg.safe_target and cfg.selected_quality()==3 and cfg.quality==0)
	for n in 3:
		cfg.choose_quality()
	assert(cfg.quality==0 and cfg.restart_quality==3 and cfg.quality_label()=="Low → Ultra")
	assert(cfg.write(path)==OK)
	var chosen := Guard.new(path)
	chosen.boot(cfg,path)
	cfg = Settings.new()
	cfg.read(path)
	assert(not cfg.safe_target and cfg.detailed and cfg.quality==3 and cfg.restart_quality==-1)
	assert(cfg.weather==4 and cfg.cap==60 and cfg.style_mode==1 and chosen.pending)
	for n in 160:
		chosen.tick(0.1,cfg,null)
	assert(chosen.validated(cfg))
	cfg.detailed = false
	assert(cfg.write(path)==OK)
	chosen.tracking = true
	chosen.foreground(true,cfg)
	var late := Guard.new(path)
	late.boot(cfg,path)
	assert(late.recovered and cfg.safe_reason=="interrupted" and cfg.selected_quality()==3)
	cfg.choose_quality(false)
	assert(cfg.quality==1 and not cfg.detailed and not cfg.safe_target)
	assert(cfg.graphics_note().contains("простые модели"))
	# Old safe configs lacked any pre-crash preference. A fresh, explicit
	# preset selection must be able to get out of the fallback scene.
	var legacy := ConfigFile.new()
	legacy.set_value("video","level",0)
	legacy.set_value("video","safe",true)
	legacy.set_value("video","library",false)
	legacy.set_value("video","restart",3)
	assert(legacy.save(path)==OK)
	cfg.read(path)
	var upgraded := Guard.new(path)
	upgraded.boot(cfg,path)
	assert(upgraded.pending and cfg.detailed and cfg.quality==3 and not cfg.safe_target)
	upgraded.finish()
	for suffix in ["",".targets",".ok",".failed",".crash"]:
		if FileAccess.file_exists(path+suffix):
			DirAccess.remove_absolute(ProjectSettings.globalize_path(path+suffix))
	print("Pause, interrupted trial, safe retry, interrupted session, manual fallback and dev.7 profile OK")

func check_reason(menu: Control, reason: String) -> void:
	for label: Label in menu.find_children("*","Label",true,false):
		if label.is_visible_in_tree() and label.text==reason.replace(" · ","\n"):
			assert(label.get_line_count()==2 and label.get_visible_line_count()>=2)
			assert(menu.get_viewport_rect().encloses(label.get_global_rect()))
			return
	assert(false,"Missing recovery notice")

func protected_boot(folder: String) -> void:
	var cfg := Settings.new()
	cfg.quality = 3
	cfg.cap = 60
	cfg.style_mode = 1
	assert(cfg.write()==OK and Guard.new().begin(cfg))
	var app := Main.new()
	root.add_child(app)
	app.set_physics_process(false)
	var active := app.guard.snapshot(app.settings,"home",app.scene)
	assert(active.safe and active.safe_reason=="trial" and active.selected_preset=="Ultra")
	assert(active.applied_preset=="Low" and not active.actual_models and active.style=="B")
	assert(active.msaa==0 and active.scale==1.0 and not active.shadows)
	for screen: String in ["home","settings","quality"]:
		if screen!="home":
			app.execute(screen)
		await process_frame
		if screen=="home":
			check_reason(app.ui,app.settings.safe_label())
		if folder and DisplayServer.get_name()!="headless":
			await RenderingServer.frame_post_draw
			var file := folder.path_join("graphics18-safe-%s.jpg"%screen)
			assert(root.get_texture().get_image().save_jpg(file,0.92)==OK)
	cfg.read()
	assert(cfg.safe_target and cfg.restart_quality==-1 and cfg.selected_quality()==3)
	assert(app.settings.staged_quality==1 and app.settings.selected_quality()==1)
	assert(app.scene.detail_tier==0 and not app.scene.terrain.detailed)
	app.queue_free()
	await process_frame
	print("GRAPHICS18 OK safe profile")

func run() -> void:
	VDQuality.simulate_mobile = true
	recovery()
	var args := OS.get_cmdline_user_args()
	if args.is_empty():
		quit()
		return
	if FileAccess.file_exists(Settings.PATH) or FileAccess.file_exists("user://render.active"):
		push_error("Use a clean, disposable user data directory for this test.")
		quit(2)
		return
	if args[0]=="safe":
		await protected_boot(args[1] if args.size()>1 else "")
		quit()
		return
	var level := int(args[0])
	assert(level>=0 and level<4)
	var cfg := Settings.new()
	cfg.quality = (level+3)%4
	cfg.weather = 1
	if level==0:
		cfg.protect("trial")
		for i in 4:
			cfg.choose_quality()
	else:
		cfg.choose_quality()
	assert(cfg.restart_quality==level and cfg.write()==OK)
	var app := Main.new()
	root.add_child(app)
	app.set_physics_process(false)
	assert(app.settings.quality==level and app.settings.restart_quality==-1 and app.guard.pending)
	assert(app.scene.detail_tier==level and app.scene.terrain.detailed)
	await process_frame
	var game := Main.Journey.new("Лагуна",3,true)
	game.guide.configure(false)
	game.clock = 0.50
	app.start(game)
	app.slot = Main.SaveSlot.new("user://profile18.json")
	assert(app.slot.write(game)==OK)
	var camera := app.scene.camera.global_transform
	var target := root.scaling_3d_scale
	assert(is_equal_approx(target,Settings.SCALES[level]) and root.msaa_3d==0)
	assert(app.scene.detail_tier==level and app.scene.preset==mini(level,2))
	assert(app.scene.terrain.detailed and app.scene.weather_mode==1)
	var sample := app.guard.snapshot(app.settings,"new",app.scene)
	assert(sample.mesh_lod==[2,1,0,0][level] and sample.shadow_atlas==[0,1024,2048,2048][level])
	assert(sample.shadows==(level>0) and sample.actual_models and not sample.glow)
	assert(sample.applied_preset==Settings.LEVELS[level] and sample.selected_preset==sample.applied_preset)
	app.ui.hide()
	var count := 0
	for cell: Node in app.scene.chunks.values():
		var plants := cell.get_meta("plants") as VLScatter
		count += plants.instance_count()
	assert(count>0)
	for style in 2:
		app.scene.style_mode = style
		app.scene.lighting()
		for frame in 3:
			await process_frame
		if DisplayServer.get_name()!="headless":
			await RenderingServer.frame_post_draw
		var report := app.guard.snapshot(app.settings,"capture",app.scene)
		assert(report.style==["B","C"][style] and report.actual_models and report.msaa==0)
		assert(camera.is_equal_approx(app.scene.camera.global_transform) and game.clock==0.50)
		assert(report.light_budget<=VDLightBudget.cap_for(2,true))
		print("FRAME ",report.style," ",report.applied_preset," ",report.target.internal_px_est," ",report.budget,
			" LOD=",report.mesh_lod," plant instances=",count," shadows=",report.shadow_atlas," triangles=",report.triangles," calls=",report.draw_calls,
			" camera=",camera.origin," size=",app.scene.camera.size)
		if args.size()>1 and DisplayServer.get_name()!="headless":
			var file := args[1].path_join("graphics18-%s-%d.jpg"%[report.style,level])
			assert(root.get_texture().get_image().save_jpg(file,0.96)==OK)
	if args.size()>1 and DisplayServer.get_name()!="headless":
		# Look straight through the oak with the closest normal gameplay zoom.
		app.scene.style_mode = 0
		app.scene.zoom = 7.0
		game.position = Vector2(-5.8,-0.4)
		app.scene.lighting()
		app.scene.update_view(0,false)
		assert(app.scene.masked.has("oak") and not app.scene.masked.has("twig-a"))
		assert(app.scene.masked.oak.cast_shadow==GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY)
		await process_frame
		await RenderingServer.frame_post_draw
		var shot := args[1].path_join("graphics18-oak-%d.jpg"%level)
		assert(root.get_texture().get_image().save_jpg(shot,0.96)==OK)
	app.ui.show()
	app.show_home()
	await process_frame
	var restored := app.slot.read_game()
	assert(restored and restored.island.key==game.island.key)
	app.start(restored)
	assert(app.scene.detail_tier==level and app.scene.terrain.detailed)
	app.scene.style_mode = 2
	for hour: float in [0.5,0.03,0.5]:
		app.game.clock = hour
		app.scene.lighting()
		assert(app.scene.active_style()==("C" if hour<0.25 else "B"))
		assert(app.scene.sun.visible and app.scene.sun.shadow_enabled==sample.shadows and not app.scene.sky.glow_enabled)
		await process_frame
	app.execute("settings")
	app.execute("quality")
	var queued := app.guard.snapshot(app.settings,"queue",app.scene)
	assert(queued.applied_preset==sample.applied_preset and queued.pending_apply and not queued.pending_restart)
	assert(queued.selected_preset==Settings.LEVELS[(level+1)%4] and root.scaling_3d_scale==target)
	cfg.read()
	assert(cfg.restart_quality==-1 and cfg.quality==level and not cfg.staged())
	if args.size()>1 and DisplayServer.get_name()!="headless":
		await process_frame
		await RenderingServer.frame_post_draw
		var options := args[1].path_join("graphics18-menu-%d.jpg"%level)
		assert(root.get_texture().get_image().save_jpg(options,0.90)==OK)
	# Include the extra Continue button. It consumes the last available row.
	if level==3:
		var notice := Settings.new()
		notice.protect("trial")
		app.ui.home(true,notice.safe_label())
		await process_frame
		check_reason(app.ui,notice.safe_label())
		if args.size()>1 and DisplayServer.get_name()!="headless":
			await RenderingServer.frame_post_draw
			var layout := args[1].path_join("graphics18-note-fit.jpg")
			assert(root.get_texture().get_image().save_jpg(layout,0.9)==OK)
	app.queue_free()
	await process_frame
	print("GRAPHICS18 OK ",Settings.LEVELS[level])
	quit()
