extends SceneTree
## Real time. Only in a disposable profile. Two unmodified play paths followed
## by one-factor probes. Press the same menu commands as the phone UI.
const Main := preload("res://main.gd")
var app := Main.new()

func _initialize() -> void:
	run.call_deferred()

func choose(mode: String) -> void:
	app.command("settings")
	app.command("diagnose")
	app.command("log/probes")
	assert(app.screen=="probes")
	app.command("probe/"+mode)
	assert(app.sound.probe==mode and app.ui.probe==mode)
	app.back()
	app.back()
	app.back()
	assert(app.screen=="home")

func trial(mode: String, guide: bool, move: bool, duration: int) -> void:
	choose(mode)
	var g := Main.Journey.new("Облако 0",3,true)
	g.guide.configure(guide)
	g.encounter.mode=0
	g.vitals.mode=0
	var start := g.position
	app.slot=Main.SaveSlot.new("user://entry19.json")
	assert(app.slot.write(g)==OK)
	if not guide:
		g=app.slot.read_game()
		assert(g)
	var n := app.history.seq
	app.start(g)
	var origin := Time.get_ticks_msec()
	var pressed_ms := -1
	var finished := false
	assert(app.scene.wildlife.pin_lod==(mode=="lod"))
	while Time.get_ticks_msec()-origin<duration:
		var t := Time.get_ticks_msec()-origin
		if t>600 and guide and move and g.guide.explaining:
			app.command("lesson/go")
		# The first render may take longer than the entire old 900–1550 ms
		# window on software GL. Measure the hold from the actual press so a
		# single slow frame cannot dispatch down and up in the same iteration.
		if t>900 and move and pressed_ms<0:
			app.controls.drive(Vector2.RIGHT)
			pressed_ms=t
		elif pressed_ms>=0 and t-pressed_ms>=650 and not finished:
			app.controls.reset()
			finished=true
		if mode=="silent":
			assert(not app.sound.score.playing and not app.sound.cue("step"))
		if mode=="no_music":
			assert(not app.sound.score.playing)
		if mode=="labels":
			assert(not app.ui.use.visible and not app.ui.nearby.visible)
		if mode=="crown":
			assert(not app.scene.masked)
		if mode in ["silent","no_beds"] or (mode=="delay" and t<5600):
			assert(not app.sound.beds[0].playing)
		await process_frame
	var distance:=start.distance_to(g.position)
	if (distance>0.1)!=move or (move and not finished):
		printerr("Entry trial failed ",mode," move=",move," pressed=",pressed_ms," distance=",distance," screen=",app.screen)
		quit(1)
		await process_frame
		return
	var records: Array=app.history.report().active.records.filter(func(r:Dictionary)->bool:return r.seq>n)
	var starts:=records.filter(func(r:Dictionary)->bool:return r.event=="ambient_start")
	if mode not in ["silent","no_beds"]:
		assert(starts and starts[0].data.clip=="wind" and app.sound.beds[0].playing)
		if mode=="delay":
			assert(starts[0].ms-origin>=6000)
	else:
		assert(not starts)
	if mode=="minimal":
		assert(not records.any(func(r:Dictionary)->bool:return r.event=="sample"))
	assert(records.any(func(r:Dictionary)->bool:return r.event=="first_seconds" and r.data.elapsed>=3900))
	assert(app.game.encounter.loot.sources.is_empty())
	print("ENTRY19 ",mode," tutorial=",guide," moving=",move," ms=",Time.get_ticks_msec()-origin,
		" ambient=",starts[0].data.clip if starts else "-"," start_ms=",starts[0].ms-origin if starts else -1,
		" press_ms=",pressed_ms," distance=",distance," fps=",Engine.get_frames_per_second()," detail=",app.scene.terrain.detailed)
	app.controls.reset()
	app.show_home()
	await process_frame
	# The normal mixer deliberately fades a bed out across several menu
	# frames. Do not let a previous trial provide the next trial's wind.
	while app.sound.game or app.sound.beds[0].stream or app.sound.beds[1].stream:
		await process_frame
	await process_frame

func run() -> void:
	VDQuality.simulate_mobile=true
	var cfg:=Main.Settings.new()
	cfg.detailed=false
	cfg.quality=0
	cfg.cap=30
	assert(cfg.write()==OK)
	root.add_child(app)
	app.guard.tracking=true
	app.guard.foreground(true,app.settings)
	assert(app.guard.begin(app.settings))
	while not app.sound.score.playing or app.sound.score_gain<0.28:
		await process_frame
	await trial("normal",false,false,5500)
	await trial("normal",true,true,5500)
	for m: String in app.ui.CHECKS:
		if m=="normal":
			continue
		await trial(m,true,true,11200 if m=="delay" else 5300)
	await trial("normal",true,false,5500)
	await trial("normal",false,true,5500)
	assert(app.settings.volume==cfg.volume and app.settings.mix==cfg.mix)
	app.free()
	await create_timer(0.3).timeout
	print("Entry19 complete")
	quit()
