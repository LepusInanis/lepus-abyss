extends SceneTree
## Final-pack stress test, wall time. Use ONLY in an isolated user directory.
## Load a fresh copy of the pre-felling fixture after each round. No fixed FPS,
## no scripted calls to advance the game clock, no injection of loot.
const Main := preload("res://main.gd")
var app := Main.new()
var begun := 0
var passes := 0
var rounds := 0
var panels := 0
var swaps := 0

func _initialize() -> void:
	run.call_deferred()

func elapsed() -> int:
	return Time.get_ticks_msec()-begun

func sample() -> void:
	var row := app.history.process_memory()
	row.merge({"sec":elapsed()/1000.0,"approaches":passes,"rounds":rounds,"screens":panels,"swaps":swaps,
		"auto":app.history.autosaves,"nodes":get_node_count(),"resources":Performance.get_monitor(Performance.OBJECT_RESOURCE_COUNT),
		"objects":Performance.get_monitor(Performance.OBJECT_COUNT),"orphans":Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT),
		"static":OS.get_static_memory_usage(),"gpu":RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_VIDEO_MEM_USED),
		"style":app.scene.active_style(),"hour":int(app.game.clock*24),"scale":root.scaling_3d_scale,"msaa":root.msaa_3d})
	print("ROUND ",JSON.stringify(row))

func run() -> void:
	var args := OS.get_cmdline_user_args()
	var duration := maxi(1,int(args[0]) if args else 1805)*1000
	VDQuality.simulate_mobile = true
	root.add_child(app)
	app.slot = Main.SaveSlot.new("user://approach18.json")
	app.settings.quality = 3
	app.settings.style_mode = 2
	app.settings.cap = 30
	app.settings.apply(root,Callable(),true)
	var original := Main.Journey.new("Посвящение",3,true)
	original.position = Vector2(-3.38,1)
	original.clock = .91
	original.guide.configure(false)
	original.encounter.mode = 0
	original.vitals.mode = 0
	original.workshop.tools.axe = {"grade":0,"left":40}
	var equipped := original.equip("axe")
	assert(equipped)
	var snapshot := Main.SaveSlot.serialize(original)
	print("BEGIN_APPROACH ",ProjectSettings.get_setting("application/config/version"))
	begun = Time.get_ticks_msec()
	while elapsed()<duration:
		var g := app.slot.decode_text(snapshot)
		assert(g and g.nearest()=="oak")
		app.start(g)
		await process_frame
		await process_frame
		assert(app.screen=="play" and app.scene.detail_tier==3)
		await physics_frame
		for hit in 4:
			while g.recovery>0:
				await physics_frame
			app.command("collect")
			assert(app.pending_strike)
			if hit==3:
				app.auto_time=29.999
			while app.pending_strike:
				await physics_frame
		assert(g.encounter.loot.sources.size()==1 and not g.inventory.wood)
		var bundle: WeakRef = weakref(app.scene.bundles["1"])
		for i in 12:
			var at := elapsed()
			var direction := Vector2.RIGHT.rotated(PI/4+app.scene.yaw)
			app.controls.drive(direction)
			while g.position.x< -1.15:
				await physics_frame
				assert(elapsed()-at<30000)
			app.refresh_hud()
			assert(not g.drop_near() and not app.ui.source_id)
			if i in [1,4]:
				var hand := g.hand
				app.command("hand/axe")
				assert(g.hand!=hand)
				swaps += 1
			app.controls.drive(-direction)
			while g.position.x> -4.04:
				await physics_frame
				assert(elapsed()-at<45000)
			app.controls.reset()
			app.refresh_hud()
			assert(g.drop_near()=="1" and not app.ui.nearby.disabled and app.ui.source_id=="1")
			assert(g.inventory.wood==0 and g.encounter.loot.sources["1"].items.wood==4)
			passes+=1
			await process_frame
			if i in [2,6]:
				app.command("pack" if i==2 else "break/open")
				assert(app.screen==("cargo" if i==2 else "break"))
				await process_frame
				app.back()
				assert(app.screen=="play")
				panels+=1
			if elapsed()>=duration:
				break
		app.refresh_hud()
		app.command("nearby")
		assert(app.screen=="loot")
		app.command("take/all")
		await process_frame
		await process_frame
		assert(not bundle.get_ref() and g.inventory.wood==4 and g.encounter.loot.sources.is_empty())
		var restored := app.slot.read_game()
		assert(restored and not app.slot.recovered and restored.inventory.wood==4 and not restored.encounter.loot.sources)
		rounds+=1
		sample()
	print("APPROACH18_OK ",elapsed(),"ms")
	app.free()
	await create_timer(.45).timeout
	quit()
