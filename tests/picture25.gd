extends "res://tests/reels25.gd"
# Audit equal-sized panels at the same instant, excluding title and score.
# Render via the same _draw callback in a pixel-aligned SubViewport.
func run()->void:
	var output:=FileAccess.open(OS.get_cmdline_user_args()[0],FileAccess.WRITE)
	output.store_line("id,rank,changed,changed_body")
	app.slot=Main.SaveSlot.new("user://probe25.json")
	root.add_child(app)
	app.set_physics_process(false)
	g=Main.Journey.new("Парус",7,true)
	g.guide.configure(false)
	g.encounter.mode=2
	assert(g.origin.begin(g,"haven"))
	app.start(g)
	app.command("break/open")
	app.command("hero/tracks")
	app.command("tree_for/nature")
	root.disable_3d=true
	var bench:=SubViewport.new()
	bench.size=Vector2i(1036,572)
	bench.disable_3d=true
	bench.render_target_update_mode=SubViewport.UPDATE_ALWAYS
	root.add_child(bench)
	var recorded:=0
	for k:String in Player.R.TREE:
		choose(k)
		var clip:=begin()
		clip.paused=true
		clip.reparent(bench,false)
		clip.position=Vector2.ZERO
		for rank in range(1,clip.node.cap+1):
			clip.set_rank(rank)
			var difference:=0
			var body:=0
			for t:float in [.54,.84]:
				clip.elapsed=t*clip.DURATION
				clip.queue_redraw()
				await RenderingServer.frame_post_draw
				var img:=bench.get_texture().get_image()
				var left:=img.get_region(Rect2i(22,112,490,239))
				var right:=img.get_region(Rect2i(524,112,490,239))
				# Ignore small rasterisation noise at the sampling stage.
				left.resize(196,96,Image.INTERPOLATE_BILINEAR)
				right.resize(196,96,Image.INTERPOLATE_BILINEAR)
				var a:=left.get_data()
				var b:=right.get_data()
				for i in range(0,a.size(),4):
					if absi(a[i]-b[i])+absi(a[i+1]-b[i+1])+absi(a[i+2]-b[i+2])>30:
						difference+=1
						if (i/4)%196<159 and i/784>=18:body+=1
			output.store_line("%s,%d,%d,%d"%[k,rank,difference,body])
			recorded+=1
		close()
		if recorded%50==0:
			output.flush()
			print("PAINT ",recorded)
	output.close()
	assert(recorded==541)
	print("PICTURE25 ",recorded)
	app.free()
	bench.free()
	await create_timer(.2).timeout
	quit()
