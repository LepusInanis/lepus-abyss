extends SceneTree
const Main=preload("res://main.gd")
func _initialize()->void:
	run.call_deferred()
func run()->void:
	var g=Main.Journey.new("Посвящение",3,true)
	var s=g.site
	for x in range(-2,3,2):
		for z in range(-2,3,2):
			s.add("base",Vector2(x,z),0)
			if x or z:s.add("roof",Vector2(x,z),0)
	s.add("wall",Vector2(0,3),0)
	print("Roof center: ",s.problem(g.island,Vector2.ZERO,"roof",Vector2.ZERO,0))
	var dry:=0
	for x in range(-48,48):
		for z in range(-48,48):dry+=int(g.island.ground(Vector2(x+0.5,z+0.5))>=0.12)
	print("Dry cells: ",dry," objects: ",g.island.objects.size()," creatures: ",g.ecology.animals.size())
	s.parts.clear()
	var app:=Main.new()
	root.add_child(app)
	app.set_physics_process(false)
	app.settings.quality=1
	app.settings.style_mode=0
	app.settings.detailed=true
	g.guide.configure(false)
	app.start(g)
	for i in 8:await RenderingServer.frame_post_draw
	var start:=Time.get_ticks_msec()
	for i in 32:
		app._physics_process(1.0/60)
		await RenderingServer.frame_post_draw
	print("32 frames ms ",Time.get_ticks_msec()-start, " memory ",OS.get_static_memory_usage()," calls ",RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME)," chunks ",app.scene.chunks.size())
	app.free()
	# Allow the audio thread to retire stopped playback objects.
	await create_timer(.22).timeout
	quit()
