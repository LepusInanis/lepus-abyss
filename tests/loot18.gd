extends SceneTree
## Isolated profile only. The short transfers below reposition the actor, while
## tests/felling18 and tests/soak17 exercise movement through the controller.
const Main := preload("res://main.gd")
var app := Main.new()
var g := Main.Journey.new("Посвящение",3,true)

func _initialize() -> void:
	run.call_deferred()

func relocate(p: Vector2) -> void:
	g.position = p
	g.island.stream_around(p)
	app.scene.update_view(0,false)
	app.refresh_hud()

func take(item: String, id: String) -> void:
	var source: Dictionary = g.encounter.loot.sources[id]
	var qty: int = source.items[item]
	var old: int = g.inventory.get(item,0)
	assert(app.ui.source_id==id and qty>0)
	app.command("nearby")
	assert(app.screen=="loot" and app.ui.loot_id==id)
	app.command("take/all")
	assert(g.inventory.get(item,0)==old+qty)
	assert(not g.encounter.loot.sources.has(id) or not g.encounter.loot.sources[id].items.has(item))
	if app.screen=="loot":
		app.back()
	app.open_loot(id)
	if app.screen=="loot":
		app.back()
	assert(g.inventory.get(item,0)==old+qty)

func harvest(hand: String, item: String) -> void:
	var ready := g.equip(hand) if g.hand!=hand else true
	assert(ready)
	var target:=g.nearest()
	assert(target and g.size_of(target)>0 and target in app.scene.models)
	var start := g.encounter.loot.serial
	var model : WeakRef = weakref(app.scene.models[target])
	var tool: Dictionary = g.workshop.tools[hand]
	var before: int = tool.left
	g.recovery = 0
	app.command("collect")
	assert(app.pending_strike and not g.hit)
	app._physics_process(.18)
	app.command("pack")
	assert(not app.pending_strike and tool.left==before and not g.work.has(target))
	app.back()
	for i in 8:
		if not target in g.island.objects:
			break
		g.advance_time(1,false)
		app.command("collect")
		app.command("collect")
		assert(app.pending_strike and tool.left==before-i)
		app._physics_process(.4)
		assert(target in g.island.objects and g.encounter.loot.serial==start)
		app._physics_process(.02)
		assert(g.hit and not app.pending_strike and tool.left==before-i-1)
		app.scene.traveler.tick(1,false)
		await process_frame
	assert(not model.get_ref() and not app.scene.masked.has(target))
	assert(g.encounter.loot.serial==start+1 and item in g.encounter.loot.sources[str(start+1)].items)
	assert(app.scene.impacts.pool.size()<=13)
	print("Impact · ",item," before=",before," after=",tool.left," probe=",app.ui.isolation)

func probe() -> void:
	app.command("pause")
	app.command("settings")
	app.command("diagnose")
	app.command("log/isolate")
	app.back()
	app.back()
	app.command("resume")
	assert(app.screen=="play" and app.scene.isolation==app.ui.isolation)

func grove() -> void:
	# Use real seed deposits, never insert test trees in the generator.
	var count := 0
	var ready := g.equip("axe") if g.hand!="axe" else true
	assert(ready)
	for id: String in g.island.objects.keys():
		if not g.island.objects.has(id):
			continue
		var obj: Dictionary = g.island.objects[id]
		if obj.kind!="tree" or g.size_of(id)!=1 or obj.has("resource"):
			continue
		var p: Vector2 = obj.at+Vector2(-.92,-.92)
		if not g.island.clear_at(p,.31):
			continue
		relocate(p)
		if g.nearest()!=id or not id in app.scene.models:
			continue
		# Stress the translucent canopy and shadow proxy on the removal frame.
		if id not in app.scene.masked:
			app.scene.fade_tree(id)
		var shade: WeakRef = weakref(app.scene.masked[id])
		await harvest("axe","wood")
		assert(not shade.get_ref())
		take("wood",str(g.encounter.loot.serial))
		app.command("break/open")
		assert(app.screen=="break")
		app.back()
		count += 1
		if count==5:
			break
	assert(count==5 and g.inventory.wood>=24)
	var saved := app.slot.read_game()
	assert(saved and saved.inventory.wood==g.inventory.wood and saved.removed==g.removed)
	print("GROVE18_OK · five more trees, five manual pickups, shadow proxies retired, disk matches")

func run() -> void:
	VDQuality.simulate_mobile = true
	root.add_child(app)
	app.set_physics_process(false)
	app.slot = Main.SaveSlot.new("user://probe.json")
	g.guide.configure(false)
	g.workshop.tools.axe = {"grade":0,"left":40}
	g.workshop.tools.pick = {"grade":0,"left":40}
	app.start(g)
	relocate(Vector2(-3.38,1))
	await harvest("axe","wood")
	assert(app.history.last_field.drop.id=="1")
	var drop : WeakRef = weakref(app.scene.bundles["1"])
	relocate(Vector2(0,-3.4))
	await harvest("pick","stone")
	assert(app.scene.bundles.size()==2)
	take("stone","2")
	relocate(Vector2(-64,-3))
	await process_frame
	assert(not drop.get_ref())
	await harvest("pick","ore")
	var ore_id := str(g.encounter.loot.serial)
	var restored := app.slot.read_game()
	assert(restored and not app.slot.recovered and restored.encounter.loot.sources.has(ore_id))
	g = restored
	app.start(g)
	await process_frame
	take("ore",ore_id)
	relocate(Vector2(-3.4,1))
	assert("1" in app.scene.bundles)
	var l := g.encounter.loot
	l.drop(Vector2(-2.4,1),{"meat":1},"corpse","rabbit")
	var corpse := str(l.serial)
	for mode in 4:
		assert(app.ui.isolation==mode)
		for i in 10:
			relocate(Vector2(-4.5,1))
			assert(app.ui.source_id=="1" and app.ui.nearby.disabled==(mode==1))
			assert(app.scene.bundles.is_empty()==(mode==2))
			if mode!=1:
				assert(app.ui.nearby.visible and app.ui.nearby.position.is_finite())
			relocate(Vector2(-2.4,1))
			assert(app.ui.source_id==corpse)
			app.ui.nearby.set_meta("held","loot/1")
			app.command("nearby")
			assert(app.screen=="play")
			relocate(Vector2(0,4))
			app.open_loot("1")
			assert(not app.ui.source_id and app.screen=="play" and l.sources.size()==2)
			await process_frame
		probe()
	relocate(Vector2(-4.5,1))
	take("wood","1")
	relocate(Vector2(-2.4,1))
	take("meat",corpse)
	assert(g.inventory.meat==1 and g.inventory.wood>=4)
	await grove()
	assert(not app.history.io_failed)
	print("LOOT18_OK · 40 passes, three deposits, delayed pickup, save/load, mainland, carcass and four isolation modes")
	app.free()
	await create_timer(.4).timeout
	quit()
