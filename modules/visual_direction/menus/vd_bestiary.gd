class_name VDBestiary
extends VDMenu
## Bestiary (TASK-ART-010, simplified in TASK-ART-011): only creatures the hero has met, and of
## them only the facts already learned (VDBestiaryData.known, or the host's app.bestiary_view()).
## Left: search and the list by categories; centre: the model (turn, zoom, known behaviour states);
## right: study degree, behaviour, loot, places with a link to the map. Models come from
## VDModelSource (Character Studio, old library as the fallback). The gallery of every model is a
## developer tool.
##
##   app.bestiary_view() -> [known entry]: {id, name, group, study, rarity?, behaviour?, abilities,
##       loot, habitats, states, sources, hidden, model}. Unknown facts must simply be absent.

const GROUP_ALL := &"all"
const STATE_NAMES := {&"idle": "Покой", &"walk": "Шаг", &"eat": "Ест", &"run": "Бег", &"sleep": "Сон", &"alert": "Тревога"}

var selected: StringName = &"deer.common"
var group: StringName = GROUP_ALL
var query := ""
var model: VDInvModel
var view: VDModelView
var _list: VBoxContainer
var _info: VBoxContainer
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
	var left := vbox(8)
	left.custom_minimum_size.x = 290
	row.add_child(left)
	var search := LineEdit.new()
	search.placeholder_text = "Поиск"
	search.clear_button_enabled = true
	search.custom_minimum_size = Vector2(180, VDUI.TOUCH)
	search.add_theme_stylebox_override(&"normal", VDUI.box(Color(1, 1, 1, 0.05), 20, VDUI.RIM))
	search.add_theme_stylebox_override(&"focus", VDUI.box(Color(1, 1, 1, 0.08), 20, VDUI.ACCENT_HI))
	search.add_theme_font_size_override(&"font_size", 16)
	search.text = query
	search.text_changed.connect(func(t: String) -> void:
		query = t
		_fill_list())
	left.add_child(search)
	# categories in one line that scrolls sideways
	var chips := hbox(4)
	var strip := ScrollContainer.new()
	strip.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	strip.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_SHOW_NEVER
	strip.custom_minimum_size.y = 44
	strip.add_child(chips)
	left.add_child(strip)
	var groups := [[GROUP_ALL, "Все"]]
	for e in _entries():
		if not groups.any(func(x: Array) -> bool: return x[0] == e.group):
			groups.append([e.group, VDBestiaryData.GROUPS.get(e.group, String(e.group))])
	for g in groups:
		var b := VDUI.chip(g[1], g[0] == group, 14)
		var gid: StringName = g[0]
		b.pressed.connect(func() -> void:
			group = gid
			for k in _filter_chips:
				(_filter_chips[k] as Button).button_pressed = k == gid
			_fill_list())
		_filter_chips[gid] = b
		chips.add_child(b)
	_list = vbox(6)
	left.add_child(vscroll(_list))
	var mid := vbox(8)
	row.add_child(expand(mid, 1.2))
	view = VDModelView.new()
	mid.add_child(view)
	_states = hbox(4)
	_states.alignment = BoxContainer.ALIGNMENT_CENTER
	mid.add_child(_states)
	var c := card()
	_info = vbox(9)
	c.add_child(vscroll(_info))
	row.add_child(expand(c, 1.0))
	_fill_list()
	select(selected)


func _entries() -> Array:
	if app and app.has_method(&"bestiary_view"):
		return app.bestiary_view()
	return VDBestiaryData.ENTRIES.map(func(e: Dictionary) -> Dictionary:
		var k := VDBestiaryData.known(e)
		k.model = (e.model as Dictionary).merged({"id": e.id})
		return k)


func visible_entries() -> Array:
	return _entries().filter(func(k: Dictionary) -> bool:
		return (group == GROUP_ALL or k.group == group) and VDBestiaryData.matches(k, query, model))


func _fill_list() -> void:
	if _list == null:
		return
	for ch in _list.get_children():
		_list.remove_child(ch)
		ch.queue_free()
	var list := visible_entries()
	if list.is_empty():
		_list.add_child(VDUI.label("Среди известного не нашлось", 15, VDUI.TEXT_DIM))
	for k in list:
		_list.add_child(_row(k))


func _row(k: Dictionary) -> Control:
	var b := Button.new()
	b.toggle_mode = true
	b.button_pressed = k.id == selected
	b.focus_mode = Control.FOCUS_NONE
	b.custom_minimum_size = Vector2(0, 56)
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
	v.offset_top = 9
	b.add_child(v)
	var top := hbox(6)
	top.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var nm := VDUI.label(k.name, 16, VDUI.TEXT, true)
	nm.mouse_filter = Control.MOUSE_FILTER_IGNORE
	top.add_child(expand(nm))
	var pc := VDUI.label("%d%%" % int(float(k.study) * 100.0), 14, VDUI.ACCENT_HI)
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
	_fill_list()
	for k in _entries():
		if StringName(k.id) == id:
			_show_model(k)
			_show_info(k)


func _show_info(k: Dictionary) -> void:
	for ch in _info.get_children():
		_info.remove_child(ch)
		ch.queue_free()
	_info.add_child(VDUI.label(k.name, 21, VDUI.TEXT, true))
	var sub := String(VDBestiaryData.GROUPS.get(k.group, ""))
	_info.add_child(VDUI.label(sub + (" · " + String(VDCreatureVariants.RARITY[int(k.rarity)]).to_lower() if k.has("rarity") else ""), 15,
		VDUI.quality_color(int(k.rarity)) if int(k.get("rarity", 0)) > 0 else VDUI.TEXT_DIM))
	var st := hbox(10)
	st.add_child(VDUI.label("Изучено", 15, VDUI.TEXT_DIM))
	var bar := meter(float(k.study), VDUI.ACCENT_HI, 120, 8)
	bar.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	st.add_child(expand(bar))
	st.add_child(VDUI.label("%d%%" % int(float(k.study) * 100.0), 16, VDUI.TEXT, true))
	_info.add_child(st)
	if k.has("behaviour"):
		_info.add_child(_wrap(k.behaviour, 15, VDUI.TEXT))
	if not (k.abilities as Array).is_empty():
		_section("Способности", [", ".join(k.abilities)])
	if not (k.loot as Array).is_empty():
		_info.add_child(VDUI.label("Добыча", 14, VDUI.TEXT_MUTE))
		var flow := HFlowContainer.new()
		flow.add_theme_constant_override(&"h_separation", 12)
		for d: String in k.loot:
			var def := model.def(d)
			var cell := hbox(4)
			cell.add_child(icon_rect(String(def[1]), 34))
			cell.add_child(VDUI.label(String(def[0]), 14))
			flow.add_child(cell)
		_info.add_child(flow)
	if not (k.habitats as Array).is_empty():
		_info.add_child(VDUI.label("Где встречается", 14, VDUI.TEXT_MUTE))
		for place: String in k.habitats:
			var b := VDUI.button("  " + place, false, 15)
			b.icon = VDUI.icon(&"action_map")
			b.expand_icon = true
			b.add_theme_constant_override(&"icon_max_width", 24)
			b.alignment = HORIZONTAL_ALIGNMENT_LEFT
			b.pressed.connect(func() -> void:
				if app and app.has_method(&"open_map"):
					app.open_map(place, &"bestiary"))
			_info.add_child(b)
	if int(k.get("hidden", 0)) > 0:
		_info.add_child(_wrap("Наблюдайте, разделывайте добычу и читайте книги, чтобы узнать больше", 14, VDUI.GOLD))


func _section(head: String, lines: Array) -> void:
	_info.add_child(VDUI.label(head, 14, VDUI.TEXT_MUTE))
	if lines.is_empty():
		_info.add_child(VDUI.label("Неизвестно", 13, VDUI.TEXT_MUTE))
		return
	for l in lines:
		_info.add_child(_wrap(("• " if lines.size() > 1 else "") + String(l), 15, VDUI.TEXT))


func _wrap(t: String, size: int, col: Color) -> Label:
	var l := VDUI.label(t, size, col)
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.custom_minimum_size.x = 220
	return l


# --------------------------------------------------------------------------- model

func _show_model(k: Dictionary) -> void:
	view.show_model(VDModelSource.creature(k.model))
	view.reset_view()
	for ch in _states.get_children():
		_states.remove_child(ch)
		ch.queue_free()
	for s in k.states:
		if not VDModelSource.has_clip(view.model, s):
			continue
		var b := VDUI.chip(STATE_NAMES.get(s, String(s)), s == &"idle", 14)
		b.custom_minimum_size.y = 44
		var sid: StringName = s
		b.pressed.connect(func() -> void:
			for ch in _states.get_children():
				(ch as Button).button_pressed = ch == b
			VDModelSource.play(view.model, sid))
		_states.add_child(b)
