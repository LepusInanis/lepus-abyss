extends SceneTree
## One process. Give this test a fresh disposable XDG_DATA_HOME.
## Optional -- <directory> saves same-camera day frames and the safe/retry UI.
const Main := preload("res://main.gd")
const Settings := Main.Settings
const Guard := preload("res://modules/core/render_guard.gd")
var app := Main.new()
var folder := ""
var previous: Image

func _initialize() -> void:
	run.call_deferred()

func rendered(label: String, compare: bool=false) -> void:
	await process_frame
	if DisplayServer.get_name()=="headless":
		return
	await RenderingServer.frame_post_draw
	var image := root.get_texture().get_image()
	assert(image and not image.is_empty())
	if folder:
		assert(image.save_jpg(folder.path_join(label+".jpg"),0.95)==OK)
	if compare:
		image.resize(160,90,Image.INTERPOLATE_LANCZOS)
		var lo := 1.0
		var hi := 0.0
		for x in image.get_width():
			for y in image.get_height():
				var v := image.get_pixel(x,y).get_luminance()
				lo = minf(lo,v)
				hi = maxf(hi,v)
		assert(hi-lo>0.04)
		if previous:
			var diff := image.compute_image_metrics(previous,false)
			print("Successive B profiles mean difference ",diff.mean)
			assert(diff.mean>0.001)
		previous = image

func change(op: String, expected: int, pause: bool=false) -> void:
	var old: WeakRef = weakref(app.scene)
	var scale := root.scaling_3d_scale
	app.command("settings")
	app.command(op)
	var queued := app.guard.snapshot(app.settings,"queued",app.scene)
	assert(queued.pending_apply and not queued.pending_restart)
	assert(queued.selected_preset==Settings.LEVELS[expected] and queued.scale==scale)
	# Saving a mixer preference must not accidentally commit the pending GPU profile.
	assert(app.settings.write()==OK)
	var disk := Settings.new()
	disk.read()
	assert(disk.quality==app.settings.quality and disk.safe_target==app.settings.safe_target)
	assert(not disk.staged() and disk.restart_quality<0)
	if op=="restore_profile":
		await rendered("retry")
	app.command("back")
	assert(app.screen=="applying" and app.guard.rebuilding)
	app.command("back")
	app.command("quality")
	if pause:
		app.guard.foreground(false,app.settings)
		for i in 5:
			await process_frame
		assert(app.screen=="applying" and app.scene==null and root.disable_3d)
		assert(not FileAccess.file_exists("user://render.pending"))
		app.guard.foreground(true,app.settings)
	for i in 10:
		if not app.guard.rebuilding:
			break
		await process_frame
	assert(not app.guard.rebuilding and not root.disable_3d and not old.get_ref())
	assert(app.scene and app.guard.pending and app.scene.is_inside_tree())
	assert(app.scene.detail_tier==expected and not app.settings.safe_target)
	assert(app.screen==("pause" if app.game else "home"))
	disk.read()
	assert(disk.quality==expected and disk.detailed==app.settings.detailed and not disk.safe_target)
	assert(root.msaa_3d==0 and is_equal_approx(root.scaling_3d_scale,Settings.SCALES[expected]))
	assert(app.guard.changes.any(func(t: Dictionary) -> bool: return t.phase=="scene_retired" and t.current.disable_3d))

func run() -> void:
	if FileAccess.file_exists(Settings.PATH) or FileAccess.file_exists("user://render.pending"):
		printerr("Fresh XDG_DATA_HOME required")
		quit(2)
		return
	var args := OS.get_cmdline_user_args()
	if args:
		folder = args[0]
		assert(DirAccess.make_dir_recursive_absolute(folder)==OK)
	VDQuality.simulate_mobile = true
	var cfg := Settings.new()
	cfg.quality = 3
	cfg.detailed = false
	cfg.weather = 1
	cfg.cap = 60
	assert(cfg.write()==OK and Guard.new().begin(cfg))
	root.add_child(app)
	app.set_physics_process(false)
	app.guard.tracking = true
	app.guard.foreground(true,app.settings)
	var safe := app.guard.snapshot(app.settings,"recovery",app.scene)
	assert(safe.safe and safe.selected_preset=="Ultra" and safe.applied_preset=="Low" and safe.safe_reason=="trial")
	assert(safe.scale_mode=="recovery_native" and safe.scale_matches and safe.scale==1 and safe.msaa==0 and not safe.actual_models)
	app.command("settings")
	await rendered("safe")
	await change("restore_profile",3,true)
	assert(app.scene.terrain.detailed and app.settings.cap==60)
	var game := Main.Journey.new("Лагуна",3,true)
	game.guide.configure(false)
	game.clock = 0.50
	app.start(game)
	await process_frame
	app.slot = Main.SaveSlot.new("user://live19.json")
	assert(app.slot.write(game)==OK)
	var original := Main.SaveSlot.serialize(game)
	var camera := app.scene.camera.global_transform
	var plants := 0
	for level in 4:
		await change("quality",level)
		app.ui.hide()
		await rendered("profile-"+str(level),true)
		var snap := app.guard.snapshot(app.settings,"field",app.scene)
		assert(not snap.pending_restart and not snap.pending_apply and not snap.safe)
		assert(snap.actual_models and snap.scale_matches and snap.scale_mode=="preset")
		assert(snap.applied_preset==snap.selected_preset and snap.budget==Settings.LEVELS[mini(level,2)])
		assert(snap.budget_capped==(level==3) and snap.msaa==0 and not snap.glow)
		assert(snap.mesh_lod==[2,1,0,0][level] and snap.shadow_atlas==[0,1024,2048,2048][level])
		assert(snap.plant_instances>plants and snap.shadows==(level>0))
		assert(app.scene.camera.global_transform.is_equal_approx(camera) and game.clock==0.50)
		assert(Main.SaveSlot.serialize(game)==original and app.game==game)
		plants = snap.plant_instances
		print("LIVE ",snap.applied_preset," ",snap.scale," ",snap.target.internal_px_est," plants ",plants,
			" lod ",snap.mesh_lod," shadows ",snap.shadow_atlas," triangles ",snap.triangles," draws ",snap.draw_calls)
		app.ui.show()
	app.command("settings")
	app.command("style_mode")
	app.command("back")
	game.clock = 0.0
	app.scene.update_view(0,false)
	assert(app.scene.active_style()=="C" and not app.scene.sky.glow_enabled)
	app.ui.hide()
	await rendered("night-ultra")
	app.ui.show()
	await change("models",3)
	assert(not app.scene.terrain.detailed and not app.scene.climate)
	await change("quality",0)
	assert(app.scene.terrain.detailed and app.scene.active_style()=="C")
	for i in 155:
		app.guard.tick(0.1,app.settings,app.scene)
	assert(app.guard.validated(app.settings) and not app.guard.pending)
	app.guard.foreground(false,app.settings)
	var saved := app.slot.read_game()
	assert(saved and saved.clock==0.50)
	app.start(saved)
	await process_frame
	assert(app.scene.terrain.detailed and app.scene.detail_tier==0 and app.scene.active_style()=="C")
	app.queue_free()
	await process_frame
	cfg.read()
	var reboot := Guard.new()
	reboot.boot(cfg)
	assert(not reboot.recovered and cfg.quality==0 and cfg.detailed and reboot.validated(cfg))
	VDQuality.simulate_mobile = false
	print("GRAPHICS19 OK, protected restart, suspended switch, B x4, C night, fallback, world reload")
	await create_timer(0.15).timeout
	quit()
