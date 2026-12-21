extends Control
## "Ночной тест" (TASK-ART-010 diagnostic mode): measures the night scene on the phone with one
## suspect changed at a time, so the owner's device tells which part of the night frame is
## expensive. Steps run from safest to riskiest; each step is written to the session log before
## it starts, so if the phone closes the app the next start names the step. The last steps
## re-create the v2 night (post glow + many point lights) and are marked as risky.
## Results: user://diagnostics/night_test-*.json / .txt (+ Documents where allowed), and the
## diagnostics export. No numbers are invented: only engine frame times are recorded.

signal closed

const SETTLE := 2.5
const MEASURE := 5.0
## [title, overrides, risky]
const STEPS := [
	["v3 ночь, как есть", {}, false],
	["без точечных источников", {"omni": 0}, false],
	["без теней луны", {"sun_shadow": false}, false],
	["масштаб 3D 0.75", {"scale": 0.75}, false],
	["без MSAA", {"msaa": 0}, false],
	["8 точечных источников", {"omni": 8}, true],
	["glow как в v2", {"glow": true}, true],
	["v2: glow + 8 источников", {"glow": true, "omni": 8}, true],
]

var allows_movement := true
var app: Node
var results: Array = []
var _status: Label
var _table: Label
var _start: Button
var _running := false
var _cancel := false


func setup(p_app: Node) -> void:
	app = p_app


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	var card := PanelContainer.new()
	card.add_theme_stylebox_override(&"panel", VDUI.box(VDUI.PANEL, 16, VDUI.RIM))
	var m := MarginContainer.new()
	for k in [&"margin_left", &"margin_right", &"margin_top", &"margin_bottom"]:
		m.add_theme_constant_override(k, 12)
	card.add_child(m)
	var col := VBoxContainer.new()
	col.add_theme_constant_override(&"separation", 6)
	m.add_child(col)
	col.add_child(VDUI.label("Ночной тест · диагностика", 17, VDUI.TEXT, true))
	col.add_child(VDUI.label("%d шагов по %.0f с ночью на текущем пресете. Последние шаги повторяют ночь v2 и могут\nснова вызвать падение — шаг записывается заранее и будет показан после перезапуска." % [STEPS.size(), SETTLE + MEASURE], 12, VDUI.TEXT_MUTE))
	_status = VDUI.label("Готов", 14, VDUI.ACCENT_HI)
	col.add_child(_status)
	_table = VDUI.label("", 13, VDUI.TEXT_DIM)
	_table.add_theme_font_override(&"font", VDUI.font())
	col.add_child(_table)
	var row := HBoxContainer.new()
	row.add_theme_constant_override(&"separation", 8)
	col.add_child(row)
	_start = VDUI.button("Начать", true)
	_start.pressed.connect(func() -> void:
		if _running:
			_cancel = true
		else:
			run())
	var safe := VDUI.button("Без рискованных")
	safe.pressed.connect(func() -> void:
		if not _running:
			run(false))
	var reset := VDUI.button("Сбросить безопасный режим")
	reset.pressed.connect(func() -> void:
		if not _running and app:
			app.set(&"safe_step", 0)
			app.call(&"apply_overrides", {}, app.get(&"time_of_day"), "reset")
			_status.text = "Безопасный режим сброшен")
	var close := VDUI.button("Закрыть")
	close.pressed.connect(func() -> void:
		_cancel = true
		closed.emit())
	for b in [_start, safe, reset, close]:
		b.custom_minimum_size = Vector2(150, 48)
		row.add_child(b)
	add_child(card)
	var mg := VDUI.safe_margins(get_viewport())
	card.position = Vector2(mg.position.x + 12, mg.position.y + 70)
	if app and app.get(&"night_results") is Array and not (app.get(&"night_results") as Array).is_empty():
		results = app.get(&"night_results")
		_show()


func run(with_risky := true) -> void:
	if app == null:
		return
	_running = true
	_cancel = false
	_start.text = "Остановить"
	results.clear()
	var keep_over: Dictionary = VDQuality.overrides.duplicate()
	var keep_time: StringName = app.get(&"time_of_day")
	var steps := STEPS.filter(func(s: Array) -> bool: return with_risky or not s[2])
	for i in steps.size():
		if _cancel or not is_inside_tree():
			break
		var s: Array = steps[i]
		_status.text = "Шаг %d/%d: %s%s" % [i + 1, steps.size(), s[0], "  (рискованный)" if s[2] else ""]
		app.call(&"apply_overrides", (s[1] as Dictionary).duplicate(), &"night", "night_test %d %s" % [i + 1, s[0]])
		await _wait(SETTLE)
		var r := await _measure(MEASURE)
		r.step = s[0]
		r.overrides = s[1]
		r.risky = s[2]
		results.append(r)
		_show()
	app.call(&"apply_overrides", keep_over, keep_time, "night_test end")
	_running = false
	_start.text = "Начать"
	_status.text = "Готово: результаты сохранены и войдут в «Экспорт»" if not results.is_empty() else "Остановлено"
	if app:
		app.set(&"night_results", results.duplicate())
	_save()


func _wait(sec: float) -> void:
	var t := 0.0
	while t < sec and not _cancel and is_inside_tree():
		await get_tree().process_frame
		t += get_process_delta_time()


func _measure(sec: float) -> Dictionary:
	var times := PackedFloat32Array()
	var t := 0.0
	var draw := 0
	while t < sec and not _cancel and is_inside_tree():
		await get_tree().process_frame
		var d := get_process_delta_time()
		times.append(d * 1000.0)
		t += d
		draw = maxi(draw, int(Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME)))
	var r := {"frames": times.size(), "draw_max": draw,
		"video_mb": snappedf(Performance.get_monitor(Performance.RENDER_VIDEO_MEM_USED) / 1048576.0, 0.1),
		"static_mb": snappedf(OS.get_static_memory_usage() / 1048576.0, 0.1)}
	if times.is_empty():
		return r
	var sorted := times.duplicate()
	sorted.sort()
	var sum := 0.0
	for v in times:
		sum += v
	var n := sorted.size()
	r.ms_avg = snappedf(sum / n, 0.01)
	r.fps_avg = snappedf(1000.0 / (sum / n), 0.1)
	r.ms_p95 = snappedf(sorted[mini(int(n * 0.95), n - 1)], 0.01)
	r.ms_max = snappedf(sorted[n - 1], 0.01)
	if app and app.get(&"location"):
		var loc: VDLocation = app.get(&"location")
		r.lights = loc.stats.get("lights", 0)
		r.glow = loc.env.glow_enabled
		r.msaa = loc.get_viewport().msaa_3d
		r.scale = loc.get_viewport().scaling_3d_scale
	return r


func _show() -> void:
	var lines := PackedStringArray()
	lines.append("%-26s %6s %8s %8s %5s %6s" % ["шаг", "FPS", "мс ср", "P95", "draw", "видео"])
	for r: Dictionary in results:
		lines.append("%-26s %6.1f %8.1f %8.1f %5d %6.0f" % [r.step, r.get("fps_avg", 0.0), r.get("ms_avg", 0.0),
			r.get("ms_p95", 0.0), r.get("draw_max", 0), r.get("video_mb", 0.0)])
	if VDDiagnostics.is_software():
		lines.append("Программный рендер: не замер устройства")
	_table.text = "\n".join(lines)


func _save() -> void:
	if results.is_empty():
		return
	var d := {"app": "Lepus: Abyss - Visual Preview", "test": "night", "time": Time.get_datetime_string_from_system(),
		"model": OS.get_model_name(), "gpu": RenderingServer.get_video_adapter_name(),
		"preset": VDQuality.NAMES[int(app.get(&"quality"))], "style": String(app.get(&"style")),
		"software_renderer": VDDiagnostics.is_software(), "results": results}
	var stamp := Time.get_datetime_string_from_system().replace(":", "-")
	for dir in ["user://diagnostics", OS.get_system_dir(OS.SYSTEM_DIR_DOCUMENTS)]:
		if dir == "":
			continue
		var base: String = dir if dir.begins_with("user://") else dir.path_join("LepusAbyssPreview")
		DirAccess.make_dir_recursive_absolute(base)
		var p := base.path_join("night_test-%s" % stamp)
		VDSessionLog._write(p + ".json", JSON.stringify(d, "  "))
		VDSessionLog._write(p + ".txt", _table.text)
