extends SceneTree
const Steps := preload("res://tests/production_steps.gd")
const Main := preload("res://main.gd")

func _initialize() -> void:
	run.call_deferred()

func run() -> void:
	var g := Main.Journey.new("Свет",3,true)
	g.guide.configure(false)
	var r := g.skills.rpg
	assert(r.valid_graph(r.TREE))
	var bad := r.TREE.duplicate(true)
	bad.pack.routes = [["survey"]]
	assert(not r.valid_graph(bad))
	assert(not r.invest("strength"))
	g.skills.award("logging",40)
	g.skills.award("explore",10)
	g.skills.award("building",10)
	assert(not r.invest("survey"))
	assert(r.invest("strength") and not r.invest("aim"))
	assert(r.invest("wind") and r.invest("pack") and r.invest("pack") and not r.invest("pack"))
	assert(r.invest("survey") and g.build_range()>5.5)
	g.apply_stats()
	assert(g.cargo.limit>44000)
	g.vitals.stamina = 25
	assert(g.second_wind() and not g.second_wind() and g.vitals.stamina==55)
	r.reputation("harbour",-4)
	var saved := Main.SaveSlot.serialize(g)
	var copy := Main.SaveSlot.new().decode_text(saved)
	assert(copy and copy.cargo.limit==g.cargo.limit and copy.skills.rpg.standing.harbour==-4 and not copy.second_wind())
	var raw: Dictionary = JSON.parse_string(saved)
	raw.skills.rpg.talents.pack = 3
	assert(not Main.SaveSlot.new().decode_text(JSON.stringify(raw)))
	raw.skills.erase("rpg")
	copy = Main.SaveSlot.new().decode_text(JSON.stringify(raw))
	assert(copy and copy.skills.xp.logging==40 and copy.skills.rpg.experience==0)
	var app := Main.new()
	app.slot = Main.SaveSlot.new("user://rpg-%d.json"%randi())
	root.add_child(app)
	app.start(g)
	app.set_physics_process(false)
	app.command("break/open")
	app.command("hero/talents")
	assert(app.ui.page=="talents")
	app.command("refund")
	assert(r.ranks.is_empty() and r.cooldown>0)
	app.command("rpg/tracks")
	app.command("rpg/stats")
	app.command("rpg/standing")
	app.command("resume")
	g.inventory.wood = 18
	g.inventory.stone = 16
	g.encounter.mode = 1
	g.inventory.ingot = 2
	g.site.add("forge",Vector2(1,1),0)
	assert(not g.begin_order("sword"))
	assert(Steps.craft(g,"axe0")=="" and Steps.craft(g,"pick0")=="")
	var before := g.inventory.duplicate()
	assert(g.craft("sword")!="" and g.begin_order("sword") and not g.begin_order("sword"))
	assert(g.step_order(2)!="" and g.inventory==before)
	g.cancel_order()
	assert(g.step_order(5)!="" and g.begin_order("sword"))
	g.position = Vector2(8,0)
	assert(g.step_order(5)!="" and g.inventory==before)
	DirAccess.remove_absolute(app.slot.path)
	app.queue_free()
	await process_frame
	print("Progression, graph, refunds, UI, legacy, smithing cancellation and revalidation OK")
	quit()
