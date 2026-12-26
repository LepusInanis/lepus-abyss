extends SceneTree
const Steps := preload("res://tests/production_steps.gd")

const Main := preload("res://main.gd")
const Save := Main.SaveSlot
var app := Main.new()

func _initialize() -> void:
	run.call_deferred()

func tap(action: String) -> void:
	for b: Button in app.ui.frame.find_children("*","Button",true,false):
		if b.get_meta("action","")!=action:
			continue
		assert(not b.disabled and b.is_visible_in_tree(),action)
		for down in [true,false]:
			var event := InputEventScreenTouch.new()
			event.position = b.get_global_rect().get_center()
			event.pressed = down
			root.push_input(event,true)
		return
	assert(false,action)

func rejected(g: Main.Journey, key: String) -> void:
	var old := Save.serialize(g)
	assert(g.craft_problem(key)!="" and g.craft(key)!="",key)
	assert(Save.serialize(g)==old,"failed recipe mutated state "+key)

func run() -> void:
	var g := Main.Journey.new("Свет",3,true)
	g.guide.configure(false)
	g.encounter.mode = 2
	g.inventory = {"bag.field":1,"wood":29,"stone":24,"ingot":3,"fiber":8,"meat":2,"quartz":2,"resin":1}
	for key: String in g.workshop.recipes:
		var station: String = g.workshop.recipes[key][1]
		assert(station in g.Data.STATIONS)
		if station!="hand":
			rejected(g,key)
	assert(Steps.craft(g,"axe0")=="")
	rejected(g,"unknown")
	app.slot = Save.new("user://workshops-%d.json"%randi())
	root.add_child(app)
	app.start(g)
	app.set_physics_process(false)
	app.book("pack","wood")
	tap("uses/wood")
	assert(app.ui.selected=="axe0" and app.ui.station=="hand")
	tap("tab/gear")
	tap("gear/weapons")
	tap("recipe/dagger")
	assert(app.ui.station=="forge" and app.ui.selected=="dagger")
	tap("station_build/forge")
	assert(app.ui.page=="build" and app.ui.selected=="forge")
	tap("preview")
	app.cursor = Vector2(-1,1)
	app.refresh_ghost()
	tap("confirm")
	app._physics_process(.42)
	assert(g.station_ready("forge"))
	tap("cancel")
	app.refresh_hud()
	assert(app.ui.nearest_action=="forge")
	tap("nearby")
	assert(app.ui.station=="forge" and app.ui.selected=="dagger")
	app.command("pick/sword")
	g.position = Vector2(5,0)
	var old := g.inventory.duplicate()
	app.command("craft")
	assert(old==g.inventory)
	g.position = Vector2.ZERO
	assert(Steps.craft(g,"pick0")=="")
	app.command("pick/sword")
	tap("craft")
	assert(app.screen=="working" and not g.inventory.get("sword",0))
	app._physics_process(5)
	assert(g.order=="sword")
	Steps.drive(app)
	assert(app.screen=="pack" and g.inventory.sword==1)
	tap("gear_item/sword")
	g.guide.enabled = true
	g.guide.seen.append("intro")
	tap("equip/sword")
	assert(not g.guide.active and not g.guide.explaining)
	app.command("resume")
	app.command("lesson/start")
	app.command("lesson/begin/combat")
	app.command("hand/sword")
	app.command("hand/sword")
	assert(g.guide.step=="guard" and not g.guide.explaining)
	g.guide.configure(false)
	assert(g.hand=="sword" and app.ui.gear_group=="weapons")
	rejected(g,"glue")
	assert(g.site.place(g.island,g.position,g.inventory,"bench",Vector2(0,-1),0)=="")
	assert(Steps.craft(g,"shield")=="")
	# The compact backpack no longer owns the gear tab. Use the bench where
	# the shield was made and follow its real touch link into equipment.
	app.open_station("bench")
	tap("tab/gear")
	tap("gear/shields")
	assert(app.ui.selected=="shield" and app.ui.list.get_child_count()==1)
	app.command("resume")
	g.encounter.mode = 0
	rejected(g,"dagger")
	g.encounter.mode = 2
	assert(g.site.place(g.island,g.position,g.inventory,"furnace",Vector2(1,1),0)=="")
	assert(Steps.craft(g,"crystal_hook")=="" and g.inventory.bait==12)

	assert(Steps.craft(g,"glue")=="" and Steps.craft(g,"pick1")=="" and Steps.craft(g,"axe2")=="")
	assert(g.site.place(g.island,g.position,g.inventory,"fire",Vector2(1,0),0)=="")
	rejected(g,"game_stew")
	assert(g.tend("fuel")=="" and g.tend("light")=="")
	app.hearth("open")
	tap("fire/cook")
	assert(app.ui.station=="fire" and app.ui.selected=="game_stew")
	tap("craft")
	Steps.drive(app)
	assert(g.inventory.stew==1)
	assert(g.tend("out")=="")
	rejected(g,"game_stew")
	var copy := Save.new().decode_text(Save.serialize(g))
	assert(copy and copy.hand=="sword" and copy.site.parts==g.site.parts)
	assert(copy.site.dismantle(0,copy.inventory)=="")
	rejected(copy,"sword")
	root.content_scale_size = Vector2i.ZERO
	for size: Vector2i in [Vector2i(1152,648),Vector2i(1440,648),Vector2i(1152,864)]:
		root.size = size
		for station: String in g.Data.STATIONS:
			app.open_station(station)
			await process_frame
			var ui := app.ui
			assert(ui.station==station and ui.list.get_child_count()>0)
			for row in ui.list.get_children():
				assert(g.workshop.recipes[row.get_meta("item")][1]==station)
			assert(ui.frame.get_global_rect().encloses(ui.panel.get_global_rect()))
			for b: Button in ui.panel.get_children().filter(func(n: Node) -> bool: return n is Button):
				assert(ui.panel.get_global_rect().encloses(b.get_global_rect()),b.text)
	print("Workshops · access, live recheck, combat lesson, fire, gear, saves and 3 touch layouts OK")
	app.queue_free()
	await process_frame
	quit()
