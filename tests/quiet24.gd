extends "res://tests/rush24.gd"
## Same hero, doorway and rules as rush24. Watch the guard pass before
## entering the junction. Sneak up the blind side, open and leave.
func stroll(to:Vector2)->void:
	for i in 145:
		var step:=to+base-g.position
		if step.length()<.2:break
		await tick(1,step.normalized()*(.53 if g.position.x-base.x>3.9 else 1.))
		assert(not stopped)
	print("Waypoint ",frame," ",g.position-base," post ",g.ecology.animals[0].pos-base," alarms ",enemies_seen)
	app.controls.reset()

func run()->void:
	var args:=OS.get_cmdline_user_args()
	if args and args[0]!="-":folder=args[0]
	var wait:int=int(args[1]) if args.size()>1 else 100
	root.add_child(app)
	app.set_physics_process(false)
	app.settings.activate(0)
	app.settings.weather=1
	app.settings.style_mode=2
	id="mine"
	app.slot=Main.SaveSlot.new("user://quiet24.json")
	g=Main.Journey.new("Прилив",7,true)
	g.encounter.mode=2
	g.vitals.mode=1
	g.guide.configure(false)
	assert(g.origin.begin(g,"haven"))
	g.position=g.depths.doors[id]+Vector2.DOWN*1.65
	g.town.align(g.position)
	g.island.stream_around(g.position)
	app.start(g)
	await tick(6)
	app.command("nearby")
	base=g.depths.BASE[id]
	assert(g.depths.active==id)
	await tick(wait)
	await stroll(Vector2(1,-.56))
	await stroll(Vector2(10.65,-.56))
	await stroll(Vector2(10.65,-5.7))
	await tick(15)
	print("Approach ",app.ui.source_id," ",g.depths.impediment(g,"cache"))
	app.command("nearby")
	await tick(4)
	assert(app.ui.nearby.visible and app.ui.message.visible)
	assert(not app.ui.nearby.get_rect().intersects(app.ui.message.get_rect()))
	app.command("nearby")
	await tick(4)
	if app.screen=="loot":app.command("take/all")
	if app.screen!="play":app.command("resume")
	await tick(5)
	var alarm_in:=enemies_seen
	await sprint(Vector2(11,0))
	await sprint(Vector2.ZERO)
	if not stopped:
		await tick(3)
		app.command("nearby")
		await tick(5)
	print("Return ",frame," active ",g.depths.active," ore ",g.inventory.get("ore",0)," hp ",g.vitals.health," maximum threats ",enemies_seen)
	assert(not alarm_in and g.inventory.get("ore",0)==3 and not stopped and not g.depths.active)
	app.queue_free()
	await process_frame
	quit()
