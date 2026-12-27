extends SceneTree
## Exercise real controls, costs and derived values. Pass an output directory
## after -- on a rendered build for reproducible before/after captures.
const Main := preload("res://main.gd")
var app := Main.new()

func _initialize() -> void:
	run.call_deferred()

func capture(key: String) -> void:
	await process_frame
	if not OS.get_cmdline_user_args():
		return
	await process_frame
	await RenderingServer.frame_post_draw
	var target := OS.get_cmdline_user_args()[0].path_join("hero16-"+key+".png")
	assert(root.get_texture().get_image().save_png(target)==OK)

func tap(button: Button) -> void:
	assert(not button.disabled)
	for state in [true,false]:
		var e := InputEventScreenTouch.new()
		e.pressed = state
		e.position = button.get_global_rect().get_center()
		root.push_input(e,true)

func exercise_grid() -> void:
	var g := Main.Journey.new("Междурядье",3,true)
	g.position = Vector2.ZERO
	var r := g.skills.rpg
	for at: Vector2 in [Vector2.ZERO,Vector2.UP,Vector2.RIGHT,Vector2.ONE]:
		g.garden.till(at,0)
	g.farm("water","")
	assert(g.garden.plots[0].water==1.0 and g.garden.plots[1].water==0.4)
	g.garden.plots[0].water = 0.4
	g.skills.award("farm",r.threshold(2,"farmer")-r.tracks.farmer)
	assert(not r.invest("irrigate") and r.invest("soil") and r.invest("irrigate"))
	g.farm("water","")
	assert(g.garden.plots[1].water==1.0 and g.garden.plots[2].water==1.0 and g.garden.plots[3].water==0.4)
	r.earn("nature",r.threshold(1,"nature"))
	var before := r.range_bonus()
	assert(r.invest("watch") and is_equal_approx(r.range_bonus()-before,3.0))
	assert(not r.assign({"mind":1,"aim":99}) and r.spent.is_empty())
	for id: String in r.STATS:
		assert(r.total(id)==10+r.training(id) and r.preview(id,0)!=r.preview(id,1))
	assert(r.valid_graph(r.TREE))
	for id: String in r.SOURCES:
		var count := 0
		for t: Dictionary in r.TREE.values():
			if t.track==id:
				count += 1
		assert(count==40,id)

func run() -> void:
	exercise_grid()
	VDQuality.simulate_mobile = true
	root.add_child(app)
	app.slot = Main.SaveSlot.new("user://hero16-%d.json"%randi())
	app.set_physics_process(false)
	var g := Main.Journey.new("Тихая долина",3,true)
	g.guide.configure(false)
	g.encounter.mode = 1
	g.vitals.mode = 1
	g.clock = 0.48
	g.inventory.sword = 1
	assert(g.equip("sword"))
	for item: String in ["boots","armor.bracers","bag.pouch"]:
		g.inventory[item] = 1
		assert(g.cargo.dress(item,g.inventory,g.workshop.tools)=="")
	g.meals = 1
	g.skills.award("logging",36)
	g.skills.award("mining",11)
	g.skills.award("craft",24,"smith")
	g.skills.award("farm",13)
	var r := g.skills.rpg
	# Keep training for strength below 120 so the +1 comparison remains
	# exactly 42.00 -> 43.71 kg. Earn the rest outside the strength paths.
	g.skills.award("logging",r.threshold(1,"gather")-r.tracks.gather)
	g.skills.award("craft",r.threshold(1)-r.experience,"smith")
	assert(r.available()==1 and r.training("strength")==0)
	assert(r.invest("pack"))
	g.apply_stats()
	assert(r.total("agility")==11 and r.total("endurance")==11)
	app.start(g)
	app.command("break/open")
	await process_frame
	root.content_scale_size = Vector2i.ZERO
	for size: Vector2i in [Vector2i(1440,648),Vector2i(1152,864),Vector2i(1152,648)]:
		root.size = size
		await process_frame
		var actor := app.ui.panel.find_child("DressedHero",true,false) as Main.Interface.HeroModel
		assert(actor.rig.item==g.hand and actor.rig.worn==g.cargo.worn)
		assert(app.ui.frame.get_global_rect().encloses(app.ui.panel.get_global_rect()))
		var original := actor.yaw
		var finger := InputEventScreenTouch.new()
		finger.position = actor.get_global_rect().get_center()
		finger.pressed = true
		root.push_input(finger,true)
		var drag := InputEventScreenDrag.new()
		drag.relative = Vector2(17,0)
		drag.position = finger.position+drag.relative
		root.push_input(drag,true)
		finger.pressed = false
		root.push_input(finger,true)
		assert(actor.yaw>original and r.spent.is_empty())
		actor.yaw = original
		actor.refresh()
		for id: String in r.STATS:
			tap(app.ui.stat_rows[id].name)
			assert(app.ui.focused_stat==id and app.ui.stat_help.visible and r.spent.is_empty())
			tap(app.ui.stat_rows[id].name)
			assert(not app.ui.stat_help)
		tap(app.ui.stat_rows.strength.plus)
		assert(app.ui.draft_cost()==1 and g.cargo.limit==42000)
		tap(app.ui.stat_rows.strength.minus)
		assert(not app.ui.draft_cost())
		tap(app.ui.stat_rows.aim.plus)
		tap(app.ui.reset_stats)
		assert(not app.ui.draft_cost() and r.spent.is_empty())
	tap(app.ui.stat_rows.strength.plus)
	assert("42,00" in app.ui.stat_note.text and "43,71" in app.ui.stat_note.text)
	await capture("overview")
	tap(app.ui.commit_stats)
	assert(r.spent.strength==1 and g.cargo.limit==43714)
	var copy := app.slot.read_game()
	assert(copy and copy.skills.rpg.spent==r.spent and copy.cargo.limit==43714)
	assert(copy.skills.rpg.total("endurance")==11 and copy.skills.rpg.total("agility")==11)
	app.command("hero/tracks")
	app.command("track/gather")
	assert(app.ui.path_id=="gather")
	await capture("tracks")
	app.command("tree_for/gather")
	assert(app.ui.page=="talents" and app.ui.talent_id=="pack")
	for id: String in r.SOURCES:
		app.command("hero/tracks")
		app.command("track/"+id)
		assert(app.ui.path_id==id)
		app.command("tree_for/"+id)
		assert(app.ui.page=="talents" and r.TREE[app.ui.talent_id].track==id)
		await process_frame
	app.command("hero/gear")
	assert(app.ui.page=="gear")
	g.encounter.mode = 0
	app.command("hero/tracks")
	app.command("track/hunt")
	assert(app.ui.path_id=="gather")
	app.command("hero/talents")
	assert("carve" not in app.ui.graph.ids and "parry" not in app.ui.graph.ids)
	DirAccess.remove_absolute(app.slot.path)
	app.free()
	print("Hero16 OK · three aspect ratios, drag, draft/undo/apply, save, development, gear, irrigation and observation")
	quit()
