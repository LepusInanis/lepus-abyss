extends SceneTree
## Controlled render/freed-node probe. The uncut journeys cover foot travel.
const Main:=preload("res://main.gd")
var app:=Main.new()
func _initialize()->void:run.call_deferred()
func sample(key:String)->void:
	for i in 4:await process_frame
	if DisplayServer.get_name()!="headless":await RenderingServer.frame_post_draw
	print("CROSS21 ",key," ",JSON.stringify([get_node_count(),Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT),app.scene.chunks.size(),OS.get_static_memory_usage(),RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_VIDEO_MEM_USED)]))
func run()->void:
	app.slot=Main.SaveSlot.new("user://transfers21.json")
	root.add_child(app)
	app.set_physics_process(false)
	var g:=Main.Journey.new("Прилив")
	g.guide.configure(false)
	g.encounter.mode=2
	for i in 4:
		var key: String=["mine","crypt"][i%2]
		g.position=g.depths.doors[key]+Vector2.RIGHT*.8
		g.island.stream_around(g.position)
		app.start(g)
		await sample("surface")
		assert(app.scene.chunks)
		app.command("nearby")
		await sample(key)
		assert(g.depths.active==key and not app.scene.chunks and not app.scene.backdrop.visible)
		var restored:=app.slot.read_game()
		assert(restored and not app.slot.recovered and restored.depths.active==key)
		if i==1:
			g=restored
			app.start(g)
			await sample("reload")
		app.command("nearby")
		await sample("return")
		assert(not g.depths.active and app.scene.chunks)
	app.free()
	await create_timer(.3).timeout
	print("Crossing21 OK")
	quit()
