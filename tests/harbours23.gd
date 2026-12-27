extends "res://tests/promenade23.gd"
## Two client starts. The itinerary preceding the camera is walked
## through normal collision detection, without revealing any other land.
func explore(p:Vector2)->void:
	for i in 1900:
		var step:=p-g.position
		if step.length()<.05:return
		g.walk(step.normalized().rotated(PI/4),minf(.05,step.length()/3.7))
	assert(false,"route to "+str(p))

func run()->void:
	root.add_child(app)
	app.set_physics_process(false)
	app.settings.activate(1)
	app.settings.weather=1
	app.settings.style_mode=2
	if DisplayServer.get_name()!="headless" and OS.get_cmdline_user_args():directory=OS.get_cmdline_user_args()[0]
	for seed_key:String in ["Полдень","1"]:
		app.slot=Main.SaveSlot.new("user://harbours23-"+seed_key+".json")
		g=Main.Journey.new(seed_key,6,true)
		g.guide.configure(false)
		assert(g.origin.begin(g,"haven"))
		coast=g.island.land
		var journey:Array[Vector2]=[coast.CITY+Vector2(-13,0),coast.WEST,coast.TURN,coast.JUNCTION,Vector2(-36,0),coast.JUNCTION]
		journey.append_array(coast.streets)
		journey.append(coast.spurs[1])
		journey.append(coast.RUIN)
		for p in journey:explore(p)
		journey.reverse()
		for p in journey:explore(p)
		var night:=seed_key=="1"
		g.clock=(381. if night else 141.)/480.
		app.settings.views[0]=Vector3(-45,46,9.3)
		app.start(g)
		print(seed_key," ",coast.CITY," ",coast.RUIN," ",frames)
		app.command("chart")
		assert(app.screen=="chart")
		var atlas:=app.ui.atlas_view
		atlas.center=Vector2(-96,coast.CITY.y*.26)
		atlas.zoom=1.83
		atlas.invalidate()
		await hold(14)
		app.command("back")
		for i in 11:
			g.advance_time(.15,false)
			app.scene.update_view(.15,false)
			app.refresh_hud()
			await record()
		await walk_to(coast.CITY+Vector2(-6,0))
		await walk_to(coast.CITY+Vector2(-6,-8))
		await walk_to(coast.CITY+Vector2(-7,-12))
		for i in 14:
			app.scene.views[0].x-=3.
			g.advance_time(.15,false)
			app.scene.update_view(.15,false)
			app.refresh_hud()
			await record()
		await walk_to(coast.CITY+Vector2(-7,-21))
		await hold(6)
		print("Harbour23 ",seed_key," ",frames)
	app.queue_free()
	await process_frame
	quit()
