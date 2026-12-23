extends SceneTree
## Main scene at reproducible field locations. Construction fixture for visibility.
const Main:=preload("res://main.gd")
var app:=Main.new()
var out:String
func _initialize()->void:
	run.call_deferred()

func snap(tag:String)->void:
	for i in 4:await process_frame
	await RenderingServer.frame_post_draw
	assert(root.get_texture().get_image().save_jpg(out+"/"+tag+".jpg",.95)==OK)
	print(tag," · ",app.scene.chunks.size()," chunks · ",RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME)," draws")

func run()->void:
	out=OS.get_cmdline_user_args()[0]
	DirAccess.make_dir_recursive_absolute(out)
	root.add_child(app)
	app.set_physics_process(false)
	app.settings.quality=2
	app.settings.detailed=true
	app.settings.style_mode=0
	var g:=Main.Journey.new("Посвящение",3,true)
	g.guide.configure(false)
	g.clock=.46
	for x in [-2,0,2]:
		for z in [-2,0,2]:
			g.site.add("base",Vector2(x,z),0)
			if abs(x)==2:g.site.add("wall",Vector2(signi(x)*3,z),1)
			if abs(z)==2:g.site.add("door" if z==2 and not x else "wall",Vector2(x,signi(z)*3),0)
			g.site.add("roof",Vector2(x,z),0)
	g.position=Vector2(0,4.0)
	app.start(g)
	app.scene.zoom=14
	for shot in [["roof",g.position],["bridge",Vector2(-58,0)],["veins",Vector2(-65,-1.4)],["ruin",Vector2(-161,-21)],["gate",Vector2(-94.5,0)]]:
		g.position=shot[1]
		if shot[0]=="roof":app.scene.views[0]=Vector3(0,54,14)
		g.island.stream_around(g.position)
		app.scene.update_view(0,false)
		app.refresh_hud()
		await snap(shot[0])
		assert(app.scene.chunks.size()<=49 and g.island.distant.size()<=81)
	app.command("nearby")
	assert(app.screen=="visit")
	app.inn.walk.move(Vector3(-5.1,0,0))
	app.visit_step(0)
	app.command("oven")
	assert(app.screen=="shop")
	await snap("market")
	app.free()
	# Allow the audio thread to retire stopped playback objects.
	await create_timer(.22).timeout
	quit()
