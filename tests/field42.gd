extends SceneTree
const Steps := preload("res://tests/production_steps.gd")
const Main := preload("res://main.gd")
var app := Main.new()
func _initialize() -> void:
	run.call_deferred()

func tap(action: String) -> void:
	for button: Button in app.ui.frame.find_children("*","Button",true,false):
		if button.get_meta("action","")==action and button.is_visible_in_tree():
			for state in [true,false]:
				var event := InputEventScreenTouch.new()
				event.pressed = state
				event.position = button.get_global_rect().get_center()
				root.push_input(event,true)
			return
	assert(false,action)

func run() -> void:
	app.slot = Main.SaveSlot.new("user://fields%d.json"%randi())
	root.add_child(app)
	var g := Main.Journey.new("Поля",3,true)
	g.inventory.wood = 7
	for key: String in g.Data.TOOLS:
		assert(Steps.craft(g,key+"0")=="")
	g.encounter.mode = 1
	app.start(g)
	root.content_scale_size = Vector2i.ZERO
	for size: Vector2i in [Vector2i(1152,648),Vector2i(1440,648),Vector2i(1152,864)]:
		root.size = size
		for left: bool in [false,true]:
			app.settings.lefty = left
			app.settings.hud_size = 2
			app.resume()
			await process_frame
			for b: Button in app.ui.frame.find_children("*","Button",true,false):
				if b.visible:
					assert(app.ui.frame.get_global_rect().encloses(b.get_global_rect()),str(b.get_meta("action","")))
					assert(not app.ui.stick.get_global_rect().intersects(b.get_global_rect()))
	var origin: Vector2 = app.ui.quick.get_child(0).get_global_rect().get_center()
	var dest: Vector2 = app.ui.quick.get_child(1).get_global_rect().get_center()
	for state in [true,false]:
		var touch := InputEventScreenTouch.new()
		touch.pressed = state
		touch.position = origin if state else dest
		root.push_input(touch,true)
		if state:
			var drag := InputEventScreenDrag.new()
			drag.position = dest
			root.push_input(drag,true)
	assert(g.hotbar[0]=="pick" and g.hotbar[1]=="axe" and g.hand=="fists")
	assert(app.slot.read_game().hotbar==g.hotbar)
	app.book("pack","axe")
	tap("pin")
	tap("unpin")
	assert(g.hotbar[1]=="" and g.workshop.tools.has("axe"))
	tap("pin")
	tap("assign/1")
	assert(g.hotbar[1]=="axe")
	app.command("resume")
	tap("break/open")
	for section in ["effects","statistics","talents","stats","tracks"]:
		tap("hero/"+section)
		assert(app.ui.page==section)
	assert(app.ui.page=="tracks")
	app.command("resume")
	tap("hand/rod")
	assert(g.hand=="rod")
	tap("hand/rod")
	assert(g.hand=="fists")
	tap("hand/hoe")
	assert(g.hand=="hoe")
	for x in [0,1]:
		g.position = Vector2(x,0)
		app.refresh_hud()
		tap("collect")
		assert(g.garden.plots.size()==x+1 and app.ui.seeds.visible)
		tap("seed")
		tap("collect")
		tap("collect")
		assert(g.garden.plots[x].water==1 and g.garden.plots[x].crop==app.ui.seed_id)
		assert(app.ui.hint.text.contains("урожай"))
	for t in 240:
		g.garden.advance(1,0.5,g.island)
		for p in g.garden.plots:
			if p.water<0.25:
				p.water = 1
	app.refresh_hud() # The simulated 240 seconds bypassed the field refresh loop.
	tap("collect")
	assert(g.inventory.berry==2 and g.uses==2 and app.screen=="play")
	print("Touch HUD · 3 aspect ratios, both sides, assign, clear, swap and toggle, field loop OK")
	app.queue_free()
	await process_frame
	quit()
