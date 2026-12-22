extends SceneTree
## Desktop only. Use an isolated XDG_DATA_HOME, assembled Preview and Mesa MESA_GLSL=log.
## Run this same probe against 1a2ce2e and G01. No metrics from a headless renderer.
var app: VDPreview
var rows := []
var out := ""
var primary: DirectionalLight3D

func _initialize() -> void:
	var q := 3
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--out="):
			out = arg.trim_prefix("--out=")
		if arg.begins_with("--q="):
			q = int(arg.trim_prefix("--q="))
	if DisplayServer.get_name() == "headless" or out == "" or FileAccess.file_exists(VDPreview.SETTINGS):
		printerr("Expected desktop renderer, --out and a fresh isolated profile")
		quit(2)
		return
	await process_frame
	VDQuality.simulate_mobile = true
	var cf := ConfigFile.new()
	cf.set_value("preview", "quality", q)
	cf.save(VDPreview.SETTINGS)
	app = VDPreview.new()
	root.add_child(app)
	primary = app.location.sun
	while app.is_warming():
		await process_frame
	for i in 5:
		await process_frame
	for style in [&"B", &"C"]:
		app.set_look(style, false, q, &"day")
		await _step("day", {}, &"day")
		await _step("evening", {}, &"evening")
		await _step("night", {})
		# First four diagnostic states in 0.4.0 order.
		await _step("no_points", {"omni": 0})
		await _step("shadows_off", {"sun_shadow": false})
		await _step("moon_off", {"sun": false})
		await _step("restore", {})
		await _step("zero", {"sun_energy": 0.0})
		await _step("minimum", {"sun_energy": 0.001})
		await _step("off_unshadowed", {"sun_shadow": false, "sun": false})
		await _step("minimum_unshadowed", {"sun_shadow": false, "sun_energy": 0.001})
		await _step("night_again", {})
		await _step("day_return", {}, &"day")
	quit()

func _fragments() -> int:
	var count := 0
	for file in DirAccess.get_files_at(ProjectSettings.globalize_path("res://")):
		if file.begins_with("shader_") and file.ends_with(".frag"):
			count += 1
	return count

func _step(label: String, o: Dictionary, tod: StringName = &"night") -> void:
	var loc := app.location
	var before := _fragments()
	var start := Time.get_ticks_usec()
	app.apply_overrides(o, tod, label)
	loc.snap_look()
	# 0.4.0 has no energy override. Inject only for these explicit control measurements.
	if o.has("sun_energy") and not is_equal_approx(loc.sun.light_energy, float(o.sun_energy)):
		loc.sun.light_energy = float(o.sun_energy)
	var warm_frames := 0
	while app.is_warming():
		warm_frames += 1
		await process_frame
	var warm_end := Time.get_ticks_usec()
	var visible := _fragments()
	var frame := []
	for i in 9:
		var t := Time.get_ticks_usec()
		await process_frame
		frame.append(snappedf((Time.get_ticks_usec() - t) / 1000.0, 0.1))
	var stable := frame.slice(3)
	stable.sort()
	var r := {"style": app.style, "case": label, "visible": loc.sun.visible,
		"energy": loc.sun.light_energy, "shadow": loc.sun.shadow_enabled, "same_sun": primary == loc.sun,
		"warm_frames": warm_frames, "setup_ms": snappedf((warm_end-start)/1000.0, 0.1),
		"switch_ms": snappedf((warm_end-start)/1000.0 + frame[0], 0.1),
		"frames_ms": frame, "median_ms": (stable[2] + stable[3]) / 2.0,
		"frag_setup": visible-before, "frag_visible": _fragments()-visible,
		"draw": Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME),
		"video_mib": Performance.get_monitor(Performance.RENDER_VIDEO_MEM_USED)/1048576.0,
		"buffers_mib": Performance.get_monitor(Performance.RENDER_BUFFER_MEM_USED)/1048576.0,
		"nodes": Performance.get_monitor(Performance.OBJECT_NODE_COUNT),
		"scale": root.scaling_3d_scale, "msaa_enum": root.msaa_3d, "glow": loc.env.glow_enabled}
	rows.append(r)
	print(r)
	var f := FileAccess.open(out, FileAccess.WRITE)
	f.store_string(JSON.stringify({"gpu": RenderingServer.get_video_adapter_name(), "size": str(root.size),
		"preset": VDQuality.NAMES[app.quality], "rows": rows}, "\t"))
	f.close()
