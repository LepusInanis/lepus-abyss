extends Control
## G01. Keep independent variables separate. The default test changes values
## on the existing directional only. The second test explicitly changes passes.
signal closed

const SETTLE := 2.0
const MEASURE := 4.0
## [title, overrides, time]. Keep the reference frame between unrelated changes.
const STEPS := [
	["ночь как есть", {}, &"night"],
	["луна выключена · 0", {"sun": false}, &"night"],
	["слабая луна · 0.001", {"sun_energy": 0.001}, &"night"],
	["свет восстановлен", {}, &"night"],
	["день", {}, &"day"],
	["вечер", {}, &"evening"],
	["ночь · 45 с", {}, &"night"],
	["снова день", {}, &"day"],
]
const PASS_STEPS := [
	["ночь как есть", {}, &"night"],
	["без теней луны", {"sun_shadow": false}, &"night"],
	["без теней · 0", {"sun_shadow": false, "sun": false}, &"night"],
	["без теней · 0.001", {"sun_shadow": false, "sun_energy": 0.001}, &"night"],
	["без теней · свет возвращён", {"sun_shadow": false}, &"night"],
	["тени по пресету", {}, &"night"],
	["без точечных источников", {"omni": 0}, &"night"],
	["источники по пресету", {}, &"night"],
]

var _trial_index := 1
var _keep_over := {}
var _keep_time: StringName
var _keep_pill := false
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
	col.add_child(VDUI.label("«Начать» проверяет свет и время суток. «Тени и огни» проверяет источники.\nВозможны паузы. На LOW тени всегда выключены. Отчёт доступен в настройках.", 12, VDUI.TEXT_MUTE))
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
	var safe := VDUI.button("Тени и огни")
	safe.pressed.connect(func() -> void:
		if not _running:
			run(true))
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
	col.add_child(VDUI.label("Ночь при новом запуске · выберите масштаб и закройте приложение кнопкой ниже.\nОткройте G01.2 снова. При 0.5 и 0.75 MSAA выключен. Проверка на один запуск.", 12, VDUI.TEXT_MUTE))
	var scales := HBoxContainer.new()
	scales.add_theme_constant_override(&"separation", 8)
	col.add_child(scales)
	var group := ButtonGroup.new()
	for i in VDPreview.TRIALS.size():
		var option := VDUI.button(["0.5", "0.75", "1.0", "1.0 без MSAA"][i])
		option.toggle_mode = true
		option.button_group = group
		option.button_pressed = i == _trial_index
		option.custom_minimum_size = Vector2(96, 48)
		option.pressed.connect(func() -> void: _trial_index = i)
		scales.add_child(option)
	var launch := VDUI.button("Закрыть для теста", true)
	launch.custom_minimum_size = Vector2(180, 48)
	launch.pressed.connect(func() -> void:
		if _running:
			_status.text = "Сначала остановите текущий тест"
		elif app and not app.schedule_trial(_trial_index):
			_status.text = "Не удалось сохранить запуск")
	scales.add_child(launch)
	add_child(card)
	var mg := VDUI.safe_margins(get_viewport())
	card.position = Vector2(mg.position.x + 12, mg.position.y + 70)
	if app and app.get(&"night_results") is Array and not (app.get(&"night_results") as Array).is_empty():
		results = app.get(&"night_results")
		_show()


func run(passes := false) -> void:
	if app == null or _running or app.is_warming():
		return
	var steps: Array = PASS_STEPS if passes else STEPS
	_running = true
	_cancel = false
	_start.text = "Остановить"
	results = []
	_table.text = ""
	_keep_over = VDQuality.overrides.duplicate()
	_keep_time = app.time_of_day
	_keep_pill = app._pill.visible
	app._pill.visible = false
	app._in_test = true
	for i in steps.size():
		var s: Array = steps[i]
		_status.text = "Шаг %d/%d · %s" % [i + 1, steps.size(), s[0]]
		await _wait(0.3)
		if _cancel:
			break
		var timing := await _switch(s[1], s[2], "night_test %d %s" % [i + 1, s[0]])
		if _cancel:
			break
		var r := await _measure(45.0 if not passes and i == 6 else MEASURE)
		if _cancel:
			break
		r.merge(timing)
		r.step = s[0]
		r.overrides = s[1]
		r.actual = app._probe()
		results.append(r)
		app.session.event("night_step", r)
		_show()
	if _running:
		_status.text = "Остановлено" if _cancel else "Готово · результаты войдут в отчёт"
		stop_test()


## Synchronous rollback also for Android Back, replacing a panel or closing
## it during an await. Never depend on a freed panel resuming its coroutine.
func stop_test() -> void:
	if not _running:
		return
	_running = false
	_cancel = true
	app._in_test = false
	app._pill.visible = _keep_pill
	app.apply_overrides(_keep_over, _keep_time, "night_test end")
	_start.text = "Начать"
	app.night_results = results.duplicate()
	_save()


## Wall time includes synchronous setup, any warm-up and the first visible
## frame. Keep the slowest subsequent frame separate from the switch.
func _switch(o: Dictionary, time: StringName, why: String) -> Dictionary:
	var start := Time.get_ticks_usec()
	app.apply_overrides(o, time, why)
	while app.is_warming() and not _cancel:
		await get_tree().process_frame
	if _cancel:
		return {}
	var ready_at := Time.get_ticks_usec()
	await get_tree().process_frame
	var first := Time.get_ticks_usec()
	var last := first
	var worst := 0.0
	while not _cancel and ((last - first) < SETTLE * 1e6 or app.location.is_transitioning()):
		await get_tree().process_frame
		var now := Time.get_ticks_usec()
		worst = maxf(worst, (now - last) / 1000.0)
		last = now
	return {"switch_ms": (first - start) / 1000.0, "setup_ms": (ready_at - start) / 1000.0,
		"first_ms": (first - ready_at) / 1000.0, "settle_max_ms": worst}


func _wait(sec: float) -> void:
	var t := 0.0
	while t < sec and not _cancel and is_inside_tree():
		await get_tree().process_frame
		t += get_process_delta_time()


func _measure(sec: float) -> Dictionary:
	var times := PackedFloat32Array()
	var t := 0.0
	var draw := 0
	var last := Time.get_ticks_usec()
	while t < sec and not _cancel and is_inside_tree():
		await get_tree().process_frame
		var now := Time.get_ticks_usec()
		var d := maxf(0.000001, (now - last) / 1e6)
		last = now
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
	lines.append("%-34s %6s %9s %7s %7s %5s %6s" % ["шаг", "FPS", "перех,мс", "мс ср", "P95", "draw", "видео"])
	for r: Dictionary in results:
		lines.append("%-34s %6.1f %9.0f %7.1f %7.1f %5d %6.0f" % [r.step, r.get("fps_avg", 0.0), r.get("switch_ms", 0.0), r.get("ms_avg", 0.0),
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
