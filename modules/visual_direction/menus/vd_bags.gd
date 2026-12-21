class_name VDBags
extends VDMenu
## Physical inventory prototype (TASK-ART-010, stage 4; TASK-013 architecture): every worn bag
## is its own grid — main backpack, belt bags, the extra bag, the profession bag — with used
## slots, the bag's own weight limit and accepted categories; the carried weight against the
## limit; stack counts, rarity frames, durability on the slot; an item card with quality,
## rarity, durability, weight, known price and description; transfer between bags (select, then
## tap a slot), split, sort, quick-bar assignment, and the failure reason of every refused move.
## DEMO data and demo rules (VDInvModel); Codex supplies the real snapshot and commands.

const SLOT := 56.0
const FILTERS := [[&"", "Все"], [&"tools", "Инструменты"], [&"res", "Ресурсы"], [&"food", "Еда и рыба"],
	[&"plants", "Травы и семена"], [&"materials", "Добыча"]]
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
var selected := ""
var hotbar_mode := false
var split_n := 1
var status := ""
var status_bad := false
var _slots := {}   ## "cid:slot" -> VDSlot


func _init() -> void:
	title = "Рюкзак и сумки"
	icon_id = &"gear_backpack"


func setup(p_app: Node) -> void:
	super.setup(p_app)
	if p_app.has_method("inventory_model"):
		model = p_app.inventory_model()


func _build_tab(_id: StringName) -> void:
	if model == null:
		model = VDInvModel.demo()
	_slots.clear()
	var row := hbox(10)
	fill(row)
	body.add_child(row)
	row.add_child(expand(_gear_column(), 0.62))
	var mid := vbox(6)
	row.add_child(expand(mid, 1.9))
	var chips := hbox(4)
	for f in FILTERS:
		var b := VDUI.chip(f[1], f[0] == filter, 13)
		var fid: StringName = f[0]
		b.pressed.connect(func() -> void:
			filter = fid
			show_tab(&""))
		chips.add_child(b)
	mid.add_child(chips)
	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	mid.add_child(scroll)
	var list := vbox(10)
	list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.add_child(list)
	for c in model.bags():
		list.add_child(_bag_section(c))
	mid.add_child(_hotbar_row())
	var st := VDUI.label(status if status != "" else "Выберите предмет, затем ячейку: перенос, объединение или обмен. Демо-данные.", 13,
		VDUI.BAD if status_bad else (VDUI.GOOD if status != "" else VDUI.TEXT_MUTE))
	st.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	mid.add_child(st)
	row.add_child(expand(_card(), 1.0))


# ------------------------------------------------------------------ columns

func _gear_column() -> Control:
	var c := card()
	var v := vbox(8)
	c.add_child(v)
	v.add_child(VDUI.label("Носимые сумки", 14, VDUI.TEXT, true))
	var grid := GridContainer.new()
	grid.columns = 2
	grid.add_theme_constant_override(&"h_separation", 6)
	grid.add_theme_constant_override(&"v_separation", 4)
	v.add_child(grid)
	for slot in [&"back", &"belt_l", &"belt_r", &"extra", &"profession"]:
		var cell := vbox(2)
		var s := VDSlot.new(50.0)
		var bag := ""
		for it in model.in_container("gear"):
			if StringName(it.slot) == slot:
				bag = it.def
				s.set_item({"id": it.def, "icon": VDUI.icon(it.def), "quality": 1})
		s.placeholder = VDUI.icon(&"gear_backpack")
		var bid := bag
		s.tapped.connect(func(_s: VDSlot) -> void:
			if bid == "":
				_say("Ячейка «%s» свободна" % VDGear.SLOTS[slot], false)
			else:
				var why := model.can_unequip(bid)
				_say(why if why != "" else "«%s» пуста — её можно снять" % VDGear.ITEMS[bid].name, why != ""))
		cell.add_child(s)
		var l := VDUI.label(String(VDGear.SLOTS[slot]).split(" (")[0], 11, VDUI.TEXT_MUTE)
		cell.add_child(l)
		grid.add_child(cell)
	var g := model.carried_grams()
	var lim := VDInvModel.CARRY_LIMIT
	v.add_child(VDUI.label("Вес", 13, VDUI.TEXT_DIM))
	v.add_child(VDUI.label("%.1f / %.1f кг" % [g / 1000.0, lim / 1000.0], 18, VDUI.TEXT, true))
	var k := float(g) / lim
	v.add_child(meter(k, VDUI.GOOD.lerp(VDUI.STAMINA, smoothstep(0.6, 0.85, k)).lerp(VDUI.BAD, smoothstep(0.85, 1.0, k)), 150, 8))
	var free := 0
	var total := 0
	for b in model.bags():
		total += int(b.slots)
		free += int(b.slots) - model.used(b.id)
	v.add_child(VDUI.label("Свободно ячеек: %d из %d" % [free, total], 12, VDUI.TEXT_MUTE))
	var note := VDUI.label("Броня и оружие — в меню персонажа. Предел переноса — демо.", 11, VDUI.TEXT_MUTE)
	note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	note.custom_minimum_size.x = 150
	v.add_child(note)
	return c


func _bag_section(c: Dictionary) -> Control:
	var sec := card(VDUI.PANEL_2, 12)
	var v := vbox(6)
	sec.add_child(v)
	var head := hbox(6)
	head.add_child(icon_rect(c.id, 26))
	head.add_child(VDUI.label(c.name, 15, VDUI.TEXT, true))
	head.add_child(VDUI.label(String(VDGear.BAG_KINDS.get(c.kind, "")), 12, VDUI.ACCENT_HI))
	var sp := Control.new()
	sp.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	head.add_child(sp)
	head.add_child(VDUI.label("%d/%d · %.1f/%.1f кг" % [model.used(c.id), c.slots, model.bag_grams(c.id) / 1000.0, int(c.max_grams) / 1000.0], 12, VDUI.TEXT_DIM))
	var sort := VDUI.chip("Сортировать", false, 12)
	var cid: String = c.id
	sort.pressed.connect(func() -> void:
		model.sort_bag(cid)
		_say("«%s» отсортирована, предметы сохранили свои ID" % c.name, false))
	head.add_child(sort)
	v.add_child(head)
	if not (c.accepts as Array).is_empty():
		var names := []
		for a in c.accepts:
			names.append(String(VDInvModel.CATEGORY_RU.get(a, a)).to_lower())
		v.add_child(VDUI.label("Принимает только: " + ", ".join(names), 11, VDUI.GOLD))
	var grid := GridContainer.new()
	grid.columns = 9
	grid.add_theme_constant_override(&"h_separation", 5)
	grid.add_theme_constant_override(&"v_separation", 5)
	v.add_child(grid)
	for s in int(c.slots):
		var sl := VDSlot.new(SLOT)
		var it := model.at(cid, s)
		if not it.is_empty():
			sl.set_item(_slot_data(it))
			sl.selected = it.id == selected
			if not _match(it):
				sl.modulate.a = 0.3
		var si := s
		sl.tapped.connect(func(_x: VDSlot) -> void: _on_slot(cid, si))
		sl.long_pressed.connect(func(_x: VDSlot) -> void:
			var t := model.at(cid, si)
			if not t.is_empty():
				selected = t.id
				split_n = maxi(1, int(t.count) / 2)
				show_tab(&""))
		grid.add_child(sl)
		_slots["%s:%d" % [cid, s]] = sl
	return sec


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
	var h := hbox(6)
	h.add_child(VDUI.label("Быстрая панель" if not hotbar_mode else "Выберите ячейку панели →", 13, VDUI.GOLD if hotbar_mode else VDUI.TEXT_DIM))
	for i in model.hotbar.size():
		var s := VDSlot.new(50.0)
		var it := model.get_item(model.hotbar[i])
		if not it.is_empty():
			s.set_item(_slot_data(it))
		s.highlight = hotbar_mode
		var idx := i
		s.tapped.connect(func(_x: VDSlot) -> void:
			if hotbar_mode and selected != "":
				model.assign_hotbar(idx, selected)
				hotbar_mode = false
				_say("Назначено на ячейку %d быстрой панели" % (idx + 1), false)
			elif not model.get_item(model.hotbar[idx]).is_empty():
				selected = model.hotbar[idx]
				show_tab(&""))
		h.add_child(s)
	return h


func _card() -> Control:
	var c := card()
	var v := vbox(6)
	c.add_child(v)
	var it := model.get_item(selected if selected != "" else null)
	if it.is_empty():
		v.add_child(VDUI.label("Предмет не выбран", 15, VDUI.TEXT_DIM))
		var hint := VDUI.label("Касание — выбрать. Затем касание другой ячейки — перенести.\nДолгое касание — выбрать для разделения.", 12, VDUI.TEXT_MUTE)
		hint.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		hint.custom_minimum_size.x = 200
		v.add_child(hint)
		return c
	var d := model.def(it.def)
	var head := hbox(8)
	head.add_child(icon_rect(model.icon_of(it), 64))
	var names := vbox(2)
	names.add_child(VDUI.label(model.name_of(it), 18, VDUI.TEXT, true))
	names.add_child(VDUI.label(VDInvModel.RARITY_RU[int(d[5])], 13, VDUI.quality_color(int(d[5]))))
	head.add_child(names)
	v.add_child(head)
	var count := int(it.count)
	v.add_child(_kv("Количество", "%d / %d" % [count, int(d[4])]))
	v.add_child(_kv("Качество", VDInvModel.QUALITY_RU[clampi(int(it.quality), 0, 4)]))
	v.add_child(_kv("Вес", "%s × %d = %s" % [_kg(int(d[3])), count, _kg(int(d[3]) * count)]))
	if int(d[7]) > 0:
		v.add_child(_kv("Прочность", "%d / %d" % [int(it.life), int(d[7])]))
		v.add_child(meter(float(it.life) / float(d[7]), VDUI.GOOD, 200, 6))
	v.add_child(_kv("Цена", "%d мон." % int(d[6]) if int(d[6]) >= 0 else "неизвестна"))
	v.add_child(_kv("Категория", String(VDInvModel.CATEGORY_RU.get(d[2], "—"))))
	var bag := model.get_container(String(it["in"]))
	v.add_child(_kv("Где", "%s, яч. %d" % [bag.get("name", it["in"]), int(it.slot) + 1]))
	var desc := VDUI.label(String(DESC.get(d[2], "")), 12, VDUI.TEXT_DIM)
	desc.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	desc.custom_minimum_size.x = 200
	v.add_child(desc)
	var sp := Control.new()
	sp.size_flags_vertical = Control.SIZE_EXPAND_FILL
	v.add_child(sp)
	if count > 1:
		split_n = clampi(split_n, 1, count - 1)
		var sr := hbox(4)
		var minus := VDUI.button("−", false, 16)
		minus.pressed.connect(func() -> void:
			split_n = maxi(1, split_n - 1)
			show_tab(&""))
		var plus := VDUI.button("+", false, 16)
		plus.pressed.connect(func() -> void:
			split_n = mini(count - 1, split_n + 1)
			show_tab(&""))
		var sb := VDUI.button("Отделить %d" % split_n, false, 14)
		sb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		sb.pressed.connect(func() -> void:
			var r := model.split(it.id, split_n)
			if r.ok:
				selected = r.id
			_say("Отделено %d — новая стопка (одна новая ID)" % split_n if r.ok else r.reason, not r.ok))
		for b in [minus, plus, sb]:
			sr.add_child(b)
		v.add_child(sr)
	var hb := VDUI.button("В быструю панель", true, 14)
	hb.pressed.connect(func() -> void:
		hotbar_mode = true
		show_tab(&""))
	v.add_child(hb)
	var cancel := VDUI.button("Снять выбор", false, 14)
	cancel.pressed.connect(func() -> void:
		selected = ""
		hotbar_mode = false
		show_tab(&""))
	v.add_child(cancel)
	return c


func _kv(k: String, val: String) -> Control:
	var h := hbox(8)
	h.add_child(expand(VDUI.label(k, 12, VDUI.TEXT_DIM)))
	h.add_child(VDUI.label(val, 12))
	return h


static func _kg(g: int) -> String:
	return "%d г" % g if g < 1000 else "%.1f кг" % (g / 1000.0)


# ------------------------------------------------------------------ actions

func _on_slot(cid: String, slot: int) -> void:
	var it := model.at(cid, slot)
	if selected != "" and (it.is_empty() or it.id != selected):
		var r := model.move(selected, cid, slot)
		_say(String(r.reason) if String(r.reason) != "" else "Перенесено", not r.ok)
		return
	if not it.is_empty() and it.id == selected:
		selected = ""
	elif not it.is_empty():
		selected = it.id
		split_n = maxi(1, int(it.count) / 2)
	status = ""
	show_tab(&"")


func _say(text: String, bad: bool) -> void:
	status = text
	status_bad = bad
	show_tab(&"")
