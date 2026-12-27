extends SceneTree
const Main := preload("res://main.gd")
const Book := preload("res://modules/game/encyclopedia.gd")

func _initialize() -> void:
	run.call_deferred()

func run() -> void:
	var g := Main.Journey.new("Гавань",3,true)
	g.guide.configure(false)
	var region := g.regions
	var target: Vector2 = g.island.objects[g.nearest()].at
	region.zones.append({"bounds":Rect2(target-Vector2.ONE*0.1,Vector2.ONE*0.2),"denied":["gather","fish"],
		"exceptions":[{"bounds":Rect2(target-Vector2.ONE,Vector2.ONE*2),"action":"fish"}]})
	assert(g.gather()=="" and g.reason and g.inventory.wood==0)
	assert(region.allowed("fish",target) and region.allowed("trade",target))
	region.stations.append({"kind":"bench","at":target,"radius":3.0,"floor":0})
	assert(not g.station_ready("bench") and not region.at_station("bench",target,1))
	assert(g.craft_problem("board")==g.Yard.DENIED)
	assert(region.reserve("island","event1","deer","albino","normal","rare"))
	assert(not Book.new(g).entries.has("animal/deer"))
	g.discover("deer","rumour",Vector2(21,21))
	assert(Book.new(g).entries["animal/deer"].map==0)
	g.discover("deer","seen",Vector2(-25,-25))
	var copy := Main.SaveSlot.new().decode_text(Main.SaveSlot.serialize(g))
	assert(copy and not copy.regions.reserve("island","event1","deer","albino","normal","rare"))
	assert(Book.new(copy).entries["animal/deer"].map==1 and copy.skills.rpg.tracks.nature==g.skills.rpg.tracks.nature and copy.skills.rpg.tracks.nature>0)
	var app := Main.new()
	root.add_child(app)
	app.set_physics_process(false)
	app.settings.views = Main.Settings.new().views
	app.settings.detailed = true
	for quality in 4:
		app.settings.quality = quality
		app.start(g)
		var s := app.scene
		for style in 2:
			s.style_mode = style
			s.lighting()
			var palette := VDStyle.look_light(&"B",float(style),smoothstep(0.20,0.31,absf(g.clock-0.5)))
			assert(s.sky.background_color.is_equal_approx(VDStyle.lc(palette.bg)))
			assert(not s.sky.adjustment_enabled)
			s.budget_lights()
			var snapshot := app.guard.snapshot(app.settings,"test",s)
			assert(snapshot.active_lights<=snapshot.light_budget and snapshot.style==["B","C"][style])
		await process_frame
	var world := app.scene
	world.style_mode = 2
	g.clock = 0.04
	assert(world.active_style()=="C")
	app.command("view")
	app.command("turn_right")
	app.command("higher")
	assert(app.screen=="view" and world.yaw>0 and world.profile.y>40)
	var outdoor := world.profile
	g.site.add("roof",Vector2.ZERO,0)
	g.site.add("forge",Vector2(1,1),0)
	world.update_view(0.1,false)
	assert(world.indoor and world.occlusion.inside and world.profile!=outdoor and world.pigments)
	world.zoom = 8
	g.position = Vector2(3,0)
	world.update_view(0.1,false)
	assert(not world.indoor and world.profile==outdoor)
	assert(world.focus.x>0 and world.focus.x<3)
	app.queue_free()
	await process_frame
	print("Regions, discoveries, C01, camera, indoor and eight style budgets OK")
	quit()
