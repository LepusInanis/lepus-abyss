class_name VDLoot
extends VDMenu
## Unified loot window prototype (TASK-ART-010, stage 4; TASK-013 loot.view / loot.take): one
## window for a carcass, a chest and things on the ground. Every row shows the icon, name,
## count, weight, quality, rarity, durability and the price if it is known; take one, a chosen
## part or all, and the reason when something does not fit (slots, accepted categories, a bag's
## weight, the carry limit). Butchering and searching reveal the rows over time with a
## progress bar. DEMO sources and demo rules (VDInvModel); the game sends loot.view and answers
## loot.take.

const SOURCES := [[&"deer", "Олень — разделка"], [&"chest", "Старый сундук — обыск"], [&"ground", "На земле"]]
const WORK_SECONDS := {&"deer": 4.0, &"chest": 2.5, &"ground": 0.0}
const COLS := [["", 44], ["Предмет", 0], ["Кол-во", 64], ["Вес", 70], ["Качество", 86], ["Редкость", 96], ["Прочн.", 64], ["Цена", 64], ["", 220]]

var model: VDInvModel
var source: StringName = &"deer"
var progress := {}      ## source -> 0..1
var working := false
var _rows: VBoxContainer
var _bar: Control
var _bar_label: Label
var _qty := {}          ## item id -> chosen part
var _reason := {}       ## item id -> last failure
var _summary := ""


func _init() -> void:
	title = "Добыча"
	icon_id = &"action_harvest"


func setup(p_app: Node) -> void:
	super.setup(p_app)
	if p_app.has_method("inventory_model"):
		model = p_app.inventory_model()


func _ensure_sources() -> void:
	if model == null:
		model = VDInvModel.demo()
	if model.get_container("loot_deer").is_empty():
		# [def, count, quality, life, price known]
		model.add_source("loot_deer", &"corpse", "Олень", [["meat", 6, 1, 0, true], ["hide_deer", 1, 2, 0, true], ["antler", 2, 2, 0, false],
			["bone", 5, 1, 0, true], ["sinew", 3, 1, 0, true]])
		model.add_source("loot_chest", &"chest", "Старый сундук", [["board", 8, 0, 0, true], ["ore_iron", 20, 1, 0, true], ["gem_amethyst", 1, 3, 0, false],
			["sword", 1, 2, 64, true], ["stone", 40, 1, 0, true]])
		model.add_source("loot_ground", &"ground", "На земле", [["wood", 12, 1, 0, true], ["berry", 9, 1, 0, true], ["seed_radish", 15, 1, 0, true]])
		progress = {&"deer": 0.0, &"chest": 0.0, &"ground": 1.0}


func _cid() -> String:
	return "loot_%s" % source


func _build_tab(_id: StringName) -> void:
	_ensure_sources()
	var col := vbox(8)
	fill(col)
	body.add_child(col)
	var top := hbox(6)
	for s in SOURCES:
		var b := VDUI.chip(s[1], s[0] == source, 14)
		var sid: StringName = s[0]
		b.pressed.connect(func() -> void:
			source = sid
			working = false
			_reason.clear()
			_summary = ""
			show_tab(&""))
		top.add_child(b)
	var sp := Control.new()
	sp.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	top.add_child(sp)
	var g := model.carried_grams()
	top.add_child(VDUI.label("Несёте %.1f / %.1f кг" % [g / 1000.0, VDInvModel.CARRY_LIMIT / 1000.0], 14, VDUI.TEXT_DIM))
	col.add_child(top)
	# work progress (butchering / search)
	var work := hbox(8)
	var p: float = progress.get(source, 1.0)
	var verb := "Разделка" if source == &"deer" else ("Обыск" if source == &"chest" else "")
	if verb != "":
		_bar_label = VDUI.label("%s: %d%%" % [verb, int(p * 100.0)], 14, VDUI.TEXT)
		_bar_label.custom_minimum_size.x = 130
		work.add_child(_bar_label)
		_bar = meter(p, VDUI.GOLD, 360, 10)
		_bar.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		work.add_child(_bar)
		if p < 1.0:
			var go := VDUI.button("Продолжить" if p > 0.0 else ("Разделать (нож)" if source == &"deer" else "Обыскать"), true, 14)
			go.pressed.connect(func() -> void: working = not working)
			work.add_child(go)
		var tip := VDUI.label("Найденное появляется по мере работы." if p < 1.0 else "Готово.", 12, VDUI.TEXT_MUTE)
		work.add_child(tip)
		col.add_child(work)
	# table
	var hdr := hbox(6)
	for c in COLS:
		var l := VDUI.label(c[0], 12, VDUI.TEXT_MUTE)
		if int(c[1]) > 0:
			l.custom_minimum_size.x = c[1]
		else:
			l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		hdr.add_child(l)
	col.add_child(hdr)
	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	col.add_child(scroll)
	_rows = vbox(4)
	_rows.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.add_child(_rows)
	_fill_rows()
	var bottom := hbox(8)
	var all := VDUI.button("Взять всё найденное", true, 15)
	all.pressed.connect(_take_all)
	bottom.add_child(all)
	var sum := VDUI.label(_summary if _summary != "" else "Сначала дополняются неполные стопки, потом свободные ячейки: проф. сумка → рюкзак → доп. → пояс. Демо-данные.", 12,
		VDUI.TEXT_MUTE if _summary == "" else VDUI.TEXT)
	sum.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	sum.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	bottom.add_child(sum)
	col.add_child(bottom)


func _visible_items() -> Array:
	var list := model.in_container(_cid())
	list.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return int(a.slot) < int(b.slot))
	var shown := int(ceil(float(progress.get(source, 1.0)) * model.get_container(_cid()).get("slots", 0) - 0.001))
	var out := []
	for it in list:
		if int(it.slot) < shown:
			out.append(it)
	return out


func _fill_rows() -> void:
	for c in _rows.get_children():
		c.queue_free()
	var vis := _visible_items()
	if vis.is_empty():
		_rows.add_child(VDUI.label("Пока ничего не найдено." if float(progress.get(source, 1.0)) < 1.0 else "Пусто.", 14, VDUI.TEXT_DIM))
	for it in vis:
		_rows.add_child(_row(it))


func _row(it: Dictionary) -> Control:
	var box := vbox(2)
	var r := PanelContainer.new()
	r.add_theme_stylebox_override(&"panel", VDUI.box(VDUI.PANEL_2, 10, VDUI.RIM))
	box.add_child(r)
	var h := hbox(6)
	r.add_child(h)
	var d := model.def(it.def)
	var widths: Array = []
	for c in COLS:
		widths.append(int(c[1]))
	var s := VDSlot.new(44.0)
	s.set_item({"id": it.def, "icon": model.icon_of(it), "quality": int(d[5])})
	h.add_child(s)
	var nm := VDUI.label(model.name_of(it), 15, VDUI.TEXT, true)
	nm.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	h.add_child(nm)
	var vals := [str(int(it.count)), VDBags._kg(int(d[3]) * int(it.count)), VDInvModel.QUALITY_RU[clampi(int(it.quality), 0, 4)],
		VDInvModel.RARITY_RU[int(d[5])], "%d/%d" % [int(it.life), int(d[7])] if int(d[7]) > 0 else "—",
		"%d" % (int(d[6]) * int(it.count)) if bool(it.get("price_known", true)) and int(d[6]) >= 0 else "?"]
	for i in vals.size():
		var col := VDUI.quality_color(int(d[5])) if i == 3 else VDUI.TEXT_DIM
		var l := VDUI.label(vals[i], 13, col)
		l.custom_minimum_size.x = widths[i + 2]
		h.add_child(l)
	var acts := hbox(3)
	acts.custom_minimum_size.x = widths[8]
	var one := VDUI.button("1", false, 13)
	one.custom_minimum_size = Vector2(44, 40)
	one.pressed.connect(func() -> void: _take(it.id, "one"))
	acts.add_child(one)
	var count := int(it.count)
	if count > 1:
		var q: int = clampi(int(_qty.get(it.id, maxi(1, count / 2))), 1, count)
		var minus := VDUI.button("−", false, 13)
		minus.custom_minimum_size = Vector2(32, 40)
		minus.pressed.connect(func() -> void:
			_qty[it.id] = maxi(1, q - 1)
			_fill_rows())
		var part := VDUI.button("%d" % q, false, 13)
		part.custom_minimum_size = Vector2(44, 40)
		part.tooltip_text = "Взять часть"
		part.pressed.connect(func() -> void: _take(it.id, "quantity", q))
		var plus := VDUI.button("+", false, 13)
		plus.custom_minimum_size = Vector2(32, 40)
		plus.pressed.connect(func() -> void:
			_qty[it.id] = mini(count, q + 1)
			_fill_rows())
		for b in [minus, part, plus]:
			acts.add_child(b)
	var all := VDUI.button("Всё", true, 13)
	all.custom_minimum_size = Vector2(52, 40)
	all.pressed.connect(func() -> void: _take(it.id, "all"))
	acts.add_child(all)
	h.add_child(acts)
	if _reason.has(it.id):
		var why := VDUI.label("    Не взято: " + String(_reason[it.id]), 12, VDUI.BAD)
		box.add_child(why)
	return box


func _take(id: String, mode: String, q := 1) -> void:
	var r := model.take(id, mode, q)
	if String(r.reason) != "":
		_reason[id] = r.reason
	else:
		_reason.erase(id)
	_summary = "Взято: %d" % int(r.moved) + ("" if String(r.reason) == "" else " · " + String(r.reason))
	show_tab(&"")


func _take_all() -> void:
	var moved := 0
	var reasons := []
	for it in _visible_items():
		var r := model.take(it.id, "all")
		moved += int(r.moved)
		if String(r.reason) != "":
			_reason[it.id] = r.reason
			if String(r.reason) not in reasons:
				reasons.append(r.reason)
	_summary = "Взято: %d" % moved + ("" if reasons.is_empty() else " · " + "; ".join(reasons))
	show_tab(&"")


func _process(delta: float) -> void:
	if not working:
		return
	var t: float = WORK_SECONDS.get(source, 0.0)
	var before: int = _visible_items().size()
	progress[source] = minf(1.0, float(progress.get(source, 0.0)) + (delta / t if t > 0.0 else 1.0))
	if float(progress[source]) >= 1.0:
		working = false
		show_tab(&"")
		return
	if _bar:
		_bar.queue_redraw()
		# meter() captures the value: rebuild the bar cheaply
		var parent := _bar.get_parent()
		var idx := _bar.get_index()
		_bar.queue_free()
		_bar = meter(float(progress[source]), VDUI.GOLD, 360, 10)
		_bar.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		parent.add_child(_bar)
		parent.move_child(_bar, idx)
	if _bar_label:
		_bar_label.text = "%s: %d%%" % ["Разделка" if source == &"deer" else "Обыск", int(float(progress[source]) * 100.0)]
	if _visible_items().size() != before:
		_fill_rows()
