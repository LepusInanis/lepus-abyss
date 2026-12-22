extends SceneTree
## Transition probe (TASK-ART-011, night crash): how long is the FIRST frame after each change of
## look, time, style or diagnostic light state? Cold (--cold: as in v3, no warm-up) or after
## VDShaderWarmup. Needs a real renderer:
##   MESA_SHADER_CACHE_DISABLE=true XDG_DATA_HOME=<empty dir> xvfb-run -a godot --path <sandbox> \
##     --rendering-driver opengl3 --resolution 748x336 \
##     --script res://modules/visual_direction/tests/vd_warm_probe.gd -- [--q=3] [--cold] [--out=<file.json>]
## On llvmpipe only ratios and the presence / absence of a stall mean anything, not the times.

var loc: VDLocation
var rows := []


func _initialize() -> void:
	var a := {"q": "3", "out": ""}
	for s in OS.get_cmdline_user_args():
		var kv := s.trim_prefix("--").split("=")
		a[kv[0]] = kv[1] if kv.size() > 1 else "1"
	VDQuality.simulate_mobile = true
	var q := int(a.q)
	var cold: bool = a.has("cold")
	loc = VDLocation.new()
	root.disable_3d = true
	root.add_child(loc)
	await process_frame
	var cam := VDCamera.new()
	root.add_child(cam)
	loc.configure(&"B", false, q, &"day")
	cam.target = loc.hero
	cam.distance = 21.0
	cam.snap()
	if not cold:
		await _warm({})
	root.disable_3d = false
	await _step("B day (first world frame)", {}, &"B", &"day", cold)
	for st in [[&"B", &"evening"], [&"B", &"night"], [&"C", &"night"], [&"C", &"evening"], [&"C", &"day"], [&"auto", &"night"]]:
		await _step("%s %s" % st, {}, st[0], st[1], cold)
	for d in [["moon shadows off", {"sun_shadow": false}], ["moon energy zero", {"sun": false}], ["no point lights", {"omni": 0}],
			["scale 0.75", {"scale": 0.75}], ["glow (v2)", {"glow": true}]]:
		await _step("night, " + d[0], d[1], &"B", &"night", cold)
	await _step("night again", {}, &"B", &"night", cold)
	# repeated transitions and accumulation
	var before := _mem()
	for i in 30:
		VDQuality.overrides = {"sun_shadow": false} if i % 2 == 0 else {}
		loc.configure([&"B", &"C", &"auto"][i % 3], i % 3 == 2, q, [&"day", &"evening", &"night"][i % 3])
		loc.snap_look()
		await process_frame
	VDQuality.overrides = {}
	loc.configure(&"B", true, q, &"night")
	loc.snap_look()
	for i in 4:
		await process_frame
	var after := _mem()
	for r in rows:
		print("%-28s first %6.0f ms  steady %5.0f ms  ratio %5.1f" % r)
	print("30 switches: ", before, " -> ", after)
	if a.out != "":
		var f := FileAccess.open(a.out, FileAccess.WRITE)
		f.store_string(JSON.stringify({"preset": VDQuality.NAMES[q], "cold": cold, "gpu": RenderingServer.get_video_adapter_name(),
			"software_renderer": VDDiagnostics.is_software(), "rows": rows, "before": before, "after": after}, "  "))
	quit()


func _warm(o: Dictionary) -> void:
	VDQuality.overrides = o
	var w := VDShaderWarmup.new()
	root.add_child(w)
	await w.run(loc, loc.sun, loc.env, VDShaderWarmup.play_states(VDQuality.get_preset(loc.quality)))
	if w.compiled > 0:
		print("warm-up %-26s %3d combinations, worst frame %5.0f ms" % [JSON.stringify(o), w.compiled, w.worst_ms])
	w.queue_free()


func _step(label: String, o: Dictionary, style: StringName, time: StringName, cold: bool) -> void:
	if not cold:
		root.disable_3d = true
		await _warm(o)
	VDQuality.overrides = o
	loc.configure(style, time == &"night", loc.quality, time)
	loc.snap_look()
	root.disable_3d = false
	var first := 0.0
	var steady := 0.0
	for i in 5:
		var t := Time.get_ticks_usec()
		await process_frame
		await RenderingServer.frame_post_draw
		var ms := (Time.get_ticks_usec() - t) / 1000.0
		if i < 2:
			first = maxf(first, ms)
		else:
			steady += ms / 3.0
	rows.append([label, first, steady, first / maxf(steady, 0.1)])


func _mem() -> Dictionary:
	return {"video_mb": snappedf(Performance.get_monitor(Performance.RENDER_VIDEO_MEM_USED) / 1048576.0, 0.1),
		"nodes": int(Performance.get_monitor(Performance.OBJECT_NODE_COUNT)),
		"resources": int(Performance.get_monitor(Performance.OBJECT_RESOURCE_COUNT))}
