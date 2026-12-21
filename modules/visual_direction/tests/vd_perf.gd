extends SceneTree
## Relative cost of the styles and presets: draw calls, primitives, lights, build time and the
## mean frame time of this machine. Writes <out>/perf.json and <out>/perf.md.
##   godot --path <sandbox> --rendering-driver opengl3 --resolution 1496x672 \
##     --script res://modules/visual_direction/tests/vd_perf.gd -- --out=<dir> [--frames=60]
## On a software renderer (llvmpipe) the frame times only rank the presets against each other;
## they are not Android measurements. Use the Visual Preview app on the device for those.
## Also measured: evening / night rows, the cost of switching presets (rebuild) and looks B <-> C
## (no rebuild, 1.6 s blend: worst frame during the blend) and static memory.

func _initialize() -> void:
	var args := {"out": "user://perf", "frames": "60"}
	for a in OS.get_cmdline_user_args():
		var kv := a.trim_prefix("--").split("=")
		args[kv[0]] = kv[1] if kv.size() > 1 else "1"
	DirAccess.make_dir_recursive_absolute(args.out)
	var loc := VDLocation.new()
	loc.quality = VDQuality.LOW
	root.add_child(loc)
	var cam := VDCamera.new()
	root.add_child(cam)
	await process_frame
	var rows := []
	var cases := []
	for s in [&"B", &"C", &"A"]:
		for q in 4:
			cases.append([s, q, &"day"])
	for s in [&"B", &"C"]:
		for tm in [&"evening", &"night"]:
			cases.append([s, VDQuality.HIGH, tm])
	for c: Array in cases:
		var s: StringName = c[0]
		var q: int = c[1]
		if true:
			var t0 := Time.get_ticks_msec()
			loc.configure(s, c[2] == &"night", q, c[2])
			loc.snap_look()
			VDQuality.apply(root, loc.sun, q)
			var build_ms := Time.get_ticks_msec() - t0
			cam.target = loc.hero
			cam.distance = 21.0
			cam.snap()
			for i in 10:
				await process_frame
			var total := 0.0
			var worst := 0.0
			var n := int(args.frames)
			var t := Time.get_ticks_usec()
			for i in n:
				await process_frame
				var now := Time.get_ticks_usec()
				var ms := (now - t) / 1000.0
				t = now
				total += ms
				worst = maxf(worst, ms)
			var d := loc.describe()
			rows.append({"style": String(s), "time": String(c[2]), "preset": VDQuality.NAMES[q], "build_ms": build_ms,
				"memory_static_mb": Performance.get_monitor(Performance.MEMORY_STATIC) / 1048576.0,
				"frame_ms": total / n, "worst_ms": worst,
				"draw_calls": Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME),
				"primitives": Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME),
				"objects": Performance.get_monitor(Performance.RENDER_TOTAL_OBJECTS_IN_FRAME),
				"video_mem_mb": Performance.get_monitor(Performance.RENDER_VIDEO_MEM_USED) / 1048576.0,
				"grass": d.get("grass", 0), "trees": d.get("trees", 0), "lights": d.get("lights", 0)})
			print(rows[-1])
	# switching: preset change rebuilds, look change B <-> C blends without a rebuild
	var switches := []
	for q in [VDQuality.LOW, VDQuality.HIGH]:
		loc.smooth = false
		loc.configure(&"B", false, q, &"day")
		loc.snap_look()
		for i in 5:
			await process_frame
		loc.smooth = true
		for to: StringName in [&"C", &"B"]:
			var nodes := loc.get_child_count()
			var t := Time.get_ticks_usec()
			loc.set_look(to, &"day")
			var worst := 0.0
			var frames := 0
			while loc.is_transitioning() and frames < 600:
				await process_frame
				var now := Time.get_ticks_usec()
				worst = maxf(worst, (now - t) / 1000.0)
				t = now
				frames += 1
			switches.append({"what": "look -> " + String(to), "preset": VDQuality.NAMES[q], "frames": frames,
				"worst_frame_ms": worst, "rebuilt": loc.get_child_count() != nodes})
	loc.smooth = false
	for pair in [[VDQuality.LOW, VDQuality.ULTRA], [VDQuality.ULTRA, VDQuality.MEDIUM], [VDQuality.MEDIUM, VDQuality.LOW]]:
		loc.configure(&"B", false, pair[0], &"day")
		await process_frame
		var t0 := Time.get_ticks_msec()
		loc.configure(&"B", false, pair[1], &"day")
		VDQuality.apply(root, loc.sun, pair[1])
		switches.append({"what": "preset %s -> %s" % [VDQuality.NAMES[pair[0]], VDQuality.NAMES[pair[1]]], "preset": "",
			"frames": 0, "worst_frame_ms": float(Time.get_ticks_msec() - t0), "rebuilt": true})
	for w in switches:
		print(w)
	var info := {"gpu": RenderingServer.get_video_adapter_name(), "renderer": RenderingServer.get_current_rendering_method(),
		"software": VDDiagnostics.is_software(), "resolution": str(root.get_visible_rect().size), "frames": int(args.frames),
		"godot": Engine.get_version_info().string, "time": Time.get_datetime_string_from_system(true)}
	var f := FileAccess.open(args.out.path_join("perf.json"), FileAccess.WRITE)
	f.store_string(JSON.stringify({"machine": info, "rows": rows, "switches": switches}, "  "))
	f.close()
	var md := PackedStringArray()
	md.append("Machine: %s, %s, %s, %d frames per row%s" % [info.gpu, info.renderer, info.resolution, info.frames,
		" — SOFTWARE RENDERER: relative numbers only, not Android" if info.software else ""])
	md.append("")
	md.append("| Look | Time | Preset | Draw calls | Triangles | Lights | Grass | Trees | Video MB | Static MB | Build ms | Frame ms (this machine) |")
	md.append("|---|---|---|---:|---:|---:|---:|---:|---:|---:|---:|---:|")
	for r in rows:
		md.append("| %s | %s | %s | %d | %dk | %d | %d | %d | %.0f | %.0f | %d | %.1f |" % [r.style, r.time, r.preset, r.draw_calls,
			int(r.primitives / 1000.0), r.lights, r.grass, r.trees, r.video_mem_mb, r.memory_static_mb, r.build_ms, r.frame_ms])
	md.append("")
	md.append("| Switch | Preset | Blend frames | Worst frame / rebuild ms | Rebuilt |")
	md.append("|---|---|---:|---:|---|")
	for w in switches:
		md.append("| %s | %s | %d | %.0f | %s |" % [w.what, w.preset, w.frames, w.worst_frame_ms, "yes" if w.rebuilt else "no"])
	f = FileAccess.open(args.out.path_join("perf.md"), FileAccess.WRITE)
	f.store_string("\n".join(md) + "\n")
	f.close()
	print("\n".join(md))
	quit()
