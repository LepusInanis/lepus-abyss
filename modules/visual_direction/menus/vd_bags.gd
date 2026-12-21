class_name VDBags
extends VDMenu
## Physical backpack (TASK-ART-010, reworked for touch in TASK-ART-011). Left: the worn bags, one
## tap shows a bag, an item can be dropped on it. Middle: the cells and the quick bar. Right: the
## chosen item. Moving an item: hold and drag it (mouse: just drag), or tap it and then tap a cell.
## The model is the game's (VDInvRemote through app.inventory_model()) or the demo one (VDInvModel);
## this screen knows no rules, it shows the answer to every action, also why it was refused.

const SLOT := 68.0
const FILTERS := [[&"", "Все"], [&"tools", "Инструменты"], [&"res", "Ресурсы"], [&"food", "Еда"],
	[&"plants", "Травы"], [&"materials", "Добыча"]]
const DESC := {
	&"tools": "Инструмент. Прочность тратится при работе; чинится у верстака.",
	&"weapons": "Оружие. Урон и баланс задаёт игра, здесь только внешний вид.",
	&"wood_stone": "Строительный материал.", &"ore_mineral": "Переплавляется в плавильне.",
	&"crafting": "Ремесленный материал.", &"food": "Утоляет голод.", &"fish": "Готовится на костре или коптится.",
	&"plants": "Травы для кухни и алхимии.", &"seeds": "Сажаются на вскопанную грядку.", &"bait": "Для рыбалки.",
	&"materials": "Получено при разделке. Обрабатывается кожевником или ремесленником.", &"ammo": "Боеприпас.",
	&"bags": "Сумка: свои ячейки и предел веса.",
}

var model: VDInvModel
var filter: StringName = &""
var bag := "?"            ## shown bag id, "" = all of them, "?" = not chosen yet
var selected := ""
var hotbar_mode := false
var split_n := 0          ## > 0: the split row is open
var status := ""
var status_bad := false
var drag: VDItemDrag
var _slots := {}          ## "cid:slot" -> VDSlot
var _bags := {}           ## bag id -> Button
var _hot: Array[VDSlot] = []
var _over: Control
var _hover_t := 0.0


func _init() -> void:
	title = "Рюкзак"
	icon_id = &"gear_backpack"


func setup(p_app: Node) -> void:
	super.setup(p_app)
	if p_app.has_method("inventory_model"):
		model = p_app.inventory_model()


func _ready() -> void:
	drag = VDItemDrag.new()
	drag.moved.connect(_on_drag)
	drag.dropped.connect(_on_drop)
	drag.canceled.connect(func() -> void:
		_drag_id = ""
		_hover(null))
	super._ready()
	add_child(drag)


func _build_tab(_id: StringName) -> void:
	if model == null:
		model = VDInvModel.demo()
	if bag == "?" or (bag != "" and model.get_container(bag).is_empty()):
		bag = _main_bag()
	if selected != "" and model.get_item(selected).is_empty():
		selected = ""
	_slots.clear()
	_bags.clear()
	_hot.clear()
	_over = null
	var row := hbox(12)
	fill(row)
	body.add_child(row)
	var left := _bag_column()
	left.custom_minimum_size.x = 226
	row.add_child(left)
	var mid := vbox(8)
	row.add_child(expand(mid, 1.0))
	var list := vbox(10)
	var area := vscroll(list)
	for c in model.bags():
		if bag == "" or c.id == bag:
			list.add_child(_bag_section(c))
	mid.add_child(area)
	drag.edges = [area]
	mid.add_child(_hotbar_row())
	var c := _card()
	c.custom_minimum_size.x = 300
	row.add_child(c)


func _main_bag() -> String:
	var list := model.bags()
	for c in list:
		if c.kind == &"backpack":
			return c.id
	return list[0].id if not list.is_empty() else ""


# ------------------------------------------------------------------ columns

func _bag_column() -> Control:
	var v := vbox(8)
	var list := vbox(6)
	v.add_child(vscroll(list))
	for c in model.bags():
		list.add_child(_bag_button(c))
	if model.bags().size() > 1:
		var all := VDUI.chip("Все сумки", bag == "", 15)
		all.custom_minimum_size.y = VDUI.TOUCH
		all.pressed.connect(func() -> void: _show_bag(""))
		list.add_child(all)
	var g := model.carried_grams()
	var lim := model.carry_limit()
	var k := float(g) / maxf(lim, 1.0)
	var h := hbox(6)
	h.add_child(expand(VDUI.label("Вес", 15, VDUI.TEXT_DIM)))
	h.add_child(VDUI.label("%.1f / %.0f кг" % [g / 1000.0, lim / 1000.0], 17, VDUI.BAD if k > 1.0 else VDUI.TEXT, true))
	v.add_child(h)
	v.add_child(meter(k, VDUI.GOOD.lerp(VDUI.STAMINA, smoothstep(0.6, 0.85, k)).lerp(VDUI.BAD, smoothstep(0.85, 1.0, k)), 150, 8))
	return v


func _bag_button(c: Dictionary) -> Control:
	var b := VDUI.button("")
	b.toggle_mode = true
	b.button_pressed = c.id == bag
	b.custom_minimum_size = Vector2(0, 62)
	b.add_theme_stylebox_override(&"hover_pressed", b.get_theme_stylebox(&"pressed"))
	var h := hbox(10)
	h.mouse_filter = Control.MOUSE_FILTER_IGNORE
	fill(h)
	h.offset_left = 10
	h.offset_right = -12
	b.add_child(h)
	h.add_child(icon_rect(model.def(String(c.get("item_def", c.id)))[1], 40))
	var t := vbox(3)
	t.alignment = BoxContainer.ALIGNMENT_CENTER
	t.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var nm := VDUI.label(c.name, 15, VDUI.TEXT, true)
	nm.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	t.add_child(nm)
	var used := model.used(c.id)
	var full := used >= int(c.slots)
	t.add_child(VDUI.label("Заполнена" if full else "Свободно %d из %d" % [int(c.slots) - used, int(c.slots)], 13, VDUI.GOLD if full else VDUI.TEXT_DIM))
	h.add_child(expand(t))
	var id: String = c.id
	b.pressed.connect(func() -> void: _show_bag(id))
	_bags[id] = b
	return b


func _show_bag(id: String) -> void:
	bag = id
	status = ""
	show_tab(&"")


func _bag_section(c: Dictionary) -> Control:
	var v := vbox(8)
	var head := hbox(8)
	v.add_child(head)
	head.add_child(VDUI.label(c.name, 17, VDUI.TEXT, true))
	var info := "%.1f кг" % (model.bag_grams(c.id) / 1000.0)
	if int(c.get("max_grams", 0)) > 0:
		info = "%.1f / %.0f кг" % [model.bag_grams(c.id) / 1000.0, int(c.max_grams) / 1000.0]
	head.add_child(VDUI.label(info, 14, VDUI.TEXT_DIM))
	if not (c.get("accepts", []) as Array).is_empty():
		var names := []
		for a in c.accepts:
			names.append(String(VDInvModel.CATEGORY_RU.get(a, a)).to_lower())
		head.add_child(VDUI.label("Только " + ", ".join(names), 14, VDUI.GOLD))
	var sp := Control.new()
	sp.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	head.add_child(sp)
	var sort := VDUI.chip("Упорядочить", false, 14)
	sort.toggle_mode = false
	sort.custom_minimum_size.y = 44
	var cid: String = c.id
	sort.pressed.connect(func() -> void:
		model.sort_bag(cid)
		_say("Предметы разложены", false))
	head.add_child(sort)
	if bag != "" and int(c.slots) > 10:
		v.add_child(_filter_row())
	var grid := HFlowContainer.new()
	grid.add_theme_constant_override(&"h_separation", 6)
	grid.add_theme_constant_override(&"v_separation", 6)
	v.add_child(grid)
	for s in int(c.slots):
		var sl := VDSlot.new(SLOT)
		var it := model.at(cid, s)
		if not it.is_empty():
			sl.set_item(_slot_data(it))
			sl.selected = it.id == selected
			sl.draggable = true
			sl.drag_requested.connect(_on_lift.bind(String(it.id)))
			if not _match(it):
				sl.modulate.a = 0.3
		var si := s
		sl.tapped.connect(func(_x: VDSlot) -> void: _on_slot(cid, si))
		grid.add_child(sl)
		_slots["%s:%d" % [cid, s]] = sl
	return v


func _filter_row() -> Control:
	var chips := hbox(4)
	for f in FILTERS:
		var b := VDUI.chip(f[1], f[0] == filter, 14)
		var fid: StringName = f[0]
		b.pressed.connect(func() -> void:
			filter = fid
			show_tab(&""))
		chips.add_child(b)
	return chips


func _slot_data(it: Dictionary) -> Dictionary:
	var d := model.def(it.def)
	return {"id": it.def, "icon": model.icon_of(it), "count": int(it.count), "quality": int(d[5]),
		"durability": int(it.get("life", 0)), "max_durability": int(d[7])}


func _match(it: Dictionary) -> bool:
	var cat := model.category(it)
	match filter:
		&"":
			return true
		&"res":
			return cat in [&"wood_stone", &"ore_mineral", &"crafting"]
		&"food":
			return cat in [&"food", &"fish"]
		&"plants":
			return cat in [&"plants", &"seeds"]
		&"tools":
			return cat in [&"tools", &"weapons"]
	return cat == filter


func _hotbar_row() -> Control:
	var v := vbox(4)
	var text := "Коснитесь места на быстрой панели" if hotbar_mode else status
	if text == "":
		text = "Теперь коснитесь ячейки, куда положить" if selected != "" else "Удерживайте предмет, чтобы перетащить"
	var st := VDUI.label(text, 15, VDUI.GOLD if hotbar_mode else (VDUI.BAD if status_bad else (VDUI.GOOD if status != "" else VDUI.TEXT_DIM)))
	st.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	v.add_child(st)
	var h := HFlowContainer.new()
	h.add_theme_constant_override(&"h_separation", 6)
	for i in model.hotbar.size():
		var s := VDSlot.new(60.0)
		s.placeholder = VDUI.icon(&"action_put")
		var it := model.get_item(model.hotbar[i])
		if not it.is_empty():
			s.set_item(_slot_data(it))
		s.highlight = hotbar_mode
		var idx := i
		s.tapped.connect(func(_x: VDSlot) -> void: _on_hot(idx))
		h.add_child(s)
		_hot.append(s)
	v.add_child(h)
	return v


func _on_hot(i: int) -> void:
	if hotbar_mode and selected != "":
		model.assign_hotbar(i, selected)
		hotbar_mode = false
		_say("Назначено на быструю панель", false)
	elif not model.get_item(model.hotbar[i]).is_empty():
		selected = model.hotbar[i]
		status = ""
		show_tab(&"")


## The chosen item: what it is on top, a few facts, the actions pinned to the bottom.
func _card() -> Control:
	var c := card()
	var v := vbox(8)
	c.add_child(v)
	var it := model.get_item(selected if selected != "" else null)
	if it.is_empty():
		var hint := VDUI.label("Коснитесь предмета, чтобы узнать о нём больше", 15, VDUI.TEXT_DIM)
		hint.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		hint.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		hint.size_flags_vertical = Control.SIZE_EXPAND_FILL
		v.add_child(hint)
		return c
	var d := model.def(it.def)
	var count := int(it.count)
	var head := hbox(10)
	head.add_child(icon_rect(model.icon_of(it), 68))
	var names := vbox(2)
	names.alignment = BoxContainer.ALIGNMENT_CENTER
	var nm := VDUI.label(model.name_of(it), 18, VDUI.TEXT, true)
	nm.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	names.add_child(nm)
	names.add_child(VDUI.label(VDInvModel.RARITY_RU[clampi(int(d[5]), 0, 4)], 15, VDUI.quality_color(int(d[5]))))
	head.add_child(expand(names))
	v.add_child(head)
	var facts := vbox(6)
	v.add_child(vscroll(facts))
	if int(d[7]) > 0:
		facts.add_child(_kv("Прочность", "%d / %d" % [int(it.life), int(d[7])]))
		var k := float(it.life) / float(d[7])
		facts.add_child(meter(k, VDUI.BAD if k < 0.25 else VDUI.GOOD, 200, 6))
	if count > 1:
		facts.add_child(_kv("Количество", "%d из %d" % [count, int(d[4])]))
	facts.add_child(_kv("Вес", _kg(int(d[3]) * count)))
	facts.add_child(_kv("Качество", VDInvModel.QUALITY_RU[clampi(int(it.quality), 0, 4)]))
	if int(d[6]) >= 0:
		facts.add_child(_kv("Цена", "%d мон." % (int(d[6]) * count)))
	var text := String(d[8]) if d.size() > 8 else String(DESC.get(d[2], ""))
	if text != "":
		var desc := VDUI.label(text, 14, VDUI.TEXT_DIM)
		desc.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		facts.add_child(desc)
	if count > 1 and split_n > 0:
		split_n = clampi(split_n, 1, count - 1)
		var sr := hbox(6)
		for st in [["−", -1], ["+", 1]]:
			var b := VDUI.button(st[0], false, 18)
			b.custom_minimum_size.x = VDUI.TOUCH
			var step: int = st[1]
			b.pressed.connect(func() -> void:
				split_n = clampi(split_n + step, 1, count - 1)
				show_tab(&""))
			sr.add_child(b)
		var sb := VDUI.button("Отделить %d" % split_n, true, 15)
		sb.pressed.connect(func() -> void:
			var r := model.split(it.id, split_n)
			split_n = 0
			if r.ok:
				selected = r.id
			_say("Новая стопка отделена" if r.ok else r.reason, not r.ok))
		sr.add_child(expand(sb))
		sr.move_child(sb, 1)
		v.add_child(sr)
	elif count > 1:
		var sb := VDUI.button("Разделить стопку", false, 15)
		sb.pressed.connect(func() -> void:
			split_n = count / 2
			show_tab(&""))
		v.add_child(sb)
	var hb := VDUI.button("Отмена" if hotbar_mode else "На быструю панель", not hotbar_mode, 15)
	hb.pressed.connect(func() -> void:
		hotbar_mode = not hotbar_mode
		show_tab(&""))
	v.add_child(hb)
	return c


func _kv(k: String, val: String) -> Control:
	var h := hbox(8)
	h.add_child(expand(VDUI.label(k, 15, VDUI.TEXT_DIM)))
	h.add_child(VDUI.label(val, 15))
	return h


static func _kg(g: int) -> String:
	return "%d г" % g if g < 1000 else "%.1f кг" % (g / 1000.0)


# ------------------------------------------------------------------ actions

func _on_slot(cid: String, slot: int) -> void:
	var it := model.at(cid, slot)
	hotbar_mode = false
	split_n = 0
	if selected != "" and (it.is_empty() or it.id != selected):
		_move(selected, cid, slot)
		return
	selected = "" if it.is_empty() or it.id == selected else String(it.id)
	status = ""
	show_tab(&"")


func _move(id: String, cid: String, slot: int) -> void:
	if slot < 0:
		_say("В «%s» нет свободной ячейки" % model.get_container(cid).get("name", cid), true)
		return
	var r := model.move(id, cid, slot)
	if r.ok:
		selected = ""
	_say(String(r.reason) if String(r.reason) != "" else "Перенесено", not r.ok)


func _say(text: String, bad: bool) -> void:
	status = text
	status_bad = bad
	show_tab(&"")


# ------------------------------------------------------------------ drag and drop

var _drag_id := ""   ## the carried item (its own slot may leave the screen: another bag was opened)


func _on_lift(s: VDSlot, pointer: int, pos: Vector2, id: String) -> void:
	if not drag.is_active():
		_drag_id = id
		drag.begin(s, pointer, pos)


func _under(pos: Vector2) -> Control:
	for list: Array in [_hot, _slots.values(), _bags.values()]:
		for c: Control in list:
			if c.is_visible_in_tree() and c.get_global_rect().has_point(pos):
				return c
	return null


func _hover(c: Control) -> void:
	if c == _over:
		return
	for x: Variant in [_over, c]:
		if x is VDSlot and is_instance_valid(x):
			(x as VDSlot).highlight = x == c
			(x as VDSlot).queue_redraw()
		elif x is Button and is_instance_valid(x):
			(x as Button).self_modulate = Color(1.5, 1.4, 1.1) if x == c else Color.WHITE
	_over = c
	_hover_t = 0.0


func _on_drag(pos: Vector2) -> void:
	_hover(_under(pos))


func _process(delta: float) -> void:
	# holding an item over a bag opens that bag, so it can be put into a chosen cell
	if drag == null or not drag.is_active() or not _over is Button:
		return
	_hover_t += delta
	if _hover_t > 0.6:
		var id: Variant = _bags.find_key(_over)
		if id != null and id != bag:
			_hover(null)
			bag = id
			show_tab(&"")


func _on_drop(pos: Vector2) -> void:
	var id := _drag_id
	_drag_id = ""
	var c := _under(pos)
	_hover(null)
	if id == "":
		return
	if drag.stayed() or c == null:
		selected = id   # held but not carried away: just chosen
		status = ""
		show_tab(&"")
		return
	if c is VDSlot and _hot.has(c):
		model.assign_hotbar(_hot.find(c), id)
		_say("Назначено на быструю панель", false)
	elif c is Button:
		var cid := String(_bags.find_key(c))
		_move(id, cid, model.place_for(id, cid))
	else:
		var k: String = _slots.find_key(c)
		var cut := k.rfind(":")
		if model.at(k.left(cut), int(k.substr(cut + 1))).get("id", "") != id:
			_move(id, k.left(cut), int(k.substr(cut + 1)))
