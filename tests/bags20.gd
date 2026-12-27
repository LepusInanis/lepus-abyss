extends SceneTree
const Main := preload("res://main.gd")
var app := Main.new()

func _initialize() -> void:
	run.call_deferred()

func drag(src: String, dst: String, touch: bool, cancel: bool=false) -> void:
	for down in [true,false]:
		var e: InputEvent = InputEventScreenTouch.new() if touch else InputEventMouseButton.new()
		if not touch:
			e.button_index = MOUSE_BUTTON_LEFT
		e.pressed = down
		e.canceled = cancel and not down
		e.position = app.ui.boxes[src if down else dst].get_global_rect().get_center()
		root.push_input(e,true)

func run() -> void:
	app.slot = Main.SaveSlot.new("user://test-bags20.json")
	root.add_child(app)
	var g := Main.Journey.new("Свет",3,true)
	g.guide.configure(false)
	app.set_physics_process(false)
	g.inventory.wood = 14
	g.inventory.boots = 1
	g.site.add("chest",Vector2.RIGHT,0)
	g.workshop.tools.axe = {"grade":2,"left":109}
	g.offer_slot("axe")
	assert(g.equip("axe"))
	app.start(g)
	app.command("pack")
	await process_frame
	app.command("cell/bag.field:0")
	app.command("split/half")
	app.command("discard")
	assert(g.inventory.wood==7 and g.encounter.loot.sources["1"].items.wood==7)
	app.command("cell/bag.field:2")
	app.command("discard")
	assert(g.hand=="axe")
	app.command("discard")
	assert(g.hand=="fists" and not "axe" in g.hotbar)
	app.command("resume")
	app.ui.resolve_actions(g)
	assert(app.ui.prompt_item.visible and app.ui.prompt_item.key in ["axe","wood"])
	g.encounter.loot.drop(g.position,{"wood":1})
	app.open_loot("3")
	assert(app.screen=="loot" and app.ui.list.get_child_count()==2)
	app.command("pick/wood")
	app.command("count/up")
	app.command("take/part")
	assert(g.inventory.wood==9)
	app.command("take/all")
	assert(g.workshop.tools.axe.left==109 and g.inventory.wood==15)
	app.open_loot("chest/0")
	await process_frame
	drag("bag.field:0","box:0",true,true)
	drag("bag.field:0","box:0",false,true)
	assert(not g.site.parts[0].box and g.inventory.wood==15)
	drag("bag.field:0","box:0",true)
	assert(g.site.parts[0].box["box:0"].n==15)
	drag("box:0","bag.field:9",false)
	assert(g.cargo.cells["bag.field:9"][1]==15)
	app.command("cell/bag.field:9")
	app.command("split/half")
	app.command("cell/box:3")
	assert(g.inventory.wood==7)
	g = app.slot.read_game()
	assert(g and g.site.parts[0].box["box:3"].n==8)
	app.start(g)
	app.open_loot("chest/0")
	app.command("take/all")
	assert(g.inventory.wood==15 and not g.site.parts[0].box)
	app.command("resume")
	app.command("break/open")
	app.command("loadout/boots")
	app.command("dress/boots")
	assert(g.cargo.worn.feet=="boots")
	app.command("dress/boots")
	assert(not "feet" in g.cargo.worn)
	print("BAGS20_OK · touch + mouse, partial, batch, tool drop confirmation, reload, hero")
	app.free()
	quit()
