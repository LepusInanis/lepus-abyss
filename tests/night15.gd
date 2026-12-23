extends SceneTree
## Run with a real Compatibility viewport and a fresh user directory.
## Optional -- <directory> stores the six frames for visual comparison.
## The 0.75 scale is a diagnostic request, not a change to a phone preset.
const Main := preload("res://main.gd")
var app := Main.new()
var out := ""

func _initialize() -> void:
	run.call_deferred()

func capture(label: String, clock: float, style: String, moon: bool) -> Image:
	app.game.clock = clock
	var field := app.scene
	field.climate.atmosphere.preset.sun = moon
	field.update_view(0,false)
	app.refresh_hud()
	await process_frame
	await RenderingServer.frame_post_draw
	assert(app.screen=="play" and field.active_style()==style)
	assert(field.sun.is_visible_in_tree() and field.sun.shadow_enabled)
	assert((field.sun.light_energy>0)==moon and not field.sky.glow_enabled)
	assert(root.msaa_3d==Viewport.MSAA_DISABLED and is_equal_approx(root.scaling_3d_scale,0.75))
	var image := root.get_texture().get_image()
	assert(image and not image.is_empty())
	if out:
		assert(image.save_png(out.path_join(label+".png"))==OK)
	# Sample the field, clear of the HUD. Metadata alone cannot catch a black world.
	var size := image.get_size()
	image = image.get_region(Rect2i(size.x/4, size.y*5/12, size.x/2, size.y/3))
	image.resize(40,20,Image.INTERPOLATE_LANCZOS)
	var low := 1.0
	var high := 0.0
	for y in image.get_height():
		for x in image.get_width():
			var luminance := image.get_pixel(x,y).get_luminance()
			low = minf(low,luminance)
			high = maxf(high,luminance)
	assert(high-low>0.04)
	return image

func run() -> void:
	if DisplayServer.get_name()=="headless" or not VDRenderTarget.guarded(true):
		printerr("night15 requires a window and gl_compatibility")
		quit(2)
		return
	var args := OS.get_cmdline_user_args()
	if args:
		out = args[0]
		assert(DirAccess.make_dir_recursive_absolute(out)==OK)
	VDQuality.simulate_mobile = true
	root.add_child(app)
	app.set_physics_process(false)
	app.settings.quality = 3
	app.settings.style_mode = 2
	app.settings.weather = 1
	app.settings.detailed = true
	app.settings.safe_target = false
	var game := Main.Journey.new("Ступени",3,true)
	game.guide.configure(false)
	app.start(game)
	VDRenderTarget.apply(root,0.75,4,true,true,app.guard.trace)
	var light := app.scene.sun.get_base()
	await capture("1-day",0.5,"B",true)
	await capture("2-dusk",0.75,"C",true)
	var lit := await capture("3-night",0.0,"C",true)
	var dark := await capture("4-no-moon",0.0,"C",false)
	var report := app.guard.report(app.settings,app.scene)
	var restored := await capture("5-moon",0.0,"C",true)
	assert(lit.compute_image_metrics(dark,false).mean>0.005)
	assert(restored.compute_image_metrics(lit,false).mean<lit.compute_image_metrics(dark,false).mean)
	await capture("6-dawn",0.25,"B",true)
	assert(light==app.scene.sun.get_base())
	var path := "user://night-%d.json"%randi()
	app.report_chosen(true,PackedStringArray([path]),0,JSON.stringify(report))
	var exported: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(path))
	var frame: Dictionary = exported.current
	assert(frame.style=="C" and frame.energy==0 and frame.sun_visible)
	assert(frame.msaa==0 and frame.scale==0.75 and frame.shadows and not frame.glow)
	assert(exported.target_changes.any(func(e: Dictionary) -> bool:
		return e.phase=="scale_set" and e.target.requested_samples==4 and e.target.samples==0))
	DirAccess.remove_absolute(ProjectSettings.globalize_path(path))
	VDQuality.simulate_mobile = false
	app.free()
	await create_timer(.22).timeout
	print("Compatibility field B → C → zero direct light → C → B, 0.75x MSAA guard, diagnostic export OK")
	quit()
