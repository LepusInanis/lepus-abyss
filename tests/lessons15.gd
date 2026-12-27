extends SceneTree
## Complement journey15. Focused fixtures set supplies, shoreline and time for repeatability.
const Main := preload("res://main.gd")
const Steps := preload("res://tests/production_steps.gd")
const Guide := preload("res://modules/game/guide.gd")
const Save := Main.SaveSlot
var app := Main.new()
var g := Main.Journey.new("Поля",3,true)

func _initialize() -> void:
	run.call_deferred()

func check_step(id: String) -> void:
	assert(g.guide.active and not g.guide.explaining and g.guide.step==id,id+" got "+g.guide.step+" in "+app.screen)

func done(id: String) -> void:
	assert(not g.guide.active and id in g.guide.seen and not id in g.guide.skipped,id+" at "+g.guide.step)
	print("Completed ",id)

func start_lesson(id: String) -> void:
	assert(app.screen=="play",id+" starts from "+app.screen)
	app.command("lesson/start")
	app.command("lesson/select/"+id)
	app.command("lesson/restart/"+id)
	check_step(Guide.MODULES[id][0])

func cell(key: String) -> void:
	for slot: String in g.cargo.cells:
		if g.cargo.cells[slot][0]==key:
			app.command("cell/"+slot)
			return
	assert(false,key)

func run() -> void:
	app.slot = Save.new("user://lessons15.json")
	root.add_child(app)
	app.set_physics_process(false)
	g.guide.configure(true)
	g.inventory.wood = 23
	g.inventory.stone = 6
	g.vitals.mode = 1
	for key: String in ["hoe","rod","axe"]:
		assert(Steps.craft(g,key+"0")=="")
	app.start(g)
	await journal()
	# Modal choices must not block the next allowed action.
	start_lesson("hud")
	app.command("break/open")
	check_step("camera")
	app.command("resume")
	app.command("view")
	app.command("turn_right")
	app.command("reset_view")
	app.command("resume")
	app.command("pack")
	assert(app.screen=="cargo")
	app.command("back")
	app.command("pause")
	check_step("save")
	app.slot.unsupported = true
	app.command("save")
	check_step("save")
	app.slot.unsupported = false
	app.command("save")
	done("hud")
	assert("hud" in app.slot.read_game().guide.seen)
	app.command("resume")
	start_lesson("layout")
	app.command("pause")
	app.command("settings")
	app.command("arrange")
	app.command("hud/save")
	done("layout")
	app.back()
	app.back()
	start_lesson("bar")
	app.command("pack")
	cell("axe")
	app.command("quick_pin")
	check_step("slot")
	app.command("assign/4")
	assert(g.hotbar[4]=="axe")
	app.command("resume")
	app.command("hand/axe")
	app.command("hand/axe")
	done("bar")
	g.workshop.wear("axe")
	start_lesson("repair")
	app.command("pack")
	cell("axe")
	app.command("inspect")
	app.command("repair/axe")
	done("repair")
	app.back()
	start_lesson("loot")
	g.encounter.loot.drop(g.position,{"stone":2})
	app.refresh_hud()
	app.command("nearby")
	app.command("take/one")
	done("loot")
	assert(g.stock(app.ui.loot_id).stone==1)
	app.command("take/all")
	if app.screen=="loot":
		app.back()
	start_lesson("building")
	app.command("build")
	app.command("pick/bench")
	app.command("preview")
	app.command("rotate")
	app.cursor = Vector2(0,-1)
	app.command("confirm")
	app._physics_process(.42)
	check_step("another")
	app.command("cancel")
	done("building")
	start_lesson("bench")
	app.command("nearby")
	app.command("pick/board")
	app.command("craft")
	Steps.drive(app)
	done("bench")
	app.back()
	g.position = Vector2(1,0)
	assert(g.garden.soil(g.island,g.site,g.position))
	start_lesson("farm")
	app.command("hand/hoe")
	app.command("collect")
	check_step("seed")
	app.command("seed")
	app.command("collect")
	app.command("collect")
	check_step("harvest")
	for i in 180:
		g.garden.advance(1,0.5,g.island)
		if g.garden.plots[0].water<0.25 and g.plot_action()=="water":
			app.command("collect")
	app.command("collect")
	done("farm")
	var shore := false
	for x in range(-16,17):
		for z in range(-16,17):
			g.position = Vector2(x,z)
			if g.island.clear_at(g.position,0.29) and g.line.near_water(g.island,g.position) and g.drink():
				shore = true
				break
		if shore:
			break
	assert(shore)
	start_lesson("survival")
	app.command("break/open")
	app.command("break/water")
	app.command("break/open")
	app.command("break/rest")
	app._physics_process(2.6)
	done("survival")
	start_lesson("fish")
	app.command("hand/rod")
	# A plain hook can be ignored even under tuition. Keep the same rod and
	# coast, and require the actual landed catch before starting the soup.
	var fish:=""
	for attempt in 12:
		app.command("collect")
		app.command("cast/plain")
		assert(app.screen=="aiming")
		app.command("send_line")
		assert(app.screen=="fish")
		check_step("hooked")
		for i in 1500:
			if app.screen!="fish":
				break
			if g.line.phase=="bite":
				app.command("set_hook")
				check_step("catch")
			if g.line.phase=="landed":
				fish=g.line.fish
				app.command("keep_fish")
				break
			app.ui.reeling = g.line.tension<g.line.target
			app._physics_process(1.0/60)
		if fish:
			print("Teaching shore · ",fish," after ",attempt+1," plain casts")
			break
		assert(app.screen=="play")
	assert(not fish.is_empty() and g.inventory.get(fish,0)>0)
	done("fish")
	g.position = Vector2(1,1)
	g.site.add("fire",Vector2(1,2),0)
	assert(not g.tend("fuel") and not g.tend("light"))
	start_lesson("cook")
	app.command("nearby")
	app.command("fire/cook")
	app.command("pick/soup_"+fish)
	app.command("craft")
	Steps.drive(app)
	done("cook")
	app.back()
	start_lesson("wild")
	for a in g.ecology.animals:
		if not a.fish:
			g.position = a.pos+Vector2.ONE
			app.scene.update_view(0,false)
			app.observe_wildlife()
			app.refresh_hud()
			if not g.guide.active:
				break
	done("wild")
	start_lesson("bestiary")
	app.command("journal")
	app.command("help")
	app.command("article/animal/unknown")
	check_step("notes")
	app.command("article/animal/"+g.observed[0])
	done("bestiary")
	app.back()
	app.back()
	assert(g.guide.bookmarks.intro=="move")
	print("Journal, saves, HUD, equipment, building, fishing, agriculture and field notes OK")
	app.queue_free()
	await process_frame
	# Allow the audio thread to retire stopped playback objects.
	await create_timer(.22).timeout
	quit()

func swipe_list(list_name: String) -> void:
	await process_frame
	await process_frame
	var area := app.ui.frame.find_child(list_name,true,false) as ScrollContainer
	var chapter := app.ui.chapter_id
	var finger := InputEventScreenTouch.new()
	finger.position = area.get_global_rect().position+Vector2(96,302)
	finger.pressed = true
	root.push_input(finger,true)
	var motion := InputEventScreenDrag.new()
	motion.relative = Vector2(0,-120)
	motion.position = finger.position+motion.relative
	root.push_input(motion,true)
	var release := InputEventScreenTouch.new()
	release.position = motion.position
	release.pressed = false
	root.push_input(release,true)
	assert(app.ui.chapter_id==chapter and app.screen=="lesson")
	assert(area.scroll_vertical>=100,list_name+" swipe "+str(area.scroll_vertical))

func journal() -> void:
	assert(Guide.MODULES.size()==Guide.CHAPTERS.size())
	app.command("lesson/start")
	await swipe_list("Lessons")
	app.command("lesson/keys/0")
	await swipe_list("Controls")
	app.back()
	root.content_scale_size = Vector2i.ZERO
	for size: Vector2i in [Vector2i(1152,648),Vector2i(1440,648),Vector2i(1152,864)]:
		root.size = size
		await process_frame
		for id: String in Guide.CHAPTERS:
			app.command("lesson/select/"+id)
			var brief := app.ui.frame.find_child("Brief",true,false) as Label
			assert(brief.get_line_count()<=4 and brief.get_line_height()*brief.get_line_count()<=brief.size.y,id+" brief clipped "+str([brief.get_line_count(),brief.get_line_height(),brief.size]))
			for i in Guide.MODULES[id].size():
				var tip := app.ui.preview_step
				assert(tip.get_line_count()<=3 and tip.get_line_height()*tip.get_line_count()<=tip.size.y,tip.text)
				assert(app.ui.frame.get_global_rect().encloses(tip.get_global_rect()))
				app.command("lesson/next")
		for i in app.ui.CONTROLS.size():
			app.command("lesson/keys/"+str(i))
			assert(app.ui.showing_controls)
			var scroll := app.ui.frame.find_child("Controls",true,false) as ScrollContainer
			assert(app.ui.frame.get_global_rect().encloses(scroll.get_global_rect()))
			for row: Panel in scroll.get_child(0).get_children():
				var body := row.get_child(-1) as Label
				assert(body.get_line_count()<=3 and body.get_line_count()*body.get_line_height()<=body.size.y,body.text)
		app.back()
		assert(app.screen=="lesson" and not app.ui.showing_controls)
		assert(g.guide.step=="move" and not g.guide.seen)
		await process_frame
	app.command("lesson/restart/skin")
	assert(app.screen=="lesson" and g.guide.step=="move")
	app.command("lesson/restart/hero")
	app.command("break/open")
	app.command("resume")
	check_step("attributes")
	start_lesson("fish")
	var saved := app.slot.read_game()
	assert(saved.guide.bookmarks.hero=="attributes" and saved.guide.bookmarks.intro=="move")
	var d: Dictionary = JSON.parse_string(Save.serialize(saved))
	d.lessons.marks.hero = "chop"
	assert(not app.slot.decode_text(JSON.stringify(d)))
	d.erase("lessons")
	d.guide = [true,true,"chop",1.0,true,[]]
	var old := app.slot.decode_text(JSON.stringify(d))
	assert(old and old.guide.step=="chop" and not old.guide.explaining)
	app.command("lesson/start")
	app.command("lesson/begin/hero")
	check_step("attributes")
	app.command("lesson/start")
	app.command("lesson/skip")
	check_step("tracks")
	assert("hero" in app.slot.read_game().guide.skipped)
	app.command("lesson/start")
	app.command("lesson/end")
	assert(not g.guide.active)
	app.command("lesson/start")
	app.command("lesson/continue")
	check_step("tracks")
	start_lesson("hero")
	assert("hero" not in g.guide.skipped)
