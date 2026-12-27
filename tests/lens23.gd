extends SceneTree
## Matched takes from the actual client, also runs on the dev.12 asset pack.
const Main:=preload("res://main.gd")
var app:=Main.new()
func _initialize()->void:run.call_deferred()

func run()->void:
	var args:=OS.get_cmdline_user_args()
	var dir:=args[0]
	DirAccess.make_dir_recursive_absolute(dir)
	VDQuality.simulate_mobile=true
	root.add_child(app)
	app.set_physics_process(false)
	app.slot=Main.SaveSlot.new("user://lens23.json")
	for index in 2:
		var g:=Main.Journey.new("Мосты",5,true)
		g.guide.configure(false)
		app.settings.activate(int(args[1]) if args.size()>1 else 3)
		app.settings.weather=1
		app.settings.style_mode=2
		g.clock=.93 if index else .42
		g.position=Vector2(-54,-83) if not index else Vector2(-127,-1)
		g.island.stream_around(g.position)
		if index:
			g.depths.attach(g,"crypt",Vector2(650,-9))
		app.start(g)
		for f in 72:
			var u:=float(f)/71
			g.position=Vector2(-54,-83+3*u) if not index else Vector2(650,-9-2*u)
			app.scene.views[0]=Vector3(-130+225*u,40+11*sin(u*TAU),7.5+3*sin(u*PI))
			app.scene.update_view(0,false)
			app.refresh_hud()
			await process_frame
			await RenderingServer.frame_post_draw
			assert(root.get_texture().get_image().save_jpg(dir.path_join("f%04d.jpg"%(f+index*72)),.92)==OK)
		print("lens ",index," ",app.scene.profile)
	app.free()
	quit()
