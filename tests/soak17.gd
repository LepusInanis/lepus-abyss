extends SceneTree
## Wall-clock session, no fixed FPS, skips or teleports. Use an isolated profile.
## Pass -- <seconds> [west] [ultra] after --script tests/soak17.gd.
const Main := preload("res://main.gd")
const Paths := preload("res://tests/path16.gd")
var app := Main.new()
var start := 0
var peak_cells := 0
var saves := 0
var visits := 0
var panels := 0
var travelled := 0.0
var nights := 0
var legs := 0

func _initialize() -> void:
	run.call_deferred()

func sample() -> void:
	var g := app.game
	var s := app.scene
	var row := {"sec": (Time.get_ticks_msec()-start)/1000.0, "meters":roundi(travelled), "legs":legs,
		"west":visits,"nights":nights,"ui":panels,"saves":saves, "x":roundi(g.position.x), "clock":snappedf(g.clock,0.01),
		"chunks":s.chunks.size(), "cells_max":peak_cells, "models":s.models.size(), "actors":s.wildlife.actors.size(),
		"nodes":get_node_count(), "orphans":Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT),
		"objects":Performance.get_monitor(Performance.OBJECT_COUNT), "resources":Performance.get_monitor(Performance.OBJECT_RESOURCE_COUNT),
		"static":OS.get_static_memory_usage(),"gpu":RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_VIDEO_MEM_USED),
		"tweens":get_processed_tweens().size(), "signal_links":app.ui.command.get_connections().size(),
		"fps":Engine.get_frames_per_second()}
	if "stalls" in g.market:
		row.supply = g.market.stalls.smith.turn
		row.edition = g.contracts.batch
		row.staff = s.residents.actors.size()
		row.drop_meshes = s.drop_meshes.size()
	if "sound" in app:
		row.audio = app.sound.get_child_count()
		row.theme = app.sound.theme
		row.cooldowns = app.sound.timers.size()
	if FileAccess.file_exists("/proc/self/status"):
		var fd := FileAccess.open("/proc/self/status",FileAccess.READ)
		if fd:
			for i in 52:
				var line := fd.get_line()
				if line.begins_with("VmRSS:"):
					row.rss_kib = line.to_int()
				elif line.begins_with("RssAnon:"):
					row.anon_kib = line.to_int()
				elif line.begins_with("RssFile:"):
					row.file_kib = line.to_int()
				elif line.begins_with("RssShmem:"):
					row.shared_kib = line.to_int()
					break
	print("SAMPLE ",JSON.stringify(row))

func run() -> void:
	var args := OS.get_cmdline_user_args()
	var duration := int(args[0]) if args else 1800
	var west := "west" in args
	VDQuality.simulate_mobile = true
	print("SOAK ",ProjectSettings.get_setting("application/config/version")," ",args," ",Time.get_datetime_string_from_system(true))
	app.slot = Main.SaveSlot.new("user://soak17.json")
	root.add_child(app)
	app.settings.quality = 3 if "ultra" in args else 1
	app.settings.style_mode = 2
	app.settings.cap = 30
	app.settings.apply(root,Callable(),true)
	var g := Main.Journey.new("Посвящение",3,true)
	g.guide.configure(false)
	app.start(g)
	var route: Array[Vector2] = [Vector2(-15,0),Vector2.ZERO]
	if west:
		route.append_array([Vector2(-38,0),Vector2(-62,0),Vector2(-95,0),Vector2(-127,-1),Vector2(-161,-16),
			Vector2(-161,-28.5),Vector2(-161,-16),Vector2(-127,-1),Vector2(-95,0),Vector2(-62,0),Vector2(-38,0),Vector2.ZERO])
	var path := PackedVector2Array()
	var previous := g.position
	var next_sample := 0
	var next_panel := 15300
	var previous_style := app.scene.active_style()
	var previous_auto := 0.0
	var stalled := 0
	if DisplayServer.get_name() != "headless":
		for i in 3:
			await RenderingServer.frame_post_draw
	start = Time.get_ticks_msec()
	while Time.get_ticks_msec()-start < duration*1000:
		await physics_frame
		var ms := Time.get_ticks_msec()-start
		if app.screen!="play":
			printerr("Unexpected ",app.screen)
			quit(2)
			return
		var moved := previous.distance_to(g.position)
		stalled = 0 if moved>0.001 else stalled+1
		if stalled>600:
			printerr("Stuck ",g.position," ",path)
			quit(3)
			return
		travelled += moved
		previous = g.position
		if previous_auto>app.auto_time:
			saves+=1
		previous_auto = app.auto_time
		if app.scene.active_style()!=previous_style:
			previous_style=app.scene.active_style()
			nights += int(previous_style=="C")
		if west:
			peak_cells=maxi(peak_cells,g.island.distant.size())
		if ms>=next_sample:
			sample()
			next_sample=ms+15000
		if ms>=next_panel:
			app.controls.reset()
			app.command("break/open")
			await process_frame
			if app.screen!="break":
				quit(4)
				return
			app.back()
			await process_frame
			panels+=1
			next_panel=ms+31000
		if path and path[0].distance_to(g.position)<0.09:
			path.remove_at(0)
		if path.is_empty():
			var target:=route[legs%route.size()]
			path=Paths.route(g,target)
			legs+=1
			visits+=int(target.x==-95)
			if path.is_empty():
				printerr("No route to ",target)
				quit(5)
				return
		app.controls.drive(g.position.direction_to(path[0]).rotated(PI/4+app.scene.yaw))
	app.controls.reset()
	sample()
	var written:=app.slot.write(g)==OK
	var copy:=app.slot.read_game()
	var restored:=written and copy!=null and not app.slot.recovered and copy.position.distance_to(g.position)<0.001
	var coverage:=duration<1800 or (saves>0 and nights>0 and panels>0 and (not west or visits>=2))
	print("SOAK_END ",Time.get_datetime_string_from_system(true)," restored=",restored," coverage=",coverage)
	app.free()
	await create_timer(.4).timeout
	quit(0 if restored and coverage else 6)
