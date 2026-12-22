extends SceneTree
const Main := preload("res://main.gd")
var app := Main.new()
var out: String
func _initialize() -> void:
	run.call_deferred()
func shot(key: String) -> void:
	await process_frame
	await process_frame
	await RenderingServer.frame_post_draw
	assert(root.get_texture().get_image().save_png(out+"/"+key+".png")==OK)
func run() -> void:
	out = OS.get_cmdline_user_args()[0]
	DirAccess.make_dir_recursive_absolute(out)
	VDQuality.simulate_mobile = true
	root.add_child(app)
	app.set_physics_process(false)
	app.settings.quality = 2
	var g := Main.Journey.new("Ступени",3,true)
	g.guide.configure(false)
	g.encounter.mode = 1
	g.clock = 0.48
	g.inventory.wood = 14
	g.inventory.stone = 9
	g.inventory.berry = 7
	g.inventory.sword = 1
	g.assign_slot(0,"sword")
	g.skills.rpg.earn("smith",24)
	g.skills.rpg.earn("gather",13)
	g.skills.rpg.invest("pack")
	g.skills.rpg.earn("builder",25)
	g.encounter.loot.drop(Vector2(1.8,-1.0),{"wood":4})
	app.start(g)
	app.scene.update_view(0,false)
	app.refresh_hud()
	await shot("field")
	app.command("pack")
	await shot("bag")
	app.command("cell/bag.field:0")
	await shot("detail")
	app.command("resume")
	app.command("break/open")
	await shot("overview")
	app.command("hero/tracks")
	await shot("tracks")
	app.command("hero/talents")
	app.ui.graph.select(app.ui.graph.ids.find("survey"))
	await shot("graph")
	app.command("resume")
	app.command("journal")
	await shot("journal")
	app.command("station/forge")
	await shot("forge")
	app.free()
	quit()
