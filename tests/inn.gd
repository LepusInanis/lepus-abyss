extends SceneTree
const Steps := preload("res://tests/production_steps.gd")
const Main := preload("res://main.gd")
var app := Main.new()

func _initialize() -> void:
	run.call_deferred()

func go(x: float, z: float) -> void:
	var inn := app.scene.port
	var goal := inn.house.transform*Vector3(x,0,z)
	for i in 140:
		var d := goal-inn.walk.position
		if d.length()<0.07:
			break
		app.game.walk(Vector2(d.x,d.z).normalized().rotated(PI/4),minf(0.05,d.length()/3.7))
	assert((goal-inn.walk.position).length()<0.09,"Blocked en route to "+str(goal)+" at "+str(inn.walk.position))
	app.scene.update_view(0,true)
	app.refresh_hud()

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
	# Populate the synthetic v9 world with v9 health limits, just like the
	# real legacy fixtures. Current full health can exceed the old limit.
	for animal in g.ecology.animals:
		legacy.wildlife.rows[animal.id][12]=animal.old_cap()
	g=app.slot.decode_text(JSON.stringify(legacy))
	assert(g and g.island.Land.PORT.has_point(g.position))
	app.start(g)
	assert(app.screen=="play" and app.scene.port.api.protected_at(app.scene.port.walk.position))
	assert(not g.gather() and not g.station_ready("fire"))
	go(0,2.5)
	assert(app.scene.port.loaded==0 and app.scene.indoor)
	go(2.99,2.5)
	go(2.99,-2.43)
	assert(app.scene.port.loaded==1 and app.scene.port.walk.elevation>3 and not g.station_ready("fire"))
	app._notification(Node.NOTIFICATION_APPLICATION_PAUSED)
	g = app.slot.read_game()
	assert(g and not g.visit and g.town.city and g.town.walk.level==1)
	app.start(g)
	assert(app.screen=="play" and app.scene.port.loaded==1 and not app.ui.door_marker.visible)
	go(2.99,2.5)
	go(1.6,2.5)
	go(1.6,-0.93)
	assert(app.ui.nearby.visible and g.town.station("fire") and not g.station_ready("fire"))
	app.command("nearby")
	assert(app.screen=="pack" and app.ui.station=="fire")
	app.start_work("game_stew")
	assert(app.screen=="pack" and not g.order and g.craft_problem("game_stew")==g.Yard.DENIED)
	assert(not g.inventory.get("stew",0) and g.inventory.meat==1)
	app.back()
	go(1.6,2.5)
	go(0,2.5)
	go(0,5.18)
	assert(app.scene.port.loaded==-1 and not app.scene.indoor)
	assert(app.screen=="play" and not g.station_ready("fire") and app.scene.port and g.island.Land.PORT.has_point(g.position))
	for ext in ["",".bak"]:
		DirAccess.remove_absolute(app.slot.path+ext)
	app.queue_free()
	await process_frame
	# Keep the audio driver running while the last cooking sounds retire.
	# Immediate quit can report three WAVs and three playbacks at shutdown.
	await create_timer(.35).timeout
	print("C02 · walk through doorway, climb and descend, private kitchen denied, unload, return OK")
	quit()
