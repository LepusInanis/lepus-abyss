extends SceneTree
const Steps := preload("res://tests/production_steps.gd")

const Main := preload("res://main.gd")
var app := Main.new()
var failures := 0
var checks := 0

func check(ok: bool, detail: String) -> void:
	checks += 1
	if not ok:
		failures += 1
		push_error(detail)

func _initialize() -> void:
	run.call_deferred()

func tap(point: Vector2) -> void:
	for state: bool in [true,false]:
		var touch := InputEventScreenTouch.new()
		touch.pressed = state
		touch.position = point
		root.push_input(touch,true)

func press(label: String) -> bool:
	for node: Node in app.ui.frame.find_children("*","Button",true,false):
		if node.text == label:
			tap(node.get_global_rect().get_center())
			return true
	return false

func run() -> void:
	app.slot = Main.SaveSlot.new("user://layout-test.json")
	root.add_child(app)
	app.start(Main.Journey.new("Проверка",2))
	app.scene.zoom = 10.5 # Test both directions regardless of persisted camera limits.
	app.command("collect")
	app.command("collect")
	root.content_scale_size = Vector2i.ZERO
	for size: Vector2i in [Vector2i(1152,648),Vector2i(1440,648),Vector2i(1152,864)]:
		root.size = size
		await process_frame
		var bounds := app.ui.frame.get_global_rect()
		check(bounds.size == Vector2(size),"canvas size %s vs %s" % [bounds.size,size])
		check(bounds.encloses(app.ui.stick.get_global_rect()) and bounds.encloses(app.ui.stock.get_global_rect()),"HUD")
		var zoom := app.scene.zoom
		press("+")
		check(app.scene.zoom == zoom - 1,"touch zoom in")
		press("−")
		check(app.scene.zoom == zoom,"touch zoom out")
		tap(app.ui.stock.get_global_rect().get_center())
		await process_frame
		check(app.screen == "cargo" and bounds.encloses(app.ui.panel.get_global_rect()), "touch inventory")
		press("Фильтры")
		check(app.screen == "pack" and app.ui.page=="pack","item browser")
		press("Снаряжение")
		check(app.ui.page=="gear","equipment tab")
		press("×")
		await process_frame
		check(app.screen == "play", "close panel")
	for b: Button in app.ui.frame.find_children("*","Button",true,false):
		if b.get_meta("action","")=="build":
			tap(b.get_global_rect().get_center())
			break
	await process_frame
	press("Пол")
	await process_frame
	press("Выбрать место")
	await process_frame
	check(app.screen == "place","reach build preview")
	if app.screen == "place":
		var point := app.scene.camera.unproject_position(app.game.island.point(Vector2.ZERO))
		tap(point)
		await process_frame
		check(app.cursor.length() < 0.1,"screen to terrain ray")
		press("Поставить")
		await process_frame
		check(app.game.site.parts.size() == 1,"touch commits floor")
		app.command("cancel")
	app.game.position = Vector2(3,-4)
	app.game.inventory.wood = 1
	Steps.craft(app.game,"rod0")
	app.command("hand/rod")
	app.scene.update_view(0,false)
	app.refresh_hud()
	tap(app.ui.use.get_global_rect().get_center())
	press("Без наживки")
	await process_frame
	check(app.screen == "fish", "cast by touch")
	if app.screen == "fish":
		app.set_physics_process(false)
		var held := false
		var line := app.game.line
		var species := line.fish
		var bar := app.ui.gauge.get_parent() as Panel
		var reel_button := bar.get_child(2) as Button
		var location := reel_button.get_global_rect().get_center()
		for tick in 900:
			if app.screen != "fish":
				break
			if held != (line.tension < line.target):
				held = not held
				var event := InputEventScreenTouch.new()
				event.pressed = held
				event.position = location
				root.push_input(event,true)
			app._physics_process(1.0 / 60.0)
		check(app.screen == "play" and app.game.inventory.get(species,0)==1,"touch lands fish")
	for suffix: String in ["",".bak"]:
		DirAccess.remove_absolute(app.slot.path + suffix)
	print("%d layout checks, %d failures" % [checks, failures])
	quit(1 if failures else 0)
