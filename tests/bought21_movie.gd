extends "res://tests/work21_movie.gd"
## Second uncut run, starting just outside the port forge with a carpenter's
## completed handle and wages. No ore, mining, smelting or guide rewards.
const Land:=Main.Journey.Island.Land

func approach(local: Vector2) -> void:
	var g:=app.game
	var p: Vector3=g.town.transforms.forge*Vector3(local.x,0,local.y)
	var target:=Land.CITY+Vector2(p.x,p.z)
	for i in 40:
		if target.distance_to(g.position)<.04:break
		for j in 2:
			var delta:=target-g.position
			if delta.length()>.03:g.walk(delta.normalized().rotated(PI/4),minf(.05,delta.length()/3.7))
		g.advance_time(.1,true)
		app.scene.update_view(.1,true)
		app.refresh_hud()
		await process_frame
		if folder:
			await RenderingServer.frame_post_draw
			assert(root.get_texture().get_image().save_jpg(folder.path_join("w%04d.jpg"%number),.89)==OK)
		number+=1
	assert(g.position.distance_to(target)<.06,"blocked "+str(local))

func run() -> void:
	if OS.get_cmdline_user_args():folder=OS.get_cmdline_user_args()[0]
	app.slot=Main.SaveSlot.new("user://merchant-film-%d.json"%randi())
	root.add_child(app)
	app.set_physics_process(false)
	var g:=Main.Journey.new("Бригантина",4,true)
	g.guide.configure(false)
	g.inventory.merge({"handle":1,"wood":1},true)
	g.market.purse=16
	g.skills.award("craft",6)
	var at: Vector3=g.town.transforms.forge*g.town.views.forge.portals[0].exit
	g.position=Land.CITY+Vector2(at.x,at.z)
	g.town.align(g.position)
	g.island.stream_around(g.position)
	app.settings.views[1]=Vector3(-45,55,10.)
	app.start(g)
	var layer:=CanvasLayer.new()
	root.add_child(layer)
	layer.layer=124
	layer.add_child(dot)
	dot.mouse_filter=Control.MOUSE_FILTER_IGNORE
	dot.color=Color(1,1,1,.64)
	dot.size=Vector2(24,24)
	dot.hide()
	await frames(6)
	await approach(Vector2(0,g.town.walk.plans.forge.depth*.5-.61))
	await approach(Vector2(.62,1.96))
	await frames(5)
	assert(g.contracts.neighbor(g)=="smith")
	app.command("nearby")
	assert(app.screen=="orders")
	await frames(9)
	app.command("counter")
	assert(app.screen=="shop")
	await frames(8)
	app.command("trade/buy/ingot")
	assert(g.inventory.ingot==1 and g.market.purse==2)
	print("Purchase · ingot · 14")
	await frames(12)
	app.command("back")
	await approach(Vector2(.36,1.67))
	assert(g.station_ready("forge"))
	await frames(5)
	await operate("socket_axe")
	assert(g.workshop.grade("axe")==2 and g.inventory.ingot==0)
	app.command("hand/axe")
	await frames(8)
	assert(g.hand=="axe")
	var saved:=app.slot.read_game()
	assert(saved and saved.workshop.tools.axe.form.quality>90 and saved.workshop.tools.axe.form==g.workshop.tools.axe.form)
	print("Buyer21 movie OK · ",number," frames · ",g.workshop.tools.axe)
	app.free()
	layer.free()
	quit()
