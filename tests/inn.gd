extends SceneTree
const Steps := preload("res://tests/production_steps.gd")
const Main := preload("res://main.gd")
var app := Main.new()

func _initialize() -> void:
	run.call_deferred()

func go(x: float, z: float) -> void:
	var inn := app.inn
	var goal := inn.house.transform*Vector3(x,0,z)
	for i in 100:
		var d := goal-inn.walk.position
		if d.length()<0.07:
			break
		inn.step(Vector2(d.x,d.z).normalized(),minf(0.05,d.length()/3.35))
	assert((goal-inn.walk.position).length()<0.09,"Blocked en route to "+str(goal)+" at "+str(inn.walk.position))
	app.visit_step(0)

func run() -> void:
	app.slot = Main.SaveSlot.new("user://inn-%d.json"%randi())
	root.add_child(app)
	app.set_physics_process(false)
	var g := Main.Journey.new("Дом",3,true)
	g.guide.configure(false)
	g.inventory.meat = 1
	for i in 16:
		var spot := Vector2(1.95,0).rotated(i*PI/8)
		if not g.site.problem(g.island,g.position,"camp",spot,0):
			g.site.add("camp",spot,0)
			break
	assert(g.sheltered())
	g.visit=g.District.new(false)
	var legacy:Dictionary=JSON.parse_string(app.slot.serialize(g))
	legacy.version=9
	g=app.slot.decode_text(JSON.stringify(legacy))
	assert(g and g.position.distance_to(g.island.Land.GATE)<1)
	app.start(g)
	assert(app.screen=="visit" and app.inn.api.protected_at(app.inn.walk.position))
	assert(not g.gather() and not g.station_ready("fire"))
	go(0,2.5)
	assert(app.inn.loaded==0 and app.scene.indoor)
	go(2.99,2.5)
	go(2.99,-2.43)
	assert(app.inn.loaded==1 and app.inn.walk.elevation>3 and not g.station_ready("fire"))
	app._notification(Node.NOTIFICATION_APPLICATION_PAUSED)
	g = app.slot.read_game()
	assert(g and g.visit and not g.visit.city and g.visit.walk.level==1)
	app.start(g)
	assert(app.screen=="visit" and app.inn.loaded==1 and not app.ui.door_marker.visible)
	go(2.99,2.5)
	go(1.6,2.5)
	go(1.6,-0.93)
	assert(app.ui.oven.visible and g.station_ready("fire"))
	app.command("oven")
	app.command("cook/game_stew")
	Steps.drive(app)
	assert(g.inventory.stew==1 and g.inventory.meat==0)
	app.back()
	go(1.6,2.5)
	go(0,2.5)
	go(0,4.69)
	assert(app.inn.loaded==-1 and not app.scene.indoor)
	app.back()
	assert(app.screen=="play" and not g.station_ready("fire") and not app.inn and g.position.distance_to(g.island.Land.GATE)<1)
	for ext in ["",".bak"]:
		DirAccess.remove_absolute(app.slot.path+ext)
	app.queue_free()
	await process_frame
	print("C02 · walk through doorway, climb and descend, cook, unload, return OK")
	quit()
