class_name VDLoot
extends VDMenu
## One loot window for a carcass, a chest, a body and things on the ground (TASK-ART-010, reworked
## in TASK-ART-011). A row: picture, name, count, weight; "1", a chosen part, or all; "Оставить"
## puts a row aside, so "Взять всё" skips it. Anything refused says why on its own row.
## Rarity shows as the colour of the name and the slot; the rest is in the description (tap the row).
##
##   app.inventory_model()   the bags (VDInvRemote for the game)
##   app.loot_view()         {id: container id, title, kind, progress 0..1, verb: "" | "Разделать" | "Обыскать",
##                            remaining_s, reason}; without it the demo sources are used
##   app.loot_work(id)       starts or stops butchering / searching

const DEMO := [[&"deer", "Олень", "Разделать", 4.0], [&"chest", "Старый сундук", "Обыскать", 2.5], [&"ground", "На земле", "", 0.0]]

var model: VDInvModel
var source: StringName = &"deer"      ## demo source
var progress := {}                    ## demo: source -> 0..1
var working := false
var open_row := ""                    ## item id with the part chooser and the description open
var left_out := {}                    ## item ids put aside
var _rows: VBoxContainer
var _bar: ProgressBar
var _qty := {}
var _reason := {}
var _summary := ""


func _init() -> void:
	title = "Добыча"
	icon_id = &"action_harvest"


func setup(p_app: Node) -> void:
	super.setup(p_app)
	if p_app.has_method("inventory_model"):
		model = p_app.inventory_model()


func _is_demo() -> bool:
	return app == null or not app.has_method(&"loot_view")


func _ensure_sources() -> void:
	if model == null:
		model = VDInvModel.demo()
	if _is_demo() and model.get_container("loot_deer").is_empty():
		# [def, count, quality, life, price known]
		model.add_source("loot_deer", &"corpse", "Олень", [["meat", 6, 1, 0, true], ["hide_deer", 1, 2, 0, true], ["antler", 2, 2, 0, false],
			["bone", 5, 1, 0, true], ["sinew", 3, 1, 0, true]])
		model.add_source("loot_chest", &"chest", "Старый сундук", [["board", 8, 0, 0, true], ["ore_iron", 20, 1, 0, true], ["gem_amethyst", 1, 3, 0, false],
			["sword", 1, 2, 64, true], ["stone", 40, 1, 0, true]])
		model.add_source("loot_ground", &"ground", "На земле", [["wood", 12, 1, 0, true], ["berry", 9, 1, 0, true], ["seed_radish", 15, 1, 0, true]])
	if progress.is_empty():
		progress = {&"deer": 0.0, &"chest": 0.0, &"ground": 1.0}


## What is being looted, in the shape of app.loot_view().
func info() -> Dictionary:
	if not _is_demo():
		return app.loot_view()
	for s: Array in DEMO:
		if s[0] == source:
			return {"id": "loot_%s" % source, "title": s[1], "verb": s[2], "progress": float(progress.get(source, 1.0))}
	return {}


func _cid() -> String:
	return String(info().get("id", ""))


func _build_tab(_id: StringName) -> void:
	_ensure_sources()
	var i := info()
	var col := vbox(10)
	fill(col)
	body.add_child(col)
	var top := hbox(10)
	col.add_child(top)
	if _is_demo():   # the demo has three sources to look at; the game opens the one in front of the hero
		for s: Array in DEMO:
			var b := VDUI.chip(s[1], s[0] == source, 15)
			var sid: StringName = s[0]
			b.pressed.connect(func() -> void: show_source(sid))
			top.add_child(b)
	else:
		top.add_child(VDUI.label(i.get("title", ""), 18, VDUI.TEXT, true))
	var p := float(i.get("progress", 1.0))
	_bar = null
	if p < 1.0:
		_bar = ProgressBar.new()
		_bar.show_percentage = false
		_bar.max_value = 1.0
		_bar.value = p
		_bar.custom_minimum_size = Vector2(150, 10)
		_bar.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		_bar.add_theme_stylebox_override(&"background", VDUI.box(Color(1, 1, 1, 0.08), 5, Color.TRANSPARENT, 0))
		_bar.add_theme_stylebox_override(&"fill", VDUI.box(VDUI.GOLD, 5, Color.TRANSPARENT, 0))
		top.add_child(expand(_bar))
		var go := VDUI.button("Прервать" if working else String(i.get("verb", "")), not working, 15)
		go.disabled = String(i.get("reason", "")) != ""
		go.pressed.connect(_work)
		top.add_child(go)
	else:
		var sp := Control.new()
		top.add_child(expand(sp))
	if String(i.get("reason", "")) != "":
		top.add_child(VDUI.label(i.reason, 14, VDUI.BAD))
	if i.get("remaining_s") != null:
		top.add_child(VDUI.label("Исчезнет через %d с" % int(i.remaining_s), 14, VDUI.TEXT_DIM))
	var g := model.carried_grams()
	var over := g >= model.carry_limit()
	top.add_child(VDUI.label("%.1f / %.0f кг" % [g / 1000.0, model.carry_limit() / 1000.0], 16, VDUI.BAD if over else VDUI.TEXT, true))
	_rows = vbox(6)
	col.add_child(vscroll(_rows))
	_fill_rows()
	var bottom := hbox(10)
	col.add_child(bottom)
	var all := VDUI.button("Взять всё", true, 16)
	all.custom_minimum_size.x = 170
	all.disabled = _takeable().is_empty()
	all.pressed.connect(_take_all)
	bottom.add_child(all)
	var rest := VDUI.button("Оставить остальное", false, 16)
	rest.pressed.connect(func() -> void: closed.emit())
	bottom.add_child(rest)
	var sum := VDUI.label(_summary, 15, VDUI.TEXT)
	sum.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	bottom.add_child(expand(sum))


func show_source(id: StringName) -> void:
	source = id
	working = false
	open_row = ""
	_reason.clear()
	_summary = ""
	show_tab(&"")


func _work() -> void:
	working = not working
	if not _is_demo() and app.has_method(&"loot_work"):
		app.loot_work(_cid())
	show_tab(&"")


## Rows uncovered so far. The game reveals items itself: it sends only what has been found.
func _visible_items() -> Array:
	var list := model.in_container(_cid())
	list.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return int(a.slot) < int(b.slot))
	if not _is_demo():
		return list
	var shown := int(ceil(float(progress.get(source, 1.0)) * model.get_container(_cid()).get("slots", 0) - 0.001))
	return list.filter(func(it: Dictionary) -> bool: return int(it.slot) < shown)


func _takeable() -> Array:
	return _visible_items().filter(func(it: Dictionary) -> bool: return not left_out.has(it.id))


func _fill_rows() -> void:
	for c in _rows.get_children():
		_rows.remove_child(c)
		c.queue_free()
	var vis := _visible_items()
	if vis.is_empty():
		_rows.add_child(VDUI.label("Пока ничего не найдено" if float(info().get("progress", 1.0)) < 1.0 else "Больше ничего нет", 16, VDUI.TEXT_DIM))
	for it in vis:
		_rows.add_child(_row(it))


func _button(row: Control, text: String, act: Callable, primary := false, w := 52.0) -> Button:
	var b := VDUI.button(text, primary, 15)
	b.custom_minimum_size.x = w
	b.pressed.connect(act)
	row.add_child(b)
	return b


func _row(it: Dictionary) -> Control:
	var id := String(it.id)
	var d := model.def(it.def)
	var count := int(it.count)
	var aside := left_out.has(id)
	var r := card(VDUI.PANEL_2, 12)
	r.mouse_filter = Control.MOUSE_FILTER_PASS
	var box := vbox(6)
	r.add_child(box)
	var h := hbox(10)
	box.add_child(h)
	var s := VDSlot.new(54.0)
	s.set_item({"id": it.def, "icon": model.icon_of(it), "quality": int(d[5]), "count": count, "durability": int(it.get("life", 0)), "max_durability": int(d[7])})
	s.tapped.connect(func(_s: VDSlot) -> void: _toggle(id))
	h.add_child(s)
	var t := vbox(1)
	t.alignment = BoxContainer.ALIGNMENT_CENTER
	t.add_child(VDUI.label(model.name_of(it), 17, VDUI.TEXT if int(d[5]) == 0 else VDUI.quality_color(int(d[5])), true))
	var line := VDBags._kg(int(d[3]) * count)
	if _reason.has(id):
		line = "Не взято: " + String(_reason[id])
	elif aside:
		line = "Останется здесь"
	t.add_child(VDUI.label(line, 14, VDUI.BAD if _reason.has(id) else VDUI.TEXT_DIM))
	h.add_child(expand(t))
	if aside:
		h.modulate.a = 0.55
		_button(h, "Вернуть", func() -> void:
			left_out.erase(id)
			show_tab(&""), false, 110)
		return r
	if count > 1:
		_button(h, "1", func() -> void: _take(id, "one"))
		_button(h, "Часть", func() -> void: _toggle(id), false, 78)
	_button(h, "Взять" if count == 1 else "Взять %d" % count, func() -> void: _take(id, "all"), true, 100)
	_button(h, "Оставить", func() -> void:
		left_out[id] = true
		_reason.erase(id)
		open_row = ""
		show_tab(&""), false, 104)
	if open_row == id:
		box.add_child(_more(it, d, count))
	return r


## The open row: how many to take, and the facts that do not fit a line.
func _more(it: Dictionary, d: Array, count: int) -> Control:
	var id := String(it.id)
	var h := hbox(10)
	var facts := ["Качество: " + String(VDInvModel.QUALITY_RU[clampi(int(it.quality), 0, 4)]).to_lower()]
	if int(d[7]) > 0:
		facts.append("прочность %d из %d" % [int(it.life), int(d[7])])
	if bool(it.get("price_known", true)) and int(d[6]) >= 0:
		facts.append("цена %d мон." % (int(d[6]) * count))
	else:
		facts.append("цена неизвестна")
	h.add_child(expand(VDUI.label(", ".join(facts), 14, VDUI.TEXT_DIM)))
	if count > 1:
		var q: int = clampi(int(_qty.get(id, maxi(1, count / 2))), 1, count)
		var take := VDUI.button("Взять %d" % q, true, 15)
		take.custom_minimum_size.x = 100
		var s := HSlider.new()
		s.min_value = 1
		s.max_value = count
		s.step = 1
		s.value = q
		s.custom_minimum_size = Vector2(230, VDUI.TOUCH)
		s.value_changed.connect(func(x: float) -> void:
			_qty[id] = int(x)
			take.text = "Взять %d" % int(x))
		take.pressed.connect(func() -> void: _take(id, "quantity", int(s.value)))
		_button(h, "−", func() -> void: s.value -= 1)
		h.add_child(s)
		_button(h, "+", func() -> void: s.value += 1)
		h.add_child(take)
	return h


func _toggle(id: String) -> void:
	open_row = "" if open_row == id else id
	show_tab(&"")


func _take(id: String, mode: String, q := 1) -> void:
	var name := model.name_of(model.get_item(id)) if not model.get_item(id).is_empty() else ""
	var r := model.take(id, mode, q)
	if String(r.reason) != "":
		_reason[id] = r.reason
	else:
		_reason.erase(id)
	if model.get_item(id).is_empty() or open_row == id:
		open_row = ""
	_summary = "Взято: %s ×%d" % [name, int(r.moved)] if int(r.moved) > 0 else String(r.reason)
	show_tab(&"")


func _take_all() -> void:
	var moved := 0
	var refused := 0
	for it in _takeable():
		var r := model.take(it.id, "all")
		moved += int(r.moved)
		if String(r.reason) != "":
			_reason[it.id] = r.reason
			refused += 1
	_summary = ("Взято предметов: %d" % moved if moved > 0 else "Ничего не взято") + ("" if refused == 0 else ". Осталось позиций: %d, причины указаны в строках" % refused)
	show_tab(&"")


func _process(delta: float) -> void:
	if not working or not _is_demo():
		if _bar and working:
			_bar.value = float(info().get("progress", 1.0))
		return
	var t := 0.0
	for s: Array in DEMO:
		if s[0] == source:
			t = s[3]
	var before: int = _visible_items().size()
	progress[source] = minf(1.0, float(progress.get(source, 0.0)) + (delta / t if t > 0.0 else 1.0))
	if float(progress[source]) >= 1.0:
		working = false
		show_tab(&"")
	else:
		if _bar:
			_bar.value = progress[source]
		if _visible_items().size() != before:
			_fill_rows()
