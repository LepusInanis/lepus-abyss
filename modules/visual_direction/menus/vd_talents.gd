class_name VDTalents
extends VDMenu
## Talent tree prototype (TASK-ART-009D): twelve directions with different tree structures plus a
## separately labelled synthetic graph for performance checks. Search and filters are ONE combined
## group (type + state + cost + topic + text) with a reset that clears every chip; every matching
## talent gets the aqua halo whatever its state, and "Найдено N" / "Следующий" walk the matches.
## The card shows requirements (all / one of), alternatives, missing steps with path cost, ranks
## and effects; "Назад" walks the selection history. Learning only changes the demo state: the
## real progression (TASK-013) belongs to Codex.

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
var _track_chips := {}


func _init() -> void:
	title = "Таланты"
	icon_id = &"skill_explore"


static func track_data(id: String) -> Dictionary:
	if not _cache.has(id):
		_cache[id] = VDTalentCatalog.synthetic(SYNTH_COUNT) if id == "synthetic" else VDTalentCatalog.build(id)
	return _cache[id]


func _build_tab(_id: StringName) -> void:
	var col := vbox(6)
	fill(col)
	body.add_child(col)
	# --- directions strip (12 + synthetic), scrolls sideways on a phone
	var ts := ScrollContainer.new()
	ts.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	ts.custom_minimum_size.y = 46
	_track_row = hbox(4)
	ts.add_child(_track_row)
	col.add_child(ts)
	for id: String in VDTalentCatalog.track_ids():
		var td := VDTalentCatalog.track_def(id)
		_add_track_chip(id, td.title, Color(td.color))
	_add_track_chip("synthetic", "Синтетика %d (тест)" % SYNTH_COUNT, VDUI.TEXT_MUTE)
	# --- search and filters (one group)
	var fs := ScrollContainer.new()
	fs.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	fs.custom_minimum_size.y = 46
	var tools := hbox(6)
	fs.add_child(tools)
	col.add_child(fs)
	_search = LineEdit.new()
	_search.placeholder_text = "Поиск таланта"
	_search.custom_minimum_size = Vector2(180, 40)
	_search.add_theme_stylebox_override(&"normal", VDUI.box(Color(1, 1, 1, 0.05), 20, VDUI.RIM))
	_search.add_theme_stylebox_override(&"focus", VDUI.box(Color(1, 1, 1, 0.08), 20, VDUI.ACCENT_HI))
	_search.add_theme_font_size_override(&"font_size", 14)
	_search.text_changed.connect(func(t: String) -> void: view.set_search(t))
	_search.text_submitted.connect(func(_t: String) -> void: view.next_match())
	tools.add_child(_search)
	_type_row = _group(tools, TYPES, "type")
	_state_row = _group(tools, STATES, "state")
	_cost_row = _group(tools, COSTS, "cost")
	var reset := VDUI.button("Сбросить", false, 13)
	reset.custom_minimum_size = Vector2(0, 40)
	reset.pressed.connect(reset_filters)
	tools.add_child(reset)
	# --- graph + card
	var row := hbox(10)
	row.size_flags_vertical = Control.SIZE_EXPAND_FILL
	col.add_child(row)
	var left := vbox(6)
	row.add_child(expand(left, 2.7))
	view = VDTalentView.new()
	view.size_flags_vertical = Control.SIZE_EXPAND_FILL
	view.node_selected.connect(func(_i: int) -> void: _show())
	view.matches_changed.connect(_on_matches)
	left.add_child(view)
	var bottom := hbox(6)
	left.add_child(bottom)
	var tsc := ScrollContainer.new()
	tsc.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	tsc.custom_minimum_size.y = 44
	tsc.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_topic_row = hbox(4)
	tsc.add_child(_topic_row)
	bottom.add_child(tsc)
	_found = VDUI.label("", 13, Color("5fe0d0"))
	bottom.add_child(_found)
	var nx := VDUI.button("Следующий", false, 13)
	nx.custom_minimum_size = Vector2(0, 40)
	nx.pressed.connect(func() -> void: view.next_match())
	bottom.add_child(nx)
	var fit := VDUI.button("Обзор", false, 13)
	fit.custom_minimum_size = Vector2(0, 40)
	fit.pressed.connect(func() -> void: view.fit_all())
	bottom.add_child(fit)
	var c := card()
	var sc := ScrollContainer.new()
	sc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	c.add_child(sc)
	_card = vbox(7)
	_card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	sc.add_child(_card)
	row.add_child(expand(c, 1.0))
	set_track(track_id)


func _add_track_chip(id: String, text: String, col: Color) -> void:
	var b := VDUI.chip(text, id == track_id, 13)
	b.add_theme_color_override(&"font_color", col.lightened(0.15))
	b.pressed.connect(func() -> void: set_track(id))
	_track_row.add_child(b)
	_track_chips[id] = b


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
	for k: String in _track_chips:
		(_track_chips[k] as Button).button_pressed = k == track_id


func reset_filters() -> void:
	_search.text = ""
	view.reset_filters()
	_sync_chips()


func set_track(id: String) -> void:
	track_id = id
	view.load_track(track_data(id))
	view.free_points = 12 if id != "synthetic" else 999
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
	if _found:
		_found.text = ("Найдено: %d" % n) if view.filtering() else ""


# ------------------------------------------------------------------ card

func _show() -> void:
	for c in _card.get_children():
		c.queue_free()
	var td := view.track
	var head := hbox(8)
	head.add_child(expand(VDUI.label(td.get("title", ""), 15, Color(td.get("color", "ffffff")).lightened(0.2), true)))
	_card.add_child(head)
	var pts := hbox(8)
	pts.add_child(expand(VDUI.label("Свободные очки", 13, VDUI.TEXT_DIM)))
	pts.add_child(VDUI.label(str(view.free_points), 18, VDUI.GOLD, true))
	_card.add_child(pts)
	_card.add_child(VDUI.label("Изучено %d из %d" % [view.learned_count(), view.count - 1], 12, VDUI.TEXT_MUTE))
	if td.get("synthetic", false):
		_card.add_child(_wrap("Синтетический граф для проверки производительности: не игровой контент.", 12, VDUI.BAD))
	_card.add_child(HSeparator.new())
	var i := view.selected
	if i < 0:
		_card.add_child(_wrap("Коснитесь таланта. Один палец — перемещение, два — масштаб. Поиск и фильтры подсвечивают все совпадения бирюзовым кольцом.", 12, VDUI.TEXT_DIM))
		_legend()
		return
	var col: Color = view.colors[view.topic[i]] if view.topic[i] >= 0 else VDUI.ACCENT_HI
	var tname: String = view.topics[view.topic[i]].title if view.topic[i] >= 0 else "Корень"
	_card.add_child(VDUI.label("%s · %s" % [tname, KIND_RU[view.kind[i]]], 12, col.lightened(0.2)))
	_card.add_child(_wrap(view.titles[i], 18, VDUI.TEXT, true))
	var d: Dictionary = td.talents[i]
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
	var btns := hbox(6)
	var learn := VDUI.button("Изучить", true, 15)
	learn.disabled = not view.can_learn(i)
	learn.pressed.connect(func() -> void:
		view.learn(i)
		_show())
	btns.add_child(expand(learn))
	if miss.size() > 1:
		var step := VDUI.button("Путь", false, 14)
		step.pressed.connect(func() -> void: view.focus(_first_step(miss)))
		btns.add_child(step)
	var back := VDUI.button("Назад", false, 14)
	back.pressed.connect(func() -> void: view.back())
	btns.add_child(back)
	_card.add_child(btns)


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
	l.custom_minimum_size.x = 200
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
