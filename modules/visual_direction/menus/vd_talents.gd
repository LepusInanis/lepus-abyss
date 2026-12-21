class_name VDTalents
extends VDMenu
## Talent tree prototype: two demo trees (adventurer, blacksmith) of 210 talents each, search,
## filters (type, state, specialization), free points and a preview card of the selected talent.
## Learning here only changes the demo state; there is no progression system behind it.

var view: VDTalentView
var free_points := 3
var _card: VBoxContainer
var _points: Label
var _search: LineEdit
var _filter_row: HBoxContainer


func _init() -> void:
	title = "Таланты"
	icon_id = &"skill_explore"
	tabs = [[&"adventurer", "Искатель приключений"], [&"smith", "Кузнец"]]


func _build_tab(id: StringName) -> void:
	var row := hbox(12)
	fill(row)
	body.add_child(row)
	var left := vbox(8)
	row.add_child(expand(left, 2.6))
	var tools := hbox(6)
	left.add_child(tools)
	_search = LineEdit.new()
	_search.placeholder_text = "Поиск таланта"
	_search.custom_minimum_size = Vector2(190, 40)
	_search.add_theme_stylebox_override(&"normal", VDUI.box(Color(1, 1, 1, 0.05), 20, VDUI.RIM))
	_search.add_theme_stylebox_override(&"focus", VDUI.box(Color(1, 1, 1, 0.08), 20, VDUI.ACCENT_HI))
	_search.add_theme_font_size_override(&"font_size", 14)
	_search.text_changed.connect(_on_search)
	_search.text_submitted.connect(func(_t: String) -> void: _focus_first())
	tools.add_child(_search)
	_filter_row = hbox(4)
	for f in [[&"", "Все"], [&"active", "Активные"], [&"passive", "Пассивные"], [&"available", "Доступные"], [&"learned", "Изученные"]]:
		var b := VDUI.chip(f[1], f[0] == &"", 13)
		var fid: StringName = f[0]
		b.pressed.connect(func() -> void: _set_filter(fid))
		_filter_row.add_child(b)
	tools.add_child(_filter_row)
	view = VDTalentView.new()
	view.size_flags_vertical = Control.SIZE_EXPAND_FILL
	view.node_selected.connect(_show)
	left.add_child(view)
	var spec := hbox(4)
	spec.add_child(VDUI.label("Специализации:", 12, VDUI.TEXT_MUTE))
	for b in VDTalentView.BRANCHES[id].size():
		var e: Array = VDTalentView.BRANCHES[id][b]
		var c := VDUI.chip(e[0], false, 12)
		c.add_theme_color_override(&"font_color", (e[1] as Color).lightened(0.2))
		var bid: int = b
		c.pressed.connect(func() -> void: _set_filter(StringName("branch:%d" % bid)))
		spec.add_child(c)
	left.add_child(spec)
	var c := card()
	_card = vbox(8)
	c.add_child(_card)
	row.add_child(expand(c, 1.0))
	view.load_tree(id)
	_show({})


func _set_filter(f: StringName) -> void:
	view.filter = f
	for i in _filter_row.get_child_count():
		(_filter_row.get_child(i) as Button).button_pressed = ["", "active", "passive", "available", "learned"][i] == String(f)
	view.queue_redraw()


func _on_search(t: String) -> void:
	view.search = t.strip_edges()
	view.queue_redraw()


func _focus_first() -> void:
	for i in view.nodes.size():
		if view._matches(view.nodes[i]):
			view.focus(i)
			return


func _show(n: Dictionary) -> void:
	for c in _card.get_children():
		c.queue_free()
	var pts := hbox(8)
	pts.add_child(VDUI.label("Свободные очки", 14, VDUI.TEXT_DIM))
	_points = VDUI.label(str(free_points), 18, VDUI.GOLD, true)
	pts.add_child(_points)
	_card.add_child(pts)
	_card.add_child(VDUI.label("Изучено %d из %d" % [view.learned_count(), view.nodes.size()], 13, VDUI.TEXT_MUTE))
	_card.add_child(HSeparator.new())
	if n.is_empty():
		var t := VDUI.label("Выберите талант на дереве. Два пальца — масштаб, один — перемещение. Фиолетовые связи ведут в соседние специализации: можно собрать гибрид.", 13, VDUI.TEXT_DIM)
		t.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		t.custom_minimum_size.x = 220
		_card.add_child(t)
		_legend()
		return
	var kinds := {&"passive": "Пассивный", &"active": "Активная способность", &"keystone": "Ключевой талант"}
	var br: Array = view.branches[n.branch]
	_card.add_child(VDUI.label("%s · %s" % [br[0], kinds[n.kind]], 13, (br[1] as Color).lightened(0.15)))
	_card.add_child(VDUI.label(n.name, 20, VDUI.TEXT, true))
	_card.add_child(VDUI.label(n.effect, 15, VDUI.GOOD))
	var st := {&"learned": ["Изучен", VDUI.ACCENT_HI], &"available": ["Доступен", VDUI.TEXT], &"locked": ["Заблокирован", VDUI.TEXT_MUTE]}
	_card.add_child(_kv("Состояние", st[n.state][0], st[n.state][1]))
	_card.add_child(_kv("Стоимость", "%d очк." % n.cost))
	_card.add_child(_kv("Требуется уровень", str(n.req), VDUI.TEXT if n.req <= 12 else VDUI.BAD))
	if not (n.parents as Array).is_empty():
		var names := PackedStringArray()
		for p in n.parents:
			names.append(view.nodes[p].name)
		var l := VDUI.label("После: " + ", ".join(names), 12, VDUI.TEXT_MUTE)
		l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		l.custom_minimum_size.x = 220
		_card.add_child(l)
	var sp := Control.new()
	sp.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_card.add_child(sp)
	var b := VDUI.button("Изучить", true, 16)
	b.disabled = n.state != &"available" or free_points < int(n.cost) or int(n.req) > 12
	b.pressed.connect(func() -> void:
		if view.learn(n.id):
			free_points -= int(n.cost)
			_show(view.nodes[n.id]))
	_card.add_child(b)


func _kv(k: String, v: String, col := VDUI.TEXT) -> Control:
	var h := hbox(8)
	h.add_child(expand(VDUI.label(k, 13, VDUI.TEXT_DIM)))
	h.add_child(VDUI.label(v, 13, col))
	return h


func _legend() -> void:
	for e in [["Пассивный", &"passive"], ["Активный", &"active"], ["Ключевой", &"keystone"]]:
		var h := hbox(8)
		var c := Control.new()
		c.custom_minimum_size = Vector2(26, 26)
		var kind: StringName = e[1]
		c.draw.connect(func() -> void:
			var pts := VDTalentView._shape(kind, Vector2(13, 13), 9.0 if kind != &"keystone" else 11.0)
			c.draw_colored_polygon(pts, VDUI.ACCENT.darkened(0.3))
			pts.append(pts[0])
			c.draw_polyline(pts, VDUI.TEXT, 1.5, true))
		h.add_child(c)
		h.add_child(VDUI.label(e[0], 13, VDUI.TEXT_DIM))
		_card.add_child(h)
