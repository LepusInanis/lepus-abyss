extends "res://tests/promenade23.gd"
# Camera study, not financial or progression evidence. The starting point is
# set before app.start to the approach of an actual seeded alpine shelter.
const Path:=preload("res://tests/path16.gd")
var walked:=0.
var lens:=0.
var visible:={}

func dry(p:Vector2)->Vector2:
	for i in 200:
		var q:Vector2=(p+Vector2.RIGHT.rotated(i*2.39996)*sqrt(i)*.45).snapped(Vector2(.5,.5))
		if g.island.clear_at(q,.61):return q
	return Vector2.INF

func run()->void:
	var args:=OS.get_cmdline_user_args()
	var sample:="sample" in args
	g=Main.Journey.new("0",7,true)
	var shelter:Vector2=g.island.land.grottos.values()[0]
	var start:=dry(shelter+Vector2(0,20))
	g.guide.configure(false)
	g.vitals.mode=0
	g.encounter.mode=0
	g.clock=.39
	g.position=start
	g.island.stream_around(g.position)
	root.add_child(app)
	app.slot=Main.SaveSlot.new("user://foothills23.json")
	app.set_physics_process(false)
	app.settings.activate(3)
	app.settings.weather=1
	app.settings.style_mode=2
	app.settings.views[0]=Vector3(-36,46,16.)
	app.start(g)
	if args and DisplayServer.get_name()!="headless":directory=args[0]
	await hold(2)
	for goal:Vector2 in [shelter+Vector2.DOWN*3,shelter,shelter+Vector2.DOWN*3,dry(shelter+Vector2(23,0)),dry(shelter+Vector2(35,22))]:
		var steps:=Path.route(g,goal)
		assert(steps)
		for p in steps:
			for i in 120:
				if g.position.distance_to(p)<.04:break
				for j in 3:
					var v:=p-g.position
					if v.length()<.04:break
					var dt:=minf(.05,v.length()/3.7)
					var old:=g.position
					g.walk(v.normalized().rotated(PI/4),dt)
					walked+=g.position.distance_to(old)
					g.advance_time(dt,true)
					lens+=dt
				var close:=smoothstep(8.,1.,g.position.distance_to(shelter))
				app.scene.views[0]=Vector3(-32-13*close+sin(lens*.35)*16*(1.-close),49-16*close,15.+sin(lens*.65)*2.-7*close)
				app.scene.update_view(.15,true)
				app.observe_wildlife()
				app.refresh_hud()
				for id:int in app.scene.wildlife.actors:
					if app.observable(id):visible[g.ecology.animals[id].home]=g.ecology.animals[id].kind
				if not sample:await record()
			assert(g.position.distance_to(p)<.12)
		await hold(1 if sample else 8)
		print("Foothills ",goal," · ",walked,"m, sheltered=",g.sheltered()," active sightings=",visible)
	print("Foothills23 · ",frames," frames, ",lens," simulated walking s, ",walked," m")
	app.queue_free()
	await process_frame
	quit()
