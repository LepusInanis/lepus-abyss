extends SceneTree
const Steps := preload("res://tests/production_steps.gd")

const Main := preload("res://main.gd")

func _initialize() -> void:
	render.call_deferred()

func capture(name: String) -> void:
	await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png("user://" + name + ".png")

func render() -> void:
	var app := Main.new()
	app.slot = Main.SaveSlot.new("user://capture-only.json")
	root.add_child(app)
	await capture("menu")
	app.command("new")
	await capture("new")
	app.start(Main.Journey.new("Лагуна"))
	await capture("frame")
	app.command("build")
	await capture("book")
	app.command("tab/craft")
	app.command("pick/axe2")
	await capture("craft")
	app.command("tab/skills")
	await capture("skills")
	app.command("tab/fish")
	await capture("fish")
	app.command("tab/farm")
	await capture("farm")
	app.command("tab/build")
	app.command("pick/bench")
	app.command("preview")
	await capture("preview")
	app.command("cancel")
	app.command("resume")
	app.game.clock = 0.95
	app.game.gather()
	app.game.gather()
	app.game.build()
	app.show_world(app.game)
	app.ui.refresh(app.game)
	await capture("night")
	app.pause_game()
	await capture("paused")
	app.command("meter")
	var g := app.game
	g.inventory.wood = 30
	g.inventory.stone = 30
	Steps.craft(g,"rod0")
	g.position = Vector2(3,-4)
	app.scene.update_view(0,false)
	app.command("pack")
	app.command("tab/fish")
	app.command("cast/plain")
	await capture("reel")
	if app.screen == "fish":
		app.back()
	g.position = Vector2.ZERO
	Steps.craft(g,"hoe0")
	g.farm("till","radish")
	g.farm("sow","radish")
	g.farm("water","radish")
	g.garden.advance(55,0.5,g.island)
	g.construct("wall",Vector2.UP,0)
	g.construct("window",Vector2.LEFT,1)
	g.construct("bench",Vector2(2,0),0)
	g.construct("chest",Vector2(-2,0),0)
	g.position = Vector2(0,-2)
	app.scene.update_view(0,false)
	for i in 33:
		await process_frame
	await capture("settlement")
	app.pause_game()
	app.command("meter")
	g.clock = 0.41
	g.position = Vector2(1.95,-1.9)
	app.scene.update_view(0,false)
	await capture("phase-two")
	app.command("pack")
	app.command("tab/craft")
	await capture("recipes")
	for suffix: String in ["", ".bak"]:
		DirAccess.remove_absolute(app.slot.path + suffix)
	quit()
