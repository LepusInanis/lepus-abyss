extends Control
## "Ночной тест" (diagnostic mode; TASK-ART-010, reworked in TASK-ART-011).
##
## Which v3 step was the owner's "no moonlight" crash: «без теней луны» (overrides
## {sun_shadow: false}) — the only v3 step that took moonlight work away. It is CHEAPER per frame
## than the normal night, but it makes the Compatibility renderer move the moon from its own pass
## into the base pass, i.e. every material needs another shader program, and v3 compiled all of
## them inside one frame. See docs/NIGHT_PERFORMANCE.md.
##
## Now every step first warms its shader variants (VDShaderWarmup, one per frame, behind a cover)
## and records the worst frame of the SWITCH separately from the steady frame time, so "expensive
## state" and "expensive transition" can be told apart on the phone. Each step is written to the
## session log before it starts and its result right after it, so a crash keeps all finished
## steps. «Повторить v3» makes the same switch without the warm-up (risky, once per app start:
## a program that was compiled already stays compiled).
## No numbers are invented: only engine frame times are recorded.

signal closed

const SETTLE := 2.0
const MEASURE := 4.0
## [title, overrides, special]; special: "" | "flip" (repeated switches) | "stay" (long stay)
const STEPS := [
	["ночь как есть", {}, ""],
	["без точечных источников", {"omni": 0}, ""],
	["без теней луны", {"sun_shadow": false}, ""],
	["луна выключена", {"sun": false}, ""],
	["масштаб 3D 0.75", {"scale": 0.75}, ""],
	["без MSAA", {"msaa": 0}, ""],
	["8 точечных источников", {"omni": 8}, ""],
	["тени луны вкл/выкл ×12", {"sun_shadow": false}, "flip"],
	["день-вечер-ночь ×4", {}, "times"],
	["долгая ночь 45 с", {}, "stay"],
]
## The v3 switch without preparation, then the v2 one (glow).
const COLD_STEPS := [
	["ночь как есть", {}, ""],
	["v3: без теней луны, без прогрева", {"sun_shadow": false}, "cold"],
	["v2: glow, без прогрева", {"glow": true}, "cold"],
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
	col.add_child(VDUI.label("%d шагов, около 2 минут, на текущем пресете и стиле. Каждый шаг пишется в журнал до начала.\n«Повторить v3» включает те же режимы без подготовки шейдеров: возможны пауза или вылет." % STEPS.size(), 12, VDUI.TEXT_MUTE))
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
	var safe := VDUI.button("Повторить v3")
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
	add_child(card)
	var mg := VDUI.safe_margins(get_viewport())
	card.position = Vector2(mg.position.x + 12, mg.position.y + 70)
	if app and app.get(&"night_results") is Array and not (app.get(&"night_results") as Array).is_empty():
		results = app.get(&"night_results")
		_show()


func run(cold := false) -> void:
	if app == null:
		return
	var steps: Array = COLD_STEPS if cold else STEPS
	_running = true
	_cancel = false
	_start.text = "Остановить"
	results.clear()
	var keep_over: Dictionary = VDQuality.overrides.duplicate()
	var keep_time: StringName = app.get(&"time_of_day")
	for i in steps.size():
		if _cancel or not is_inside_tree():
			break
		var s: Array = steps[i]
		var o: Dictionary = s[1]
		_status.text = "Шаг %d/%d: %s" % [i + 1, steps.size(), s[0]]
		var why := "night_test %d %s" % [i + 1, s[0]]
		# several frames before the switch: the label is on screen and the log on disk
		await _wait(0.3)
		var switch_ms := 0.0
		if s[2] == "times":
			for k in 12:
				switch_ms = maxf(switch_ms, await _switch({}, [&"day", &"evening", &"night"][k % 3], why, false, 0.5))
		elif s[2] == "flip":
			for k in 24:
				switch_ms = maxf(switch_ms, await _switch(o if k % 2 == 0 else {}, &"night", why, false, 0.25))
		switch_ms = maxf(switch_ms, await _switch(o, &"night", why, s[2] == "cold", SETTLE))
		var r := await _measure(45.0 if s[2] == "stay" else MEASURE)
		r.step = s[0]
		r.overrides = o
		r.cold = s[2] == "cold"
		r.switch_ms = snappedf(switch_ms, 0.1)
		results.append(r)
		app.session.event("night_step", r)
		_show()
	app.call(&"apply_overrides", keep_over, keep_time, "night_test end")
	_running = false
	_start.text = "Начать"
	_status.text = "Готово: результаты сохранены и войдут в «Экспорт»" if not results.is_empty() else "Остановлено"
	if app:
		app.set(&"night_results", results.duplicate())
	_save()


## Switches the look and returns the worst frame from the moment the world is visible again.
func _switch(o: Dictionary, time: StringName, why: String, cold: bool, settle: float) -> float:
	app.call(&"apply_overrides", o.duplicate(), time, why, cold)
	while app.call(&"is_warming") and is_inside_tree():
		await get_tree().process_frame
	var worst := 0.0
	var t := 0.0
	var last := Time.get_ticks_usec()
	while t < settle and not _cancel and is_inside_tree():
		await get_tree().process_frame
		var now := Time.get_ticks_usec()
		var ms := (now - last) / 1000.0
		last = now
		worst = maxf(worst, ms)
		t += ms / 1000.0
	return worst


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
