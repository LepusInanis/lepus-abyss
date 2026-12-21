extends SceneTree
## Headless tests of the visual benchmark. Run inside the assembled benchmark project:
##   modules/visual_benchmark/tools/vb_assemble.sh /tmp/vbb
##   godot --headless --path /tmp/vbb --script res://modules/visual_benchmark/tests/vb_test_runner.gd
## Prints "VB TESTS: <n> checks, <f> failures"; exit code 1 on failure.

var checks := 0
var failures := 0
var _frame := 0
var _main: VBMain
var _runner: VBRunner
var _report: Dictionary = {}
var _demo_queue: Array = []
var _demo: Node
var _demo_step := 0


func check(ok: bool, msg: String) -> void:
	checks += 1
	if not ok:
		failures += 1
		printerr("FAIL: ", msg)


func _initialize() -> void:
	_test_stats()
	_test_report()
	_test_registry()
	_test_presets()
	_test_templates()
	_demo_queue = VBScenes.ids()


func _process(_d: float) -> bool:
	_frame += 1
	# 1) every demo: build at LOW, walk its whole route
	if not _demo_queue.is_empty() or is_instance_valid(_demo):
		_step_demo()
		return false
	# 2) the menu scene
	if _main == null:
		_main = load("res://modules/visual_benchmark/ui/vb_main.tscn").instantiate()
		get_root().add_child(_main)
		_frame = 0
		return false
	if _frame == 2:
		_test_menu()
	if _frame == 6:
		_test_interactive_demo()
	if _frame == 12:
		check(_main.demo != null and _main.stage.get_child_count() == 1, "interactive demo opened")
		check(_main.overlay.visible and _main.demo_bar.visible, "overlay and demo bar shown with a demo")
		_main.set_auto_route(true)
	if _frame == 20:
		check(_main.overlay.extra.begins_with("Route:"), "auto route drives the demo camera")
		_main.close_demo()
		check(_main.menu.visible and not _main.overlay.visible, "back to the menu")
		# 3) a very short automatic run: 2 scenes x 2 presets
		_runner = _main.runner
		_main.save_results = false
		_runner.time_scale = 0.02
		_runner.finished.connect(func(r): _report = r)
		_main._show(_main.run_panel)
		_runner.start(VBRunner.plan([&"caves", &"ocean"], [0, 3]), "quick")
	if _frame > 20 and not _report.is_empty():
		_test_run_result()
		print("VB TESTS: %d checks, %d failures" % [checks, failures])
		quit(1 if failures > 0 else 0)
	if _frame > 3000:
		check(false, "automatic run did not finish")
		print("VB TESTS: %d checks, %d failures" % [checks, failures])
		quit(1)
	return false


# ------------------------------------------------------------------------------------------

func _test_stats() -> void:
	var s := VBStats.new()
	for i in 99:
		s.add_frame(10000, 10, 1000, 5)
	s.add_frame(100000, 30, 3000, 7)
	check(s.count() == 100, "stats count")
	check(is_equal_approx(s.total_seconds(), 1.09), "total seconds")
	check(is_equal_approx(s.avg_fps(), 100.0 / 1.09), "avg fps = frames / time")
	check(is_equal_approx(s.min_fps(), 10.0), "min fps = 1 / longest frame")
	check(is_equal_approx(s.low_fps(0.01), 10.0), "1% low = slowest 1 frame of 100")
	check(is_equal_approx(s.percentile_ms(95.0), 10.0), "P95 nearest rank")
	check(is_equal_approx(s.percentile_ms(99.0), 10.0), "P99 nearest rank (99th of 100)")
	check(is_equal_approx(s.percentile_ms(100.0), 100.0), "P100 = max")
	check(is_equal_approx(s.max_ms(), 100.0), "max ms")
	check(is_equal_approx(s.avg_ms(), 10.9), "avg frame ms")
	var sm := s.summary()
	check(is_equal_approx(float(sm.draw_calls_avg), 10.2) and sm.draw_calls_max == 30, "draw call average / max")
	check(sm.triangles_max == 3000, "triangle max")
	check(sm.memory_static_mb_peak == null, "memory not measured -> null, not 0")
	var s2 := VBStats.new()
	for i in 200:
		s2.add_frame(20000 if i % 50 != 0 else 50000)
	check(is_equal_approx(s2.low_fps(0.01), 20.0), "1% low of 200 frames uses the 2 slowest (%.2f)" % s2.low_fps(0.01))
	check(is_equal_approx(s2.percentile_ms(99.0), 50.0), "P99 of 200 frames with 4 spikes")
	var e := VBStats.new()
	check(e.avg_fps() == 0.0 and e.percentile_ms(99) == 0.0 and e.low_fps() == 0.0, "empty stats are safe")


func _test_report() -> void:
	var seg := VBStats.new()
	for i in 30:
		seg.add_frame(16667, 50, 20000, 40)
	var r1 := seg.summary()
	r1.scene = "ocean"; r1.title = "Oceans & Islands"; r1.preset = "HIGH"; r1.load_ms = 120.0
	var rep := VBReport.build("quick", {"warmup_s": 1.0, "measure_s": 6.5}, [r1])
	check(rep.format == VBReport.FORMAT and rep.segments.size() == 1, "report structure")
	check(rep.has("system") and rep.system.has("renderer") and rep.system.has("render_resolution"), "system info")
	for k in ["temperature", "battery", "power", "thermal"]:
		check(not JSON.stringify(rep.system).to_lower().contains(k), "no invented %s value in system info" % k)
	check((rep.not_available as Array).size() >= 3, "unavailable metrics are listed")
	var txt := VBReport.to_text(rep)
	for word in ["Oceans & Islands", "HIGH", "1%low", "P95 ms", "P99 ms", "Renderer:", "Display:", "Not available"]:
		check(txt.contains(word), "text report contains %s" % word)
	var dir := "user://vb_test_results"
	var paths := VBReport.save(rep, dir)
	check(paths.has("json") and paths.has("txt"), "report saved as json + txt")
	var back := VBReport.load_json(dir.path_join(VBReport.file_stem(rep) + ".json"))
	check(back.get("mode") == "quick" and (back.segments as Array).size() == 1, "json round trip")
	check(is_equal_approx(float(back.segments[0].fps_avg), float(r1.fps_avg)), "json keeps the numbers")
	check(VBReport.list_saved(dir).size() >= 1, "saved results are listed")
	for f in DirAccess.get_files_at(dir):
		DirAccess.remove_absolute(dir.path_join(f))


func _test_registry() -> void:
	check(VBScenes.SCENES.size() == 4, "four demo scenes")
	for s in VBScenes.SCENES:
		check(ResourceLoader.exists(s.path), "%s scene exists" % s.id)
		check((s.stops as Array).size() >= VBScenes.QUICK_STOPS, "%s has a route" % s.id)
		check(VBScenes.stops(s.id, true).size() == VBScenes.QUICK_STOPS, "%s quick route" % s.id)
	check(is_equal_approx(VBRunner.expected_seconds("quick", 16), 120.0), "quick test = 2 minutes of warm-up + measurement")
	check(is_equal_approx(VBRunner.expected_seconds("extended", 16), 600.0), "extended test = 10 minutes")
	check(VBRunner.plan(VBScenes.ids(), [0, 1, 2, 3]).size() == 16, "16 segments: 4 scenes x 4 presets")


func _test_presets() -> void:
	for l in 4:
		VBPresets.apply(l)
		var s := VBPresets.snapshot()
		check(s.visual == l and s.underground == l and s.ocean == l, "preset %s reaches all libraries" % VBPresets.name_of(l))
	check(VBPresets.name_of(2) == "HIGH", "preset names")


func _test_templates() -> void:
	var base := "res://modules/visual_benchmark/export/"
	var cfg := ConfigFile.new()
	check(cfg.parse(FileAccess.get_file_as_string(base + "export_presets.cfg.in")) == OK, "export presets parse")
	check(cfg.get_value("preset.0", "platform", "") == "Android", "Android preset")
	check(cfg.get_value("preset.0.options", "package/unique_name", "") == "org.lepusinanis.abyss.benchmark", "unique package id")
	check(cfg.get_value("preset.0.options", "package/unique_name", "") != "org.lepusinanis.abyss", "does not replace the game")
	check(cfg.get_value("preset.0.options", "permissions/internet", true) == false, "no internet permission")
	for k in ["keystore/debug", "keystore/debug_password", "keystore/release", "keystore/release_password", "keystore/release_user"]:
		check(str(cfg.get_value("preset.0.options", k, "")) == "", "no signing secret in %s" % k)
	check(cfg.get_value("preset.1", "platform", "") == "Windows Desktop", "Windows preset")
	check(str(cfg.get_value("preset.0", "exclude_filter", "")).contains("*/tests/*"), "tests excluded from export")
	var prj := ConfigFile.new()
	check(prj.parse(FileAccess.get_file_as_string(base + "project.godot.in")) == OK, "project template parses")
	check(prj.get_value("application", "config/use_custom_user_dir", false) == true, "own user data folder")
	check(prj.get_value("application", "config/custom_user_dir_name", "") == "LepusAbyssVisualBenchmark", "user folder name differs from the game")
	check(prj.get_value("application", "config/name", "") != "Lepus: Abyss", "app name differs from the game")
	check(ResourceLoader.exists(prj.get_value("application", "run/main_scene", "")), "main scene exists")
	check(prj.get_value("rendering", "renderer/rendering_method.mobile", "") == "gl_compatibility", "Compatibility renderer on mobile")
	check(FileAccess.file_exists(prj.get_value("application", "config/icon", "")), "icon exists")
	var wf := FileAccess.get_file_as_string("res://modules/visual_benchmark/ci/visual-benchmark.yml")
	check(wf.contains("upload-artifact") and wf.contains("vb_export_android.sh") and wf.contains("sha512sum -c"), "workflow template builds verified Godot and uploads artifacts")
	var sh := FileAccess.get_file_as_string("res://modules/visual_benchmark/tools/vb_export_android.sh")
	check(sh.contains("package: name='org.lepusinanis.abyss.benchmark'") and sh.contains("INTERNET"), "APK check: package id and no internet permission")
	check(not wf.to_lower().contains("keystore_password") and not wf.contains("secrets."), "workflow uses no signing secrets")


# demo routes ---------------------------------------------------------------------------------

func _step_demo() -> void:
	if not is_instance_valid(_demo):
		var id: StringName = _demo_queue.pop_front()
		_demo = VBScenes.instantiate(id, VBPresets.LOW)
		get_root().add_child(_demo)
		VBScenes.after_ready(_demo, VBPresets.LOW)
		VBScenes.set_demo_ui_visible(_demo, false)
		var s := VBPresets.snapshot()
		check(s.visual == 0 and s.underground == 0 and s.ocean == 0, "%s keeps LOW after its _ready" % id)
		for c in _demo.get_children():
			if c is CanvasLayer:
				check(not c.visible, "%s demo UI hidden" % id)
		_demo_step = 0
		return
	var id: StringName = _demo.get_meta(&"vb_id")
	var stops := VBScenes.stops(id, false)
	if _demo_step < stops.size():
		var st: Dictionary = stops[_demo_step]
		VBScenes.enter_stop(_demo, st)
		for u in [0.0, 0.5, 1.0]:
			VBScenes.drive(_demo, st, u)
		_check_stop(id, st)
		_demo_step += 1
	else:
		_demo.queue_free()
		_demo = null


func _check_stop(id: StringName, st: Dictionary) -> void:
	match id:
		&"nature":
			check(int(_demo.weather.get("kind")) == int(st.get("weather", 0)), "nature: weather of stop %s" % st.label)
			check(is_equal_approx(float(_demo.cam.get("yaw_deg")), float(st.yaw[1])), "nature: camera yaw follows the route (%s)" % st.label)
		&"characters":
			check(is_equal_approx(float(_demo.get("cam_yaw")), float(st.yaw[1])), "characters: camera orbit (%s)" % st.label)
		&"caves":
			if st.get("overview", false):
				check(_demo.get("overview") == true, "caves: overview")
			else:
				check(int(_demo.get("zone")) == int(st.zone), "caves: zone %s" % st.label)
		&"ocean":
			check(int(_demo.get("zone")) == int(st.zone), "ocean: zone %s" % st.label)
			check(bool(_demo.get("dive")) == bool(st.get("dive", false)), "ocean: dive state %s" % st.label)
			check(int(_demo.get("poi")) == int(st.get("poi", -1)), "ocean: close-up spot %s" % st.label)


# menu ----------------------------------------------------------------------------------------

func _test_menu() -> void:
	for id in VBScenes.ids():
		var b: Button = _main.menu.find_child("Demo_%s" % id, true, false)
		check(b != null and b.custom_minimum_size.y >= 64, "menu button for %s (touch size)" % id)
	for n in VBPresets.NAMES:
		check(_main.menu.find_child("Preset_%s" % n, true, false) != null, "preset button %s" % n)
	for n in ["QuickTest", "ExtendedTest", "OnlyPreset", "VSync"]:
		check(_main.menu.find_child(n, true, false) != null, "menu control %s" % n)
	_main.set_preset(VBPresets.MEDIUM)
	check(VBPresets.level == VBPresets.MEDIUM and (_main.menu.find_child("Preset_MEDIUM", true, false) as Button).button_pressed, "preset buttons switch the preset")
	check(_main.menu.visible and not _main.overlay.visible, "menu shown first")


func _test_interactive_demo() -> void:
	_main.open_demo(&"characters")


func _test_run_result() -> void:
	check(_report.mode == "quick", "run report mode")
	check((_report.segments as Array).size() == 4, "run report has 4 segments")
	for seg in _report.segments:
		check(int(seg.get("frames", 0)) > 0, "%s %s measured frames" % [seg.scene, seg.preset])
		check(float(seg.fps_avg) > 0.0 and float(seg.frame_ms_p99) >= float(seg.frame_ms_p50), "%s %s statistics sane" % [seg.scene, seg.preset])
		check((seg.route as Array).size() == VBScenes.QUICK_STOPS, "%s %s used the quick route" % [seg.scene, seg.preset])
		check(float(seg.load_ms) > 0.0, "%s %s load time" % [seg.scene, seg.preset])
	check(_report.segments[0].preset == "LOW" and _report.segments[1].preset == "ULTRA", "segment order scene x preset")
	check(_main.results_view.visible, "results screen shown after the run")
	check(_main._results_label.text.contains("Caves & Ruins"), "results text shown")
	check(VBPresets.level == VBPresets.MEDIUM, "menu preset restored after the run")
	check(not _runner.running and _main.stage.get_child_count() == 0, "run cleaned up its demo")
