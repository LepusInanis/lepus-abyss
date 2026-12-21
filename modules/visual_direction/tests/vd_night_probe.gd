extends SceneTree
## Night cost probe (TASK-ART-010, owner's report: evening / night HIGH and ULTRA drop to ~5 FPS on
## a Pixel 10 Pro XL, then the app closes). Renders the same frame with one suspect switched off at
## a time and measures the mean frame time, then toggles the time of day many times and checks
## that nodes, resources and objects do not accumulate.
##   godot --path <sandbox> --rendering-driver opengl3 --resolution 1496x672 \
##     --script res://modules/visual_direction/tests/vd_night_probe.gd -- [--q=2] [--frames=40] [--out=<dir>]
## On the software renderer the ratios between variants are the evidence, not the absolute times.

var loc: VDLocation
var frames := 40


func _initialize() -> void:
	var args := {"q": "2", "frames": "40", "out": "", "style": "B"}
	for a in OS.get_cmdline_user_args():
		var kv := a.trim_prefix("--").split("=")
		args[kv[0]] = kv[1] if kv.size() > 1 else "1"
	frames = int(args.frames)
	VDQuality.simulate_mobile = args.has("mobile")
	var q := int(args.q)
	loc = VDLocation.new()
	root.add_child(loc)
	await process_frame   # inside the tree first, as in the app: VDQuality.apply needs the viewport
	var cam := VDCamera.new()
	root.add_child(cam)
	loc.configure(&"B", false, q, &"day")
	cam.target = loc.hero
	cam.distance = 21.0
	cam.snap()
	await _frames(10)
	var rows := []
	rows.append(["B day", await _measure()])
	var ms0 := root.msaa_3d
	rows.append(["day, msaa off", await _variant(func(on: bool): root.msaa_3d = ms0 if on else Viewport.MSAA_DISABLED)])
	loc.sun.shadow_enabled = false
	rows.append(["day, sun shadow off", await _measure()])
	loc.sun.shadow_enabled = true
	for t in [&"evening", &"night"]:
		loc.configure(StringName(args.style), t == &"night", q, t)
		loc.snap_look()
		await _frames(6)
		rows.append(["%s %s (all on)" % [args.style, t], await _measure()])
		rows.append(["%s, point lights off" % t, await _variant(func(on: bool): _set_lights(on))])
		var g0 := loc.env.glow_enabled   # restore the look's own value (off on mobile)
		rows.append(["%s, glow off" % t, await _variant(func(on: bool): loc.env.glow_enabled = on and g0)])
		var ms := root.msaa_3d
		rows.append(["%s, msaa off" % t, await _variant(func(on: bool): root.msaa_3d = ms if on else Viewport.MSAA_DISABLED)])
		rows.append(["%s, msaa+glow off" % t, await _variant(func(on: bool):
			root.msaa_3d = ms if on else Viewport.MSAA_DISABLED
			loc.env.glow_enabled = on and g0)])
		rows.append(["%s, fog off" % t, await _variant(func(on: bool): loc.env.fog_enabled = on and loc.env.fog_density > 0.0005)])
		rows.append(["%s, sun shadow off" % t, await _variant(func(on: bool): loc.sun.shadow_enabled = on)])
		var rot := loc.sun.rotation_degrees
		rows.append(["%s, day sun angle" % t, await _variant(func(on: bool): loc.sun.rotation_degrees = rot if on else Vector3(-40, -48, 0))])
		rows.append(["%s, lights+glow+fog off" % t, await _variant(func(on: bool):
			_set_lights(on)
			loc.env.glow_enabled = on and g0
			loc.env.fog_enabled = on and loc.env.fog_density > 0.0005)])
	loc.configure(&"B", false, q, &"day")
	loc.snap_look()
	await _frames(6)
	rows.append(["B day again", await _measure()])
	rows.append(["day again, sun shadow off", await _variant(func(on: bool): loc.sun.shadow_enabled = on)])
	for r in rows:
		print("%-28s %7.1f ms  draw %4d  lights %d  msaa %d  tex %5.1f MB" % [r[0], r[1].ms, r[1].draw, r[1].lights, r[1].msaa, r[1].tex_mb])
	# accumulation: 60 time changes with smooth blends
	loc.smooth = true
	var before := _counts()
	var times := [&"day", &"evening", &"night"]
	for i in 60:
		loc.set_look([&"B", &"C", &"auto"][i % 3], times[i % 3])
		await process_frame
		await process_frame
	loc.snap_look()
	await _frames(5)
	var after := _counts()
	print("before ", before)
	print("after  ", after)
	if args.out != "":
		var f := FileAccess.open(String(args.out).path_join("night_probe.json"), FileAccess.WRITE)
		f.store_string(JSON.stringify({"rows": rows, "before": before, "after": after,
			"renderer": RenderingServer.get_video_adapter_name()}, "  "))
	quit()


func _counts() -> Dictionary:
	return {"nodes": Performance.get_monitor(Performance.OBJECT_NODE_COUNT),
		"resources": Performance.get_monitor(Performance.OBJECT_RESOURCE_COUNT),
		"objects": Performance.get_monitor(Performance.OBJECT_COUNT),
		"omni": loc.find_children("*", "OmniLight3D", true, false).size(),
		"static_mb": snappedf(Performance.get_monitor(Performance.MEMORY_STATIC) / 1048576.0, 0.1),
		"video_mb": snappedf(Performance.get_monitor(Performance.RENDER_VIDEO_MEM_USED) / 1048576.0, 0.1)}


func _set_lights(on: bool) -> void:
	for l: OmniLight3D in loc.find_children("*", "OmniLight3D", true, false):
		l.visible = on and l.light_energy > 0.01


func _variant(f: Callable) -> Dictionary:
	f.call(false)
	var r := await _measure()
	f.call(true)
	return r


func _frames(n: int) -> void:
	for i in n:
		await process_frame


func _measure() -> Dictionary:
	await _frames(4)
	var t := Time.get_ticks_usec()
	for i in frames:
		await process_frame
	var ms := (Time.get_ticks_usec() - t) / 1000.0 / frames
	return {"ms": snappedf(ms, 0.1), "draw": int(Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME)),
		"lights": int(loc.stats.get("lights", 0)), "msaa": root.msaa_3d,
		"tex_mb": snappedf(Performance.get_monitor(Performance.RENDER_TEXTURE_MEM_USED) / 1048576.0, 0.1)}
