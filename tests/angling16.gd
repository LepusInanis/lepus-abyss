extends SceneTree

const Main := preload("res://main.gd")
const Save := Main.SaveSlot
const Steps := preload("res://tests/production_steps.gd")
var app := Main.new()

func _initialize() -> void:
	run.call_deferred()

func land(g: Main.Journey) -> void:
	for i in 1400:
		if g.line.phase=="bite":
			assert(g.line.hook())
		var status := g.reel(1.0/60.0,g.line.tension<g.line.target,-signf(g.line.direction))
		assert(status>=0,g.line.why)
		if status==1:
			return
	assert(false,"did not land")

func find_bite(g: Main.Journey, desired: String="") -> void:
	# Recast after a refusal. Empty hooks must not be guaranteed on frame N.
	for cast_index in 180:
		if not g.line.fish: assert(not g.cast(false))
		if desired and g.line.fish!=desired:
			g.cancel_fishing()
			continue
		g.reel(g.line.delay,false)
		if g.line.phase=="bite":
			return
	assert(false,"no bites")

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

func run() -> void:
	var g := Main.Journey.new("Сеть",2)
	g.guide.configure(false)
	g.inventory.wood = 2
	g.inventory.bait = 1
	assert(not Steps.craft(g,"rod0") and g.equip("rod"))
	var shore := false
	for x in range(3,10):
		for z in range(-5,4):
			g.position = Vector2(x,z)
			if g.island.clear_at(g.position,g.RADIUS) and not g.cast_error(false):
				shore = true
				break
		if shore: break
	assert(shore)
	assert(g.cast(false,Vector2(-10,0))!="" and g.line.casts==0)
	assert(g.cast(true)=="")
	assert(not g.line.hook() and g.workshop.tools.rod.left==40)
	find_bite(g)
	var fish := g.line.fish
	assert(g.inventory.bait==0)
	land(g)
	assert(g.line.phase=="landed" and g.hand=="rod")
	var check := Main.Journey.Angling.new()
	assert(check.restore(JSON.parse_string(JSON.stringify(g.line.encode())),g.island,g.position))
	g = Save.new().decode_text(Save.serialize(g))
	assert(g and g.line.phase=="landed" and g.line.fish==fish)
	assert(g.decide_catch(false)!="" and not g.inventory.get(fish,0))
	assert(not g.decide_catch(true) and g.workshop.tools.rod.left==39)
	var xp := int(g.skills.xp.fish)
	g = Save.new().decode_text(Save.serialize(g))
	assert(g and g.line.record.has(fish) and g.line.released.size()==1)
	find_bite(g,fish)
	assert(g.line.fish==fish)
	land(g)
	assert("повторная" in g.decide_catch(false) and g.skills.xp.fish==xp)
	assert(not g.cast(false))
	find_bite(g)
	assert(g.line.hook())
	for i in 240:
		if g.reel(1.0/60,true)<0:
			break
	assert("Обрыв" in g.line.why and g.workshop.tools.rod.left==37)
	assert(not g.cast(false))
	find_bite(g)
	land(g)
	g.cargo.limit = 1
	fish = g.line.fish
	assert("берегу" in g.decide_catch(true))
	assert(g.encounter.loot.sources.size()==1 and not g.inventory.get(fish,0))
	assert(not g.decide_catch(true))
	g.apply_stats()
	app.slot = Save.new("user://angling-%d.json"%randi())
	root.add_child(app)
	app.set_physics_process(false)
	app.start(g)
	app.book("fish","cast")
	tap("cast/plain")
	assert(app.screen=="aiming" and app.ui.gauge.valid)
	app.aim_cast(g.position)
	assert(not app.ui.gauge.valid)
	app.aim_cast(g.line.spot)
	tap("send_line")
	assert(app.screen=="fish" and g.line.phase=="wait")
	for attempt in 100:
		app._physics_process(g.line.delay)
		if g.line.phase=="bite":
			break
		assert(app.screen=="play")
		app.book("fish","cast")
		tap("cast/plain")
		tap("send_line")
	for i in 1400:
		if g.line.phase=="bite":
			tap("set_hook")
		if g.line.phase=="landed":
			break
		app.ui.reeling = g.line.tension<g.line.target
		app._physics_process(1.0/60.0)
	assert(g.line.phase=="landed")
	app._notification(Main.NOTIFICATION_APPLICATION_PAUSED)
	assert(app.slot.read_game().line.phase=="landed")
	tap("keep_fish")
	assert(not g.line.fish and app.screen=="play" and app.slot.read_game().line.phase=="")
	print("Angling · spot, bite, hook, wear, escape, explicit choice, save, recapture, loot overflow and touch OK")
	app.queue_free()
	await process_frame
	quit()
