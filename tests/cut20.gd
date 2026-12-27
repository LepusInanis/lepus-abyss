extends SceneTree
const Main := preload("res://main.gd")

func _initialize() -> void:
	run.call_deferred()

func run() -> void:
	var app := Main.new()
	app.slot = Main.SaveSlot.new("user://knife20.json")
	root.add_child(app)
	var g := Main.Journey.new("Свет",3,true)
	g.guide.configure(false)
	g.encounter.mode = 1
	g.encounter.loot.carcass(Vector2.LEFT,"deer","albino",false)
	g.inventory.dagger = 1
	g.encounter.durability.dagger = 15
	app.start(g)
	app.set_physics_process(false)
	assert(app.scene.bundles["1"].find_child("AnimationPlayer",true,false))
	assert(g.pickup("1")!="" and g.cut("1")!="")
	assert(g.equip("dagger"))
	app.open_loot("1")
	app.command("skin")
	app._physics_process(3)
	assert(app.screen=="loot" and g.stock("1").white_hide==1 and not g.stock("1").has("meat"))
	app.command("take/all")
	assert(not g.stock("1") and g.inventory.white_hide==1)
	var copy := app.slot.read_game()
	assert(copy and copy.cut("1")!="" and copy.encounter.remaining("dagger")==14)
	app.start(copy)
	app.open_loot("1")
	app.command("butcher")
	app._physics_process(3)
	assert(copy.stock("1").meat==1 and copy.cut("1","meat")!="" and copy.encounter.remaining("dagger")==13)
	app.command("take/all")
	copy = app.slot.read_game()
	assert(copy and copy.inventory.meat==1 and copy.inventory.white_hide==1 and not copy.drop_near())
	assert(copy.pickup("1")!="")
	for kind: String in ["robin","gull","fish"]:
		var loot := copy.encounter.loot
		loot.carcass(copy.position,kind,"common",false)
		var id := str(loot.serial)
		var covering := "scale" if kind=="fish" else "feather"
		assert(copy.cut(id)=="" and copy.stock(id).has(covering) and not copy.stock(id).has("meat"))
		assert(copy.pickup(id)=="")
		assert(copy.cut(id,"meat")=="" and copy.stock(id)=={"meat":1})
	print("CUT20_OK · body, separate skin & meat, resume, no second claim, knife preserved")
	app.free()
	quit()
