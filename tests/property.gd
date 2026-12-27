extends SceneTree
const Steps := preload("res://tests/production_steps.gd")
const Main := preload("res://main.gd")
const Save := Main.SaveSlot

func _initialize() -> void:
	run.call_deferred()

func run() -> void:
	var g := Main.Journey.new("Свет",3,true)
	g.encounter.mode = 1
	g.inventory.wood = 14
	g.inventory.fiber = 8
	assert(Steps.craft(g,"bag.pouch")=="" and Steps.craft(g,"bag.pouch")!="")
	var c := g.cargo
	var mass := c.mass(g.inventory,{})
	assert(c.dress("bag.pouch",g.inventory,{})=="" and c.mass(g.inventory,{})==mass)
	assert(c.move("bag.field:0","bag.pouch:0",3)=="")
	var copy := Save.new().decode_text(Save.serialize(g))
	assert(copy and copy.cargo.cells==c.cells)
	assert(c.move("bag.pouch:0","bag.field:0")=="" and c.cells["bag.field:0"][1]==14)
	g.inventory["bag.creel"]=1
	assert(c.dress("bag.creel",g.inventory,{})=="")
	assert(c.move("bag.field:0","bag.creel:0",1)!="")
	var raw: Dictionary = JSON.parse_string(Save.serialize(g))
	raw.cargo.cells["bag.field:0"][1] += 1
	assert(not Save.new().decode_text(JSON.stringify(raw)))
	raw.version = 6
	# Synthesize a full-health population using the historical HP scale.
	for animal in g.ecology.animals:
		raw.wildlife.rows[animal.id][12]=animal.old_cap()
	raw.items.wood = 100000
	raw.items.erase("bag.field")
	var old := Save.new().decode_text(JSON.stringify(raw))
	assert(old and old.cargo.excess.wood>0 and old.inventory.wood==100000)
	assert(Save.new().decode_text(Save.serialize(old)).inventory==old.inventory)
	g.encounter.loot.drop(g.position,{"stone":10})
	c.limit = c.mass(g.inventory,{})+1100
	assert(g.pickup("1")!="" and g.inventory.stone==2 and g.stock("1").stone==8)
	assert(g.pickup("1")!="" and g.inventory.stone==2)
	c.limit = c.BASE_LIMIT
	assert(g.pickup("1","stone",3)=="" and g.stock("1").stone==5)
	g.encounter.loot.advance(30)
	copy = Save.new().decode_text(Save.serialize(g))
	assert(copy.stock("1").stone==5 and copy.encounter.loot.sources["1"].ttl==1770)
	copy.encounter.loot.advance(1771)
	assert(copy.pickup("1")!="")
	g.encounter.loot.drop(g.position,{"meat":1},"corpse","deer")
	assert(g.cut("2")!="")
	g.inventory.dagger = 1
	assert(g.equip("dagger") and g.cut("2")=="" and g.cut("2")!="")
	assert(g.stock("2").horn==1 and g.encounter.remaining("dagger")==43)
	g.encounter.loot.drop(g.position,{"wood":1},"humanoid")
	assert(g.cut("3")!="")
	var app := Main.new()
	app.slot = Save.new("user://property-%d.json"%randi())
	root.add_child(app)
	app.start(g)
	app.set_physics_process(false)
	app.book("pack")
	app.command("cargo")
	assert(app.screen=="cargo")
	var ui := app.ui
	var src: Vector2 = ui.boxes["bag.field:0"].get_global_rect().get_center()
	var dst: Vector2 = ui.boxes["bag.field:19"].get_global_rect().get_center()
	for down in [true,false]:
		var e := InputEventScreenTouch.new()
		e.pressed = down
		e.position = src if down else dst
		root.push_input(e,true)
	assert(c.cells["bag.field:19"][0]=="wood")
	app.command("cell/bag.field:19")
	app.command("split/half")
	app.command("cell/bag.field:0")
	assert(c.cells["bag.field:0"][1]==7)
	app.command("resume")
	for id: String in ["2","3"]:
		g.encounter.loot.sources[id].at = Vector2(0,1)
	app.open_loot("1")
	app.command("count/up")
	app.command("take/part")
	assert(g.stock("1").stone==3)
	app.command("take/all")
	assert(g.pickup("1")!="" and app.screen=="play")
	print("Inventory, carry limits, loot, skinning, migration and drag OK")
	app.queue_free()
	await process_frame
	quit()
