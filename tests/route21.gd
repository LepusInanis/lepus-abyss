extends SceneTree
## One pack per process, identical version-3 island. Separate the jump cost
## from the following frames. Only APIs shared by dev.9–11 may be used here.
const Main:=preload("res://main.gd")
const POS := [Vector2.ZERO,Vector2(-12,0),Vector2(-24,0),Vector2(-38,0),
	Vector2(-54,0),Vector2(-68,0),Vector2(-95,0),Vector2(-127,-1),
	Vector2(-95,0),Vector2(-68,0),Vector2(-38,0),Vector2.ZERO]

func _initialize()->void:run.call_deferred()
func run()->void:
	if DisplayServer.get_name()=="headless":
		quit(2)
		return
	var t:=Time.get_ticks_usec()
	VDQuality.simulate_mobile=true
	var app:=Main.new()
	app.slot=Main.SaveSlot.new("user://matched-21.json")
	root.add_child(app)
	app.set_physics_process(false)
	app.settings.quality=3
	app.settings.style_mode=2
	app.settings.apply(root,Callable(),true)
	var g:=Main.Journey.new("Посвящение",3,true)
	g.guide.configure(false)
	app.start(g)
	for i in 5:await RenderingServer.frame_post_draw
	var version:String=ProjectSettings.get_setting("application/config/version")
	print("START21 ",version," ",(Time.get_ticks_usec()-t)*.001)
	for loop in 2:
		for pos:Vector2 in POS:
			var times:=[]
			t=Time.get_ticks_usec()
			g.position=pos
			g.island.stream_around(pos)
			for j in 4:
				app._physics_process(1./60.)
				await RenderingServer.frame_post_draw
				var now:=Time.get_ticks_usec()
				times.append(snappedf((now-t)*.001,.01))
				t=now
			print("PATH21 ",JSON.stringify([version,loop,pos.x,times,OS.get_static_memory_usage(),RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_VIDEO_MEM_USED),RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME),app.scene.chunks.size(),app.scene.wildlife.actors.size(),get_node_count()]))
	app.free()
	await create_timer(.2).timeout
	print("ROUTE21 OK")
	quit()
