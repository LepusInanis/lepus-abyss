extends SceneTree
## One deterministic character, no grants, position overrides, fabricated enemies or edited saves.
const Main := preload("res://main.gd")
const Steps := preload("res://tests/production_steps.gd")
var app := Main.new()

func _initialize() -> void:
	run.call_deferred()

func tap(button: Button) -> void:
	assert(button.is_visible_in_tree() and not button.disabled,button.text)
	touch(button.get_global_rect().get_center())

func press(action: String) -> void:
	for button: Button in app.ui.frame.find_children("*","Button",true,false):
		if button.get_meta("action","")==action and button.is_visible_in_tree():
			tap(button)
			return
	assert(false,"Missing "+action+" on "+app.screen)

func touch(at: Vector2) -> void:
	for down in [true,false]:
		var event := InputEventScreenTouch.new()
		event.position = at
		event.pressed = down
		root.push_input(event,true)

func step(key: String) -> void:
	var guide := app.game.guide
	assert(guide.active and guide.step==key,"expected "+key+", got "+guide.step+" at "+app.screen)
	if key=="move" and guide.explaining:
		app.command("lesson/go")
	assert(not guide.explaining,key+" should not force a pause")

func begin(lesson: String) -> void:
	var previous := app.screen
	if previous=="play":
		app.command("pause")
	press("lesson/start")
	assert(app.screen=="lesson")
	app.command("lesson/select/"+lesson)
	press("lesson/restart/"+lesson)
	assert(app.screen==previous and app.game.guide.section()==lesson,lesson)

func completed(lesson: String) -> void:
	var g := app.game.guide
	assert(lesson in g.seen and lesson not in g.skipped and not g.active and not g.step,lesson+" stopped at "+g.step)
	print("Completed ",lesson)

func hand(item: String) -> void:
	var i := app.game.hotbar.find(item)
	assert(i>=0 and app.ui.slots[i]==item,item)
	tap(app.ui.quick.get_child(i) as Button)

func walk(to: Vector2) -> void:
	var g := app.game
	for i in 240:
		var at := g.visit.point() if g.visit else g.position
		if at.distance_to(to)<0.11:
			break
		app.controls.drive(at.direction_to(to).rotated(PI/4+app.scene.yaw))
		app._physics_process(0.05)
	app.controls.reset()
	var last := g.visit.point() if g.visit else g.position
	assert(last.distance_to(to)<0.12,"blocked from "+str(last)+" to "+str(to)+" on "+app.screen)
	if not g.visit:
		app.refresh_hud()

func harvest(target: String, item: String, lesson: bool) -> void:
	var g := app.game
	var previous: int = g.inventory[item]
	assert(g.nearest()==target, "target "+target+" got "+g.nearest())
	for i in 8:
		if not target in g.island.objects:
			break
		if g.recovery>0:
			app._physics_process(g.recovery+0.02)
		tap(app.ui.use)
		assert(g.hit)
	assert(target in g.removed and g.inventory[item]==previous)
	if lesson:
		step("take_"+item)
	app.refresh_hud()
	assert(app.ui.nearest_action=="loot")
	tap(app.ui.nearby)
	assert(app.screen=="loot")
	press("take/all")
	assert(g.inventory[item]>=previous+4)
	if app.screen=="loot":
		app.back()

func make(key: String) -> void:
	if app.screen=="kitchen":
		app.command("cook/"+key)
	else:
		if app.screen=="play":
			app.command("journal")
		if app.screen=="journal":
			app.command("station/hand")
		app.command("pick/"+key)
		app.command("craft")
	assert(app.game.order==key,key+" failed at "+app.screen+": "+app.game.craft_problem(key))
	Steps.drive(app)
	assert(not app.game.order)
	print("Made ",key)

func intro() -> void:
	var g := app.game
	step("move")
	app.controls.drive(Vector2.DOWN)
	for i in 6:
		app._physics_process(0.05)
	app.controls.reset()
	step("zoom")
	app.command("zoom_in")
	step("pickup")
	walk(Vector2.ZERO)
	tap(app.ui.use)
	step("gravel")
	app.refresh_hud()
	tap(app.ui.use)
	for id: String in ["axe","pick"]:
		step(id)
		make(id+"0")
		step("hand_"+id)
		hand(id)
		assert(g.hand==id)
		if id=="axe":
			step("chop")
			walk(Vector2(-3.4,1))
			harvest("oak","wood",true)
		else:
			step("mine")
			walk(Vector2(0,-3.4))
			harvest("boulder","stone",true)
	step("wear")
	app.command("pack")
	assert(app.screen=="cargo")
	for slot: String in g.cargo.cells:
		if g.cargo.cells[slot][0]=="pick":
			tap(app.ui.boxes[slot])
			break
	step("placed_camp")
	app.back()
	walk(Vector2.ZERO)
	app.command("build")
	app.command("preview")
	app.cursor = Vector2(0,2)
	app.command("confirm")
	step("switch")
	app.command("choose")
	app.command("pick/fire")
	app.command("preview")
	step("placed_fire")
	app.cursor = Vector2(-1,0)
	app.command("confirm")
	step("fuel")
	app.command("cancel")
	tap(app.ui.nearby)
	press("fire/fuel")
	step("light")
	press("fire/light")
	completed("intro")
	assert(g.by_fire() and g.sheltered())
	app.back()

func supplies() -> void:
	var g := app.game
	walk(Vector2(2,-6.5))
	harvest("r186","stone",false)
	hand("axe")
	walk(Vector2(-4.5,-6))
	harvest("r285","wood",false)
	walk(Vector2(-7,4))
	harvest("r1348","wood",false)
	walk(Vector2(1,-2))
	walk(Vector2(2,-1))
	hand("axe")
	tap(app.ui.use)
	assert(g.inventory.wood>=7 and g.inventory.stone>=6,str(g.inventory))
	walk(Vector2.ZERO)
	begin("workshop")
	make("fiber")
	completed("workshop")
	make("bag.pouch")
	app.command("tab/pack")
	app.command("pick/bag.pouch")
	app.command("dress/bag.pouch")
	assert(g.cargo.worn.belt_l=="bag.pouch" and g.cargo.slots().size()==24)
	app.back()
	begin("bags")
	app.command("pack")
	app.command("bag/all")
	step("stack")
	var old := g.cargo.mass(g.inventory,g.workshop.tools)
	for slot: String in g.cargo.cells:
		if g.cargo.cells[slot][0]=="wood":
			tap(app.ui.boxes[slot])
			break
	step("move_stack")
	app.command("split/half")
	tap(app.ui.boxes["bag.pouch:0"])
	assert(g.cargo.cells["bag.pouch:0"][0]=="wood" and g.cargo.mass(g.inventory,g.workshop.tools)==old)
	step("tidy")
	app.command("organize")
	completed("bags")
	app.back()
	begin("smelt")
	step("ore")
	for i in 3:
		make("ore")
	app.back()
	assert(g.inventory.ore==3 and g.skills.xp.craft>=6)
	step("at_furnace")

func enter_city() -> void:
	app.command("break/open")
	press("city")
	var g := app.game
	assert(app.screen=="visit" and g.visit.city)
	var stock := g.inventory.duplicate()
	assert(not g.gather() and g.reason.contains("охраной") and stock==g.inventory)

func room(id: String, x: float, z: float) -> void:
	var to: Vector3 = app.game.visit.transforms[id]*Vector3(x,0,z)
	walk(Vector2(to.x,to.z))

func smith() -> void:
	enter_city()
	walk(Vector2(3.5,2))
	room("forge",0,4.4)
	room("forge",0,2.0)
	assert(app.game.visit.selected_workplace()=="forge")
	room("forge",0.6,1.91)
	room("forge",0.6,-1.02)
	room("forge",0.22,-1.02)
	assert(app.game.visit.selected_workplace()=="furnace")
	tap(app.ui.oven)
	step("ingot")
	for i in 3:
		make("ingot")
	completed("smelt")
	assert(app.game.inventory.ingot==3 and app.game.inventory.ore==0)
	app.back()
	begin("forge")
	step("at_forge")
	room("forge",0.6,-1.02)
	room("forge",0.6,1.91)
	room("forge",0,2.21)
	assert(app.game.visit.selected_workplace()=="forge")
	tap(app.ui.oven)
	step("forged")
	make("sword")
	completed("forge")
	make("dagger")
	assert(app.game.inventory.sword==1 and app.game.inventory.dagger==1 and app.game.inventory.ingot==0)
	app.back()
	app.back()
	assert(app.screen=="play" and not app.game.visit)

func train() -> void:
	var r := app.game.skills.rpg
	begin("hero")
	app.command("break/open")
	step("attributes")
	app.command("hero/attributes")
	app.command("invest/strength")
	assert(r.stat("strength")>0)
	step("tracks")
	app.command("hero/tracks")
	step("talents")
	app.command("hero/talents")
	step("node")
	await process_frame
	var graph := app.ui.graph
	var i: int = graph.indices.temper
	assert(graph.can_learn(i))
	touch(graph.global_position+graph.to_screen(graph.pos[i]))
	completed("hero")
	assert(app.ui.talent_id=="temper")
	press("invest/temper")
	assert(r.rank("temper")==1)
	app.back()

func hunt() -> void:
	var g := app.game
	begin("combat")
	step("equip")
	hand("sword")
	step("guard")
	tap(app.ui.guard)
	assert(g.encounter.guard>0)
	step("dodge")
	tap(app.ui.dodge)
	assert(g.encounter.evade>0)
	step("strike")
	for i in 7:
		app._physics_process(0.05)
	walk(Vector2(2,3))
	walk(Vector2(1,15))
	var a := g.ecology.animals[-1]
	assert(a.kind=="wolf")
	for i in 200:
		if a.pos.distance_to(g.position)<1.25:
			break
		app.controls.drive(g.position.direction_to(a.pos).rotated(PI/4+app.scene.yaw))
		app._physics_process(0.05)
	app.controls.reset()
	assert(a.pos.distance_to(g.position)<1.25,str(a.pos)+" "+str(g.position))
	for i in 2:
		app.refresh_hud()
		tap(app.ui.attack)
		assert(g.encounter.target==a.id,app.ui.message.text)
		for j in 18:
			app._physics_process(0.05)
	completed("combat")
	assert(a.absent>0 and g.skills.rpg.tracks.hunt>0)
	assert(not g.inventory.has("meat"))
	begin("skin")
	step("knife")
	hand("dagger")
	step("carcass")
	var old := g.encounter.remaining("dagger")
	app.refresh_hud()
	tap(app.ui.nearby)
	assert(app.screen=="loot" and not g.cut_problem(app.ui.loot_id))
	step("cut")
	press("skin")
	assert(app.screen=="working")
	app._physics_process(3.1)
	assert(g.encounter.remaining("dagger")==old-1 and g.skills.xp.skinning>0)
	step("claim")
	app.command("pick/meat")
	press("take/one")
	assert(g.inventory.meat==1 and not g.inventory.has("hide"))
	press("take/all")
	completed("skin")
	assert(g.inventory.hide==1 and g.inventory.fang==2 and not g.drop_near())
	if app.screen=="loot":
		app.back()
	walk(Vector2(1,15))
	walk(Vector2(2,3))
	walk(Vector2.ZERO)

func run() -> void:
	app.slot = Main.SaveSlot.new("user://journey15-%08x.json"%randi())
	root.add_child(app)
	app.set_physics_process(false)
	app.command("new")
	app.ui.field.text = "Посвящение"
	app.command("rule/hunt")
	app.command("rule/aggression")
	app.command("start")
	await process_frame
	app.creator.nickname.text = "Лира"
	app.creator.set_race(&"draconid")
	await process_frame
	app.creator.apply()
	var g := app.game
	assert(g.identity.race=="draconid" and g.identity.hero_name=="Лира" and g.encounter.mode==2)
	intro()
	supplies()
	smith()
	await train()
	hunt()
	app.command("pause")
	press("save")
	var slot := app.slot.read_game()
	assert(slot and slot.inventory.meat==1 and not app.slot.recovered)
	app.command("resume")
	begin("city")
	step("city")
	enter_city()
	step("inside")
	walk(Vector2(-3.5,2))
	room("tavern",0,4.89)
	room("tavern",0,2.5)
	step("upstairs")
	room("tavern",2.99,2.5)
	room("tavern",2.99,-2.43)
	step("home")
	assert(g.visit.walk.level==1 and g.visit.walk.room=="tavern")
	var original := app.slot.path
	app._notification(Node.NOTIFICATION_APPLICATION_PAUSED)
	var legacy := app.worlds.legacy
	app.queue_free()
	await process_frame
	app = Main.new()
	app.slot = legacy
	root.add_child(app)
	app.set_physics_process(false)
	app.command("load")
	var saved := app.game
	assert(saved and app.slot.path==original and not app.slot.recovered and app.screen=="visit")
	assert(saved.visit.walk.level==1 and saved.visit.point().is_equal_approx(g.visit.point()))
	assert(saved.identity.encode()==g.identity.encode() and saved.guide.encode()==g.guide.encode())
	assert(saved.cargo.encode(saved.inventory,saved.workshop.tools)==g.cargo.encode(g.inventory,g.workshop.tools))
	assert(saved.guide.journal()==g.guide.journal())
	assert(saved.hand==g.hand and saved.hotbar==g.hotbar and saved.skills.encode()==g.skills.encode())
	assert(saved.ecology.animals[-1].absent>0 and not saved.encounter.loot.sources)
	app.back()
	completed("city")
	app._physics_process(0.05)
	var returned := app.slot.read_game()
	assert(returned and not returned.visit and "city" in returned.guide.seen and not app.slot.recovered)
	assert(saved.by_fire() and saved.sheltered() and saved.removed==g.removed)
	print("Journey15 · character, intro, gathering, bags, smelting, forging, talents, fight, skinning, city stairs and disk load OK")
	app.queue_free()
	await process_frame
	quit()
