extends SceneTree
const Main := preload("res://main.gd")
var app := Main.new()
func _initialize() -> void:
	run.call_deferred()

func touch(at: Vector2, down: bool, index: int=0) -> void:
	var e := InputEventScreenTouch.new()
	e.position = at
	e.index = index
	e.pressed = down
	root.push_input(e,true)

func drag(from: Vector2, to: Vector2, index: int=0) -> void:
	var e := InputEventScreenDrag.new()
	e.position = to
	e.relative = to-from
	e.index = index
	root.push_input(e,true)

func tap(b: Button) -> void:
	assert(b.is_visible_in_tree())
	var p := b.get_global_rect().get_center()
	touch(p,true)
	touch(p,false)

func run() -> void:
	# The width budget is for the target landscape viewport. Headless defaults to a square.
	root.size=Vector2i(1536,690)
	root.add_child(app)
	app.slot = Main.SaveSlot.new("user://hud-test.json")
	app.settings=Main.Settings.new()
	app.set_physics_process(false)
	var g := Main.Journey.new("Ступени",3,true)
	g.guide.configure(false)
	g.encounter.mode = 1
	g.position = Vector2.ZERO
	g.site.add("wall",Vector2(0,1),0)
	g.site.add("bench",Vector2(0,1.7),0)
	assert(not g.station_ready("bench"))
	var drop := g.encounter.loot
	drop.drop(Vector2(0,1.54),{"wood":4})
	assert(not g.drop_near() and not g.stock("1") and g.pickup("1")!="")
	g.site.parts.clear()
	app.start(g)
	var ui := app.ui
	await process_frame
	assert(ui.nearby.text=="Дерево ×4" and ui.nearest_action=="loot")
	assert(not ui.use.visible or not ui.use.get_rect().intersects(ui.nearby.get_rect()))
	var pos := ui.nearby.get_global_rect().get_center()
	touch(pos,true)
	drop.drop(Vector2(0,0.35),{"stone":2})
	app.refresh_hud()
	touch(pos,false)
	assert(app.screen=="play" and g.stock("1").wood==4)
	tap(ui.nearby)
	assert(app.screen=="loot" and ui.loot_id=="2")
	app.command("take/all")
	assert(g.inventory.stone==2 and g.inventory.wood==4 and not g.stock("1"))
	g.inventory["bag.pouch"] = 1
	assert(not g.cargo.dress("bag.pouch",g.inventory,g.workshop.tools))
	await process_frame
	tap(ui.stock)
	print("After bag touch ",app.screen," panel=",ui.panel.size," available=",ui.frame.size)
	assert(app.screen=="cargo" and ui.panel.size.x<ui.frame.size.x*0.6)
	app.command("bag/all")
	# The bag panel now includes gear and five quick slots as well.
	var goods:=g.cargo.slots()
	assert(goods.size()==24 and ui.boxes.has_all(goods))
	for slot:String in Main.Card.Slots:assert(ui.boxes.has("wear:"+slot))
	for i in g.SLOT_COUNT:assert(ui.boxes.has("pin:"+str(i)))
	assert(ui.boxes.size()==goods.size()+Main.Card.Slots.size()+g.SLOT_COUNT)
	app.command("back")
	app.command("pause")
	app.command("settings")
	app.command("arrange")
	var at := ui.stick.get_global_rect().get_center()
	touch(at,true)
	drag(at,at+Vector2(90,-110))
	touch(at+Vector2(90,-110),false)
	assert(ui.stick.get_global_rect().get_center().distance_to(at)>120)
	app.command("hud/plus")
	app.command("hud/save")
	var fresh := Main.Settings.new()
	fresh.read()
	assert(fresh.layout.items.stick.s>1 and fresh.layout.items.stick.dy<0)
	app.command("back")
	app.command("resume")
	assert(ui.stick.get_global_rect().get_center()!=at)
	for branch:String in ["builder","farmer","angler"]:
		g.skills.rpg.earn(branch,g.skills.rpg.threshold(1,branch))
		assert(g.skills.rpg.available(branch)==1)
	app.command("break/open")
	app.command("hero/tracks")
	app.command("track/builder")
	await process_frame
	var chart := ui.graph
	assert(chart.count==40 and not chart.indices.has("line"))
	assert(not chart.can_learn(chart.indices.survey))
	app.command("invest/soil")
	assert(not ui.graph.can_learn(ui.graph.indices.survey))
	app.command("invest/line")
	chart = ui.graph
	assert(chart.can_learn(chart.indices.survey))
	chart.set_search("земле")
	assert(chart.next_match()==chart.indices.survey)
	chart.set_filter("type","passive")
	assert(not chart.match_count)
	chart.reset_filters()
	var p := chart.get_global_rect().get_center()
	var old := chart.zoom
	touch(p,true)
	touch(p+Vector2(50,0),true,1)
	drag(p+Vector2(50,0),p+Vector2(96,0),1)
	touch(p+Vector2(96,0),false,1)
	touch(p,false)
	assert(chart.zoom>old)
	chart.smooth = false
	chart.offset = Vector2(50000,50000)
	chart.recover()
	assert(chart.any_visible()>=0)
	app.command("invest/survey")
	assert(g.skills.rpg.rank("survey")==1 and g.skills.rpg.available("builder")==0)
	app.free()
	print("World taps, stale source, barrier, all bags, HUD persistence, pinch and hybrid talent OK")
	quit()
