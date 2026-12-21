extends SceneTree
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
	app.command("look/0")
	app.command("look/2")
	await snap("outfit")
	app.back()
	app.ui.hide()
	var deer := g.ecology.animals[3]
	g.position = deer.home + Vector2(2,1)
	scene.zoom = 6.5
	scene.update_view(0,false)
	scene.target.hide()
	await snap("herd")
	g.position = Vector2(3,-4)
	g.inventory.wood = 8
	g.craft("rod0")
	scene.zoom = 7.5
	scene.update_view(0,false)
	app.command("pack")
	app.command("tab/fish")
	app.command("cast/plain")
	for i in 20:
		await process_frame
	await snap("angler")
	var path := app.slot.path
	app.queue_free()
	await process_frame
	for suffix in ["",".bak"]:
		DirAccess.remove_absolute(path+suffix)
	quit()
