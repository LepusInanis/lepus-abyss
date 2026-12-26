extends SceneTree
const Steps := preload("res://tests/production_steps.gd")

# Two renderers, one fixed world. No player files are read or written.
const Expedition := preload("res://modules/world/expedition.gd")

func _initialize() -> void:
	render.call_deferred()

func render() -> void:
	var g := Expedition.Journey.new("Лагуна")
	g.inventory.wood = 40
	g.inventory.stone = 40
	g.clock = 0.41
	Steps.craft(g,"hoe0")
	g.farm("till","radish")
	g.farm("sow","radish")
	g.farm("water","radish")
	g.garden.advance(55,0.5,g.island)
	g.construct("wall",Vector2.UP,0)
	g.construct("window",Vector2.LEFT,1)
	g.construct("bench",Vector2(2,0),0)
	g.construct("chest",Vector2(-2,0),0)
	g.position = Vector2(1.95,-1.9)
	for mode: String in ["simple","library","rain"]:
		var scene := Expedition.new()
		if mode != "simple":
			scene.provider = CLFieldProvider.new()
			scene.weather_mode = 2 if mode == "rain" else 1
		else:
			scene.provider = CLProvider.new()
		root.add_child(scene)
		scene.setup(g,1)
		for i in (10 if mode == "rain" else 4):
			await process_frame
		await RenderingServer.frame_post_draw
		var err := root.get_texture().get_image().save_png("user://" + mode + ".png")
		print(mode," save=",err," calls=",RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME))
		scene.queue_free()
		await process_frame
	quit()
