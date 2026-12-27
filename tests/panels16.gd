extends SceneTree
## Memory sample after the same sequence of UI transitions. Use an isolated profile.
const Main := preload("res://main.gd")
var app := Main.new()

func _initialize() -> void:
	run.call_deferred()

func settle(frames: int = 1) -> void:
	for i in frames:
		await process_frame
		if DisplayServer.get_name() != "headless":
			await RenderingServer.frame_post_draw

func run() -> void:
	var g := Main.Journey.new("Посвящение", 3, true)
	g.guide.configure(false)
	g.inventory.wood = 8
	app.slot = Main.SaveSlot.new("user://panels16-%d.json" % randi())
	root.add_child(app)
	app.set_physics_process(false)
	app.start(g)
	await settle(8)
	var warm := 0
	for i in 25:
		app.command("break/open")
		await settle()
		assert(app.ui.panel.find_child("DressedHero", true, false) != null)
		app.command("hero/tracks")
		await settle()
		app.back()
		assert(app.screen == "play")
		app.start_work("axe0")
		await settle()
		assert(app.screen == "working")
		app.back()
		await settle(3)
		assert(app.screen == "play" and not g.order and not g.jobs and g.inventory.wood == 8)
		if i == 4:
			warm = get_node_count()
		if (i + 1) % 5 == 0:
			print("cycles ", i + 1, " nodes ", get_node_count(), " static ", OS.get_static_memory_usage(),
				" objects ", Performance.get_monitor(Performance.OBJECT_COUNT),
				" video ", RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_VIDEO_MEM_USED))
			assert(get_node_count() <= warm + 2)
	app.free()
	await create_timer(0.3).timeout
	quit()
