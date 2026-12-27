extends SceneTree
const Steps := preload("res://tests/production_steps.gd")

const Main := preload("res://main.gd")
const Save := Main.SaveSlot
const Journey := Main.Journey
var checks := 0
var errors := 0
var app := Main.new()

func check(ok: bool, what: String) -> void:
	checks += 1
	if not ok:
		push_error(what)
		errors += 1

func _initialize() -> void:
	run.call_deferred()

func touch(pos: Vector2, down: bool, index: int=0) -> void:
	var event := InputEventScreenTouch.new()
	event.index = index
	event.position = pos
	event.pressed = down
	root.push_input(event,true)

func drag(pos: Vector2) -> void:
	var event := InputEventScreenDrag.new()
	event.position = pos
	root.push_input(event,true)

func run() -> void:
	var g := Journey.new("Гранит",2)
	var save := Save.new("user://quality-%08x.json"%randi())
	g.vitals.mode = 2
	g.encounter.mode = 1
	var old: Dictionary = JSON.parse_string(Save.serialize(g))
	old.version = 3
	# Synthesize a full-health population using the historical HP scale.
	for animal in g.ecology.animals:
		old.wildlife.rows[animal.id][12]=animal.old_cap()
	for key in ["guide","work","weapon"]:
		old.erase(key)
	var migrated := save.decode_text(JSON.stringify(old))
	check(migrated!=null and migrated.encounter.mode==1 and migrated.vitals.mode==2 and not migrated.guide.active,"v3 fixed rules")
	app.slot = save
	root.add_child(app)
	app.set_physics_process(false)
	app.command("new")
	check(app.ui.needs==1 and app.ui.hunting==2 and app.ui.rule_buttons.normal.text.begins_with("✓"),"default normal territorial")
	app.command("rule/aggression")
	check(app.ui.hunting==1 and not app.ui.rule_buttons.normal.text.begins_with("✓"),"defensive override")
	app.command("rule/normal")
	check(app.ui.needs==1 and app.ui.hunting==2,"restore normal territorial")
	app.command("rule/calm")
	check(app.ui.needs==0 and app.ui.hunting==0,"calm preset")
	app.back()
	app.command("new")
	check(app.ui.needs==1 and app.ui.hunting==2,"fresh form resets only new-world defaults")
	for mode in 3:
		for aggro in 3:
			var existing := Journey.new("Old rules",3,true)
			existing.vitals.mode = mode
			existing.encounter.mode = aggro
			var decoded := save.decode_text(Save.serialize(existing))
			check(decoded and decoded.vitals.mode==mode and decoded.encounter.mode==aggro,"preserve saved rules")
	g.guide.configure(true)
	app.start(g)
	app.command("rule/calm")
	app.command("break/mode")
	app.command("break/hunt")
	check(g.vitals.mode==2 and g.encounter.mode==1,"immutable")
	app.command("zoom_in")
	app.scene.traveler.tick(5,false)
	app._physics_process(2.5)
	app.command("lesson/go")
	check(g.guide.step=="move","sequence")
	Input.action_press("south")
	for i in 10:
		app._physics_process(0.05)
	Input.action_release("south")
	check(g.guide.step=="zoom","walk")
	app.scene.traveler.tick(5,false)
	app._physics_process(2.5)
	app.command("lesson/go")
	app.command("zoom_in")
	check(g.guide.step=="pickup","zoom")
	app.command("lesson/start")
	app.command("lesson/end")
	check(not g.guide.active and save.read_game().guide.step=="pickup","pause persists")
	app.command("lesson/start")
	app.command("lesson/continue")
	app.scene.traveler.tick(5,false)
	app._physics_process(2.5)
	app.command("lesson/go")
	g.position = Vector2.ZERO
	app.command("collect")
	check(g.inventory.wood==2 and g.guide.step=="gravel","pickup")
	app.scene.traveler.tick(5,false)
	app._physics_process(2.5)
	app.command("lesson/go")
	app.command("collect")
	app.scene.traveler.tick(5,false)
	app._physics_process(2.5)
	app.command("lesson/go")
	app.command("pack")
	app.command("tab/craft")
	await process_frame
	await process_frame
	var scroll := app.ui.list.get_parent() as ScrollContainer
	var p := scroll.get_global_rect().position + Vector2(90,260)
	var pick := app.ui.selected
	touch(p,true)
	touch(p,true,1)
	touch(p,false,1)
	drag(p-Vector2(0,118))
	touch(p-Vector2(0,118),false)
	var y := scroll.scroll_vertical
	check(y>=110 and app.ui.selected==pick,"swipe over buttons, second finger does not select")
	await create_timer(0.12).timeout
	check(scroll.scroll_vertical>y and app.ui.selected==pick,"inertia")
	Input.action_press("south")
	app._physics_process(0.05)
	Input.action_release("south")
	check(g.position==Vector2.ZERO,"modal blocks movement")
	app.command("pick/axe0")
	app.command("craft")
	Steps.drive(app)
	check(g.guide.step=="hand_axe" and save.read_game().guide.step=="hand_axe","real craft")
	app.scene.traveler.tick(5,false)
	app._physics_process(2.5)
	app.command("lesson/go")
	app.command("resume")
	app.command("hand/axe")
	app.scene.traveler.tick(5,false)
	app._physics_process(2.5)
	app.command("lesson/go")
	app.command("collect")
	check(g.guide.step=="chop","wrong resource")
	var tree := ""
	for id in g.island.objects:
		var obj := g.island.objects[id]
		var point: Vector2 = obj.at+Vector2(0.8,0)
		if obj.kind=="tree" and g.size_of(id)==1 and g.island.clear_at(point,0.29):
			g.position = point
			if g.nearest()==id:
				tree = id
				break
	check(tree!="","tree available")
	app.command("collect")
	app._physics_process(.42)
	check(g.work.get(tree)==3 and g.skills.xp.logging==0,"partial work")
	app.command("collect")
	check(g.work[tree]==3 and g.workshop.tools.axe.left==39,"cooldown")
	var copy := save.decode_text(Save.serialize(g))
	check(copy!=null and copy.work==g.work,"partial work persists")
	for i in 3:
		g.advance_time(1,false)
		app.command("collect")
		app._physics_process(.42)
	app.scene.traveler.tick(5,false)
	app._physics_process(2.5)
	app.command("lesson/go")
	app.command("nearby")
	assert(app.screen=="loot")
	app.command("take/all")
	check(g.inventory.wood==5 and g.guide.step=="pick" and g.skills.xp.logging==3,"yield once")
	g.guide.step = "animal"
	g.guide.explaining = false
	g.guide.event("animal")
	check(not g.guide.active and g.guide.step=="","optional lessons skipped")
	app.command("lesson/replay")
	check(g.guide.active and g.guide.step=="move" and g.guide.distance==0,"replay")
	app.command("lesson/skip")
	check(g.guide.step=="zoom","skip")
	for suffix in ["",".bak"]:
		DirAccess.remove_absolute(save.path+suffix)
	print("%d quality checks, %d failures"%[checks,errors])
	quit(int(errors>0))
