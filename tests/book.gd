extends SceneTree
const Steps := preload("res://tests/production_steps.gd")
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
	app.start(Main.Journey.new("Дом",2))
	app.command("collect")
	app.command("collect")
	app.command("build")
	app.command("pick/chest")
	app.command("preview")
	for key: Key in [KEY_R, KEY_G]:
		var press := InputEventKey.new()
		press.physical_keycode = key
		press.pressed = true
		root.push_input(press,true)
	check(app.turn == 1 and app.free_mode and app.scene.ghost != null, "rotate free preview")
	app.cursor = Vector2(-1.3, 0.35)
	app.command("confirm")
	app._physics_process(.42)
	check(app.screen == "place" and app.game.site.parts.size() == 1, "place via controls")
	app.command("cancel")
	app.refresh_hud()
	app.command("nearby")
	check(app.screen=="loot" and app.ui.loot_id=="chest/0","interact with projected chest")
	for addr: String in app.game.cargo.cells:
		if app.game.cargo.cells[addr][0]=="stone":
			app.command("drag/"+addr+"/box:0")
			break
	app.command("resume")
	app.command("leave")
	app.command("load")
	check(app.scene.structures.get_child_count() == 1 and app.game.inventory.stone == 0 and app.game.site.parts[0].box["box:0"].id=="stone", "stored in chest")
	app.refresh_hud()
	app.command("nearby")
	check(app.screen=="loot" and app.ui.loot_id=="chest/0","interact with projected chest")
	app.command("take/all")
	app.command("back")
	app.command("build")
	app.command("pick/chest")
	app.command("salvage")
	check(app.game.site.parts.is_empty() and app.game.inventory.wood == 1 and app.game.inventory.stone == 1, "empty then remove")
	app.command("resume")
	var g := app.game
	var scene := app.scene
	var start := Time.get_ticks_msec()
	var initial := scene.chunks.size()
	check(initial < 64 and scene.models.size() < g.island.objects.size(), "bounded startup")
	var original := scene.chunks[Vector2i.ZERO].get_instance_id()
	g.position = Vector2(-32,0)
	scene.update_view(0,false)
	check(not scene.chunks.has(Vector2i.ZERO) and scene.chunks.has(Vector2i(-3,0)), "old areas unload")
	g.position = Vector2.ZERO
	scene.update_view(0,false)
	check(scene.chunks[Vector2i.ZERO].get_instance_id() != original and not scene.models.has("0,-2"),"reloaded terrain respects delta")
	print("headless: %d/64 chunks, %d/%d island models, two forced teleports %d ms" % [
		initial,scene.models.size(),g.island.objects.size(),Time.get_ticks_msec()-start])
	app.command("journal")
	app.command("station/hand")
	app.command("pick/hoe0")
	app.command("craft")
	Steps.drive(app)
	app.command("tab/farm")
	g.equip("hoe")
	app.command("farm/till")
	app.command("farm/sow")
	app.command("farm/water")
	check(g.garden.plots.size() == 1 and scene.crops.get_child_count() == 1, "crop view")
	g.garden.advance(55,0.5,g.island)
	app.command("farm/harvest")
	check(g.inventory.get("radish",0)==2, "harvest in journal")
	g.inventory.wood = 1
	app.command("tab/craft")
	app.command("pick/rod0")
	app.command("craft")
	Steps.drive(app)
	g.position = Vector2(3,-4)
	app.command("tab/fish")
	g.equip("rod")
	app.command("cast/plain")
	assert(app.screen=="aiming" and app.ui.gauge.valid)
	app.command("send_line")
	var angler := scene.traveler
	angler.rig.player.advance(2.0)
	angler.tick(0.01,true)
	var line := angler.thread
	check(app.screen == "fish" and line != null and line.visible and angler.target.is_finite() and angler.rig.clip=="fish_reel", "cast in journal")
	app.back()
	check(app.screen == "play" and g.line.fish == "", "stop fishing")
	app.command("break/open")
	app.command("hero/tracks")
	app.command("track/gather")
	check(app.ui.page=="talents" and app.ui.path_id=="gather","development tab")
	app.command("resume")
	await process_frame
	for suffix: String in ["", ".bak"]:
		DirAccess.remove_absolute(app.slot.path + suffix)
	print("%d UI checks, %d failures" % [checks, failures])
	quit(1 if failures else 0)
