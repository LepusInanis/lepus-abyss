class_name VBMain
extends Node
## Lepus: Abyss Visual Benchmark - main scene. Touch-first menu to open the four library demos
## with a live diagnostics overlay, switch LOW / MEDIUM / HIGH / ULTRA, and run the automatic
## 2-minute or ~10-minute test over every scene and preset. Results: JSON + text, copy / export.
##
## Command line (after `--`):  --vb-run=quick|extended  --vb-scenes=nature,characters,caves,ocean
##   --vb-presets=0,1,2,3  --vb-scale=1.0  --vb-out=<dir>  --vb-quit
## Android back gesture: stop / leave the demo / quit from the menu.

const VERSION := "0.1.0"
const ACCENT := Color(0.58, 0.40, 0.98)
const BG := Color(0.05, 0.04, 0.08)

var stage: Node
var runner: VBRunner
var overlay: VBOverlay
var ui: CanvasLayer
var menu: Control
var demo_bar: Control
var run_panel: Control
var results_view: Control
var preset := VBPresets.HIGH
var demo: Node
var demo_id: StringName = &""
var auto_route := false
var last_report: Dictionary = {}
var _route_t := 0.0
var _route_stop := -1
var _preset_buttons: Array[Button] = []
var _demo_preset_buttons: Array[Button] = []
var _run_label: Label
var _run_bar: ProgressBar
var _results_label: Label
var _status: Label
var _route_button: Button
var _demo_ui_on := false
var _cli := {}
var save_results := true          ## tests switch this off so they leave no files behind
var _theme: Theme


func _ready() -> void:
	RenderingServer.set_default_clear_color(BG)
	_parse_cli()
	preset = int(_cli.get("preset", VBPresets.detect_default()))
	VBPresets.apply(preset)
	stage = Node.new()
	stage.name = "Stage"
	add_child(stage)
	runner = VBRunner.new()
	runner.name = "Runner"
	runner.stage = stage
	add_child(runner)
	runner.segment_started.connect(_on_segment_started)
	runner.finished.connect(_on_run_finished)
	overlay = VBOverlay.new()
	overlay.visible = false
	add_child(overlay)
	ui = CanvasLayer.new()
	ui.layer = 40
	add_child(ui)
	_theme = _make_theme()
	_build_menu()
	_build_demo_bar()
	_build_run_panel()
	_build_results()
	_show(menu)
	if _cli.has("run"):
		_start_run(String(_cli.run), _cli.get("scenes", VBScenes.ids()), _cli.get("presets", [0, 1, 2, 3]))


func _parse_cli() -> void:
	for a in OS.get_cmdline_user_args():
		var kv := a.trim_prefix("--").split("=", true, 1)
		match kv[0]:
			"vb-run": _cli.run = kv[1]
			"vb-scenes": _cli.scenes = Array(kv[1].split(",")).map(func(s): return StringName(s))
			"vb-presets": _cli.presets = Array(kv[1].split(",")).map(func(s): return int(s))
			"vb-preset": _cli.preset = int(kv[1])
			"vb-scale": _cli.scale = float(kv[1])
			"vb-out": _cli.out = kv[1]
			"vb-quit": _cli.quit = true


# ------------------------------------------------------------------------------ UI building

func _make_theme() -> Theme:
	var t := Theme.new()
	t.default_font_size = 22
	var normal := StyleBoxFlat.new()
	normal.bg_color = Color(0.13, 0.11, 0.19)
	normal.border_color = Color(0.32, 0.27, 0.45)
	normal.set_border_width_all(2)
	normal.set_corner_radius_all(12)
	normal.set_content_margin_all(12)
	var hover := normal.duplicate()
	hover.bg_color = Color(0.19, 0.16, 0.28)
	var pressed := normal.duplicate()
	pressed.bg_color = ACCENT.darkened(0.35)
	pressed.border_color = ACCENT
	t.set_stylebox("normal", "Button", normal)
	t.set_stylebox("hover", "Button", hover)
	t.set_stylebox("pressed", "Button", pressed)
	t.set_stylebox("hover_pressed", "Button", pressed)
	t.set_stylebox("focus", "Button", StyleBoxEmpty.new())
	t.set_color("font_color", "Button", Color(0.94, 0.93, 1.0))
	t.set_color("font_pressed_color", "Button", Color.WHITE)
	var panel := StyleBoxFlat.new()
	panel.bg_color = Color(0.06, 0.05, 0.1, 0.92)
	panel.set_corner_radius_all(14)
	panel.set_content_margin_all(16)
	t.set_stylebox("panel", "PanelContainer", panel)
	t.set_color("font_color", "Label", Color(0.92, 0.91, 0.98))
	return t


func _button(text: String, cb: Callable, min_w := 0.0, toggle := false) -> Button:
	var b := Button.new()
	b.text = text
	b.custom_minimum_size = Vector2(min_w, 64)
	b.toggle_mode = toggle
	b.pressed.connect(cb)
	return b


func _label(text: String, size := 22, col := Color(0.92, 0.91, 0.98), wrap := true) -> Label:
	var l := Label.new()
	l.text = text
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", col)
	if wrap:
		l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	return l


func _screen() -> Control:
	var root := Control.new()
	root.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.theme = _theme
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ui.add_child(root)
	return root


func _build_menu() -> void:
	menu = _screen()
	var bg := ColorRect.new()
	bg.color = BG
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	menu.add_child(bg)
	var scroll := ScrollContainer.new()
	scroll.set_anchors_preset(Control.PRESET_FULL_RECT)
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	menu.add_child(scroll)
	var margin := MarginContainer.new()
	margin.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	for side in ["left", "right", "top", "bottom"]:
		margin.add_theme_constant_override("margin_" + side, 28)
	scroll.add_child(margin)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 14)
	margin.add_child(v)
	var title := HBoxContainer.new()
	title.add_theme_constant_override("separation", 18)
	v.add_child(title)
	title.add_child(_label("LEPUS: ABYSS", 36, ACCENT.lightened(0.3), false))
	var sub := _label("Visual Benchmark %s" % VERSION, 24, Color(0.92, 0.91, 0.98), false)
	sub.size_flags_vertical = Control.SIZE_SHRINK_END
	title.add_child(sub)
	var sy := VBReport.system_info()
	v.add_child(_label("%s / %s  ·  %s  ·  %s %s" % [sy.renderer, sy.driver, sy.gpu, sy.os, sy.model], 17, Color(0.7, 0.68, 0.8)))
	v.add_child(_label("Demo scenes", 24, ACCENT.lightened(0.2)))
	var grid := GridContainer.new()
	grid.columns = 4
	grid.add_theme_constant_override("h_separation", 12)
	grid.add_theme_constant_override("v_separation", 12)
	v.add_child(grid)
	for s in VBScenes.SCENES:
		var b := _button(s.title, open_demo.bind(s.id), 200)
		b.name = "Demo_%s" % s.id
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b.custom_minimum_size.y = 84
		grid.add_child(b)
	v.add_child(_label("Graphics preset", 24, ACCENT.lightened(0.2)))
	var ph := HBoxContainer.new()
	ph.add_theme_constant_override("separation", 12)
	v.add_child(ph)
	var group := ButtonGroup.new()
	for i in 4:
		var b := _button(VBPresets.name_of(i), set_preset.bind(i), 140, true)
		b.button_group = group
		b.name = "Preset_%s" % VBPresets.name_of(i)
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		ph.add_child(b)
		_preset_buttons.append(b)
	_sync_preset_buttons()
	v.add_child(_label("Automatic test (camera route, all four scenes)", 24, ACCENT.lightened(0.2)))
	var rh := HBoxContainer.new()
	rh.add_theme_constant_override("separation", 12)
	v.add_child(rh)
	var q := _button("Quick test · 2 min", _on_run_pressed.bind("quick"), 280)
	q.name = "QuickTest"
	q.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	rh.add_child(q)
	var x := _button("Extended test · ~10 min", _on_run_pressed.bind("extended"), 280)
	x.name = "ExtendedTest"
	x.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	rh.add_child(x)
	var opts := HBoxContainer.new()
	opts.add_theme_constant_override("separation", 24)
	v.add_child(opts)
	var only := CheckButton.new()
	only.name = "OnlyPreset"
	only.text = "Only the selected preset"
	only.custom_minimum_size.y = 56
	opts.add_child(only)
	var vs := CheckButton.new()
	vs.name = "VSync"
	vs.text = "VSync"
	vs.custom_minimum_size.y = 56
	vs.button_pressed = DisplayServer.get_name() != "headless" and DisplayServer.window_get_vsync_mode() != DisplayServer.VSYNC_DISABLED
	vs.toggled.connect(func(on): DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_ENABLED if on else DisplayServer.VSYNC_DISABLED))
	opts.add_child(vs)
	var spacer := Control.new()
	spacer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	opts.add_child(spacer)
	opts.add_child(_button("Saved results", _show_saved, 200))
	opts.add_child(_button("Quit", func(): get_tree().quit(), 120))
	v.add_child(_label("All presets: 4 scenes × 4 presets = 16 segments (scene loading comes on top). Results are saved as JSON and text.", 16, Color(0.7, 0.68, 0.8)))


func _build_demo_bar() -> void:
	demo_bar = _screen()
	var p := PanelContainer.new()
	p.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	p.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	p.position = Vector2(-8, 8)
	demo_bar.add_child(p)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 8)
	p.add_child(v)
	var top := HBoxContainer.new()
	top.add_theme_constant_override("separation", 8)
	v.add_child(top)
	top.add_child(_button("◀ Menu", close_demo, 120))
	_route_button = _button("Auto route", func(): set_auto_route(not auto_route), 150, true)
	top.add_child(_route_button)
	top.add_child(_button("Demo UI", _toggle_demo_ui, 120, true))
	var ph := HBoxContainer.new()
	ph.add_theme_constant_override("separation", 8)
	v.add_child(ph)
	var group := ButtonGroup.new()
	for i in 4:
		var b := _button(VBPresets.name_of(i), _demo_preset.bind(i), 96, true)
		b.button_group = group
		ph.add_child(b)
		_demo_preset_buttons.append(b)


func _build_run_panel() -> void:
	run_panel = _screen()
	var p := PanelContainer.new()
	p.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
	p.grow_vertical = Control.GROW_DIRECTION_BEGIN
	p.offset_left = 8
	p.offset_right = -8
	p.offset_bottom = -8
	run_panel.add_child(p)
	var v := VBoxContainer.new()
	p.add_child(v)
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 12)
	v.add_child(h)
	_run_label = _label("", 20, Color(0.92, 0.91, 0.98), false)
	_run_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	h.add_child(_run_label)
	h.add_child(_button("Stop", stop_run, 140))
	_run_bar = ProgressBar.new()
	_run_bar.max_value = 1.0
	_run_bar.step = 0.001
	_run_bar.custom_minimum_size.y = 22
	v.add_child(_run_bar)


func _build_results() -> void:
	results_view = _screen()
	var bg := ColorRect.new()
	bg.color = BG
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	results_view.add_child(bg)
	var v := VBoxContainer.new()
	v.set_anchors_preset(Control.PRESET_FULL_RECT)
	v.offset_left = 16
	v.offset_top = 16
	v.offset_right = -16
	v.offset_bottom = -16
	v.add_theme_constant_override("separation", 10)
	results_view.add_child(v)
	var bh := HFlowContainer.new()
	bh.add_theme_constant_override("h_separation", 10)
	bh.add_theme_constant_override("v_separation", 10)
	v.add_child(bh)
	bh.add_child(_button("◀ Menu", func(): _show(menu), 130))
	bh.add_child(_button("Copy text", func(): _copy(false), 160))
	bh.add_child(_button("Copy JSON", func(): _copy(true), 160))
	bh.add_child(_button("Export to Documents", _export, 260))
	if not OS.has_feature("mobile"):
		bh.add_child(_button("Open folder", func(): OS.shell_open(ProjectSettings.globalize_path(VBReport.DIR)), 180))
	_status = _label("", 17, Color(0.7, 0.9, 0.75))
	v.add_child(_status)
	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	v.add_child(scroll)
	_results_label = Label.new()
	var mono := SystemFont.new()
	mono.font_names = PackedStringArray(["monospace", "DejaVu Sans Mono", "Consolas", "Droid Sans Mono", "Courier New"])
	_results_label.add_theme_font_override("font", mono)
	_results_label.add_theme_font_size_override("font_size", 15)
	scroll.add_child(_results_label)


func _show(screen: Control) -> void:
	for s in [menu, demo_bar, run_panel, results_view]:
		s.visible = s == screen
	overlay.visible = screen == demo_bar or screen == run_panel


# ------------------------------------------------------------------------------ actions

func set_preset(i: int) -> void:
	preset = clampi(i, 0, 3)
	VBPresets.apply(preset)
	if overlay:
		overlay.preset_name = VBPresets.name_of(preset)
	_sync_preset_buttons()


func _sync_preset_buttons() -> void:
	for i in _preset_buttons.size():
		_preset_buttons[i].set_pressed_no_signal(i == preset)
	for i in _demo_preset_buttons.size():
		_demo_preset_buttons[i].set_pressed_no_signal(i == preset)


## Interactive demo with the overlay. Re-opening applies the current preset (scenes are rebuilt).
func open_demo(id: StringName) -> void:
	if is_instance_valid(demo):
		demo.queue_free()
		await get_tree().process_frame
	demo_id = id
	demo = VBScenes.instantiate(id, preset)
	if demo == null:
		return
	stage.add_child(demo)
	VBScenes.after_ready(demo, preset)
	VBScenes.set_demo_ui_visible(demo, _demo_ui_on)
	overlay.scene_name = VBScenes.get_scene(id).title
	overlay.preset_name = VBPresets.name_of(preset)
	overlay.extra = ""
	overlay.reset()
	_route_t = 0.0
	_route_stop = -1
	_sync_preset_buttons()
	_show(demo_bar)


func _toggle_demo_ui() -> void:
	_demo_ui_on = not _demo_ui_on
	if is_instance_valid(demo):
		VBScenes.set_demo_ui_visible(demo, _demo_ui_on)


func _demo_preset(i: int) -> void:
	set_preset(i)
	open_demo(demo_id)


func close_demo() -> void:
	set_auto_route(false)
	if is_instance_valid(demo):
		demo.queue_free()
	demo = null
	_show(menu)


func set_auto_route(on: bool) -> void:
	auto_route = on and demo != null
	_route_button.set_pressed_no_signal(auto_route)
	_route_t = 0.0
	_route_stop = -1
	if not auto_route:
		overlay.extra = ""


func _on_run_pressed(m: String) -> void:
	var only: CheckButton = menu.find_child("OnlyPreset", true, false)
	_start_run(m, VBScenes.ids(), [preset] if only and only.button_pressed else [0, 1, 2, 3])


func _start_run(m: String, scenes: Array, presets: Array) -> void:
	close_demo()
	runner.time_scale = float(_cli.get("scale", 1.0))
	overlay.reset()
	_show(run_panel)
	runner.start(VBRunner.plan(scenes, presets), m)


func stop_run() -> void:
	runner.abort()
	_show(menu)


func _on_segment_started(i: int, total: int, scene: StringName, p: int) -> void:
	overlay.scene_name = VBScenes.get_scene(scene).title
	overlay.preset_name = VBPresets.name_of(p)
	overlay.reset()
	_run_label.text = "%s %d / %d: %s · %s" % [runner.mode.capitalize(), i + 1, total, overlay.scene_name, overlay.preset_name]


func _on_run_finished(report: Dictionary) -> void:
	VBPresets.apply(preset)
	last_report = report
	var saved := VBReport.save(report) if save_results else {}
	if _cli.has("out"):
		VBReport.save(report, String(_cli.out))
	print(VBReport.to_text(report))
	print("VB SAVED: ", saved)
	show_report(report, "Saved: %s" % ", ".join(PackedStringArray(saved.values())) if not saved.is_empty() else "Could not save into %s" % VBReport.DIR)
	if _cli.get("quit", false):
		get_tree().quit()


func show_report(r: Dictionary, status := "") -> void:
	last_report = r
	_results_label.text = VBReport.to_text(r)
	_status.text = status
	_show(results_view)


func _copy(as_json: bool) -> void:
	if last_report.is_empty():
		return
	DisplayServer.clipboard_set(JSON.stringify(last_report, "  ") if as_json else VBReport.to_text(last_report))
	_status.text = "Copied %s to the clipboard." % ("JSON" if as_json else "text")


func _export() -> void:
	if last_report.is_empty():
		return
	var out := VBReport.export_shared(last_report)
	_status.text = ("Exported: %s" % ", ".join(PackedStringArray(out.values()))) if not out.is_empty() else "This device does not allow writing to Documents; use Copy text / Copy JSON."


func _show_saved() -> void:
	var files := VBReport.list_saved()
	if files.is_empty():
		show_report({}, "No saved results yet.")
		_results_label.text = ""
		return
	show_report(VBReport.load_json(files[files.size() - 1]), "Latest of %d saved results: %s" % [files.size(), ProjectSettings.globalize_path(files[files.size() - 1])])


func _process(delta: float) -> void:
	if runner.running:
		_run_bar.value = runner.progress()
		overlay.extra = "Route: %s" % runner.stop_label()
		return
	if auto_route and is_instance_valid(demo):
		var stops := VBScenes.stops(demo_id, false)
		_route_t += delta
		var per := 8.0
		var f := fmod(_route_t / per, float(stops.size()))
		var s := int(f)
		if s != _route_stop:
			_route_stop = s
			VBScenes.enter_stop(demo, stops[s])
		VBScenes.drive(demo, stops[s], f - s)
		overlay.extra = "Route: %s" % stops[s].label


func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_GO_BACK_REQUEST:
		if runner.running:
			stop_run()
		elif demo_bar.visible:
			close_demo()
		elif results_view.visible:
			_show(menu)
		else:
			get_tree().quit()
