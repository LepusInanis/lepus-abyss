class_name VDCreator
extends VDMenu
## Character creator prototype (TASK-ART-010, stage 2): race cards, appearance options from
## VDRaces.OPTIONS, height and build sliders, outfit, random / reset, a rotatable 3D preview with
## animation chips and a face close-up. "Применить" hands the appearance to the app, which
## puts it on the hero of the demo location (VDLocation.set_hero_look) and remembers it.
##
## The appearance is a TASK-013 appearance-draft dictionary (VDRaces.default_appearance keys).
## Racial gameplay bonuses are not approved: the creator shows none.
##
##   var c := VDCreator.new()
##   c.look = current_look            # optional
##   c.applied.connect(func(look): ...)
##   add_child(c)

signal applied(look: Dictionary)

const ANIMS := [[&"idle", "Стойка"], [&"walk", "Шаг"], [&"run", "Бег"], [&"chop", "Рубка"],
	[&"build", "Стройка"], [&"wave", "Привет"], [&"sit", "Отдых"]]
## Option rows in display order -> title. Colour rows use swatches.
const ROWS := [["covering", "Окрас"], ["eyes", "Глаза"], ["hair_color", "Цвет волос"], ["face", "Лицо"],
	["hair", "Причёска"], ["ears", "Уши"], ["horns", "Рога"], ["crest", "Гребень"], ["markings", "Отметины"]]
const COLOR_ROWS := ["covering", "eyes", "hair_color"]
const REBUILD_DELAY := 0.12

var look: Dictionary = {}
var kit: StringName = &"traveller"   ## demo gear kit (VDGear.KITS), empty = none
var drawn := false
var anim: StringName = &"idle"
var close_up := false
var hero: VDHero
var _view: SubViewport
var _cam: Camera3D
var _yaw := -20.0
var _yaw_target := -20.0
var _dist := 4.2
var _focus := Vector3(0, 1.0, 0)
var _ptrs := {}
var _zoom := 1.0
var _opts: VBoxContainer
var _race_cards := {}
var _anim_chips := {}
var _height_label: Label
var _dirty := -1.0
var _seed := 1


func _init() -> void:
	title = "Создание персонажа"
	icon_id = &"skill_explore"


func setup(p_app: Node) -> void:
	super.setup(p_app)
	var l: Variant = p_app.get("hero_look")
	if l is Dictionary and not (l as Dictionary).is_empty():
		look = (l as Dictionary).duplicate()
	var k: Variant = p_app.get("hero_kit")
	if k is StringName or k is String:
		kit = StringName(k)


func _build_tab(_id: StringName) -> void:
	if look.is_empty():
		look = VDRaces.default_appearance(&"lepus")
	var row := hbox(12)
	fill(row)
	body.add_child(row)
	var left := vbox(8)
	row.add_child(expand(left, 1.5))
	var svc := SubViewportContainer.new()
	svc.stretch = true
	svc.size_flags_vertical = Control.SIZE_EXPAND_FILL
	svc.gui_input.connect(_on_view_input)
	svc.add_to_group(VDTouchScroll.NO_SCROLL)
	left.add_child(svc)
	_view = SubViewport.new()
	_view.own_world_3d = true
	_view.msaa_3d = Viewport.MSAA_2X if not OS.has_feature("mobile") else Viewport.MSAA_DISABLED
	svc.add_child(_view)
	_build_studio()
	var chips := hbox(4)
	for a in ANIMS:
		var b := VDUI.chip(a[1], a[0] == anim, 13)
		var aid: StringName = a[0]
		b.pressed.connect(func() -> void: play_anim(aid))
		chips.add_child(b)
		_anim_chips[aid] = b
	var face := VDUI.chip("Лицо", close_up, 13)
	face.pressed.connect(func() -> void:
		close_up = not close_up
		face.button_pressed = close_up)
	chips.add_child(face)
	left.add_child(chips)

	var c := card()
	row.add_child(expand(c, 1.0))
	var right := vbox(8)
	c.add_child(right)
	var races := hbox(6)
	for id in VDRaces.IDS:
		var b := VDUI.chip(VDRaces.get_def(id).name, id == _race(), 15)
		b.custom_minimum_size = Vector2(0, VDUI.TOUCH)
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		var rid: StringName = id
		b.pressed.connect(func() -> void: set_race(rid))
		races.add_child(b)
		_race_cards[id] = b
	right.add_child(races)
	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	right.add_child(scroll)
	var pad := MarginContainer.new()
	pad.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	pad.add_theme_constant_override(&"margin_right", 16)
	scroll.add_child(pad)
	_opts = vbox(10)
	_opts.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	pad.add_child(_opts)
	var btns := hbox(6)
	var rnd := VDUI.button("Случайно", false, 15)
	rnd.pressed.connect(randomize_look)
	var rst := VDUI.button("Сбросить", false, 15)
	rst.pressed.connect(func() -> void: set_race(_race()))
	var ok := VDUI.button("Применить", true, 15)
	ok.pressed.connect(apply)
	for b in [rnd, rst, ok]:
		(b as Control).size_flags_horizontal = Control.SIZE_EXPAND_FILL
		btns.add_child(b)
	right.add_child(btns)
	_fill_options()


func _race() -> StringName:
	return StringName(look.get("race", "lepus"))


func _build_studio() -> void:
	var root := Node3D.new()
	_view.add_child(root)
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color("1a1720")
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color("a6a2ae")
	env.ambient_light_energy = 0.5
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	env.tonemap_white = 6.0
	var we := WorldEnvironment.new()
	we.environment = env
	root.add_child(we)
	var key := DirectionalLight3D.new()
	key.rotation_degrees = Vector3(-38, 28, 0)
	key.light_energy = 1.05
	key.light_color = Color("fff1dc")
	key.shadow_enabled = true
	root.add_child(key)
	var rim := DirectionalLight3D.new()
	rim.rotation_degrees = Vector3(-18, 205, 0)
	rim.light_energy = 0.3
	rim.light_color = Color("c9cfe8")
	root.add_child(rim)
	var ground := MeshInstance3D.new()
	var disc := CylinderMesh.new()
	disc.top_radius = 1.6
	disc.bottom_radius = 1.7
	disc.height = 0.08
	disc.radial_segments = 48
	ground.mesh = disc
	var gm := StandardMaterial3D.new()
	gm.albedo_color = Color("2a2531")
	gm.roughness = 0.9
	ground.material_override = gm
	ground.position.y = -0.04
	root.add_child(ground)
	hero = VDHero.new()
	hero.name = "CreatorHero"
	hero.auto_tools = false
	hero.look = look.duplicate()
	root.add_child(hero)
	_apply_kit()
	_cam = Camera3D.new()
	_cam.fov = 30.0
	root.add_child(_cam)


# ------------------------------------------------------------------ options

func _fill_options() -> void:
	for ch in _opts.get_children():
		ch.queue_free()
	var race := _race()
	var d := VDRaces.get_def(race)
	for k in _race_cards:
		(_race_cards[k] as Button).button_pressed = k == race
	var about := VDUI.label(d.about, 13, VDUI.TEXT_DIM)
	about.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	about.custom_minimum_size.x = 220
	_opts.add_child(about)
	var hr: Array = d.height
	_height_label = VDUI.label("", 13, VDUI.TEXT)
	_opts.add_child(_slider("Рост", float(look.get("height", 1.0)), float(hr[0]), float(hr[1]), func(v: float) -> void:
		look.height = snappedf(v, 0.01)
		hero.scale = Vector3.ONE * float(look.height)
		_update_height()))
	_opts.add_child(_height_label)
	_update_height()
	var br: Array = d.build
	_opts.add_child(_slider("Телосложение", float(look.get("build", 0.5)), float(br[0]), float(br[1]), func(v: float) -> void:
		look.build = snappedf(v, 0.05)
		_dirty = REBUILD_DELAY))
	var o: Dictionary = VDRaces.OPTIONS[race]
	for r in ROWS:
		var key: String = r[0]
		if not o.has(key):
			continue
		_opts.add_child(VDUI.label(r[1], 13, VDUI.TEXT_DIM))
		_opts.add_child(_choice_row(key, o[key], key in COLOR_ROWS))
	_opts.add_child(VDUI.label("Одежда (демо)", 13, VDUI.TEXT_DIM))
	var outfits := []
	for of in VDRaces.OUTFITS:
		outfits.append([of[0], of[1]])
	_opts.add_child(_choice_row("outfit", outfits, true))
	_opts.add_child(VDUI.label("Снаряжение (демо-комплекты)", 13, VDUI.TEXT_DIM))
	var kits := HFlowContainer.new()
	kits.add_theme_constant_override(&"h_separation", 4)
	kits.add_theme_constant_override(&"v_separation", 4)
	var kb := {}
	var ids: Array = [&""] + VDGear.KITS.keys()
	for kid in ids:
		var b := VDUI.chip("Без снаряжения" if kid == &"" else VDGear.KIT_NAMES[kid], kid == kit, 13)
		var kk: StringName = kid
		b.pressed.connect(func() -> void:
			kit = kk
			for k2 in kb:
				(kb[k2] as Button).button_pressed = k2 == kk
			_apply_kit())
		kb[kid] = b
		kits.add_child(b)
	_opts.add_child(kits)
	var dw := VDUI.chip("Оружие в руках", drawn, 13)
	dw.pressed.connect(func() -> void:
		drawn = not drawn
		dw.button_pressed = drawn
		_apply_kit())
	_opts.add_child(dw)
	var g := VDGear.grams(VDGear.KITS.get(kit, []))
	_opts.add_child(VDUI.label("Вес снаряжения: %.1f кг (демо)" % (g / 1000.0), 12, VDUI.TEXT_MUTE))
	var note := VDUI.label("Расовые игровые бонусы не утверждены и не показываются. Все варианты — демонстрационные.", 12, VDUI.TEXT_MUTE)
	note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	note.custom_minimum_size.x = 220
	_opts.add_child(note)


func _update_height() -> void:
	if _height_label:
		_height_label.text = "Рост модели: %.2f м" % (VDRaces.top_height(_race()) * float(look.get("height", 1.0)))


func _slider(text: String, value: float, lo: float, hi: float, on_change: Callable) -> Control:
	var h := hbox(8)
	var l := VDUI.label(text, 13, VDUI.TEXT_DIM)
	l.custom_minimum_size.x = 104
	h.add_child(l)
	var s := HSlider.new()
	s.min_value = lo
	s.max_value = hi
	s.step = 0.01
	s.value = clampf(value, lo, hi)
	s.custom_minimum_size = Vector2(120, VDUI.TOUCH * 0.75)
	s.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	s.value_changed.connect(on_change)
	h.add_child(s)
	return h


## Choice chips; entries are strings or [name, colour hex, ...] (a swatch chip).
func _choice_row(key: String, entries: Array, swatch: bool) -> Control:
	var flow := HFlowContainer.new()
	flow.add_theme_constant_override(&"h_separation", 4)
	flow.add_theme_constant_override(&"v_separation", 4)
	var buttons := []
	for i in entries.size():
		var e: Variant = entries[i]
		var b: Button
		if swatch and e is Array:
			b = _swatch(Color(String(e[1])), String(e[0]))
		else:
			b = VDUI.chip(String(e[0]) if e is Array else String(e), false, 13)
		b.button_pressed = int(look.get(key, 0)) == i
		var idx := i
		b.pressed.connect(func() -> void:
			look[key] = idx
			for j in buttons.size():
				(buttons[j] as Button).button_pressed = j == idx
			_dirty = 0.0)
		buttons.append(b)
		flow.add_child(b)
	return flow


func _swatch(col: Color, tip: String) -> Button:
	var b := Button.new()
	b.toggle_mode = true
	b.tooltip_text = tip
	b.focus_mode = Control.FOCUS_NONE
	b.custom_minimum_size = Vector2(40, 40)
	b.add_theme_stylebox_override(&"normal", VDUI.box(col, 20, Color(1, 1, 1, 0.18), 2))
	b.add_theme_stylebox_override(&"hover", VDUI.box(col.lightened(0.08), 20, Color(1, 1, 1, 0.4), 2))
	b.add_theme_stylebox_override(&"pressed", VDUI.box(col, 20, VDUI.ACCENT_HI, 4))
	b.add_theme_stylebox_override(&"hover_pressed", VDUI.box(col, 20, VDUI.ACCENT_HI, 4))
	b.add_theme_stylebox_override(&"focus", StyleBoxEmpty.new())
	return b


# ------------------------------------------------------------------ actions

func set_race(id: StringName) -> void:
	var keep_outfit := int(look.get("outfit", 0))
	look = VDRaces.default_appearance(id)
	look.outfit = keep_outfit
	_rebuild_hero()
	_fill_options()


func randomize_look() -> void:
	_seed += 1
	look = VDRaces.random_appearance(_race(), int(Time.get_ticks_usec() % 100000) + _seed)
	_rebuild_hero()
	_fill_options()


func set_look(l: Dictionary) -> void:
	look = l.duplicate()
	if hero:
		_rebuild_hero()
		_fill_options()


func apply() -> void:
	var l := look.duplicate()
	applied.emit(l)
	if app and app.has_method("apply_hero_look"):
		app.apply_hero_look(l, kit)


func _apply_kit() -> void:
	if hero == null:
		return
	hero.wear(VDGear.KITS.get(kit, []))
	hero.set_weapons(VDGear.KIT_WEAPONS.get(kit, []), drawn)


func play_anim(id: StringName) -> void:
	anim = id
	for k in _anim_chips:
		(_anim_chips[k] as Button).button_pressed = k == id
	if hero == null or hero.skeleton == null:
		return
	if id in [&"idle", &"walk", &"run"]:
		hero.stop_action(0.2)
		hero.play(id, 0.2)
	else:
		hero.do_action(id, 0.2)


func _rebuild_hero() -> void:
	_dirty = -1.0
	if hero == null:
		return
	hero.look = look.duplicate()   # gear and weapons are rebuilt with the body
	_update_height()
	if anim != &"idle":
		play_anim(anim)


func _process(delta: float) -> void:
	if _dirty >= 0.0:
		_dirty -= delta
		if _dirty < 0.0:
			_rebuild_hero()
	if _cam == null or hero == null:
		return
	var h := VDRaces.top_height(_race()) * hero.scale.y
	var target := Vector3(0, h * 0.86, 0) if close_up else Vector3(0, h * 0.52, 0)
	var dist := h * 0.62 + 0.5 if close_up else h * 1.75 * _zoom + 1.3
	var k := clampf(delta * 6.0, 0.0, 1.0)
	_focus = _focus.lerp(target, k)
	_dist = lerpf(_dist, dist, k)
	_yaw = lerpf(_yaw, _yaw_target, clampf(delta * 8.0, 0.0, 1.0))
	hero.rotation.y = deg_to_rad(_yaw)
	if anim == &"wave" and hero.action == &"" or anim == &"chop" and hero.action == &"" or anim == &"build" and hero.action == &"":
		play_anim(anim)   # repeat one-shot clips while selected
	var dir := Vector3(0.0, 0.16, 1.0).normalized()
	_cam.look_at_from_position(_focus + dir * _dist, _focus, Vector3.UP)


## One finger or the mouse turns the hero, two fingers or the wheel zoom.
func _on_view_input(e: InputEvent) -> void:
	if e.device == InputEvent.DEVICE_ID_EMULATION:
		return
	if e is InputEventMouseButton and e.pressed and e.button_index in [MOUSE_BUTTON_WHEEL_UP, MOUSE_BUTTON_WHEEL_DOWN]:
		_zoom = clampf(_zoom * (0.9 if e.button_index == MOUSE_BUTTON_WHEEL_UP else 1.1), 0.5, 1.3)
	elif e is InputEventScreenTouch or (e is InputEventMouseButton and e.button_index == MOUSE_BUTTON_LEFT):
		var id: int = e.index if e is InputEventScreenTouch else -1
		if e.pressed:
			_ptrs[id] = e.position
		else:
			_ptrs.erase(id)
	elif (e is InputEventScreenDrag or e is InputEventMouseMotion) and _ptrs.has(e.index if e is InputEventScreenDrag else -1):
		var id: int = e.index if e is InputEventScreenDrag else -1
		var was: Vector2 = _ptrs[id]
		if _ptrs.size() >= 2:
			var ids: Array = _ptrs.keys()
			var other: Vector2 = _ptrs[ids[1] if ids[0] == id else ids[0]]
			_zoom = clampf(_zoom * maxf(was.distance_to(other), 1.0) / maxf(e.position.distance_to(other), 1.0), 0.5, 1.3)
		else:
			_yaw_target += (e.position.x - was.x) * 0.6
		_ptrs[id] = e.position
