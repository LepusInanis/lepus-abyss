class_name VDInventory
extends VDMenu
## Inventory prototype: equipment around the character, graphic slots with quality edges and
## durability on the slot, category filter, an item card with exact values, and quick-bar
## assignment (select an item, tap one of the 8 quick-bar slots). Demo data only.

const EQUIP := [
	[&"head", "Голова", &"outfit_miner"], [&"body", "Тело", &"outfit_traveler"], [&"back", "Спина", &"gear_backpack"],
	[&"hand", "В руке", &"tool_axe_2"], [&"belt", "Пояс", &"gear_lantern"], [&"feet", "Ноги", &""],
]
const FILTERS := [[&"", "Все"], [&"tool", "Инструменты"], [&"res", "Ресурсы"], [&"food", "Еда"], [&"plant_seed", "Растения"]]
const DESC := {
	&"tool": "Инструмент. Прочность тратится при каждом удачном действии; сломанный предмет можно починить у верстака.",
	&"wood_stone": "Строительный материал.", &"ore_mineral": "Переплавляется в кузнице.",
	&"food": "Восстанавливает сытость и немного здоровья.", &"fish": "Можно приготовить на костре.",
	&"plant_seed": "Сажается на вскопанную грядку.", &"crafting": "Ремесленный материал.", &"outfit": "Снаряжение.",
}

var items: Array = []
var filter: StringName = &""
var selected := -1
var _grid: GridContainer
var _card: VBoxContainer


func _init() -> void:
	title = "Инвентарь"
	icon_id = &"action_bag"
	tabs = []
	items = [
		item(&"tool_axe_2", {"durability": 61, "max_durability": 84}),
		item(&"tool_pick_1", {"durability": 14, "max_durability": 60}),
		item(&"tool_hoe_1", {"durability": 52, "max_durability": 60}),
		item(&"tool_spade_0", {"durability": 30, "max_durability": 30}),
		item(&"tool_watering_can", {"durability": 40, "max_durability": 40}),
		item(&"tool_rod_2", {"durability": 77, "max_durability": 90}),
		item(&"tool_hammer", {"durability": 8, "max_durability": 50}),
		item(&"wood", {"count": 46}), item(&"stone", {"count": 31}), item(&"board", {"count": 12}),
		item(&"fiber", {"count": 9}), item(&"resin", {"count": 4}), item(&"ore_copper", {"count": 7}),
		item(&"ore_iron", {"count": 3}), item(&"gem_amethyst", {"count": 1}), item(&"quartz", {"count": 2}),
		item(&"seed_radish", {"count": 12}), item(&"seed_wheat", {"count": 20}), item(&"berry", {"count": 14}),
		item(&"mushroom_glow", {"count": 2}), item(&"stew", {"count": 3}), item(&"supper", {"count": 1}),
		item(&"trout", {"count": 2}), item(&"moonfish", {"count": 1}),
	]
	selected = 0


func _build_tab(_id: StringName) -> void:
	var row := hbox(12)
	fill(row)
	body.add_child(row)
	row.add_child(expand(_equipment(), 0.75))
	var mid := vbox(8)
	expand(mid, 1.55)
	row.add_child(mid)
	var chips := hbox(4)
	for f in FILTERS:
		var b := VDUI.chip(f[1], f[0] == filter, 14)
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
	_grid = GridContainer.new()
	_grid.columns = 6
	_grid.add_theme_constant_override(&"h_separation", 8)
	_grid.add_theme_constant_override(&"v_separation", 8)
	scroll.add_child(_grid)
	var shown := 0
	for i in items.size():
		var it: Dictionary = items[i]
		if not _match(it):
			continue
		var s := VDSlot.new(62.0)
		s.index = i
		s.set_item(it)
		s.selected = i == selected
		s.tapped.connect(func(sl: VDSlot) -> void:
			selected = sl.index
			show_tab(&""))
		_grid.add_child(s)
		shown += 1
	for i in maxi(0, 30 - shown):   # empty slots keep the bag readable as a bag
		_grid.add_child(VDSlot.new(62.0))
	var cap := hbox(6)
	cap.add_child(icon_rect(&"gear_backpack", 20))
	cap.add_child(VDUI.label("%d / 30 · вес 38.5 / 60 кг" % items.size(), 13, VDUI.TEXT_MUTE))
	mid.add_child(cap)
	_card = vbox(8)
	row.add_child(expand(_item_card(), 1.05))


func _match(it: Dictionary) -> bool:
	var cat := ILIcons.category_of(it.id)
	match filter:
		&"":
			return true
		&"res":
			return cat in [&"wood_stone", &"ore_mineral", &"crafting"]
		&"food":
			return cat in [&"food", &"fish"]
	return cat == filter


func _equipment() -> Control:
	var c := card(Color(0.11, 0.1, 0.14, 1.0))
	var v := vbox(8)
	c.add_child(v)
	var portrait := Control.new()
	portrait.custom_minimum_size = Vector2(0, 128)
	portrait.draw.connect(func() -> void:
		var r := Rect2(Vector2.ZERO, portrait.size)
		var cx := r.size.x * 0.5
		portrait.draw_circle(Vector2(cx, 64), 58, Color(VDUI.ACCENT, 0.12))
		portrait.draw_arc(Vector2(cx, 64), 58, 0, TAU, 64, Color(VDUI.ACCENT_HI, 0.5), 1.5, true)
		var tex := VDUI.icon(&"outfit_traveler")
		if tex:
			portrait.draw_texture_rect(tex, Rect2(cx - 52, 12, 104, 104), false))
	v.add_child(portrait)
	var g := GridContainer.new()
	g.columns = 3
	g.add_theme_constant_override(&"h_separation", 8)
	g.add_theme_constant_override(&"v_separation", 4)
	for e in EQUIP:
		var cell := vbox(2)
		var s := VDSlot.new(54.0)
		if e[2] != &"":
			s.set_item(item(e[2], {"durability": 40, "max_durability": 50} if e[0] in [&"hand", &"body"] else {}))
		else:
			s.placeholder = VDUI.icon(&"action_put")
		cell.add_child(s)
		var l := VDUI.label(e[1], 11, VDUI.TEXT_MUTE)
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		cell.add_child(l)
		g.add_child(cell)
	var center := CenterContainer.new()
	center.add_child(g)
	v.add_child(center)
	var stats := hbox(14)
	for st in [[&"need_health", "100"], [&"need_stamina", "100"], [&"need_temperature", "+4"]]:
		var h := hbox(4)
		h.add_child(icon_rect(st[0], 18))
		h.add_child(VDUI.label(st[1], 13, VDUI.TEXT_DIM))
		stats.add_child(h)
	var sc := CenterContainer.new()
	sc.add_child(stats)
	v.add_child(sc)
	return c


func _item_card() -> Control:
	var c := card()
	c.add_child(_card)
	if selected < 0 or selected >= items.size():
		_card.add_child(VDUI.label("Выберите предмет", 15, VDUI.TEXT_MUTE))
		return c
	var it: Dictionary = items[selected]
	var q := int(it.get("quality", 0))
	var top := hbox(10)
	var big := VDSlot.new(76.0)
	big.set_item(it)
	top.add_child(big)
	var names := vbox(2)
	var nl := VDUI.label(String(it.name), 18, VDUI.TEXT, true)
	nl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	nl.custom_minimum_size.x = 150
	names.add_child(nl)
	names.add_child(VDUI.label(VDUI.QUALITY_RU[clampi(q, 0, 4)], 13, VDUI.quality_color(q)))
	names.add_child(VDUI.label(ILIconDB.CATEGORIES.get(ILIcons.category_of(it.id), ""), 12, VDUI.TEXT_MUTE))
	top.add_child(names)
	_card.add_child(top)
	if it.has("max_durability"):
		var h := hbox(8)
		h.add_child(VDUI.label("Прочность", 13, VDUI.TEXT_DIM))
		var k := float(it.durability) / float(it.max_durability)
		h.add_child(expand(meter(k, VDUI.GOOD if k > 0.5 else (VDUI.STAMINA if k > 0.2 else VDUI.BAD), 80, 6)))
		h.add_child(VDUI.label("%d / %d" % [it.durability, it.max_durability], 13, VDUI.TEXT))
		_card.add_child(h)
	elif it.has("count"):
		_card.add_child(VDUI.label("Количество: %d" % it.count, 13, VDUI.TEXT_DIM))
	var d := VDUI.label(DESC.get(ILIcons.category_of(it.id), ""), 13, VDUI.TEXT_DIM)
	d.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	d.custom_minimum_size.x = 200
	_card.add_child(d)
	var sp := Control.new()
	sp.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_card.add_child(sp)
	_card.add_child(VDUI.label("Панель быстрого доступа", 12, VDUI.TEXT_MUTE))
	var bar := hbox(4)
	var hud_items: Array = app.hud.items if app and app.get(&"hud") else VDHud.demo_items()
	for i in 8:
		var s := VDSlot.new(34.0)
		s.index = i
		var hi: Dictionary = hud_items[i] if i < hud_items.size() else {}
		if not hi.is_empty():
			s.set_item({"icon": VDUI.icon(StringName(hi.id)), "id": hi.id})
		s.highlight = not hi.is_empty() and StringName(hi.id) == StringName(it.id)
		s.tapped.connect(_assign)
		bar.add_child(s)
	_card.add_child(bar)
	var acts := hbox(6)
	var use := VDUI.button("Использовать", true, 14)
	var drop := VDUI.button("Выбросить", false, 14)
	for b in [use, drop]:
		acts.add_child(expand(b))
	_card.add_child(acts)
	return c


func _assign(s: VDSlot) -> void:
	if app == null or app.get(&"hud") == null or selected < 0:
		return
	var it: Dictionary = items[selected]
	var hud: VDHud = app.hud
	var e := {"id": String(it.id), "name": it.name, "quality": it.get("quality", 0)}
	for k in ["count", "durability", "max_durability"]:
		if it.has(k):
			e[k] = it[k]
	var act := {&"tool_axe": "chop", &"tool_pick": "mine", &"tool_hoe": "hoe", &"tool_rod": "fish_cast", &"tool_watering": "water", &"seed": "plant"}
	for prefix in act:
		if String(it.id).begins_with(prefix):
			e.action = act[prefix]
	if ILIcons.category_of(it.id) in [&"food", &"fish"]:
		e.action = "eat"
	hud.items[s.index] = e
	hud.refresh()
	show_tab(&"")
