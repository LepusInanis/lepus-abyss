extends SceneTree
const Steps := preload("res://tests/production_steps.gd")
const Main := preload("res://main.gd")

func _initialize() -> void:
	run.call_deferred()

func snap(id: String) -> void:
	for i in 4:
		await process_frame
	await RenderingServer.frame_post_draw
	var error := root.get_texture().get_image().save_png("user://"+id+".png")
	print(id, " ", error)

func run() -> void:
	var app := Main.new()
	app.slot = Main.SaveSlot.new("user://shot041.json")
	root.add_child(app)
	app.command("new")
	await snap("rules041")
	var g := Main.Journey.new("Лагуна")
	g.guide.configure(true)
	g.vitals.mode = 1
	g.encounter.mode = 1
	app.start(g)
	app.set_physics_process(false)
	await snap("guide041")
	g.inventory.merge({"wood":12,"stone":8,"trout":3,"radish":4,"sword":1,"wheat":2},true)
	Steps.craft(g,"axe0")
	g.guide.active = false
	app.book("pack","wood")
	await snap("pack041")
	app.book("skills","building")
	await snap("skills041")
	app.book("craft","pick2")
	await snap("craft041")
	app.command("help")
	await snap("help041")
	quit()
