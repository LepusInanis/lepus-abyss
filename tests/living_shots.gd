extends SceneTree
const Steps := preload("res://tests/production_steps.gd")
const Main := preload("res://main.gd")

func _initialize() -> void:
	run.call_deferred()

func snap(name: String) -> void:
	for i in 3:
		await process_frame
	await RenderingServer.frame_post_draw
	var result := root.get_texture().get_image().save_png("user://"+name+".png")
	print(name, " ", result)

func run() -> void:
	var app := Main.new()
	app.slot = Main.SaveSlot.new("user://photo-%08x.json" % randi())
	root.add_child(app)
	app.settings.detailed = true
	app.settings.quality = 2
	app.settings.weather = 1
	app.settings.apply(root)
	var g := Main.Journey.new("Лагуна")
	g.clock = 0.42
	g.look = [0,3,0]
	app.start(g)
	app.set_physics_process(false)
	var scene := app.scene
	scene.zoom = 9.3
	scene.update_view(0,false)
	await snap("living")
	app.command("look/open")
	app.creator.look.outfit = 1
	app.creator.look.ears = 2
	app.creator._rebuild_hero()
	await snap("outfit")
	app.creator.apply()
	app.command("break/open")
	app.command("break/mode")
	app.command("break/hunt")
	app.command("break/open")
	await snap("break")
	app.command("resume")
	await snap("hunt")
	app.ui.hide()
	var deer := g.ecology.animals[3]
	g.position = deer.home + Vector2(2,1)
	scene.zoom = 6.5
	scene.update_view(0,false)
	scene.target.hide()
	await snap("herd")
	g.position = Vector2(3.6,-3.3)
	for i in 12:
		if g.island.clear_at(g.position,0.5):
			break
		g.position.y += 0.14
	g.inventory.wood = 8
	Steps.craft(g,"rod0")
	scene.zoom = 7.5
	scene.update_view(0,false)
	app.command("pack")
	app.command("tab/fish")
	app.command("cast/plain")
	if app.screen!="fish":
		push_error("No fishing spot")
	else:
		scene.traveler.rig.player.advance(2.0)
		scene.target.hide()
	await snap("angler")
	var path := app.slot.path
	app.queue_free()
	await process_frame
	for suffix in ["",".bak"]:
		DirAccess.remove_absolute(path+suffix)
	quit()
