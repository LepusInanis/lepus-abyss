extends SceneTree
## Controlled shots of the production field, no HUD and a fixed seed.
const Expedition := preload("res://modules/world/expedition.gd")
func _initialize() -> void:
	run.call_deferred()

func run() -> void:
	VDQuality.simulate_mobile = true
	var out := OS.get_cmdline_user_args()[0]
	DirAccess.make_dir_recursive_absolute(out)
	var game := Expedition.Journey.new("Ступени",3,true)
	var scene := Expedition.new()
	root.add_child(scene)
	scene.provider = CLFieldProvider.new()
	scene.weather_mode = 1
	game.clock = 0.5
	scene.setup(game,2)
	var high := Vector2.ZERO
	for x in range(-37,38):
		for z in range(-37,38):
			var p := Vector2(x,z)
			if game.island.ground(p)>game.island.ground(high):
				high = p
	for step in [["oak",Vector2(-5.8,-0.4),7],["boulder",Vector2(-0.65,-3.3),6],
		["ridge",high,14],["fog",high,14],["night",high,14]]:
		if step[0]=="fog":
			scene.climate.choice = 4
		if step[0]=="night":
			scene.style_mode = 1
			game.clock = 0.01
		game.position = step[1]
		scene.zoom = step[2]
		scene.update_view(0,false)
		for i in 3:
			await process_frame
		await RenderingServer.frame_post_draw
		assert(root.get_texture().get_image().save_png(out+"/"+step[0]+".png")==OK)
	scene.free()
	quit()
