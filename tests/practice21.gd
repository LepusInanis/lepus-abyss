extends SceneTree
const Main:=preload("res://main.gd")
var app:=Main.new()
var g:=Main.Journey.new("Сеть",2)

func _initialize() -> void:
	run.call_deferred()

func water() -> void:
	for x in range(3,10):
		for z in range(-5,4):
			g.position=Vector2(x,z)
			if g.island.clear_at(g.position,g.RADIUS) and not g.cast_error(false):return
	assert(false)

func tap(action: String) -> void:
	for b: Button in app.ui.frame.find_children("*","Button",true,false):
		if b.get_meta("action","")==action:
			assert(b.visible and not b.disabled,action)
			var at := b.get_global_rect().get_center()
			for pressed in [true,false]:
				var touch := InputEventScreenTouch.new()
				touch.pressed = pressed
				touch.position = at
				root.push_input(touch,true)
			return
	assert(false,action)

func samples() -> void:
	for rig: String in ["plain","bait","berry","spinner"]:
		var results: Array[int]=[]
		for layer in 4:
			var line:= Main.Journey.Angling.new()
			line.layer=layer
			var count:=0
			for i in 120:
				line.set_spot(g.island,g.line.spot)
				assert(line.cast(g.island,g.position,.52,0,rig=="bait",1,rig))
				assert(line.delay>=3.5)
				for frame in 140:
					if line.step(.1,rig=="spinner" and frame%18<10)<0:break
					if line.phase=="bite":
						count+=1
						break
				line.close()
			results.append(count)
		assert(results.min()!=results.max())
		print("120 casts ",rig," · adaptive, surface, suspended, bottom ",results)

func run() -> void:
	g.guide.configure(false)
	g.encounter.mode=1
	g.inventory.dagger=1
	g.workshop.tools.rod={"grade":0,"left":40}
	assert(g.equip("rod"))
	water()
	samples()
	root.add_child(app)
	app.slot=Main.SaveSlot.new("user://practice-21-%d.json"%randi())
	app.start(g)
	app.set_physics_process(false)
	app.book("fish","cast")
	tap("cast/plain")
	assert(app.screen=="aiming")
	for i in 3:tap("water_layer")
	assert(g.line.layer==3)
	tap("send_line")
	assert(g.line.phase=="wait" and g.line.delay>=8.2)
	app.command("stop_fishing")
	assert(g.equip("dagger"))
	var loot:=g.encounter.loot
	loot.carcass(g.position,"deer","common",false)
	var id:=str(loot.serial)
	app.open_loot(id)
	assert(app.screen=="loot")
	var wear:=g.encounter.remaining("dagger")
	tap("precision_cut")
	var stamina:=g.vitals.stamina
	tap("skin")
	app._physics_process(3.2)
	assert(g.vitals.stamina<stamina and g.stock(id).hide==3)
	tap("butcher")
	app._physics_process(3.2)
	assert(g.stock(id).meat==1 and g.encounter.remaining("dagger")==wear-2)
	assert(g.vitals.stamina==stamina-g.cut_cost(id))
	var s:=app.slot.read_game()
	assert(s and s.line.layer==3 and s.stock(id).hide==3 and s.cut(id))
	loot.carcass(g.position,"deer","common",false)
	id=str(loot.serial)
	g.vitals.stamina=0
	assert(g.cut(id,"meat",true) and not loot.sources[id].body.meat)
	g.vitals.recover(true)
	assert(not g.cut(id,"meat",true) and not g.cut(id,"skin",true))
	assert(g.stock(id).hide==2 and g.stock(id).meat==2)
	print("Practice21 · layers · touch · body order · one preservation only · no retry XP · reload OK")
	app.free()
	quit()
