extends SceneTree
## Revisit the same exterior, counters and cold departure after a frame fence.
## Fast-forward an empty shop without modifying its stock, purse or job journal.
## No player movement timings in this probe. For those use soak17 and adventure22.
const Main := preload("res://main.gd")
const Jobs := preload("res://modules/game/commissions.gd")
var app := Main.new()
var g := Main.Journey.new("Проверка бухты",4,true)
var retired: Array[WeakRef] = []
var prev_turn := 0
var prev_batch := 0

func _initialize() -> void:
	run.call_deferred()

func visit(at: Vector2) -> void:
	g.position = at
	g.town.align(at)
	g.island.stream_around(at)
	app.scene.update_view(.0,false)
	app.refresh_hud()
	for i in 2: await process_frame
	if DisplayServer.get_name()!="headless": await RenderingServer.frame_post_draw
	for ref in retired:
		if ref.get_ref():
			var pool:=app.scene.residents.standby
			assert(app.scene.port and pool.size()<=4 and ref.get_ref() in pool.values())
			assert(not ref.get_ref().visible and not ref.get_ref().can_process())
	if not app.scene.port:assert(not app.scene.residents.standby)
	retired.clear()

func measure(lap:int,station:String) -> void:
	var s := app.scene
	var record := {"lap":lap,"station":station,"nodes":get_node_count(),
		"orphans":Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT),
		"resources":Performance.get_monitor(Performance.OBJECT_RESOURCE_COUNT),
		"static":OS.get_static_memory_usage(),
		"gpu":RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_VIDEO_MEM_USED),
		"actors":s.residents.actors.size(),"chunks":s.chunks.size(),
		"models":s.models.size(),"audio":app.sound.get_child_count(),
		"signals":app.ui.command.get_connections().size(),
		"smith":g.market.stalls.smith.turn,"jobs":g.contracts.batch}
	assert(record.orphans==0 and record.signals==1)
	print("WHARF22 ",JSON.stringify(record))

func run() -> void:
	VDQuality.simulate_mobile = true
	root.add_child(app)
	app.set_physics_process(false)
	app.settings.activate(3)
	app.slot = Main.SaveSlot.new("user://wharf22.json")
	g.guide.configure(false)
	assert(g.origin.begin(g,"haven"))
	app.start(g)
	for lap in 4:
		for who:String in ["warden","smith","pilot","tailor"]:
			var room:String = Jobs.ROOMS[who]
			var point:Vector3 = g.town.transforms[room]*g.town.views[room].portals[0].exit
			var centre:Vector2 = Jobs.Land.CITY
			await visit(centre+Vector2(point.x,point.z))
			var port := app.scene.port
			assert(port and not port.active and port.close_home and not app.scene.residents.actors)
			var count:=0
			for kit:Dictionary in port.kits.values():
				if kit.outside!=kit.distant:
					assert(kit.outside.visible and not kit.distant.visible)
					count+=1
					retired.append(weakref(kit.outside))
			assert(count==1)
			measure(lap,room+"-door")
			var approach:Vector2={"pilot":Vector2(0,1.65),"tailor":Vector2(0,1.75),"warden":Vector2(.84,-.25),"smith":Vector2(.62,1.96)}[who]
			point=g.town.transforms[room]*Vector3(approach.x,0,approach.y)
			await visit(centre+Vector2(point.x,point.z))
			assert(port.active==room and not port.close_home and not port.kits[room].outside.visible)
			assert(app.scene.residents.actors.keys()==[who])
			retired.append(weakref(app.scene.residents.actors[who]))
			app.command("nearby")
			assert(app.screen=="orders")
			if who!="warden":
				app.command("counter")
				assert(app.screen=="shop")
			await process_frame
			app.command("back")
			assert(app.screen=="play")
			await process_frame
			measure(lap,room)
		retired.append(weakref(app.scene.port))
		await visit(Vector2.ZERO)
		assert(not app.scene.port and not app.scene.residents.actors)
		g.market.advance(520.)
		g.contracts.advance(g,520.)
		assert(g.market.stalls.smith.turn>prev_turn and g.contracts.batch>prev_batch)
		prev_turn = g.market.stalls.smith.turn
		prev_batch = g.contracts.batch
		measure(lap,"offsite")
	app.free()
	await process_frame
	print("WHARF22 OK")
	quit()
