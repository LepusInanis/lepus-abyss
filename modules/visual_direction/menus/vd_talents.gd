class_name VDTalents
extends VDMenu
## Talent trees (TASK-ART-009D, simplified in TASK-ART-011). On the screen by default: the current
## direction (a button that opens the picker), search, a filter button, the graph and the card of
## the selected talent. Filters unfold on demand; the picker shows every direction as a tile with
## progress. View buttons on the graph: + / -, «Обзор», «К выбранному».
##
## Data comes from a talent source (Game Core); without one the labelled demo catalogue is used:
##   tracks() -> [{id, title, icon, color}]         directions the player may see
##   track(id) -> track in the TASK-013 shape, plus "progress": {talent id: ranks}
##   points(id) -> int                              free points
##   learn(id, talent_id) -> {ok: bool, reason: String}   the game decides; then track() is re-read
## The app hands it over as app.talent_source() (see docs/INTEGRATION_011.md). The synthetic graph
## for load checks is offered only in developer mode (app.dev_mode).

const SYNTH_COUNT := 3000
const TYPES := [["", "Все типы"], ["passive", "Пассивные"], ["active", "Активные"], ["keystone", "Ключевые"]]
const STATES := [[-1, "Любое состояние"], [VDTalentView.ST_AVAILABLE, "Доступные"], [VDTalentView.ST_LEARNED, "Изученные"],
	[VDTalentView.ST_LOCKED, "Закрытые"]]
const COSTS := [[0, "Любая цена"], [1, "1 очко"], [2, "2 очка"], [3, "3+"]]
const KIND_RU := ["Пассивный", "Активная способность", "Ключевой талант", "Корень направления"]
const STATE_RU := ["Заблокирован", "Доступен", "Изучен"]

static var _cache := {}

var view: VDTalentView
var track_id := "adventurer"
var _track_row: HBoxContainer
var _type_row: HBoxContainer
var _state_row: HBoxContainer
var _cost_row: HBoxContainer
var _topic_row: HBoxContainer
var _search: LineEdit
var _found: Label
var _card: VBoxContainer
var _card_actions: HBoxContainer
var _dir_button: Button
var _filter_button: Button
var _filter_panel: Control
var _picker: Control
var _nav: Control
var source: Object = null              ## talent source, null = demo


func _init() -> void:
	title = "Таланты"
	icon_id = &"skill_explore"


func setup(p_app: Node) -> void:
	super.setup(p_app)
	if p_app.has_method(&"talent_source"):
		source = p_app.call(&"talent_source")


func _tracks() -> Array:
	if source:
		return source.call(&"tracks")
	var out := VDTalentCatalog.track_ids().map(func(id: String) -> Dictionary: return VDTalentCatalog.track_def(id))
	if app and app.get(&"dev_mode") == true:
		out.append({"id": "synthetic", "title": "Синтетика %d (тест)" % SYNTH_COUNT, "icon": "action_settings", "color": "8a8494"})
	return out


static func track_data(id: String) -> Dictionary:
	if not _cache.has(id):
		_cache[id] = VDTalentCatalog.synthetic(SYNTH_COUNT) if id == "synthetic" else VDTalentCatalog.build(id)
	return _cache[id]


func _build_tab(_id: StringName) -> void:
	var col := vbox(8)
	fill(col)
	body.add_child(col)
	# --- one row: direction, search, filters
	var bar := hbox(8)
	col.add_child(bar)
	_dir_button = VDUI.button("", false, 16)
	_dir_button.custom_minimum_size = Vector2(230, 48)
	_dir_button.alignment = HORIZONTAL_ALIGNMENT_LEFT
	_dir_button.expand_icon = true
	_dir_button.add_theme_constant_override(&"icon_max_width", 30)
	_dir_button.pressed.connect(_toggle_picker)
	bar.add_child(_dir_button)
	_search = LineEdit.new()
	_search.placeholder_text = "Поиск таланта"
	_search.clear_button_enabled = true
	_search.custom_minimum_size = Vector2(200, 48)
	_search.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_search.add_theme_stylebox_override(&"normal", VDUI.box(Color(1, 1, 1, 0.05), 10, VDUI.RIM))
	_search.add_theme_stylebox_override(&"focus", VDUI.box(Color(1, 1, 1, 0.08), 10, VDUI.ACCENT_HI))
	_search.add_theme_font_size_override(&"font_size", 15)
	_search.text_changed.connect(func(t: String) -> void: view.set_search(t))
	_search.text_submitted.connect(func(_t: String) -> void: view.next_match())
	bar.add_child(_search)
	_nav = hbox(4)
	_nav.visible = false
	bar.add_child(_nav)
	for d in [["‹", -1], ["›", 1]]:
		var b := VDUI.button(d[0], false, 20)
		b.custom_minimum_size = Vector2(48, 48)
		var dir: int = d[1]
		b.pressed.connect(func() -> void: view.next_match(dir))
		_nav.add_child(b)
	_found = VDUI.label("", 14, VDTalentView.MATCH)
	_nav.add_child(_found)
	_nav.move_child(_found, 1)
	_filter_button = VDUI.button("Фильтры", false, 15)
	_filter_button.custom_minimum_size = Vector2(120, 48)
	_filter_button.pressed.connect(func() -> void:
		_filter_panel.visible = not _filter_panel.visible
		_sync_chips())
	bar.add_child(_filter_button)
	# --- filters, folded
	_filter_panel = card(VDUI.PANEL_2, 12)
	_filter_panel.visible = false
	col.add_child(_filter_panel)
	var fv := vbox(6)
	_filter_panel.add_child(fv)
	_type_row = _filter_row(fv, "Тип", TYPES, "type")
	_state_row = _filter_row(fv, "Состояние", STATES, "state")
	_cost_row = _filter_row(fv, "Цена", COSTS, "cost")
	_topic_row = _filter_row(fv, "Ветвь", [], "topic")
	var reset := VDUI.button("Сбросить", false, 13)
	reset.pressed.connect(reset_filters)
	_type_row.get_parent().get_parent().add_child(reset)
	# --- graph + card
	var row := hbox(10)
	row.size_flags_vertical = Control.SIZE_EXPAND_FILL
	col.add_child(row)
	view = VDTalentView.new()
	view.size_flags_vertical = Control.SIZE_EXPAND_FILL
	view.node_selected.connect(func(_i: int) -> void: _show())
	view.matches_changed.connect(_on_matches)
	row.add_child(expand(view, 2.7))
	_view_buttons()
	var c := card()
	var cv := vbox(8)
	c.add_child(cv)
	_card = vbox(7)
	cv.add_child(vscroll(_card))
	_card_actions = hbox(6)
	cv.add_child(_card_actions)
	row.add_child(expand(c, 1.0))
	set_track(track_id)


## Zoom, overview and "back to the selected talent", in the thumb corner of the graph.
func _view_buttons() -> void:
	var v := hbox(6)
	v.set_anchors_preset(Control.PRESET_BOTTOM_LEFT)
	v.grow_vertical = Control.GROW_DIRECTION_BEGIN
	v.position = Vector2(10, -10)
	view.add_child(v)
	for e: Array in [["+", func() -> void: view.zoom_at(1.35, view.size * 0.5)], ["−", func() -> void: view.zoom_at(1.0 / 1.35, view.size * 0.5)],
			["Обзор", func() -> void: view.fit_all()], ["К выбранному", func() -> void: view.center_selected()]]:
		var b := VDUI.button(e[0], false, 13 if String(e[0]).length() > 1 else 20)
		b.custom_minimum_size = Vector2(48, 48)
		b.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
		b.pressed.connect(e[1])
		v.add_child(b)
	view.node_selected.connect(func(i: int) -> void: v.get_child(3).visible = i >= 0)
	v.get_child(3).visible = false


func _filter_row(parent: Control, name_ru: String, options: Array, group: String) -> HBoxContainer:
	var line := hbox(8)
	parent.add_child(line)
	var l := VDUI.label(name_ru, 13, VDUI.TEXT_MUTE)
	l.custom_minimum_size.x = 82
	line.add_child(l)
	var sc := ScrollContainer.new()
	sc.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	sc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_SHOW_NEVER
	sc.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	line.add_child(sc)
	return _group(sc, options, group)


# ------------------------------------------------------------------ direction picker

func _toggle_picker() -> void:
	if _picker:
		_picker.queue_free()
		_picker = null
		return
	_picker = card(VDUI.PANEL, 14)
	_picker.set_anchors_preset(Control.PRESET_FULL_RECT)
	_picker.offset_top = 56
	body.add_child(_picker)
	var grid := GridContainer.new()
	grid.columns = 3
	grid.add_theme_constant_override(&"h_separation", 10)
	grid.add_theme_constant_override(&"v_separation", 10)
	_picker.add_child(vscroll(grid))
	for t: Dictionary in _tracks():
		var b := VDUI.button("", t.id == track_id, 16)
		b.custom_minimum_size = Vector2(0, 76)
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		var id: String = t.id
		b.pressed.connect(func() -> void:
			_toggle_picker()
			set_track(id))
		grid.add_child(b)
		var h := hbox(12)
		fill(h)
		h.offset_left = 12
		h.offset_right = -12
		h.mouse_filter = Control.MOUSE_FILTER_IGNORE
		b.add_child(h)
		var ic := icon_rect(t.icon, 48)
		ic.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		h.add_child(ic)
		var tx := vbox(0)
		tx.alignment = BoxContainer.ALIGNMENT_CENTER
		tx.mouse_filter = Control.MOUSE_FILTER_IGNORE
		tx.add_child(VDUI.label(t.title, 16, Color(String(t.color)).lightened(0.25), true))
		if t.has("learned"):
			tx.add_child(VDUI.label("Изучено %d из %d" % [t.learned, t.get("total", 0)], 12, VDUI.TEXT_MUTE))
		h.add_child(expand(tx))


func _group(parent: Control, options: Array, group: String) -> HBoxContainer:
	var h := hbox(3)
	for o: Array in options:
		var b := VDUI.chip(o[1], options.find(o) == 0, 13)
		var v: Variant = o[0]
		b.pressed.connect(func() -> void: _pick(group, v))
		h.add_child(b)
	parent.add_child(h)
	return h


func _pick(group: String, value: Variant) -> void:
	view.set_filter(group, value)
	_sync_chips()


## Pressed state of every chip comes from the view's filter state (no stale chips).
func _sync_chips() -> void:
	for i in TYPES.size():
		(_type_row.get_child(i) as Button).button_pressed = TYPES[i][0] == view.f_type
	for i in STATES.size():
		(_state_row.get_child(i) as Button).button_pressed = STATES[i][0] == view.f_state
	for i in COSTS.size():
		(_cost_row.get_child(i) as Button).button_pressed = COSTS[i][0] == view.f_cost
	for i in _topic_row.get_child_count():
		(_topic_row.get_child(i) as Button).button_pressed = (i - 1) == view.f_topic
	var n := int(view.f_type != "") + int(view.f_state >= 0) + int(view.f_cost > 0) + int(view.f_topic >= 0)
	_filter_button.text = "Фильтры" + (" · %d" % n if n > 0 else "")
	_filter_button.add_theme_color_override(&"font_color", VDTalentView.MATCH if n > 0 or _filter_panel.visible else VDUI.TEXT)


func reset_filters() -> void:
	_search.text = ""
	view.reset_filters()
	_sync_chips()


func set_track(id: String) -> void:
	track_id = id
	view.load_track(source.call(&"track", id) if source else track_data(id))
	view.free_points = int(source.call(&"points", id)) if source else (12 if id != "synthetic" else 999)
	_dir_button.text = String(view.track.get("title", id)) + "  ▾"
	_dir_button.icon = VDUI.icon(view.track.get("icon", ""))
	for c in _topic_row.get_children():
		c.queue_free()
		_topic_row.remove_child(c)
	var all := VDUI.chip("Все ветви", true, 12)
	all.pressed.connect(func() -> void: _pick("topic", -1))
	_topic_row.add_child(all)
	for t in view.topics.size():
		var tp: Dictionary = view.topics[t]
		var b := VDUI.chip(tp.title, false, 12)
		b.add_theme_color_override(&"font_color", (tp.color as Color).lightened(0.2))
		var ti := t
		b.pressed.connect(func() -> void: _pick("topic", ti))
		_topic_row.add_child(b)
	if _search.text != "":
		_search.text = ""
	_sync_chips()
	_show()


func _on_matches(n: int) -> void:
	if _found and view:
		_nav.visible = view.filtering()
		_found.text = str(n) if n > 0 else "нет"


# ------------------------------------------------------------------ card

func _show() -> void:
	for box: Container in [_card, _card_actions]:
		for c in box.get_children():
			box.remove_child(c)
			c.queue_free()
	_card_actions.visible = false
	var td := view.track
	var pts := hbox(8)
	pts.add_child(expand(VDUI.label("Свободные очки", 13, VDUI.TEXT_DIM)))
	pts.add_child(VDUI.label(str(view.free_points), 18, VDUI.GOLD, true))
	_card.add_child(pts)
	if td.get("synthetic", false):
		_card.add_child(_wrap("Синтетический граф для проверки производительности: не игровой контент.", 12, VDUI.BAD))
	var i := view.selected
	if i < 0:
		_card.add_child(VDUI.label("Изучено %d из %d" % [view.learned_count(), view.count - 1], 13, VDUI.TEXT_DIM))
		_card.add_child(_wrap("Коснитесь таланта. Один палец — перемещение, два — масштаб.", 13, VDUI.TEXT_DIM))
		_legend()
		return
	var col: Color = view.colors[view.topic[i]] if view.topic[i] >= 0 else VDUI.ACCENT_HI
	var tname: String = view.topics[view.topic[i]].title if view.topic[i] >= 0 else "Корень"
	var d: Dictionary = td.talents[i]
	var head := hbox(10)
	head.add_child(icon_rect(d.get("icon_id", ""), 52))
	var hv := vbox(0)
	hv.add_child(_wrap(view.titles[i], 18, VDUI.TEXT, true))
	hv.add_child(_wrap("%s · %s" % [tname, KIND_RU[view.kind[i]]], 12, col.lightened(0.2)))
	head.add_child(expand(hv))
	_card.add_child(head)
	var st_col: Color = [VDUI.TEXT_MUTE, VDUI.TEXT, VDUI.ACCENT_HI][view.state[i]]
	_card.add_child(_kv("Состояние", STATE_RU[view.state[i]], st_col))
	if view.ranks[i] > 1:
		_card.add_child(_kv("Ранг", "%d / %d" % [view.rank[i], view.ranks[i]]))
	_card.add_child(_kv("Стоимость ранга", "%d очк." % view.cost[i]))
	for r in (d.ranks as Array).size():
		for e: Dictionary in d.ranks[r].effects:
			var pre := ("Ранг %d: " % (r + 1)) if view.ranks[i] > 1 else ""
			_card.add_child(_wrap(pre + String(e.get("text", e.get("kind", ""))), 13,
				VDUI.GOOD if r < maxi(view.rank[i], 1) else VDUI.TEXT_DIM))
	if view.req_all[i].size() > 0:
		_card.add_child(VDUI.label("Требуется:", 12, VDUI.TEXT_MUTE))
		for j in view.req_all[i]:
			_card.add_child(_req_line(j))
	if view.req_any[i].size() > 0:
		_card.add_child(VDUI.label("Одно из (альтернативы):", 12, VDUI.TEXT_MUTE))
		for j in view.req_any[i]:
			_card.add_child(_req_line(j))
	var miss := view.path
	if miss.size() > 1:
		_card.add_child(_kv("Не хватает шагов", str(miss.size() - 1), VDUI.GOLD))
		_card.add_child(_kv("Стоимость пути", "%d очк." % view.path_cost_of(Array(miss)), VDUI.GOLD))
	_card_actions.visible = true
	var maxed := view.rank[i] >= view.ranks[i]
	var learn := VDUI.button("Изучено" if maxed else ("Изучить" if view.rank[i] == 0 else "Следующий ранг"), true, 15)
	learn.disabled = not view.can_learn(i)
	learn.pressed.connect(_learn.bind(i))
	_card_actions.add_child(expand(learn))
	if miss.size() > 1:
		var step := VDUI.button("Путь", false, 14)
		step.pressed.connect(func() -> void: view.focus(_first_step(miss)))
		_card_actions.add_child(step)
	if not view.history.is_empty():
		var back := VDUI.button("Назад", false, 14)
		back.pressed.connect(func() -> void: view.back())
		_card_actions.add_child(back)


func _learn(i: int) -> void:
	if source == null:
		view.learn(i)
		_show()
		return
	var id := view.ids[i]
	var r: Dictionary = source.call(&"learn", track_id, id)
	if not bool(r.get("ok", false)):
		_card.add_child(_wrap(String(r.get("reason", "Нельзя изучить")), 13, VDUI.BAD))
		return
	# the game changed its data: read it again, keep the camera and the selection
	var o := view.offset
	var z := view.zoom
	view.load_track(source.call(&"track", track_id))
	view.free_points = int(source.call(&"points", track_id))
	view.offset = o
	view.zoom = z
	view.redraw()
	view.select(view.ids.find(id), false)


## First missing step that can be learned now (the start of the gold path).
func _first_step(miss: PackedInt32Array) -> int:
	for j in miss:
		if view.state[j] == VDTalentView.ST_AVAILABLE:
			return j
	return miss[0]


func _req_line(j: int) -> Control:
	var ok := view.rank[j] > 0
	var b := Button.new()
	b.flat = true
	b.alignment = HORIZONTAL_ALIGNMENT_LEFT
	b.text = ("✓ " if ok else "○ ") + view.titles[j]
	b.add_theme_font_size_override(&"font_size", 13)
	b.add_theme_color_override(&"font_color", VDUI.GOOD if ok else VDUI.TEXT_DIM)
	b.custom_minimum_size.y = 32
	b.pressed.connect(func() -> void: view.focus(j))
	return b


func _wrap(t: String, s: int, c: Color, bold := false) -> Label:
	var l := VDUI.label(t, s, c, bold)
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.custom_minimum_size.x = 120
	return l


func _kv(k: String, v: String, col := VDUI.TEXT) -> Control:
	var h := hbox(8)
	h.add_child(expand(VDUI.label(k, 12, VDUI.TEXT_DIM)))
	h.add_child(VDUI.label(v, 13, col))
	return h


func _legend() -> void:
	var rows := [["Пассивный", 0, 0], ["Активный", 1, 0], ["Ключевой", 2, 0], ["Изучен", 0, 2], ["Доступен", 0, 1],
		["Заблокирован", 0, 3], ["Совпадает с поиском", 0, 4], ["Выбран", 0, 5]]
	for e: Array in rows:
		var h := hbox(8)
		var c := Control.new()
		c.custom_minimum_size = Vector2(30, 28)
		var k: int = e[1]
		var mode: int = e[2]
		c.draw.connect(func() -> void:
			var p := Vector2(15, 14)
			var pts := VDTalentView.shape(k, p, 9.0)
			var fill_c := VDUI.ACCENT.darkened(0.5)
			var rim := Color(1, 1, 1, 0.8)
			match mode:
				2:
					fill_c = VDUI.ACCENT
				3:
					fill_c = Color(0.17, 0.16, 0.2)
					rim = Color(1, 1, 1, 0.22)
				4:
					c.draw_arc(p, 13.0, 0, TAU, 24, VDTalentView.MATCH, 2.2, true)
				5:
					c.draw_arc(p, 13.0, 0, TAU, 24, VDUI.GOLD, 2.6, true)
			c.draw_colored_polygon(pts, fill_c)
			pts.append(pts[0])
			c.draw_polyline(pts, rim, 1.5, true))
		h.add_child(c)
		h.add_child(VDUI.label(e[0], 12, VDUI.TEXT_DIM))
		_card.add_child(h)
