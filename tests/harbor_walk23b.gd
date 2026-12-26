extends "res://tests/promenade23.gd"
## Short continuous P0 review. Ordinary movement at the guild, then accelerate
## only the clock for two days at the square. No teleports, grants or NPC edits.

func run()->void:
	app.slot=Main.SaveSlot.new("user://harbor_walk23b.json")
	g=Main.Journey.new("Парус",7,true)
	coast=g.island.land
	g.guide.configure(false)
	assert(g.origin.begin(g,"haven"))
	root.add_child(app)
	app.set_physics_process(false)
	app.settings.activate(2)
	app.settings.weather=1
	app.settings.views[0]=Vector3(-36,50,16.2)
	app.settings.views[1]=Vector3(-45,57,10.)
	app.settings.style_mode=2
	app.start(g)
	if DisplayServer.get_name()!="headless" and OS.get_cmdline_user_args():
		directory=OS.get_cmdline_user_args()[0]
		assert(DirAccess.dir_exists_absolute(directory))
	assert(g.market.purse==0 and not g.cargo.cells)
	await hold(5)
	for point in [Vector2(-4,4),Vector2(-4,-6),Vector2(0,-10)]:
		await walk_to(coast.CITY+point)
	print("Approach ",frames)
	await guild(0,3.12)
	assert(g.town.walk.room=="guild" and app.scene.port.active=="guild")
	await guild(0,0)
	await guild(-2.54,0)
	assert(app.ui.focus_key=="speak/notice",app.ui.focus_key)
	await hold(4)
	app.command("nearby")
	assert(app.screen=="orders")
	await hold(10)
	app.command("contract/accept/registry")
	assert(g.contracts.state("registry")==1)
	await hold(8)
	app.command("back")
	await guild(.84,-.25)
	assert(app.ui.focus_key=="speak/warden",app.ui.focus_key)
	await hold(5)
	app.command("nearby")
	await hold(7)
	app.command("contract/deliver/registry")
	assert(g.market.purse==16 and g.contracts.state("registry")==2)
	await hold(12)
	app.command("back")
	print("After delivery ",frames)
	for i in 36:
		app.scene.views[1].x+=5.
		await hold(1)
	app.scene.views[1].x=-45
	await guild(0,0)
	await guild(0,6.45)
	assert(not g.town.walk.room)
	await walk_to(coast.CITY+Vector2(-4,-6))
	await walk_to(coast.CITY+Vector2(-4,1))
	await hold(5)
	print("Outside ",frames)
	var seen:={}
	var time=g.clock
	for i in 128:
		g.clock=fposmod(time+(i+1)*2./128.,1.)
		app.scene.views[0].x+=360./128.
		app.scene.update_view(.15,false)
		app.refresh_hud()
		for key:int in app.scene.residents.neighbours:seen[key]=true
		await record()
	assert(seen.size()>=4)
	print("HarborWalk23b · ",frames," frames · ",seen.size()," scheduled residents streamed · ",g.market.purse," coins · accelerated clock")
	app.queue_free()
	await process_frame
	quit()
