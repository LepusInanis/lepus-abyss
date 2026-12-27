extends SceneTree
## A returning player with professional XP but no purchased perks yet.
## Feed normal UI commands and touchscreen taps. No mutations after app.start.
const Main := preload("res://main.gd")
var app := Main.new()
var folder := ""
var frame := 0

func _initialize() -> void:
	run.call_deferred()

func capture(n: int) -> void:
	for i in n:
		app._physics_process(.1)
		await process_frame
		if folder:
			await RenderingServer.frame_post_draw
			assert(root.get_texture().get_image().save_jpg(folder.path_join("h%04d.jpg"%frame),.925)==OK)
		frame += 1

func tap(b: Button) -> void:
	assert(b.is_visible_in_tree() and not b.disabled)
	var p := b.get_global_rect().get_center()
	for down in [true,false]:
		var e := InputEventScreenTouch.new()
		e.position = p
		e.pressed = down
		root.push_input(e,true)
		await capture(1)

func run() -> void:
	if DisplayServer.get_name()!="headless" and OS.get_cmdline_user_args(): folder = OS.get_cmdline_user_args()[0]
	VDQuality.simulate_mobile = true
	app.slot = Main.SaveSlot.new("user://hero-film-%d.json"%randi())
	root.add_child(app)
	app.set_physics_process(false)
	var g := Main.Journey.new("Голос моря",3,true)
	g.guide.configure(false)
	g.encounter.mode = 1
	g.vitals.mode = 1
	g.inventory.sword = 1
	assert(g.equip("sword"))
	g.inventory.boots = 1
	assert(not g.cargo.dress("boots",g.inventory,g.workshop.tools))
	g.skills.award("logging",36)
	g.skills.award("craft",60,"smith")
	g.skills.award("fish",55)
	g.skills.award("explore",12)
	g.vitals.stamina = 42
	g.apply_stats()
	var r := g.skills.rpg
	app.start(g)
	await capture(5)
	app.command("break/open")
	await capture(12)
	var ui := app.ui
	await tap(ui.stat_rows.strength.name)
	await tap(ui.stat_rows.strength.plus)
	await capture(16)
	await tap(ui.commit_stats)
	var limit := g.cargo.limit
	assert(r.spent.strength==1)
	await capture(5)
	app.command("hero/tracks")
	await capture(12)
	for id: String in ["angler","smith","gather","adventure"]:
		app.command("track/"+id)
		assert(ui.graph.count==8 and ui.path_id==id)
		await capture(13)
		var key: String = {"angler":"line","smith":"temper","gather":"pack","adventure":"wind"}[id]
		ui.graph.select(ui.graph.indices[key])
		app.command("invest/"+key)
		assert(r.rank(key)==1)
		await capture(8)
		if id=="angler" or id=="smith":
			var perk := "release" if id=="angler" else "flux"
			ui.graph.select(ui.graph.indices[perk])
			await capture(10)
		if id=="adventure":
			var start := g.vitals.stamina
			app.command("wind")
			assert(g.vitals.stamina==start+30)
			await capture(6)
	assert(g.cargo.limit==limit+2000)
	var copy := app.slot.read_game()
	assert(copy and copy.skills.rpg.ranks==r.ranks and copy.skills.rpg.spent==r.spent)
	app.command("hero/stats")
	assert(ui.page=="stats")
	await capture(14)
	print("Hero20 OK · ",frame," frames · saved ",r.ranks," · grams ",limit," → ",g.cargo.limit," stamina ",g.vitals.stamina)
	app.free()
	quit()
