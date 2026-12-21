extends SceneTree

const Main := preload("res://main.gd")
var app := Main.new()
var checks := 0
var failures := 0

func check(condition: bool, detail: String) -> void:
	checks += 1
	if not condition:
		failures += 1
		push_error(detail)

func _initialize() -> void:
	run.call_deferred()

func click(p: Vector2) -> void:
	for down: bool in [true, false]:
		var event := InputEventMouseButton.new()
		event.position = p
		event.button_index = MOUSE_BUTTON_LEFT
		event.pressed = down
		root.push_input(event, true)

func touch(id: int, position: Vector2, down: bool) -> void:
	var event := InputEventScreenTouch.new()
	event.position = position
	event.pressed = down
	event.index = id
	root.push_input(event, true)

func key(code: Key) -> void:
	for down: bool in [true, false]:
		var event := InputEventKey.new()
		event.physical_keycode = code
		event.pressed = down
		root.push_input(event, true)

func run() -> void:
	app.slot = Main.SaveSlot.new("user://integration.json")
	cleanup()
	root.add_child(app)
	await process_frame
	check(app.screen == "home", "opens on home")
	app.command("settings")
	app.command("licenses")
	check(app.screen == "licenses", "offline engine credits")
	app.back()
	app.back()
	click(app.ui.first.get_global_rect().get_center())
	await process_frame
	check(app.screen == "new", "open world creation by mouse")
	app.ui.field.text = "Туманная бухта"
	click(app.ui.first.get_global_rect().get_center())
	await process_frame
	check(app.screen == "play" and app.game.island.key == "Туманная бухта", "enter seed")
	var joystick := app.ui.stick.get_global_rect().get_center() + Vector2.UP * 66
	touch(0, joystick, true)
	check(Input.get_action_strength("north") > 0.8, "touch drives InputMap")
	var axe := app.ui.frame.get_global_rect().end - Vector2(95, 137)
	touch(1, axe, true)
	touch(1, axe, false)
	check(app.game.inventory.wood == 2, "second finger collects while walking")
	await physics_frame
	await physics_frame
	touch(0, joystick, false)
	check(app.controls.finger < 0 and not Input.is_action_pressed("north"), "release stick")
	check(app.game.position.length() > 0, "touch moves character")
	key(KEY_E)
	check(app.game.inventory.stone == 1, "keyboard gathers stone")
	key(KEY_I)
	check(app.screen == "pack", "open inventory")
	key(KEY_I)
	key(KEY_C)
	check(app.game.camps.size() == 1 and app.scene.models.has("camp0"), "camp appears")
	var pad := InputEventJoypadButton.new()
	pad.pressed = true
	pad.button_index = JOY_BUTTON_START
	root.push_input(pad, true)
	check(app.screen == "pause", "gamepad pauses")
	app.command("meter")
	check(app.ui.meter.active == app.scene.models.size() + 1, "diagnostic active count")
	app.pause_game()
	var clock := app.game.clock
	await physics_frame
	await physics_frame
	check(app.game.clock == clock, "paused clock")
	var pos := app.game.position
	app.command("leave")
	check(app.screen == "home", "save and return home")
	app.command("load")
	check(app.game.position == pos and app.game.camps.size() == 1 and app.game.removed.size() == 2, "continue after leaving")
	app.notification(Node.NOTIFICATION_APPLICATION_PAUSED)
	check(app.screen == "pause", "background pauses simulation")
	app.command("resume")
	app.game.clock = 0.99999
	await physics_frame
	await physics_frame
	check(app.game.clock < 0.1, "day wraps at midnight")
	for level in 4:
		app.settings.quality = level
		app.settings.apply(root)
		app.scene.set_quality(level)
		check(app.scene.sun.shadow_enabled == (level > 0), "quality shadows %s" % level)
	cleanup()
	print("%d integration checks, %d failures" % [checks, failures])
	quit(1 if failures else 0)

func cleanup() -> void:
	for suffix: String in ["", ".bak", ".tmp"]:
		DirAccess.remove_absolute(app.slot.path + suffix)
