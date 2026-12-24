extends SceneTree
## A matched frame probe for exported game packs. Run one process at a time on
## the same driver with --resolution 768x432 and an isolated user profile.
const Main := preload("res://main.gd")

func _initialize() -> void:
	run.call_deferred()

func run() -> void:
	if DisplayServer.get_name()=="headless":
		quit(2)
		return
	VDQuality.simulate_mobile = true
	var app := Main.new()
	app.slot = Main.SaveSlot.new("user://frames20.json")
	root.add_child(app)
	app.settings.quality = 3
	app.settings.style_mode = 2
	app.settings.cap = 30
	app.settings.apply(root,Callable(),true)
	var world := Main.Journey.new("Посвящение",3,true)
	world.guide.configure(false)
	app.start(world)
	app.set_physics_process(false)
	var times := PackedFloat64Array()
	var previous := 0
	for i in 60:
		# Identical input, world time and camera. Only the interval between
		# completed frames is measured, without --fixed-fps or time scaling.
		app._physics_process(1.0 / 60.0)
		await RenderingServer.frame_post_draw
		var tick := Time.get_ticks_usec()
		if i >= 12:
			times.append((tick - previous) / 1000.0)
		previous = tick
	times.sort()
	assert(times.size()==48 and app.screen=="play" and app.scene.detail_tier==3)
	print("FRAMES20 ",ProjectSettings.get_setting("application/config/version"),
		" n=",times.size()," median_ms=",(times[23]+times[24])/2.0,
		" p95_ms=",times[45]," mean_fps=",48000.0/Array(times).reduce(func(a,b):return a+b,0.0),
		" draws=",RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME),
		" nodes=",get_node_count()," chunks=",app.scene.chunks.size()," objects=",Performance.get_monitor(Performance.OBJECT_COUNT))
	app.free()
	await create_timer(.25).timeout
	quit()
