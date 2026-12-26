extends SceneTree
const Main := preload("res://main.gd")
var failures := 0
func check(ok:bool,title:String) -> void:
	if not ok:
		push_error(title)
		failures += 1

func _initialize() -> void:run.call_deferred()

func run() -> void:
	var app := Main.new()
	app.slot = Main.SaveSlot.new("user://climate-%d.json"%randi())
	root.add_child(app)
	app.set_physics_process(false)
	var g := Main.Journey.new("Термометр",3)
	g.vitals.mode = 1
	g.inventory.wood=2
	g.inventory.resin=1
	g.inventory.fiber=4
	g.inventory.berry=2
	const Steps:=preload("res://tests/production_steps.gd")
	for key:String in ["flask","wrap","wrap"]:
		check(Steps.craft(g,key)=="","craft "+key)
	check(g.inventory.get("wrap",0)==2,"wraps")
	app.start(g)
	for i in range(1,7):
		var v := g.vitals
		v.health = .025
		if i in [1,6]:v.food=0
		if i in [2,6]:v.water=0
		if i in [3,6]:v.fatigue=100
		if i==4:
			v.chill=1
			v.temperature=-18
		if i==5:
			v.heat=1
			v.temperature=46
		app.next_climate=1
		check(v.warning()!="" and v.efficiency()<1,"warning")
		app._physics_process(.1)
		var saved := app.slot.read_game()
		print(i," ",v.cause," ",app.screen)
		check(saved!=null and saved.vitals.health==0 and saved.vitals.cause==v.CAUSES[i] and app.screen=="death","death")
		app.command("respawn")
		check(app.screen=="play" and g.vitals.health>0 and g.inventory.flask==1,"revival")
	g.position=Vector2(3,-4)
	check(g.drink() and g.inventory.spring==1,"fill")
	g.position=Vector2.ZERO
	g.vitals.water=20
	check(g.drink() and g.inventory.flask==1 and g.vitals.water==85,"portable")
	g.vitals.health=21
	check(g.inventory.wrap==2,"treatment supply")
	check(g.bandage()=="" and g.bandage()!="" and g.inventory.wrap==1,"treatment")
	var v:=g.vitals
	v.climate(0,3,3,false,false)
	for i in 100:v.advance(1,true)
	check(v.chill==1 and v.health<47 and v.wet>0,"hypothermia")
	v.climate(0,3,3,true,true)
	v.advance(30,false)
	check(not v.chill and not v.wet,"dry")
	v.mode=0
	var state:=v.encode()
	v.advance(100000,true)
	check(v.encode()==state,"calm")
	print("Survival21 failures ",failures)
	quit(int(failures>0))
