extends SceneTree
const Steps := preload("res://tests/production_steps.gd")
const Main := preload("res://main.gd")
var checks := 0
var failures := 0

func check(ok: bool, detail: String) -> void:
	checks += 1
	if not ok:
		failures += 1
		push_error(detail)

func _initialize() -> void:
	run.call_deferred()

func run() -> void:
	var app := Main.new()
	app.slot = Main.SaveSlot.new("user://needs-%08x.json" % randi())
	root.add_child(app)
	app.set_physics_process(false)
	var game := Main.Journey.new("Лагуна",2)
	app.start(game)
	var v := game.vitals
	var calm := v.encode()
	v.advance(5000,true)
	check(v.encode()==calm and v.pace()==1,"quiet default")
	app.command("break/open")
	app.command("break/mode")
	check(v.mode==0 and app.screen=="break","locked mode")
	v.mode = 1 # Fixture for an ordinary world.
	v.climate(0.0,4,3,false,false)
	var cold := v.temperature
	v.advance(100,true)
	var cost := 100-v.food
	v.food = 100
	v.climate(0.0,4,3,true,false)
	v.advance(100,true)
	check(cold<0 and v.temperature>=20 and 100-v.food<cost,"heat and food")
	app.command("resume")
	v.advance(9000,true)
	check(v.health==0 and v.pace()<1 and v.water==0,"fatal exposure")
	app._physics_process(0.1)
	check(app.screen=="death" and app.slot.read_game().vitals.health==0,"dead survives reload")
	app.command("resume")
	check(app.screen=="death","no bypass")
	app.command("respawn")
	check(app.screen=="play" and game.vitals.health==100 and game.encounter.grace>0,"safe revival")
	v = game.vitals
	v.food = 0
	v.water = 0
	v.fatigue = 100
	app.command("break/open")
	app.command("break/water")
	check(app.screen=="break","inland")
	game.position = Vector2(3,-4)
	app.command("break/water")
	check(v.water==100 and app.screen=="play","shore")
	game.position = Vector2.ZERO
	app.command("break/open")
	app.command("break/sleep")
	check(app.screen=="break","needs fire")
	app.command("break/rest")
	check(app.screen=="rest" and app.scene.traveler.rig.clip==&"sit","sit")
	app.back()
	check(app.screen=="play" and v.fatigue==100,"interrupt")
	game.gather()
	game.gather()
	game.build()
	game.site.add("fire",Vector2(-1,1),0)
	game.inventory.wood = 1
	game.tend("fuel")
	game.tend("light")
	game.inventory.perch = 1
	check(Steps.craft(game,"soup_perch")=="" and game.inventory.supper==1,"cook")
	app.command("break/open")
	app.command("break/eat")
	check(v.food==55 and game.meals==3 and game.inventory.supper==0,"eat")
	app.command("break/open")
	var clock := game.clock
	app.command("break/sleep")
	check(app.screen=="rest" and app.scene.traveler.rig.clip==&"sleep","sleep")
	for i in 151:
		app._physics_process(1.0/30)
	check(app.screen=="play" and game.clock>clock+0.12 and v.fatigue<15 and v.health>50,"recover while world advances")
	var copy := app.slot.read_game()
	check(copy!=null and copy.vitals.encode()==v.encode(),"load needs")
	var data := JSON.parse_string(Main.SaveSlot.serialize(game)) as Dictionary
	data.vitals[3] = -1
	check(not app.slot.decode_text(JSON.stringify(data)),"reject bad food")
	for suffix in ["",".bak"]:
		DirAccess.remove_absolute(app.slot.path+suffix)
	print("%d survival checks, %d failures" % [checks,failures])
	quit(1 if failures else 0)
