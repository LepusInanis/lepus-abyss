extends SceneTree
const Main := preload("res://main.gd")
var app := Main.new()
var checks := 0
var failures := 0

func check(ok: bool, what: String) -> void:
	checks += 1
	if not ok:
		failures += 1
		push_error(what)

func _initialize() -> void:
	run.call_deferred()

func run() -> void:
	app.slot = Main.SaveSlot.new("user://book-test.json")
	root.add_child(app)
	app.start(Main.Journey.new("Дом"))
	app.command("collect")
	app.command("collect")
	app.command("build")
	app.command("pick/chest")
	app.command("preview")
	app.command("rotate")
	app.command("snap")
	check(app.turn == 1 and app.free_mode and app.scene.ghost != null, "rotate free preview")
	app.cursor = Vector2(-1.3, 0.35)
	app.command("confirm")
	check(app.screen == "play" and app.game.site.parts.size() == 1, "place via controls")
	app.command("pack")
	app.command("pick/storage")
	app.command("put/stone")
	app.command("resume")
	app.command("leave")
	app.command("load")
	check(app.scene.structures.get_child_count() == 1 and app.game.inventory.stone == 0, "stored in chest")
	app.command("pack")
	app.command("pick/storage")
	app.command("take/stone")
	app.command("tab/build")
	app.command("pick/chest")
	app.command("salvage")
	check(app.game.site.parts.is_empty() and app.game.inventory.wood == 1 and app.game.inventory.stone == 1, "empty then remove")
	app.command("resume")
	await process_frame
	for suffix: String in ["", ".bak"]:
		DirAccess.remove_absolute(app.slot.path + suffix)
	print("%d UI checks, %d failures" % [checks, failures])
	quit(1 if failures else 0)
