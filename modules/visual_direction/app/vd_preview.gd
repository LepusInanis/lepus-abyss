class_name VDPreview
extends Node
## "Lepus: Abyss - Visual Preview" 0.4.0 (diagnostic build of TASK-ART-011): the owner's on-device viewer (TASK-ART-008 prototypes, TASK-ART-009 overhaul, TASK-ART-010 RPG foundation).
## TASK-ART-009 (v2): the approved look B, the look C and Auto (C in the evening and at night) at any
## preset, day / evening / night with smooth transitions; style A only as the development archive
## (key 0 or the --archive argument). The mobile HUD with a
## movable hero, menu prototypes (inventory, building, farming, character, talents, creatures,
## tutorial), live FPS and an exportable diagnostics report.
##
## Desktop keys: WASD / arrows move, 1 2 3 look B / C / Auto (0 archive A), N time of day, Q preset,
## H hide UI, F1 diagnostics,
## mouse wheel zoom. Android: joystick, pinch to zoom, the top pill for the preview controls.

## Menu prototypes: loaded only if their script exists, so the app works with any subset.
## Panel contract: extends Control, emits `closed`, optional `setup(app: VDPreview)`.
const PANELS := {
	&"inventory": "res://modules/visual_direction/menus/vd_bags.gd",   # 0.2 grid: menus/vd_inventory.gd (archive)
	&"loot": "res://modules/visual_direction/menus/vd_loot.gd",
	&"station_smithy": "res://modules/visual_direction/menus/vd_station.gd",
	&"station_workbench": "res://modules/visual_direction/menus/vd_station.gd",
	&"station_campfire": "res://modules/visual_direction/menus/vd_station.gd",
	&"build": "res://modules/visual_direction/menus/vd_build.gd",
	&"farm": "res://modules/visual_direction/menus/vd_farm.gd",
	&"character": "res://modules/visual_direction/menus/vd_character.gd",
	&"talents": "res://modules/visual_direction/menus/vd_talents.gd",
	&"creatures": "res://modules/visual_direction/menus/vd_creature_gallery.gd",
	&"bestiary": "res://modules/visual_direction/menus/vd_bestiary.gd",
	&"tutorial": "res://modules/visual_direction/menus/vd_tutorial.gd",
	&"creator": "res://modules/visual_direction/menus/vd_creator.gd",
	&"night_test": "res://modules/visual_direction/app/vd_night_test.gd",
	&"settings": "res://modules/visual_direction/menus/vd_settings.gd",
	&"map": "res://modules/visual_direction/menus/vd_map.gd",
	&"encyclopedia": "res://modules/visual_direction/menus/vd_encyclopedia.gd",
	&"journal": "res://modules/visual_direction/menus/vd_journal.gd",
	&"hud_editor": "res://modules/visual_direction/ui/vd_hud_editor.gd",
}
const PANEL_NAMES := {
	&"inventory": "Рюкзак и сумки", &"loot": "Добыча (разделка, обыск)",
	&"station_smithy": "Кузница (профессии)", &"station_workbench": "Верстак (профессии)", &"station_campfire": "Костёр (кулинария)", &"build": "Строительство", &"farm": "Огород", &"character": "Персонаж",
	&"talents": "Дерево талантов", &"creatures": "Галерея моделей (инструмент разработчика)", &"bestiary": "Бестиарий", &"tutorial": "Обучение",
	&"creator": "Создание персонажа",
	&"night_test": "Ночной тест", &"settings": "Настройки", &"map": "Карта", &"encyclopedia": "Энциклопедия",
	&"journal": "Профессии", &"hud_editor": "Расположение кнопок",
}
## Context action of the interact button: nearest place within its radius -> [icon, radius].
const CONTEXT := {
	&"garden": [&"action_harvest", 5.2], &"campfire": [&"action_sit", 2.8], &"dock": [&"action_fish", 3.2],
	&"forge": [&"action_craft", 4.6], &"house": [&"action_door", 5.6],
}
const SETTINGS := "user://preview.cfg"
const STABLE_SECONDS := 6.0
const WALK := 1.5
const RUN := 4.6

var location: VDLocation
var camera: VDCamera
var hud: VDHud
var diag: VDDiagnostics
var session: VDSessionLog   ## crash-surviving log (app/vd_session_log.gd)
var hero_look: Dictionary = {}   ## hero appearance (VDRaces draft), set in the creator, saved
var hero_kit: StringName = &"traveller"   ## demo gear kit on the hero (VDGear.KITS)
var _inventory: VDInvModel


## The demo inventory shared by the bag and loot windows (so loot lands in the same bags).
func inventory_model() -> VDInvModel:
	if _inventory == null:
		_inventory = VDInvModel.demo()
	return _inventory
var night_results: Array = []   ## last "Ночной тест" run, part of the export
var style: StringName = &"B"
var night := false
var time_of_day: StringName = &"day"
var archive := false   ## shows style A (development archive)
var quality := VDQuality.MEDIUM
## Developer tools: the style / time / preset / FPS pill and the list of every prototype. Off by
## default (settings, "Диагностика", or the --dev argument): the player sees only the game HUD.
var dev_mode := false
var fps_mode := 0       ## 0 hidden, 1 FPS, 2 full diagnostics
var _hud_layout := {}
var _panel_id: StringName = &""
var _parents: Array = []        ## [[panel id, tab]]: menus to return to
var _map_texture: Texture2D

var _ui_layer: CanvasLayer
var _panel_layer: CanvasLayer
var _backdrop: TextureRect   ## frozen world frame behind a full-screen menu
var _top_layer: CanvasLayer
var _pill: PanelContainer
var _style_chips: Array[Button] = []
var _night_chip: Button
var _preset_chip: Button
var _fps_label: Label
var _sheet: Control
var _diag_box: PanelContainer
var _diag_label: Label
var _panel: Control
var _pending_time := -1.0
var _dash := Vector3.ZERO
var _dash_t := 0.0
var _blocking := false
var _ui_hidden := false
var _context: StringName = &"?"   ## "?" forces a refresh
## Auto safe mode: a protection, not the fix. It reacts only to a frame rate that STAYS low
## (SAFE_FRAMES slow frames over SAFE_SECONDS); one long frame never counts (in v3 a single
## compile stall triggered it, and each step then caused the next stall). Every step's shader
## variants are warmed before it is applied.
const SAFE_FPS := 10
const SAFE_SECONDS := 3.0
const SAFE_FRAMES := 12
const SAFE_STEPS := [{}, {"omni": 0, "glow": false, "shadow_dist": 18.0},
	{"omni": 0, "glow": false, "shadow_dist": 18.0, "msaa": 0},
	{"omni": 0, "glow": false, "msaa": 0, "sun_shadow": false}]
var safe_step := 0
var _low_t := 0.0
var _low_n := 0
var _warming := false
var _warm_runs := 0
var _in_test := false
# A one-shot scale request is consumed before creating any 3D camera.
const TRIAL_PATH := "user://scale_once.cfg"
const TRIALS := [{"scale": 0.5}, {"scale": 0.75}, {"scale": 1.0}, {"scale": 1.0, "msaa": 0}]
var scale_trial := {}
var _native_recovery := false
var _saved_time: StringName
var _trial_frames := 0
var _graphics_change := 0
var _draw_pending := false
var _cover: ColorRect        ## "Подготовка графики" while shader variants compile
var _cover_label: Label
var _cover_bar: ProgressBar
signal warmed
var _grace := 6.0


func _ready() -> void:
	diag = VDDiagnostics.new()
	add_child(diag)
	session = VDSessionLog.new()
	session.diag = diag
	session.probe = _probe
	add_child(session)
	_load_settings()
	var note := VDSessionLog.summary(session.previous)
	# An abnormal foreground end can occur long after the preset sentinel
	# expired. A normal exit / Android background eviction is not a GPU crash.
	var prev := session.previous
	var unfinished: bool = prev.get("abnormal", false) == true and not prev.get("old", false)
	var pending: bool = not diag.crashed_before.is_empty() and not diag.crashed_before.get("old", false)
	VDQuality.overrides = {}
	var recover: bool = unfinished or (pending and prev.get("state", "") not in ["paused", "exited"])
	_saved_time = time_of_day
	scale_trial = consume_trial(recover)
	if recover:
		session.event("recover", {"saved_quality": quality, "saved_time": time_of_day, "pending": pending})
		quality = VDQuality.LOW
		_native_recovery = true
		time_of_day = &"day"
		night = false
		_save_settings()
		note = "Прошлый запуск прервался. Включены LOW, день и масштаб 1.0. Журнал доступен в диагностике."
	elif not scale_trial.is_empty():
		VDQuality.overrides = scale_trial.duplicate()
		night = true
		time_of_day = &"night"
		session.event("trial_boot", {"overrides": scale_trial, "preset": quality, "style": style})
	# Stock LOW is itself scaled to 0.75. Keep the restart on a direct target
	# until an explicit preset change. A one-shot trial takes precedence.
	if _native_recovery and scale_trial.is_empty():
		VDQuality.overrides = {"scale": 1.0}
	location = VDLocation.new()
	location.target_trace = _trace_target
	location.style = style
	location.night = night
	location.time_of_day = time_of_day
	location.quality = quality
	location.hero_look = hero_look
	diag.mark_pending(_pending_info())
	_pending_time = 0.0
	VDTouchScroll.watch(self)
	get_viewport().disable_3d = true   # nothing is drawn before its shaders are ready
	_before_graphics("start")
	add_child(location)   # VDLocation._ready configures itself
	if location.time_of_day != time_of_day:
		location.configure(style, night, quality, time_of_day)
	location.smooth = true   # later look / time changes blend (no rebuild between B and C)
	camera = VDCamera.new()
	camera.target = location.hero
	camera.distance = 21.0
	add_child(camera)
	camera.snap()
	location.rebuilt.connect(_on_rebuilt)
	location.hero.auto_locomotion = true
	_wear_kit()
	_build_ui()
	_refresh_toolbar()
	if note != "":
		hud.toast(note)
	warm("start", location.preset)


## Close explicitly, never reconfigure a live scene at the end of a test.
func schedule_trial(index: int) -> bool:
	if _warming or _in_test or index < 0 or index >= TRIALS.size():
		return false
	var cf := ConfigFile.new()
	cf.set_value("trial", "index", index)
	if cf.save(TRIAL_PATH) != OK:
		return false
	session.event("trial_next_launch", {"target": TRIALS[index], "current": _probe()})
	diag.clear_pending()
	session.close()
	get_tree().quit()
	return true


static func consume_trial(recover: bool) -> Dictionary:
	if not FileAccess.file_exists(TRIAL_PATH):
		return {}
	var cf := ConfigFile.new()
	var ok := cf.load(TRIAL_PATH) == OK
	if DirAccess.remove_absolute(ProjectSettings.globalize_path(TRIAL_PATH)) != OK or recover or not ok:
		return {}
	var index: Variant = cf.get_value("trial", "index", -1)
	if index is int and index >= 0 and index < TRIALS.size():
		return TRIALS[index].duplicate()
	return {}


func _trace_target(kind: String, current: Dictionary, target: Dictionary) -> void:
	session.event(kind, {"id": _graphics_change, "current": current, "target": target,
		"time": time_of_day, "style": style, "preset": VDQuality.NAMES[quality],
		"shadow": location.sun.shadow_enabled if location.sun else false,
		"glow": location.env.glow_enabled if location.env else false, "trial": scale_trial})


# ------------------------------------------------------------------ settings

func _load_settings() -> void:
	quality = VDQuality.MEDIUM if OS.has_feature("mobile") else VDQuality.HIGH
	var cf := ConfigFile.new()
	archive = "--archive" in OS.get_cmdline_user_args()
	if cf.load(SETTINGS) == OK:
		style = StringName(cf.get_value("preview", "style", "B"))
		night = bool(cf.get_value("preview", "night", false))
		time_of_day = StringName(cf.get_value("preview", "time", "night" if night else "day"))
		quality = clampi(int(cf.get_value("preview", "quality", quality)), 0, 3)
		_native_recovery = quality == VDQuality.LOW and cf.get_value("preview", "native_recovery", false) == true
		dev_mode = cf.get_value("preview", "dev", false) == true
		fps_mode = clampi(int(cf.get_value("preview", "fps", 0)), 0, 2)
		_hud_layout = VDHudLayout.normalize(cf.get_value("interface", "hud", {}))
		var hl: Variant = cf.get_value("hero", "look", {})
		if hl is Dictionary and StringName((hl as Dictionary).get("race", "")) in VDRaces.IDS:
			hero_look = hl
		var hk := StringName(cf.get_value("hero", "kit", "traveller"))
		hero_kit = hk if hk == &"" or VDGear.KITS.has(hk) else &"traveller"
	dev_mode = dev_mode or "--dev" in OS.get_cmdline_user_args()
	if style not in VDStyle.LOOKS and not (archive and style == &"A"):
		style = &"B"   # 0.1.0 settings may hold A: the owner approved B
	if not VDLocation.DUSK.has(time_of_day):
		time_of_day = &"day"
	night = time_of_day == &"night"


func _save_settings() -> void:
	var cf := ConfigFile.new()
	cf.set_value("preview", "style", String(style))
	var saved := time_of_day if scale_trial.is_empty() else _saved_time
	cf.set_value("preview", "night", saved == &"night")
	cf.set_value("preview", "time", String(saved))
	cf.set_value("preview", "quality", quality)
	cf.set_value("preview", "native_recovery", _native_recovery)
	cf.set_value("preview", "dev", dev_mode)
	cf.set_value("preview", "fps", fps_mode)
	cf.set_value("interface", "hud", _hud_layout)
	if not hero_look.is_empty():
		cf.set_value("hero", "look", hero_look)
	cf.set_value("hero", "kit", String(hero_kit))
	cf.save(SETTINGS)


func _pending_info() -> Dictionary:
	return {"preset": VDQuality.NAMES[quality], "level": quality, "style": String(style),
		"time": Time.get_datetime_string_from_system()}


## Changes the look. A new preset is recorded first (crash sentinel) and confirmed after a few
## seconds of rendering, so a driver crash on the owner's phone is reported on the next start.
## Look B / C / auto (or archive A) and time of day blend smoothly; only a preset change rebuilds.
func set_look(p_style: StringName, p_night: bool, p_quality: int, p_time: StringName = &"") -> void:
	if _in_test:
		return
	_apply_look(p_style, p_night, p_quality, p_time)


func _apply_look(p_style: StringName, p_night: bool, p_quality: int, p_time: StringName) -> void:
	var preset_changed := p_quality != quality
	style = p_style
	time_of_day = p_time if VDLocation.DUSK.has(p_time) else (&"night" if p_night else &"day")
	night = time_of_day == &"night"
	quality = p_quality
	if preset_changed:
		if _native_recovery:
			_native_recovery = false
			if scale_trial.is_empty():
				VDQuality.overrides.erase("scale")
		diag.mark_pending(_pending_info())
		_pending_time = 0.0
	_grace = 6.0
	var p := VDQuality.get_preset(quality, VDQuality.is_mobile(), VDRenderTarget.needs_post(location.env, false))
	var cold := preset_changed or VDShaderWarmup.missing(location, VDShaderWarmup.play_states(p)) > 0
	_before_graphics("look")
	if cold:
		_set_warming(true)   # hide the world first: the new state must not be drawn cold
	location.configure(style, night, quality, time_of_day)
	if not _in_test:
		_save_settings()
	_refresh_toolbar()
	diag.reset()
	if cold:
		warm("look", location.preset)


## Compiles every light state of preset `p` behind a cover, a few milliseconds per frame, then
## shows the world again. The log gets an event before and after, so a crash here is visible too.
func warm(why: String, p: Dictionary, extra_states: Array = []) -> void:
	_warm_runs += 1
	_set_warming(true)
	var states := VDShaderWarmup.play_states(p) + extra_states
	session.event("warmup", {"why": why, "states": states.map(VDShaderWarmup.state_key), "missing": VDShaderWarmup.missing(location, states)})
	var w := VDShaderWarmup.new()
	w.target_trace = _trace_target
	add_child(w)
	var last := {"state": ""}
	w.progress.connect(func(i: int, n: int, state: String) -> void:
		if last.state != state:
			last.state = state
			session.event("before_warm_state", {"id": _graphics_change, "state": state, "index": i, "total": n})
		_cover_bar.max_value = n
		_cover_bar.value = i)
	var t0 := Time.get_ticks_msec()
	await w.run(location, location.sun, location.env, states)
	session.event("warmup_done", {"why": why, "compiled": w.compiled, "worst_ms": int(w.worst_ms), "total_ms": Time.get_ticks_msec() - t0})
	w.queue_free()
	_warm_runs -= 1
	if _warm_runs > 0:
		return   # a newer request still runs and will show the world
	_set_warming(false)
	_grace = 6.0
	diag.reset()
	warmed.emit()


func is_warming() -> bool:
	return _warming


func _set_warming(on: bool) -> void:
	_warming = on
	if _cover == null and on:
		var layer := CanvasLayer.new()
		layer.layer = 20
		add_child(layer)
		_cover = ColorRect.new()
		_cover.color = VDUI.PANEL
		_cover.color.a = 1.0
		_cover.set_anchors_preset(Control.PRESET_FULL_RECT)
		layer.add_child(_cover)
		var v := VBoxContainer.new()
		v.set_anchors_preset(Control.PRESET_CENTER)
		v.grow_horizontal = Control.GROW_DIRECTION_BOTH
		v.grow_vertical = Control.GROW_DIRECTION_BOTH
		v.add_theme_constant_override(&"separation", 12)
		_cover.add_child(v)
		_cover_label = VDUI.label("Подготовка графики", 18, VDUI.TEXT, true)
		_cover_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		v.add_child(_cover_label)
		_cover_bar = ProgressBar.new()
		_cover_bar.show_percentage = false
		_cover_bar.custom_minimum_size = Vector2(300, 6)
		_cover_bar.add_theme_stylebox_override(&"background", VDUI.box(Color(1, 1, 1, 0.08), 3))
		_cover_bar.add_theme_stylebox_override(&"fill", VDUI.box(VDUI.ACCENT, 3))
		v.add_child(_cover_bar)
	if _cover:
		_cover.visible = on
		_cover_bar.value = 0
	_update_world_draw()


## The main viewport draws 3D unless a full-screen menu covers it or shaders are being prepared.
func _update_world_draw() -> void:
	get_viewport().disable_3d = _warming or _backdrop != null


## Write the target before changing light passes, viewport buffers or the point pool.
func _before_graphics(why: String) -> void:
	_graphics_change += 1
	var p := VDQuality.get_preset(quality, VDQuality.is_mobile(), VDRenderTarget.needs_post(location.env, false))
	session.event("before_configure", {"id": _graphics_change, "why": why, "time": time_of_day,
		"style": style, "preset": VDQuality.NAMES[quality], "overrides": VDQuality.overrides,
		"shadow": int(p.shadow) > 0 and p.sun_shadow, "shadow_size": p.shadow,
		"omni": p.omni, "msaa_samples": p.msaa, "scale": p.scale, "glow_allowed": p.glow})
	_draw_pending = true


func apply_overrides(o: Dictionary, time: StringName, why: String) -> void:
	session.event("overrides", {"why": why, "overrides": o, "from": _probe()})
	VDQuality.overrides = o.merged(scale_trial, true)
	if _native_recovery and scale_trial.is_empty():
		VDQuality.overrides.scale = 1.0
	_apply_look(style, time == &"night", quality, time)


func _probe() -> Dictionary:
	var d := {"style": String(style), "time": String(time_of_day), "preset": VDQuality.NAMES[quality], "safe": safe_step}
	if location and location.env:
		var ld := location.describe()
		d.dusk = ld.dusk
		d.lights = ld.get("lights", 0)
		d.light_sources = ld.get("light_sources", 0)
		d.glow = location.env.glow_enabled
		d.msaa = get_viewport().msaa_3d
		d.scale = get_viewport().scaling_3d_scale
		d.shadow = location.sun.shadow_enabled
		d.sun_visible = location.sun.is_visible_in_tree()
		d.sun_energy = location.sun.light_energy
		d.shadow_opacity = location.sun.shadow_opacity
		d.window = str(get_viewport().get_window().size)
		d.render_target = VDRenderTarget.snapshot(get_viewport())
		d.post = VDRenderTarget.needs_post(location.env) or not is_equal_approx(d.scale, 1.0)
		d.scale_trial = scale_trial
		d.buffer_mib = Performance.get_monitor(Performance.RENDER_BUFFER_MEM_USED) / 1048576.0
		d.video_mib = Performance.get_monitor(Performance.RENDER_VIDEO_MEM_USED) / 1048576.0
	if not VDQuality.overrides.is_empty():
		d.overrides = VDQuality.overrides
	return d


## Steps the night load down when the frame rate collapses (not while a test or rebuild runs).
func _watch_fps(delta: float) -> void:
	_grace -= delta
	var testing := _panel != null and _panel.has_method(&"run")
	if _grace > 0.0 or testing or _warming or safe_step >= SAFE_STEPS.size() - 1 or VDDiagnostics.is_software():
		_low_t = 0.0
		_low_n = 0
		return
	if not is_low_frame(delta):
		_low_t = 0.0
		_low_n = 0
		return
	_low_t += minf(delta, 0.5)
	_low_n += 1
	if _low_t < SAFE_SECONDS or _low_n < SAFE_FRAMES:
		return
	_low_n = 0
	_low_t = 0.0
	safe_step += 1
	var o: Dictionary = (SAFE_STEPS[safe_step] as Dictionary).duplicate()
	session.event("safe_mode", {"step": safe_step, "fps": Engine.get_frames_per_second(), "overrides": o})
	apply_overrides(o, time_of_day, "safe_mode %d" % safe_step)
	hud.toast("Низкий FPS: безопасный режим %d (%s). Сброс — в настройках." % [safe_step,
		{1: "без точечного света, короткие тени", 2: "+ без MSAA", 3: "+ без теней"}[safe_step]])


static func is_low_frame(delta: float) -> bool:
	return delta > 1.0 / SAFE_FPS


func _on_rebuilt() -> void:
	camera.target = location.hero
	location.hero.auto_locomotion = true
	_wear_kit()
	if _blocking:
		_blocking = false
	if hud:
		_equip_active()


# ------------------------------------------------------------------ UI

func _build_ui() -> void:
	_ui_layer = CanvasLayer.new()
	_ui_layer.layer = 1
	add_child(_ui_layer)
	hud = VDHud.new()
	hud.set_custom(_hud_layout)
	_ui_layer.add_child(hud)
	hud.open_menu.connect(_on_open_menu)
	hud.use_item.connect(_on_use)
	hud.pick_up.connect(_on_pick_up)
	hud.interact.connect(_on_interact)
	hud.dodge.connect(_on_dodge)
	hud.block.connect(_on_block)
	hud.slot_changed.connect(func(_s: int) -> void: _equip_active())
	_equip_active()

	_panel_layer = CanvasLayer.new()
	_panel_layer.layer = 2
	add_child(_panel_layer)
	_top_layer = CanvasLayer.new()
	_top_layer.layer = 3
	add_child(_top_layer)

	# compact preview pill (top centre): style, time of day, preset, FPS, menu
	_pill = PanelContainer.new()
	_pill.add_theme_stylebox_override(&"panel", VDUI.box(VDUI.GLASS, 22, VDUI.RIM))
	var row := HBoxContainer.new()
	row.add_theme_constant_override(&"separation", 4)
	_pill.add_child(row)
	for s in ((VDStyle.LOOKS + [&"A"]) if archive else VDStyle.LOOKS):
		var b := VDUI.chip("Авто" if s == &"auto" else String(s))
		b.tooltip_text = VDStyle.display_name(s)
		var sid: StringName = s
		b.pressed.connect(func() -> void: set_look(sid, night, quality, time_of_day))
		row.add_child(b)
		_style_chips.append(b)
	_night_chip = VDUI.chip("День")
	_night_chip.pressed.connect(func() -> void: set_look(style, false, quality, _next_time()))
	row.add_child(_night_chip)
	_preset_chip = VDUI.chip("MEDIUM")
	_preset_chip.pressed.connect(func() -> void: set_look(style, night, (quality + 1) % 4, time_of_day))
	row.add_child(_preset_chip)
	_fps_label = VDUI.label("-- FPS", 14, VDUI.TEXT_DIM)
	_fps_label.custom_minimum_size = Vector2(62, 0)
	_fps_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_fps_label.mouse_filter = Control.MOUSE_FILTER_STOP
	_fps_label.gui_input.connect(func(e: InputEvent) -> void:
		if e is InputEventMouseButton and e.pressed:
			_toggle_diag())
	row.add_child(_fps_label)
	var menu := VDUI.chip("Меню", false)
	menu.pressed.connect(_toggle_sheet)
	row.add_child(menu)
	_top_layer.add_child(_pill)

	_diag_box = PanelContainer.new()
	_diag_box.add_theme_stylebox_override(&"panel", VDUI.box(VDUI.GLASS_HI, 12, VDUI.RIM))
	_diag_label = VDUI.label("", 13, VDUI.TEXT)
	_diag_box.add_child(_diag_label)
	_diag_box.visible = fps_mode > 0
	_pill.visible = dev_mode
	_diag_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_top_layer.add_child(_diag_box)

	_build_sheet()
	get_viewport().size_changed.connect(_layout_top)
	_layout_top()


func _build_sheet() -> void:
	_sheet = PanelContainer.new()
	_sheet.add_theme_stylebox_override(&"panel", VDUI.box(VDUI.PANEL, 18, VDUI.RIM))
	_sheet.visible = false
	var m := MarginContainer.new()
	for k in [&"margin_left", &"margin_right", &"margin_top", &"margin_bottom"]:
		m.add_theme_constant_override(k, 14)
	_sheet.add_child(m)
	var col := VBoxContainer.new()
	col.add_theme_constant_override(&"separation", 8)
	m.add_child(col)
	col.add_child(VDUI.label("Lepus: Abyss — Visual Preview", 18, VDUI.TEXT, true))
	col.add_child(VDUI.label("%s · Прототипы интерфейса" % ProjectSettings.get_setting("application/config/version", "dev"), 14, VDUI.TEXT_MUTE))
	var grid := GridContainer.new()
	grid.columns = 2
	grid.add_theme_constant_override(&"h_separation", 8)
	grid.add_theme_constant_override(&"v_separation", 8)
	col.add_child(grid)
	for id in PANELS:
		var b := VDUI.button(PANEL_NAMES[id])
		b.custom_minimum_size = Vector2(190, 48)
		b.disabled = not ResourceLoader.exists(PANELS[id])
		var pid: StringName = id
		b.pressed.connect(func() -> void:
			_sheet.visible = false
			open_panel(pid))
		grid.add_child(b)
	col.add_child(VDUI.label("Камера и диагностика", 14, VDUI.TEXT_MUTE))
	var r2 := HBoxContainer.new()
	r2.add_theme_constant_override(&"separation", 8)
	col.add_child(r2)
	var zi := VDUI.button("Ближе")
	zi.pressed.connect(func() -> void: camera.zoom_by(0.8))
	var zo := VDUI.button("Дальше")
	zo.pressed.connect(func() -> void: camera.zoom_by(1.25))
	var dg := VDUI.button("FPS подробно")
	dg.pressed.connect(_toggle_diag)
	var ex := VDUI.button("Экспорт", true)
	ex.pressed.connect(export_report)
	var hide_ui := VDUI.button("Скрыть UI")
	hide_ui.pressed.connect(func() -> void:
		_sheet.visible = false
		set_ui_hidden(true))
	for b in [zi, zo, dg, ex, hide_ui]:
		b.custom_minimum_size.y = 48
		r2.add_child(b)
	col.add_child(VDUI.label("Цифры FPS этого приложения — замер на вашем устройстве; скрытый UI возвращается касанием сверху.", 12, VDUI.TEXT_MUTE))
	_top_layer.add_child(_sheet)


func _layout_top() -> void:
	var vs := get_viewport().get_visible_rect().size
	var mg := VDUI.safe_margins(get_viewport())
	_pill.size = _pill.get_combined_minimum_size()
	# between the heart block (left) and the menu buttons (right)
	_pill.position = Vector2((vs.x - _pill.size.x) * 0.5, mg.position.y)
	_place_diag()
	_sheet.size = _sheet.get_combined_minimum_size()
	_sheet.position = Vector2((vs.x - _sheet.size.x) * 0.5, _pill.position.y + _pill.size.y + 8)


func _refresh_toolbar() -> void:
	var looks: Array = (VDStyle.LOOKS + [&"A"]) if archive else VDStyle.LOOKS
	for i in _style_chips.size():
		_style_chips[i].button_pressed = looks[i] == style
	_night_chip.text = {&"day": "День", &"evening": "Вечер", &"night": "Ночь"}[time_of_day]
	_preset_chip.text = VDQuality.NAMES[quality]
	diag.extra = {"style": "%s %s" % [style, VDStyle.display_name(style)], "time_of_day": String(time_of_day),
		"abyss_goal": VDLocation.abyss_goal(style, time_of_day), "preset": VDQuality.NAMES[quality]}
	_layout_top.call_deferred()


func _next_time() -> StringName:
	return {&"day": &"evening", &"evening": &"night", &"night": &"day"}[time_of_day]


func _toggle_sheet() -> void:
	_sheet.visible = not _sheet.visible
	_layout_top()


func _toggle_diag() -> void:
	set_fps_mode(0 if fps_mode == 2 else 2)


func set_fps_mode(m: int) -> void:
	fps_mode = clampi(m, 0, 2)
	_diag_box.visible = fps_mode > 0 and not _ui_hidden
	_save_settings()


func _place_diag() -> void:
	var vs := get_viewport().get_visible_rect().size
	_diag_box.position = Vector2((vs.x - _diag_box.size.x) * 0.5, _pill.position.y + (_pill.size.y + 6 if _pill.visible else 0.0))


func set_dev_mode(on: bool) -> void:
	dev_mode = on
	_sheet.visible = false
	_pill.visible = on and (_panel == null or not _panel_blocks_move())
	_save_settings()


func save_hud_layout(d: Dictionary) -> void:
	_hud_layout = VDHudLayout.normalize(d)
	hud.set_custom(_hud_layout)
	_save_settings()


# ------------------------------------------------------------------ what the menus ask for

func settings_view() -> Array:
	return VDPreviewSettings.view(self)


func settings_set(id: StringName, value: Variant) -> void:
	VDPreviewSettings.apply(self, id, value)


func last_session_text() -> String:
	var s := VDSessionLog.summary(session.previous)
	return s if s != "" else "Завершён штатно"


## The demo location on the map screen; the regions and their names are examples.
func map_view() -> Dictionary:
	var h := VDLocation.HALF
	if _map_texture == null:
		_map_texture = _paint_map(96)
	var places := []
	for e: Array in [["house", "Дом", &"action_door"], ["garden", "Огород", &"action_harvest"], ["forge", "Кузница", &"tool_hammer"],
			["campfire", "Костёр", &"stew"], ["dock", "Причал", &"action_fish"]]:
		places.append({"id": e[0], "title": e[1], "icon": e[2], "pos": VDLocation.PLACES[StringName(e[0])][0]})
	return {"title": "Берег у озера", "bounds": Rect2(-h, -h, h * 2.0, h * 2.0), "texture": _map_texture, "places": places, "demo": true,
		"hero": {"pos": Vector2(location.hero.position.x, location.hero.position.z), "yaw": location.hero.rotation.y}, "mark": _mark,
		"regions": [{"id": "meadow", "title": "Луга у реки", "rect": Rect2(0, 2, h, h - 2), "known": true},
			{"id": "wood", "title": "Светлый лес", "rect": Rect2(-h, 6, h, h - 6), "known": true},
			{"id": "far", "title": "", "rect": Rect2(-h, -h, h * 2.0, h * 0.35), "known": false}]}


## From the bestiary: the map, centred on a region the hero knows.
func open_map(region: String, parent: StringName = &"") -> void:
	_map_focus = region
	open_panel(&"map", parent)
	_map_focus = ""


var _map_focus := ""
var _mark: Variant = null


func map_mark(p: Variant) -> void:
	_mark = p


static func _paint_map(n: int) -> Texture2D:
	var img := Image.create(n, n, false, Image.FORMAT_RGB8)
	var step := VDLocation.HALF * 2.0 / n
	for j in n:
		for i in n:
			var p := Vector2(i + 0.5, j + 0.5) * step - Vector2.ONE * VDLocation.HALF
			var u := VDLocation.lake_u(p.x, p.y)
			var y := VDLocation.height(p.x, p.y)
			var slope := clampf((VDLocation.height(p.x + 0.6, p.y + 0.6) - y) * 0.8, -0.25, 0.25)
			var c := Color("5d7142").lerp(Color("8d9a5c"), clampf(y * 0.35 + 0.25, 0.0, 1.0)).lightened(maxf(slope, 0.0)).darkened(maxf(-slope, 0.0))
			if VDLocation.path_dist(p.x, p.y) < 0.8:
				c = Color("a98f63")
			if u < 1.12:
				c = Color("c2ae7c") if u > 1.0 else Color("5f97a6").lerp(Color("2f5a78"), clampf(1.0 - u, 0.0, 1.0))
			img.set_pixel(i, j, c)
	return ImageTexture.create_from_image(img)


func set_ui_hidden(on: bool) -> void:
	_ui_hidden = on
	hud.visible = not on and _panel == null
	_pill.modulate.a = 0.0 if on else 1.0
	_diag_box.visible = fps_mode > 0 and not on


func export_report() -> void:
	diag.extra.merge(location.describe(), true)
	diag.extra.merge(_probe(), true)
	diag.extra.light_budget = location.lights.describe() if location.lights else {}
	if not night_results.is_empty():
		diag.extra.night_test = night_results
	if not session.previous.is_empty():
		diag.extra.previous_session = session.previous
	var crash := VDSessionLog.last_crash()
	if not crash.is_empty():
		diag.extra.last_crash_session = crash
	session.event("export")
	diag.extra.current_session = session.log_data()
	var paths := diag.export()
	hud.toast("Отчёт скопирован в буфер" + ("" if paths.is_empty() else "; сохранено: %d" % paths.size()), &"action_confirm")
	for p in paths:
		print("diagnostics: ", p)


# ------------------------------------------------------------------ panels

## `parent`: the menu this one was opened from; closing returns there, to the same tab.
func open_panel(id: StringName, parent: StringName = &"", p_tab: StringName = &"") -> void:
	if parent == &"":
		_parents.clear()
	elif parent == _panel_id and _panel:
		_parents.append([parent, _panel.get(&"tab") if &"tab" in _panel else &""])
	_open(id, p_tab)


func _open(id: StringName, p_tab: StringName) -> void:
	_drop_panel()
	var path: String = PANELS.get(id, "")
	if path == "" or not ResourceLoader.exists(path):
		hud.toast("Прототип «%s» пока не входит в сборку" % PANEL_NAMES.get(id, id))
		return
	var p: Control = (load(path) as GDScript).new()
	if &"panel_id" in p:
		p.set(&"panel_id", id)   # one script, several panels (profession stations)
	if p_tab != &"" and &"tab" in p:
		p.set(&"tab", p_tab)
	if id == &"map":
		p.set(&"focus_region", _map_focus)
	if &"nested" in p:
		p.set(&"nested", not _parents.is_empty())
	if p.has_method(&"setup"):
		p.call(&"setup", self)
	p.set_anchors_preset(Control.PRESET_FULL_RECT)
	_panel_layer.add_child(p)
	if p.has_signal(&"closed"):
		p.connect(&"closed", close_panel)
	_panel = p
	_panel_id = id
	var keeps_world: bool = p.get(&"allows_movement") == true
	hud.visible = keeps_world and not _ui_hidden
	hud.set_compact(keeps_world and p.get(&"full_hud") != true)
	_pill.visible = dev_mode and keeps_world and id != &"hud_editor"
	_sheet.visible = false
	_freeze_world(not keeps_world)


## A full-screen menu hides the world: instead of drawing ~400k world triangles under it every
## frame, the last world frame becomes a static backdrop and the main viewport skips 3D
## (the menus' own SubViewports, e.g. the bestiary model, keep rendering).
func _freeze_world(on: bool) -> void:
	if on:
		if _backdrop == null:
			var img: Image
			if DisplayServer.get_name() != "headless":
				session.event("before_menu_readback", _probe())
				img = get_viewport().get_texture().get_image()
			if img == null or img.is_empty():   # headless / no frame yet: a dark backdrop
				img = Image.create(4, 4, false, Image.FORMAT_RGB8)
				img.fill(Color(0.06, 0.06, 0.08))
			img.convert(Image.FORMAT_RGB8)   # half size, no alpha: ~4 MB instead of ~16 MB on a QHD+ phone
			img.resize(maxi(1, img.get_width() / 2), maxi(1, img.get_height() / 2), Image.INTERPOLATE_BILINEAR)
			_backdrop = TextureRect.new()
			_backdrop.texture = ImageTexture.create_from_image(img)
			_backdrop.set_anchors_preset(Control.PRESET_FULL_RECT)
			_backdrop.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
			_backdrop.stretch_mode = TextureRect.STRETCH_SCALE
			_backdrop.mouse_filter = Control.MOUSE_FILTER_IGNORE
			_panel_layer.add_child(_backdrop)
			_panel_layer.move_child(_backdrop, 0)
	elif _backdrop:
		_backdrop.queue_free()
		_backdrop = null
	_update_world_draw()


func _drop_panel() -> void:
	if _panel and is_instance_valid(_panel):
		if _panel_id == &"night_test":
			_panel.call(&"stop_test")
		_panel.visible = false   # at once: a menu that is on its way out must not take another event
		_panel.queue_free()
	_panel = null
	_panel_id = &""
	VDTouchScroll.hold = false


## Closes the open menu: back to the menu it was opened from, else to the game.
func close_panel() -> void:
	if not _parents.is_empty():
		var back: Array = _parents.pop_back()
		_open(back[0], back[1])
		return
	_drop_panel()
	_freeze_world(false)
	if hud:
		hud.visible = not _ui_hidden
		hud.set_compact(false)
		_pill.visible = dev_mode
		_context = &"?"


func _on_open_menu(id: StringName) -> void:
	open_panel(&"encyclopedia" if id == &"book" else id)


# ------------------------------------------------------------------ hero

## Demo gear on the location hero: bags and armour of the kit; its weapons stay stowed (the
## hotbar tools are used in the hands).
func _wear_kit() -> void:
	var h := location.hero as VDHero
	if h == null:
		return
	h.wear(VDGear.KITS.get(hero_kit, []))
	h.set_weapons(VDGear.KIT_WEAPONS.get(hero_kit, []), false)

## From the character creator: new race / appearance on the location's hero, remembered.
func apply_hero_look(look: Dictionary, kit: Variant = null) -> void:
	hero_look = look.duplicate()
	if kit != null:
		hero_kit = StringName(kit)
	location.set_hero_look(hero_look)
	_wear_kit()
	location.hero.auto_locomotion = true
	_save_settings()
	if session:
		session.event("hero_look", {"race": String(hero_look.get("race", ""))})
	if hud:
		hud.toast("Внешность применена: %s" % VDRaces.get_def(StringName(hero_look.get("race", "lepus"))).name)

func _equip_active() -> void:
	var hero := location.hero
	var it: Dictionary = hud.items[hud.active_slot] if hud.active_slot >= 0 else {}
	var tool_id: StringName = {"chop": &"axe", "mine": &"pickaxe", "hoe": &"hoe", "water": &"watering_can",
		"plant": &"seed_pouch", "fish_cast": &"fishing_rod"}.get(it.get("action", ""), &"")
	if tool_id == &"":
		hero.unequip()
	else:
		hero.equip(tool_id, clampi(int(it.get("quality", 1)), 0, 2))


func _on_use(_slot: int, item: Dictionary) -> void:
	var hero := location.hero
	var act := String(item.get("action", ""))
	if act == "eat":
		hero.do_action(&"interact")
		hud.toast("Сытость +30", &"need_food")
		hud.health_bar.set_value(minf(hud.health_bar.value + 8, 100))
	elif act != "":
		hero.do_action(StringName(act))
		hud.stamina_bar.set_value(maxf(hud.stamina_bar.value - 4, 0))
	else:
		hero.do_action(&"interact")


func _on_pick_up() -> void:
	location.hero.do_action(&"interact")
	hud.toast("Ветка ×2", &"action_collect")
	hud.pickup_button.badge = ""
	hud.pickup_button.queue_redraw()


func _on_interact() -> void:
	var hero := location.hero
	match _context:
		&"garden":
			open_panel(&"farm")
		&"campfire":
			hero.do_action(&"sit")
			open_panel(&"station_campfire")
		&"dock":
			hero.do_action(&"fish_cast")
		&"forge":
			hero.do_action(&"interact")
			open_panel(&"station_smithy")
		&"house":
			hero.do_action(&"interact")
			hud.toast("Дверь открыта", &"action_door")


## Shows the interact button only near something to interact with, with that thing's icon.
func _update_context() -> void:
	var hp := Vector2(location.hero.position.x, location.hero.position.z)
	var best: StringName = &""
	var best_d := INF
	for k in CONTEXT:
		var d := hp.distance_to(VDLocation.PLACES[k][0]) - float(CONTEXT[k][1])
		if d < 0.0 and d < best_d:
			best = k
			best_d = d
	if best == _context:
		return
	_context = best
	hud.interact_button.visible = best != &""
	if best != &"":
		hud.interact_button.icon = VDUI.icon(CONTEXT[best][0])
		hud.interact_button.queue_redraw()


func _on_dodge() -> void:
	if hud.stamina_bar.value < 10:
		return
	var f := Vector3(sin(location.hero.rotation.y), 0, cos(location.hero.rotation.y))
	_dash = f * 9.0
	_dash_t = 0.22
	hud.stamina_bar.set_value(hud.stamina_bar.value - 12)


func _on_block(active: bool) -> void:
	_blocking = active
	hud.block_button.active = active
	hud.block_button.queue_redraw()


func _move_input() -> Vector2:
	var v := hud.joystick.value
	var k := Vector2(
		Input.get_axis(&"ui_left", &"ui_right") + float(Input.is_physical_key_pressed(KEY_D)) - float(Input.is_physical_key_pressed(KEY_A)),
		Input.get_axis(&"ui_up", &"ui_down") + float(Input.is_physical_key_pressed(KEY_S)) - float(Input.is_physical_key_pressed(KEY_W)))
	if k.length() > 0.1:
		v = k.limit_length(1.0)
	return v


func _walkable(x: float, z: float) -> bool:
	if absf(x) > VDLocation.HALF - 3.0 or absf(z) > VDLocation.HALF - 3.0:
		return false
	if VDLocation.lake_u(x, z) < 1.02:
		return false
	for k in [&"house", &"forge"]:
		var pl: Array = VDLocation.PLACES[k]
		if Vector2(x, z).distance_to(pl[0]) < float(pl[2]) * 0.62:
			return false
	return true


func _process(delta: float) -> void:
	if _draw_pending and not get_viewport().disable_3d:
		_draw_pending = false
		var change := _graphics_change
		session.event("before_world_draw", {"id": change, "actual": _probe()})
		RenderingServer.frame_post_draw.connect(func() -> void:
			session.event("world_drawn", {"id": change, "target": VDRenderTarget.snapshot(get_viewport())}), CONNECT_ONE_SHOT)
	if not scale_trial.is_empty() and not get_viewport().disable_3d and _trial_frames < 120:
		_trial_frames += 1
		if _trial_frames in [2, 30, 120]:
			session.event("trial_frame", {"frame_in_trial": _trial_frames, "actual": _probe()})
			if _trial_frames == 2:
				hud.toast("Ночная проверка · масштаб %.2f · MSAA %s" % [scale_trial.scale,
					"выкл" if get_viewport().msaa_3d == Viewport.MSAA_DISABLED else "2×"])
	if _pending_time >= 0.0 and not get_viewport().disable_3d:
		_pending_time += delta
		if _pending_time > STABLE_SECONDS:
			diag.clear_pending()
			_pending_time = -1.0
	_fps_label.text = "%d FPS" % Engine.get_frames_per_second()
	_watch_fps(delta)
	if _diag_box.visible:
		_update_diag()
	var hero := location.hero
	if hero == null or _panel_blocks_move():
		return
	if _panel == null or _panel.get(&"full_hud") == true:
		_update_context()
	var v := _move_input()
	var y := deg_to_rad(camera.yaw_deg)
	var fwd := Vector3(-sin(y), 0, -cos(y))
	var right := Vector3(cos(y), 0, -sin(y))
	var dir := right * v.x - fwd * v.y
	var speed := 0.0
	if v.length() > 0.12:
		speed = lerpf(WALK, RUN, smoothstep(0.35, 0.9, v.length())) * (0.45 if _blocking else 1.0)
		hero.rotation.y = lerp_angle(hero.rotation.y, atan2(dir.x, dir.z), clampf(delta * 12.0, 0.0, 1.0))
	var step := dir.normalized() * speed * delta
	if _dash_t > 0.0:
		_dash_t -= delta
		step += _dash * delta
	if step.length() > 0.0:
		var p := hero.position
		var nx := p.x + step.x
		var nz := p.z + step.z
		if _walkable(nx, nz):
			p.x = nx
			p.z = nz
		elif _walkable(nx, p.z):
			p.x = nx
		elif _walkable(p.x, nz):
			p.z = nz
		p.y = VDLocation.height(p.x, p.z)
		hero.position = p


func _panel_blocks_move() -> bool:
	return _panel != null and _panel.get(&"allows_movement") != true


func _update_diag() -> void:
	if fps_mode == 1:
		_diag_label.text = "%d FPS" % Engine.get_frames_per_second()
		_diag_box.size = _diag_box.get_combined_minimum_size()
		_place_diag()
		return
	var s := diag.stats()
	var d := location.describe()
	var lines := PackedStringArray()
	if s.get("frames", 0) > 0:
		lines.append("FPS %d · ср %.1f · мин %.1f · 1%% %.1f" % [s.fps_now, s.fps_avg, s.fps_min, s.fps_1_low])
		lines.append("Кадр %.1f мс · P95 %.1f · P99 %.1f" % [s.frame_ms_avg, s.frame_ms_p95, s.frame_ms_p99])
	lines.append("Draw %d · tris %dk · объекты %d" % [Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME),
		int(Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME) / 1000.0),
		Performance.get_monitor(Performance.RENDER_TOTAL_OBJECTS_IN_FRAME)])
	lines.append("Память %.0f МБ · видео %.0f МБ · свет %d из %d · glow %s%s" % [OS.get_static_memory_usage() / 1048576.0,
		Performance.get_monitor(Performance.RENDER_VIDEO_MEM_USED) / 1048576.0, d.get("lights", 0), d.get("light_sources", 0),
		"вкл" if location.env.glow_enabled else "выкл", " · безопасный %d" % safe_step if safe_step > 0 else ""])
	lines.append("%s · %s · %dx%d ×%.2f" % [RenderingServer.get_current_rendering_method(), RenderingServer.get_video_adapter_name(),
		DisplayServer.window_get_size().x, DisplayServer.window_get_size().y, get_viewport().scaling_3d_scale])
	if VDDiagnostics.is_software():
		lines.append("Программный рендер: не замер устройства")
	_diag_label.text = "\n".join(lines)
	_diag_box.size = _diag_box.get_combined_minimum_size()
	_place_diag()


func _unhandled_input(e: InputEvent) -> void:
	if _ui_hidden and (e is InputEventScreenTouch or e is InputEventMouseButton) and e.pressed:
		var pos: Vector2 = e.position
		if pos.y < 90:
			set_ui_hidden(false)
			get_viewport().set_input_as_handled()
			return
	if e is InputEventKey and e.pressed and not e.echo:
		match e.physical_keycode:
			KEY_1, KEY_2, KEY_3:
				set_look(VDStyle.LOOKS[e.physical_keycode - KEY_1], night, quality, time_of_day)
			KEY_0:
				set_look(&"A", night, quality, time_of_day)   # development archive
			KEY_N:
				set_look(style, false, quality, _next_time())
			KEY_Q:
				set_look(style, night, (quality + 1) % 4, time_of_day)
			KEY_H:
				set_ui_hidden(not _ui_hidden)
			KEY_F1:
				_toggle_diag()
			KEY_ESCAPE:
				_back()


func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_GO_BACK_REQUEST:
		_back()


func _back() -> void:
	if _panel:
		close_panel()
	elif _sheet.visible:
		_sheet.visible = false
	elif _ui_hidden:
		set_ui_hidden(false)
