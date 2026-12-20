extends SceneTree

const Expedition := preload("res://modules/world/expedition.gd")

func _initialize() -> void:
	render.call_deferred()

func render() -> void:
	var scene := Expedition.new()
	root.add_child(scene)
	scene.setup(Expedition.Journey.new("Лагуна"), 1)
	await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png("user://frame.png")
	quit()
