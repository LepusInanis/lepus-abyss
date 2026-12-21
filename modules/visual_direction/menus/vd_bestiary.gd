class_name VDBestiary
extends VDMenu
## Bestiary (TASK-ART-010, stage 6): only creatures the hero has met, and of them only the
## facts already learned (VDBestiaryData.known). Left: search over known facts and filters;
## centre: the creature's model (one at a time, drag to rotate, known behaviour states);
## right: name, known rarity, study degree with its sources, behaviour, known abilities, loot,
## habitats, a link to the map and how much is still unknown. The full model gallery stays a
## developer tool ("Галерея моделей"). DEMO knowledge.

const GROUP_ALL := &"all"

var selected: StringName = &"deer.common"
var group: StringName = GROUP_ALL
var query := ""
var rare_only := false
var model: VDInvModel
var _list: VBoxContainer
var _info: VBoxContainer
var _view: SubViewport
var _stage: Node3D
var _actor: CLAnimal
var _cam: Camera3D
var _yaw := -35.0
var _drag := false
var _states: HBoxContainer
var _filter_chips := {}


func _init() -> void:
	title = "Бестиарий"
	icon_id = &"skill_explore"


func setup(p_app: Node) -> void:
	super.setup(p_app)
	if p_app.has_method("inventory_model"):
		model = p_app.inventory_model()


func _build_tab(_id: StringName) -> void:
	if model == null:
		model = VDInvModel.demo()
	var row := hbox(12)
	fill(row)
	body.add_child(row)
	# ---- left: search, filters, list
	var left := vbox(6)
	row.add_child(expand(left, 0.85))
	var search := LineEdit.new()
	search.placeholder_text = "Поиск по известному"
	search.custom_minimum_size = Vector2(180, 40)
	search.add_theme_stylebox_override(&"normal", VDUI.box(Color(1, 1, 1, 0.05), 20, VDUI.RIM))
	search.add_theme_stylebox_override(&"focus", VDUI.box(Color(1, 1, 1, 0.08), 20, VDUI.ACCENT_HI))
	search.add_theme_font_size_override(&"font_size", 14)
	search.text = query
	search.text_changed.connect(func(t: String) -> void:
		query = t
		_fill_list())
	left.add_child(search)
	var chips := HFlowContainer.new()
	chips.add_theme_constant_override(&"h_separation", 4)
	chips.add_theme_constant_override(&"v_separation", 4)
	left.add_child(chips)
	var groups := [[GROUP_ALL, "Все"]]
	for g in VDBestiaryData.GROUPS:
		groups.append([g, VDBestiaryData.GROUPS[g]])
	for g in groups:
		var b := VDUI.chip(g[1], g[0] == group, 12)
		var gid: StringName = g[0]
		b.pressed.connect(func() -> void:
			group = gid
			for k in _filter_chips:
				(_filter_chips[k] as Button).button_pressed = k == gid
			_fill_list())
		_filter_chips[gid] = b
		chips.add_child(b)
	var rare := VDUI.chip("Редкие и выше", rare_only, 12)
	rare.toggle_mode = true
	rare.toggled.connect(func(on: bool) -> void:
		rare_only = on
		_fill_list())
	chips.add_child(rare)
	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	left.add_child(scroll)
	_list = vbox(4)
	_list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.add_child(_list)
	var note := VDUI.label("Здесь только встреченные существа. Сведения открываются по мере изучения.", 11, VDUI.TEXT_MUTE)
	note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	note.custom_minimum_size.x = 200
	left.add_child(note)
	# ---- centre: model
	var mid := vbox(6)
	row.add_child(expand(mid, 1.1))
	var svc := SubViewportContainer.new()
	svc.stretch = true
	svc.size_flags_vertical = Control.SIZE_EXPAND_FILL
	svc.gui_input.connect(func(e: InputEvent) -> void:
		if (e is InputEventMouseButton and e.button_index == MOUSE_BUTTON_LEFT) or e is InputEventScreenTouch:
			_drag = e.pressed
		elif (e is InputEventMouseMotion and _drag) or e is InputEventScreenDrag:
			_yaw += e.relative.x * 0.6)
	mid.add_child(svc)
	_view = SubViewport.new()
	_view.own_world_3d = true
	_view.msaa_3d = Viewport.MSAA_2X if not OS.has_feature("mobile") else Viewport.MSAA_DISABLED
	svc.add_child(_view)
	_studio()
	_states = hbox(4)
	mid.add_child(_states)
	# ---- right: facts
	var c := card()
	var rs := ScrollContainer.new()
	rs.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	c.add_child(rs)
	_info = vbox(7)
	_info.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	rs.add_child(_info)
	row.add_child(expand(c, 1.1))
	_fill_list()
	select(selected)


func visible_entries() -> Array:
	var out := []
	for e in VDBestiaryData.ENTRIES:
		var k := VDBestiaryData.known(e)
		if group != GROUP_ALL and k.group != group:
			continue
		if rare_only and int(k.get("rarity", -1)) < 2:
			continue
		if not VDBestiaryData.matches(k, query, model):
			continue
		out.append(k)
	return out


func _fill_list() -> void:
	if _list == null:
		return
	for ch in _list.get_children():
		ch.queue_free()
	var list := visible_entries()
	if list.is_empty():
		_list.add_child(VDUI.label("Ничего не найдено среди известного", 13, VDUI.TEXT_DIM))
	for k in list:
		_list.add_child(_row(k))


func _row(k: Dictionary) -> Control:
	var b := Button.new()
	b.toggle_mode = true
	b.button_pressed = k.id == selected
	b.focus_mode = Control.FOCUS_NONE
	b.custom_minimum_size = Vector2(0, 54)
	var rc := VDUI.quality_color(int(k.get("rarity", 0))) if k.has("rarity") else VDUI.RIM
	b.add_theme_stylebox_override(&"normal", VDUI.box(VDUI.PANEL_2, 12, Color(rc, 0.55)))
	b.add_theme_stylebox_override(&"hover", VDUI.box(VDUI.GLASS_HI, 12, rc))
	b.add_theme_stylebox_override(&"pressed", VDUI.box(VDUI.GLASS_HI, 12, VDUI.ACCENT_HI, 2))
	b.add_theme_stylebox_override(&"hover_pressed", VDUI.box(VDUI.GLASS_HI, 12, VDUI.ACCENT_HI, 2))
	b.add_theme_stylebox_override(&"focus", StyleBoxEmpty.new())
	var v := vbox(2)
	v.mouse_filter = Control.MOUSE_FILTER_IGNORE
	v.set_anchors_preset(Control.PRESET_FULL_RECT)
	v.offset_left = 10
	v.offset_right = -10
	v.offset_top = 6
	b.add_child(v)
	var top := hbox(6)
	top.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var nm := VDUI.label(k.name, 14, VDUI.TEXT, true)
	nm.mouse_filter = Control.MOUSE_FILTER_IGNORE
	top.add_child(expand(nm))
	var pc := VDUI.label("%d%%" % int(float(k.study) * 100.0), 12, VDUI.ACCENT_HI)
	pc.mouse_filter = Control.MOUSE_FILTER_IGNORE
	top.add_child(pc)
	v.add_child(top)
	var m := meter(float(k.study), VDUI.ACCENT, 160, 4)
	m.mouse_filter = Control.MOUSE_FILTER_IGNORE
	v.add_child(m)
	var id: StringName = k.id
	b.pressed.connect(func() -> void: select(id))
	return b


func select(id: StringName) -> void:
	selected = id
	for ch in _list.get_children():
		if ch is Button:
			(ch as Button).button_pressed = false
	_fill_list()
	var e := VDBestiaryData.entry(id)
	if e.is_empty():
		return
	var k := VDBestiaryData.known(e)
	_show_model(e, k)
	_show_info(k)


func _show_info(k: Dictionary) -> void:
	for ch in _info.get_children():
		ch.queue_free()
	_info.add_child(VDUI.label(String(VDBestiaryData.GROUPS.get(k.group, "")), 12, VDUI.ACCENT_HI))
	_info.add_child(VDUI.label(k.name, 21, VDUI.TEXT, true))
	if k.has("rarity"):
		_info.add_child(VDUI.label("Редкость: " + VDCreatureVariants.RARITY[int(k.rarity)], 13, VDUI.quality_color(int(k.rarity))))
	else:
		_info.add_child(VDUI.label("Редкость: неизвестна", 13, VDUI.TEXT_MUTE))
	var st := hbox(8)
	st.add_child(VDUI.label("Изучено", 13, VDUI.TEXT_DIM))
	st.add_child(expand(meter(float(k.study), VDUI.ACCENT_HI, 160, 8)))
	st.add_child(VDUI.label("%d%%" % int(float(k.study) * 100.0), 14, VDUI.TEXT, true))
	_info.add_child(st)
	var src := []
	for s in k.sources:
		src.append("%s ×%d" % [VDBestiaryData.SOURCES[s], int(k.sources[s])])
	_info.add_child(_wrap("Источники знаний: " + ", ".join(src), 12, VDUI.TEXT_DIM))
	_section("Поведение", [k.behaviour] if k.has("behaviour") else [])
	_section("Известные способности", k.abilities)
	var loot := []
	for d in k.loot:
		loot.append(d)
	_info.add_child(VDUI.label("Известная добыча", 13, VDUI.TEXT_MUTE))
	if loot.is_empty():
		_info.add_child(VDUI.label("Неизвестно", 13, VDUI.TEXT_MUTE))
	else:
		var flow := HFlowContainer.new()
		flow.add_theme_constant_override(&"h_separation", 6)
		for d in loot:
			var cell := hbox(4)
			var s := VDSlot.new(40.0)
			var def := model.def(d)
			s.set_item({"id": d, "icon": VDUI.icon(String(def[1])), "quality": int(def[5])})
			cell.add_child(s)
			cell.add_child(VDUI.label(String(def[0]), 12))
			flow.add_child(cell)
		_info.add_child(flow)
	_section("Известные места обитания", k.habitats)
	if not k.habitats.is_empty():
		var mb := VDUI.button("Показать на карте", false, 14)
		var where: String = k.habitats[0]
		mb.pressed.connect(func() -> void:
			if app and app.get("hud"):
				app.hud.toast("Карта: отмечено «%s» (демо, карты в прототипе нет)" % where, &"action_map"))
		_info.add_child(mb)
	if int(k.hidden) > 0:
		_info.add_child(_wrap("Ещё неизвестно сведений: %d. Наблюдайте, охотьтесь, разделывайте добычу, читайте книги." % int(k.hidden), 12, VDUI.GOLD))
	_info.add_child(VDUI.label("Демонстрационные данные.", 11, VDUI.TEXT_MUTE))


func _section(head: String, lines: Array) -> void:
	_info.add_child(VDUI.label(head, 13, VDUI.TEXT_MUTE))
	if lines.is_empty():
		_info.add_child(VDUI.label("Неизвестно", 13, VDUI.TEXT_MUTE))
		return
	for l in lines:
		_info.add_child(_wrap(("• " if lines.size() > 1 else "") + String(l), 13, VDUI.TEXT))


func _wrap(t: String, size: int, col: Color) -> Label:
	var l := VDUI.label(t, size, col)
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.custom_minimum_size.x = 220
	return l


# --------------------------------------------------------------------------- model

func _studio() -> void:
	_stage = Node3D.new()
	_view.add_child(_stage)
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color("1b1d1a")
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color("aab0a2")
	env.ambient_light_energy = 0.4
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	env.tonemap_white = 6.0
	var we := WorldEnvironment.new()
	we.environment = env
	_stage.add_child(we)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-40, 30, 0)
	sun.light_energy = 0.9
	sun.shadow_enabled = true
	_stage.add_child(sun)
	var disc := MeshInstance3D.new()
	var cm := CylinderMesh.new()
	cm.top_radius = 1.6
	cm.bottom_radius = 1.7
	cm.height = 0.04
	cm.radial_segments = 32
	disc.mesh = cm
	var dm := StandardMaterial3D.new()
	dm.albedo_color = Color("3d4532")
	disc.material_override = dm
	disc.position.y = -0.02
	_stage.add_child(disc)
	_cam = Camera3D.new()
	_cam.fov = 30.0
	_stage.add_child(_cam)


func _show_model(e: Dictionary, k: Dictionary) -> void:
	if _actor and is_instance_valid(_actor):
		_actor.queue_free()
	var m: Dictionary = e.model
	if m.has("variant"):
		_actor = VDCreatureVariants.create(m.variant)
	else:
		_actor = CharacterLibrary.create_animal(m.species, int(m.get("base", 0)))
	_stage.add_child(_actor)
	_actor.rotation.y = deg_to_rad(_yaw)
	for ch in _states.get_children():
		ch.queue_free()
	var names := {&"idle": "Покой", &"walk": "Шаг", &"eat": "Ест", &"run": "Бег", &"sleep": "Сон"}
	for s in k.states:
		var b := VDUI.chip(names.get(s, String(s)), s == &"idle", 12)
		var sid: StringName = s
		b.pressed.connect(func() -> void:
			for ch in _states.get_children():
				(ch as Button).button_pressed = false
			b.button_pressed = true
			if _actor:
				_actor.play_state(sid))
		_states.add_child(b)
	_states.add_child(VDUI.label("  Проведите, чтобы повернуть", 11, VDUI.TEXT_MUTE))


func _process(delta: float) -> void:
	if _actor == null or not is_instance_valid(_actor) or _cam == null:
		return
	_actor.rotation.y = lerp_angle(_actor.rotation.y, deg_to_rad(_yaw), clampf(delta * 8.0, 0.0, 1.0))
	var sz: float = float(_actor.info.get("size", 1.0)) * _actor.scale.x
	var f := Vector3(0, sz * 0.55, 0)
	_cam.look_at_from_position(f + Vector3(0.0, 0.32, 1.0).normalized() * (sz * 2.6 + 0.7), f, Vector3.UP)
