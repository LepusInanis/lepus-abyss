extends SceneTree
const Main := preload("res://main.gd")
const Steps := preload("res://tests/production_steps.gd")
const Save := Main.SaveSlot
var app := Main.new()

func _initialize() -> void:
	run.call_deferred()

func tap(key: String) -> void:
	for b: Button in app.ui.frame.find_children("*","Button",true,false):
		if b.get_meta("action","")==key:
			assert(b.visible and not b.disabled,key)
			var at := b.get_global_rect().get_center()
			for down in [true,false]:
				var touch := InputEventScreenTouch.new()
				touch.pressed = down
				touch.position = at
				root.push_input(touch,true)
			return
	assert(false,key)

func run() -> void:
	var g := Main.Journey.new("Свет",3,true)
	g.guide.configure(false)
	g.encounter.mode = 1
	g.inventory.merge({"wood":20,"stone":14},true)
	g.site.add("forge",Vector2(1,1),0)
	g.site.add("furnace",Vector2(-1,1),0)
	g.site.add("bench",Vector2(0,-1),0)
	assert(not g.begin_order("sword") and g.craft("axe0")!="")
	assert(Steps.craft(g,"axe0")=="" and Steps.craft(g,"pick0")=="")
	assert(Steps.craft(g,"board")=="" and Steps.craft(g,"pick1")=="")
	for i in 3:
		assert(Steps.craft(g,"ore")=="")
	var raw := Save.serialize(g)
	assert(g.begin_order("ingot") and g.step_order(500)=="В работе")
	assert(g.step_order(0,"pour")!="В работе" and g.workpiece.current()=="load")
	assert(Save.serialize(g)==raw)
	var other := Save.new().decode_text(raw)
	assert(other and not other.order and other.inventory==g.inventory)
	g.cancel_order()
	for i in 2:
		assert(Steps.craft(g,"ingot")=="")
	assert(g.inventory.wood==14 and g.inventory.ingot==2 and g.inventory.ore==1)
	assert(g.begin_order("sword") and "pour" not in g.workpiece.steps)
	g.position = Vector2(9,0)
	assert(g.step_order(0,"fuel")!="" and not g.order and g.inventory.ingot==2)
	g.position = Vector2.ZERO
	app.slot = Save.new("user://heat-%d.json"%randi())
	root.add_child(app)
	app.set_physics_process(false)
	app.start(g)
	app.book("craft","sword")
	tap("craft")
	assert(g.order=="sword")
	tap("work/act")
	tap("work/act")
	assert(g.workpiece.heating and not g.workpiece.ready() and app.production.action.disabled)
	app._physics_process(1.95)
	assert(g.workpiece.ready() and not app.production.action.disabled)
	var args := OS.get_cmdline_user_args()
	if args:
		await process_frame
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png(args[0])
	tap("work/act")
	assert(g.workpiece.current()=="strike" and not g.workpiece.heating)
	app._physics_process(99)
	assert(not g.workpiece.ready())
	tap("work/warm")
	assert(g.workpiece.heating)
	Steps.drive(app)
	assert(g.inventory.sword==1 and g.inventory.ingot==0 and g.workshop.tools.axe.left==39)
	assert(g.step_order(1,"join")!="" and g.inventory.sword==1)
	assert(app.slot.read_game().inventory==g.inventory)
	assert(Steps.craft(g,"ingot")=="")
	assert(g.skills.rpg.invest("temper"))
	assert(g.begin_order("dagger"))
	var pre := g.inventory.duplicate()
	g.inventory.wood = 0
	assert(g.step_order(0,"fuel")!="В работе" and not g.order and g.inventory.ingot==pre.ingot)
	print("Production · ore to ingot to sword, station, cancellation, heat, assisted crafting, touch and disk OK")
	app.queue_free()
	await process_frame
	quit()
