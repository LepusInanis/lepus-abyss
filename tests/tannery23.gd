extends "res://tests/work21_movie.gd"
## Match fasteners, leave after setting two, and return to the same piece.
func run()->void:
	VDQuality.simulate_mobile=true
	app.slot=Main.SaveSlot.new("user://hide-%d.json"%randi())
	root.add_child(app)
	app.set_physics_process(false)
	var g:=Main.Journey.new("Свет",3,true)
	g.guide.configure(false)
	g.inventory.merge({"wood":2,"stone":1,"hide":2},true)
	assert(not g.construct("bench",Vector2(-1,1),0))
	app.start(g)
	await frames(3)
	var layer:=CanvasLayer.new()
	root.add_child(layer)
	layer.layer=124
	layer.add_child(dot)
	dot.mouse_filter=Control.MOUSE_FILTER_IGNORE
	for exact:bool in [false,true]:
		app.book("craft","armor.bracers")
		app.command("craft")
		await frames(3)
		var w:=g.workpiece
		assert(w.current()=="cut" and w.leather())
		if not exact:await tap(Vector2(102,292))
		await tap(Vector2(514,292))
		await frames(2)
		assert(w.current()=="stitch" and w.leather())
		var pins:Array=w.eyelets() if exact else [1,2,3]
		for i:int in pins:
			if exact and i==pins[2]:
				app.command("back")
				await frames(2)
				var saved:=app.slot.read_game()
				assert(saved and saved.jobs["armor.bracers"].form.state.zones.count(4)==2)
				app.book("craft","armor.bracers")
				app.command("craft")
				await frames(3)
			await tap(Vector2(105+i*112,181))
		if exact:await tap(Vector2(100,299))
		await tap(Vector2(512,295))
		await frames(2)
		assert(not g.order)
		if exact:
			assert(w.finish()>.99 and not g.inventory.hide)
		else:
			assert(w.finish()<.8 and g.inventory.hide==1)
			# Retire the training piece before making the exact one.
			g.cargo.sync(g.inventory,g.workshop.tools)
			var addr:String=g.market.copies(g,"armor.bracers")[0]
			assert(not preload("res://modules/game/parcel.gd").new(g).discard(g,addr,1))
		print("Leather · ",w.finish()," · matching pins ",w.eyelet_fit())
		app.command("resume")
	print("Tannery23 · interrupted stitching and both grades OK")
	app.free()
	layer.free()
	quit()
