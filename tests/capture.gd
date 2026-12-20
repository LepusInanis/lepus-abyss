extends SceneTree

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
	quit()
