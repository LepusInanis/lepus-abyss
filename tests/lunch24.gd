extends "res://tests/interiors23b.gd"
# Exact dev.2 regression: IDs 9 and 10 failed assembly on every frame.
func run()->void:
	root.add_child(app)
	app.set_physics_process(false)
	app.slot=Main.SaveSlot.new("user://break24.json")
	app.settings.activate(3)
	VDQuality.simulate_mobile=true
	g=Main.Journey.new("Парус",7,true)
	g.guide.configure(false)
	assert(g.origin.begin(g,"haven"))
	g.position=g.town.center+Vector2(12,1)
	g.town.align(g.position)
	g.island.stream_around(g.position)
	g.clock=.49
	app.start(g)
	var r:=app.scene.residents
	for i in 12:
		app.scene.update_view(.03,false)
		await process_frame
	assert(9 in r.neighbours and 10 in r.neighbours and not r.cooldown)
	var steady:=r.attempts
	var actors:=r.neighbours.duplicate()
	for i in 30:
		g.advance_time(.03,false)
		app.scene.update_view(.03,false)
		await process_frame
	assert(r.attempts==steady and actors==r.neighbours)
	print("Lunch24 · market ",r.neighbours.keys()," · builds ",steady," · retries 0")
	app.free()
	quit()
