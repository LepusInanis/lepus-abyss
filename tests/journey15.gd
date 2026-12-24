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
	for i in 620:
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
	var previous: int = g.inventory.get(item,0)
	assert(g.nearest()==target, "target "+target+" got "+g.nearest())
	for i in 8:
		if not target in g.island.objects:
			break
		if g.recovery>0:
			app._physics_process(g.recovery+0.02)
		tap(app.ui.use)
		app._physics_process(.42)
		assert(g.hit)
	assert(target in g.removed and g.inventory.get(item,0)==previous)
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
	app._physics_process(.42)
	step("switch")
	app.command("choose")
	app.command("pick/fire")
	app.command("preview")
	step("placed_fire")
	app.cursor = Vector2(-1,0)
	app.command("confirm")
	app._physics_process(.42)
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
	assert(g.skills.xp.craft>=6)
	hike(Vector2(-38,0))
	hike(Vector2(-65,-1.5))
	hand("pick")
	harvest(g.nearest(),"ore",false)
	assert(g.inventory.ore>=4)
	hike(Vector2(-68,-2.5))
	harvest(g.nearest(),"ore",false)
	assert(g.inventory.ore>=8)
	step("at_furnace")

func hike(to:Vector2)->void:
	var route:=preload("res://tests/path16.gd").route(app.game,to)
	assert(route.size()>0)
	for p in route:walk(p)

func enter_city() -> void:
	if app.game.position.x> -40:hike(Vector2(-38,0))
	hike(Vector2(-95,0))
	assert(app.game.at_gate())
	tap(app.ui.nearby)
	var g := app.game
	assert(app.screen=="visit" and g.visit.city)
	var stock := g.inventory.duplicate()
	assert(not g.gather() and g.reason.contains("охраной") and stock==g.inventory)

func room(id: String, x: float, z: float) -> void:
	var to: Vector3 = app.game.visit.transforms[id]*Vector3(x,0,z)
	walk(Vector2(to.x,to.z))

func smith() -> void:
	enter_city()
	walk(Vector2(-5,3.5))
	assert(app.game.visit.at_stall())
	tap(app.ui.oven)
	assert(app.screen=="shop")
	for i in 6:app.command("trade/sell/ore")
	for i in 2:app.command("trade/sell/stone")
	assert(app.game.market.purse==14)
	app.command("trade/buy/ingot")
	assert(app.game.market.purse==0 and app.game.inventory.ingot==1)
	app.back()
	walk(Vector2(3.5,2))
	room("forge",0,4.4)
	room("forge",0,2.0)
	assert(app.game.visit.selected_workplace()=="forge")
	room("forge",0.6,1.91)
	room("forge",0.6,-1.02)
	room("forge",0.22,-1.02)
	assert(app.game.visit.selected_workplace()=="furnace")
	tap(app.ui.oven)
	step("loaded")
	var raw:int=app.game.inventory.ore
	for i in 2:
		make("ingot")
	completed("smelt")
	assert(app.game.inventory.ingot==3 and app.game.inventory.ore==raw-2)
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
	room("forge",0,4.4)
	walk(Vector2(3.5,2))
	walk(Vector2(0,3.73))
	app.back()
	assert(app.screen=="play" and not app.game.visit)
	hike(Vector2(-62,0))
	hike(Vector2(-38,0))
	hike(Vector2.ZERO)

func homestead()->void:
	var g:=app.game
	app.command("hand/axe")
	# Cut a real nearby tree, then close one bay on an edge bearing.
	var at:=Vector2.ZERO
	var target:=""
	for id:String in g.island.nearby(Vector2.ZERO,15):
		var obj:Dictionary=g.island.objects[id]
		if obj.kind!="tree" or g.size_of(id)<1:continue
		var p:Vector2=(obj.at-obj.at.normalized()*1.4).snapped(Vector2.ONE*0.5)
		if g.island.clear_at(p,0.43) and (target=="" or p.length()<at.length()):
			target=id
			at=p
	assert(target)
	hike(at)
	harvest(target,"wood",false)
	hike(Vector2.ZERO)
	begin("roof")
	for pair in [["base",Vector2(2,-2)],["wall",Vector2(2,-3)],["roof",Vector2(2,-2)]]:
		app.command("build")
		app.command("pick/"+pair[0])
		app.command("preview")
		app.cursor=pair[1]
		var count:=g.site.parts.size()
		app.command("confirm")
		app._physics_process(.42)
		assert(g.site.parts.size()>count,pair[0]+" "+app.ui.details.text)
		app.command("cancel")
	completed("roof")
	make("rod0")
	app.back()
	begin("travel")
	app.command("pause")
	app.command("chart")
	assert(app.screen=="chart")
	app.back()
	app.command("resume")
	hike(Vector2(-38,0))
	hike(Vector2(-63,0))
	completed("travel")
	begin("fish")
	app.command("hand/rod")
	app.command("collect")
	app.command("cast/plain")
	app.command("send_line")
	assert(app.screen=="fish")
	for i in 1400:
		if g.line.phase=="bite":app.command("set_hook")
		if g.line.phase=="landed":
			app.command("keep_fish")
			break
		app.ui.reeling=g.line.tension<g.line.target
		app._physics_process(1.0/60)
	completed("fish")
	assert(g.skills.xp.fish>0)

func train() -> void:
	var r := app.game.skills.rpg
	begin("hero")
	app.command("break/open")
	step("attributes")
	app.command("add/strength")
	app.command("apply_stats")
	assert(r.stat("strength")>0)
	step("tracks")
	app.command("hero/tracks")
	step("talents")
	app.command("hero/talents")
	app.command("tree_for/smith")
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
	var a := g.ecology.animals[7]
	assert(a.kind=="wolf")
	for attempt in 30:
		if a.pos.distance_to(g.position)<1.22:break
		var plan:=preload("res://tests/path16.gd").route(g,a.pos)
		if plan.is_empty():break
		var wp:=plan[0] if plan.size()>1 else a.pos
		for tick in 15:
			if a.pos.distance_to(g.position)<1.22 or g.position.distance_to(wp)<0.12:break
			app.controls.drive(g.position.direction_to(wp).rotated(PI/4+app.scene.yaw))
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
	hike(Vector2.ZERO)

func run() -> void:
	app.slot = Main.SaveSlot.new("user://journey15-%08x.json"%randi())
	root.add_child(app)
	app.set_physics_process(false)
	app.command("new")
	app.ui.field.text = "Посвящение"
	assert(app.ui.needs==1 and app.ui.hunting==2)
	app.command("start")
	await process_frame
	app.creator.nickname.text = "Лира"
	app.creator.set_race(&"draconid")
	await process_frame
	app.creator.apply()
	var g := app.game
	assert(g.identity.race=="draconid" and g.identity.hero_name=="Лира" and g.encounter.mode==2 and g.vitals.mode==1)
	intro()
	supplies()
	smith()
	print("Return supplies ",g.inventory)
	await train()
	hunt()
	homestead()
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
	assert(saved.ecology.animals[7].absent>0 and not saved.encounter.loot.sources)
	room("tavern",2.99,2.5)
	room("tavern",0,2.5)
	room("tavern",0,4.89)
	walk(Vector2(-3.5,2))
	walk(Vector2(0,3.73))
	app.back()
	completed("city")
	app._physics_process(0.05)
	var returned := app.slot.read_game()
	assert(returned and not returned.visit and "city" in returned.guide.seen and not app.slot.recovered)
	assert(saved.at_gate() and saved.removed==g.removed)
	hike(Vector2(-127,-1))
	hike(Vector2(-161,-16))
	hike(Vector2(-161,-28.5))
	app.command("hand/pick")
	harvest(saved.nearest(),"moonstone",false)
	assert(saved.inventory.moonstone>=4)
	hike(Vector2(-161,-16))
	assert(app.slot.write(saved)==OK)
	var ruins:=app.slot.read_game()
	assert(ruins and ruins.inventory.moonstone==saved.inventory.moonstone and not app.slot.recovered)
	print("Journey15 · character, intro, gathering, bags, smelting, forging, talents, fight, skinning, city stairs and disk load OK")
	app.queue_free()
	await process_frame
	# Allow the audio thread to retire stopped playback objects.
	await create_timer(.22).timeout
	quit()
