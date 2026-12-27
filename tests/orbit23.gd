extends SceneTree
const Main:=preload("res://main.gd")
var app:=Main.new()

func finger(id:int,p:Vector2,down:bool)->void:
	var e:=InputEventScreenTouch.new()
	e.index=id
	e.position=p
	e.pressed=down
	root.push_input(e,true)

func drag(id:int,p:Vector2)->void:
	var e:=InputEventScreenDrag.new()
	e.index=id
	e.position=p
	root.push_input(e,true)

func _initialize()->void:run.call_deferred()
func run()->void:
	root.add_child(app)
	app.slot=Main.SaveSlot.new("user://orbit.json")
	var g:=Main.Journey.new("Свет")
	g.guide.configure(false)
	app.start(g)
	await process_frame
	var p:=root.get_visible_rect().size*.42
	var origin:=app.scene.profile
	var stick:=app.ui.stick.get_global_rect().get_center()
	finger(0,stick+Vector2(36,0),true)
	finger(1,p,true)
	drag(1,p+Vector2(3,2))
	assert(app.scene.profile==origin)
	drag(1,p+Vector2(90,1))
	assert(app.controls.stick.length()>.2 and app.scene.profile.x!=origin.x and not app.controls.pointer)
	finger(2,p+Vector2(200,0),true)
	drag(2,p+Vector2(230,30))
	assert(app.scene.zoom<origin.z)
	finger(1,p,false)
	finger(2,p,false)
	finger(0,stick,false)
	assert(app.controls.finger==-1 and not app.orbit.fingers)
	var fixed:=app.scene.profile
	app.command("pack")
	finger(3,p,true)
	drag(3,p+Vector2(120,0))
	finger(3,p,false)
	assert(app.scene.profile==fixed)
	app.back()
	app.command("orders")
	assert(app.screen=="orders")
	app.back()
	assert(app.screen=="play")
	app.command("chart")
	assert(app.screen=="chart")
	app.back()
	assert(app.write_game()==OK)
	var cfg:=Main.Settings.new()
	cfg.read()
	assert(cfg.views[0].is_equal_approx(fixed))
	print("Orbit23 · joystick + drag + pinch ",fixed," · bag, orders and chart OK")
	quit()
