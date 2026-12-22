class_name VDCharacter
extends VDMenu
## Character window (opened by the heart; TASK-ART-010, less text at a time in TASK-ART-011).
## One subject per tab: characteristics, equipment on the turning hero, practical skills (they grow
## by doing), directions, talents, effects, reputation, statistics. Data: app.character_view(), a
## dictionary with any of the DEMO keys below; without that method the demo is
## shown. With it a missing key is simply empty: demo values never mix with the game's.

const SKILLS := [
	[&"skill_logging", "Лесное дело", 18, 0.62], [&"skill_mining", "Горное дело", 11, 0.35], [&"skill_building", "Строительство", 9, 0.8],
	[&"skill_craft", "Ремесло", 14, 0.1], [&"skill_farm", "Земледелие", 7, 0.55], [&"skill_fish", "Рыбалка", 21, 0.9],
	[&"skill_explore", "Исследование", 6, 0.4], [&"action_attack", "Бой", 4, 0.2],
]
## How a practical skill grows (shown under the bar).
const SKILL_HOW := {
	&"skill_logging": "Рубка и распил деревьев", &"skill_mining": "Добыча руды и камня", &"skill_building": "Постройка и ремонт",
	&"skill_craft": "Изготовление на верстаке", &"skill_farm": "Посадка, полив, сбор урожая", &"skill_fish": "Удачный улов",
	&"skill_explore": "Новые места и находки", &"action_attack": "Сражения",
}
## Factions: [icon, name, standing -1..1, rank, known]
const REPUTATION := [
	[&"skill_logging", "Лесная община", 0.42, "Друг", true], [&"skill_fish", "Гильдия рыбаков", 0.7, "Уважаемый", true],
	[&"tool_hammer", "Кузнечный цех", 0.12, "Знакомый", true], [&"action_pack", "Торговый союз", -0.18, "Настороженность", true],
	[&"unknown", "???", 0.0, "Ещё не встречены", false],
]
const PATHS := [
	[&"action_attack", "Искатель приключений", "Оружие, уклонение, подземелья и рейды.", 0.18],
	[&"tool_hammer", "Кузнец", "Металлы, сплавы, качество и ремонт снаряжения.", 0.46],
	[&"skill_farm", "Земледелец", "Урожай, скот, кулинария и сорта растений.", 0.3],
	[&"skill_fish", "Рыболов", "Снасти, приманки, редкие виды и трофеи.", 0.64],
	[&"action_pack", "Торговец", "Караваны, рынки и цены разных регионов.", 0.05],
]
const EFFECTS := [
	[&"stew", "Сытный обед", "+10% восстановления выносливости", "12:40", true],
	[&"piece_fire", "Тепло костра", "Температура +6°", "рядом с костром", true],
	[&"need_water", "Мокрая шерсть", "−5% скорости, холод сильнее", "03:10", false],
]
const STATS := [["Срублено деревьев", "214"], ["Добыто руды", "96"], ["Поймано рыбы", "37 (рекорд: форель 2.4 кг)"],
	["Собрано урожая", "128"], ["Построено объектов", "41"], ["Пройдено", "18.6 км"], ["Время в игре", "11 ч 24 мин"]]


const GEAR_LEFT := [&"head", &"shoulders", &"chest", &"arms", &"legs", &"cloak"]
const GEAR_RIGHT := [&"back", &"belt_l", &"belt_r", &"extra", &"profession"]
const DEMO := {
	"level": 12, "xp": 1840, "xp_next": 2600, "attribute_points": 1, "talent_points": 3,
	"attributes": [["Сила", 12], ["Ловкость", 9], ["Выносливость", 14], ["Ум", 7], ["Удача", 5]], "attribute_max": 20,
	"derived": [["Здоровье", "100"], ["Запас сил", "100"], ["Защита", "6"], ["Предел груза", "40 кг"], ["Скорость", "4.6 м/с"]],
	"skills": SKILLS, "paths": PATHS, "effects": EFFECTS, "reputation": REPUTATION, "stats": STATS,
	"talents": [["Изучено", "17 из 412"], ["Специализации", "Рыболов, Кузнец"]],
}

var data := {}
var view: VDModelView
var _picked: Label


func _init() -> void:
	title = "Персонаж"
	icon_id = &"outfit_traveler"
	tabs = [[&"attr", "Характеристики"], [&"gear", "Снаряжение"], [&"skills", "Навыки"], [&"paths", "Направления"],
		[&"talents", "Таланты"], [&"effects", "Эффекты"], [&"rep", "Репутация"], [&"stats", "Статистика"]]


func _look() -> Dictionary:
	var l: Variant = app.get("hero_look") if app else null
	return (l as Dictionary) if l is Dictionary and not (l as Dictionary).is_empty() else VDRaces.default_appearance(&"lepus")


func _kit() -> StringName:
	var k: Variant = app.get("hero_kit") if app else null
	return StringName(k) if k != null else &"traveller"


func _build_tab(id: StringName) -> void:
	view = null
	data = DEMO.duplicate()
	data.gear = VDGear.KITS.get(_kit(), [])
	data.weapons = VDGear.KIT_WEAPONS.get(_kit(), [])
	if app and app.has_method(&"character_view"):
		for k: String in data:   # the game's screen never falls back to demo values
			data[k] = [] if data[k] is Array else 0
		data.merge(app.character_view(), true)
	if id == &"gear":
		body.add_child(fill(_gear_tab()))
		return
	var v := vbox(10)
	body.add_child(fill(vscroll(v)))
	match id:
		&"attr":
			_attributes(v)
		&"rep":
			_reputation(v)
		&"skills":
			_skills(v)
		&"paths":
			_paths(v)
		&"talents":
			_talents(v)
		&"effects":
			_effects(v)
		&"stats":
			for s: Array in data.stats:
				v.add_child(_kv(s[0], s[1]))


func _kv(k: String, val: String, col := VDUI.TEXT) -> Control:
	var h := hbox(8)
	h.add_child(expand(VDUI.label(k, 16, VDUI.TEXT_DIM)))
	h.add_child(VDUI.label(val, 16, col, true))
	return h


func _wrap(text: String) -> Label:
	var l := VDUI.label(text, 15, VDUI.TEXT_DIM)
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	return l


func _attributes(v: VBoxContainer) -> void:
	var top := hbox(16)
	v.add_child(top)
	var k := clampf(float(data.xp) / maxf(float(data.xp_next), 1.0), 0.0, 1.0)
	var ring := Control.new()
	ring.custom_minimum_size = Vector2(64, 64)
	ring.draw.connect(func() -> void:
		var cc := Vector2(32, 32)
		ring.draw_arc(cc, 27, 0, TAU, 48, Color(1, 1, 1, 0.1), 6, true)
		ring.draw_arc(cc, 27, -PI * 0.5, -PI * 0.5 + TAU * k, 48, VDUI.ACCENT_HI, 6, true)
		ring.draw_string(VDUI.font(true), Vector2(0, 40), str(int(data.level)), HORIZONTAL_ALIGNMENT_CENTER, 64, 24, VDUI.TEXT))
	top.add_child(ring)
	var t := vbox(2)
	t.alignment = BoxContainer.ALIGNMENT_CENTER
	t.add_child(VDUI.label("Уровень %d" % int(data.level), 19, VDUI.TEXT, true))
	t.add_child(VDUI.label("Опыт %d из %d" % [int(data.xp), int(data.xp_next)], 15, VDUI.TEXT_DIM))
	top.add_child(expand(t))
	if int(data.attribute_points) > 0:
		var p := VDUI.label("Свободных очков: %d" % int(data.attribute_points), 16, VDUI.GOLD, true)
		p.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		top.add_child(p)
	var row := hbox(36)
	v.add_child(row)
	var a := vbox(14)
	row.add_child(expand(a, 1.3))
	for e: Array in data.attributes:
		var h := hbox(12)
		var l := VDUI.label(e[0], 16, VDUI.TEXT_DIM)
		l.custom_minimum_size.x = 130
		h.add_child(l)
		var m := meter(float(e[1]) / float(data.attribute_max), VDUI.ACCENT, 140, 8)
		m.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		h.add_child(expand(m))
		var n := VDUI.label(str(e[1]), 17, VDUI.TEXT, true)
		n.custom_minimum_size.x = 30
		n.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		h.add_child(n)
		a.add_child(h)
	var b := vbox(14)
	row.add_child(expand(b))
	for e: Array in data.derived:
		b.add_child(_kv(e[0], e[1]))


## Icon, name, a bar and a number; the explanation opens by a tap on the row.
func _progress_row(icon: Variant, name: String, k: float, right: String, note: String) -> Control:
	var b := VDUI.button("")
	b.toggle_mode = true
	b.custom_minimum_size.y = 62
	b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	b.add_theme_stylebox_override(&"hover_pressed", b.get_theme_stylebox(&"pressed"))
	var h := hbox(12)
	h.mouse_filter = Control.MOUSE_FILTER_IGNORE
	fill(h)
	h.offset_left = 12
	h.offset_right = -14
	b.add_child(h)
	h.add_child(icon_rect(icon, 40))
	var t := vbox(5)
	t.mouse_filter = Control.MOUSE_FILTER_IGNORE
	t.alignment = BoxContainer.ALIGNMENT_CENTER
	var nm := VDUI.label(name, 16, VDUI.TEXT, true)
	nm.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	t.add_child(nm)
	var bar := meter(k, VDUI.ACCENT, 100, 6)
	t.add_child(bar)
	h.add_child(expand(t))
	h.add_child(VDUI.label(right, 17, VDUI.GOLD, true))
	b.toggled.connect(func(on: bool) -> void:
		nm.text = note if on else name
		nm.add_theme_color_override(&"font_color", VDUI.TEXT_DIM if on else VDUI.TEXT))
	return b


func _skills(v: VBoxContainer) -> void:
	v.add_child(_wrap("Навыки растут сами, когда вы занимаетесь делом"))
	var g := GridContainer.new()
	g.columns = 2
	g.add_theme_constant_override(&"h_separation", 10)
	g.add_theme_constant_override(&"v_separation", 8)
	v.add_child(g)
	for s: Array in data.skills:
		g.add_child(_progress_row(s[0], s[1], s[3], str(int(s[2])), s[4] if s.size() > 4 else String(SKILL_HOW.get(s[0], ""))))


func _paths(v: VBoxContainer) -> void:
	v.add_child(_wrap("Направления можно сочетать как угодно"))
	for p: Array in data.paths:
		v.add_child(_progress_row(p[0], p[1], p[3], "%d%%" % int(p[3] * 100), p[2]))


func _talents(v: VBoxContainer) -> void:
	v.add_child(_kv("Свободные очки", str(int(data.talent_points)), VDUI.GOLD))
	for e: Array in data.talents:
		v.add_child(_kv(e[0], e[1]))
	var b := VDUI.button("Открыть таланты", true, 17)
	b.custom_minimum_size = Vector2(260, 54)
	b.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	b.pressed.connect(func() -> void:
		if app:
			app.open_panel(&"talents", &"character"))
	v.add_child(b)


func _effects(v: VBoxContainer) -> void:
	if (data.effects as Array).is_empty():
		v.add_child(_wrap("Сейчас ничего не действует"))
	for e: Array in data.effects:
		var c := card(Color(1, 1, 1, 0.04), 12)
		var h := hbox(14)
		c.add_child(h)
		h.add_child(icon_rect(e[0], 42))
		var t := vbox(2)
		t.add_child(VDUI.label(e[1], 16, VDUI.TEXT, true))
		t.add_child(VDUI.label(e[2], 15, VDUI.GOOD if e[4] else VDUI.BAD))
		h.add_child(expand(t))
		h.add_child(VDUI.label(e[3], 15, VDUI.TEXT_DIM))
		v.add_child(c)


func _reputation(v: VBoxContainer) -> void:
	for r: Array in data.reputation:
		if not r[4]:
			continue   # the hero has not met them: nothing to show
		var c := card(Color(1, 1, 1, 0.04), 12)
		var h := hbox(12)
		c.add_child(h)
		h.add_child(icon_rect(r[0], 36))
		var t := vbox(3)
		t.add_child(VDUI.label(r[1], 16, VDUI.TEXT, true))
		t.add_child(VDUI.label(r[3], 15, VDUI.GOOD if float(r[2]) > 0.3 else (VDUI.BAD if float(r[2]) < 0.0 else VDUI.TEXT_DIM)))
		h.add_child(expand(t))
		if r[4]:
			var bar := Control.new()
			bar.custom_minimum_size = Vector2(260, 12)
			var val: float = r[2]
			bar.draw.connect(func() -> void:
				var w := bar.size.x
				bar.draw_rect(Rect2(0, 3, w, 6), Color(1, 1, 1, 0.08))
				var mid := w * 0.5
				var x := mid + val * mid
				bar.draw_rect(Rect2(minf(mid, x), 3, absf(x - mid), 6), VDUI.GOOD if val >= 0.0 else VDUI.BAD)
				bar.draw_line(Vector2(mid, 0), Vector2(mid, 12), Color(1, 1, 1, 0.4), 1.0))
			h.add_child(bar)
		v.add_child(c)


# ------------------------------------------------------------------ equipment

## The hero between two columns of slots; a tapped slot is named under the model.
func _gear_tab() -> Control:
	var row := hbox(12)
	var by_slot := {}
	for id: String in data.gear:
		by_slot[VDGear.slot_of(id)] = id
	row.add_child(_gear_column(GEAR_LEFT, by_slot))
	var mid := vbox(6)
	row.add_child(expand(mid))
	view = VDModelView.new()
	view.floor_color = Color("2a2531")
	mid.add_child(view)
	view.show_model(VDModelSource.hero({"race": _look().get("race", &"lepus"), "look": _look(), "gear": data.gear, "weapons": data.weapons}))
	var low := hbox(12)
	mid.add_child(low)
	_picked = VDUI.label("Вес снаряжения %.1f кг" % (VDGear.grams(data.gear) / 1000.0), 16, VDUI.TEXT_DIM)
	_picked.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	low.add_child(expand(_picked))
	var look := VDUI.button("Внешность", false, 15)
	look.pressed.connect(func() -> void:
		if app:
			app.open_panel(&"creator", &"character"))
	low.add_child(look)
	var right := vbox(8)
	row.add_child(right)
	right.add_child(_gear_column(GEAR_RIGHT, by_slot))
	var hands := HFlowContainer.new()
	hands.custom_minimum_size.x = 132
	for w: String in data.weapons:
		var s := VDSlot.new(62.0)
		s.set_item({"id": w, "icon": VDUI.icon(w), "quality": 2})
		var text := "%s, в руках" % VDGear.WEAPON_NAMES.get(w, w)
		s.tapped.connect(func(_s: VDSlot) -> void: _picked.text = text)
		hands.add_child(s)
	right.add_child(hands)
	return row


func _gear_column(slots: Array, by_slot: Dictionary) -> Control:
	var g := GridContainer.new()
	g.columns = 2
	g.add_theme_constant_override(&"h_separation", 8)
	g.add_theme_constant_override(&"v_separation", 8)
	for slot: StringName in slots:
		var s := VDSlot.new(62.0)
		var name := String(VDGear.SLOTS[slot])
		if by_slot.has(slot):
			s.set_item({"id": by_slot[slot], "icon": VDUI.icon(by_slot[slot]), "quality": 1})
			name += ": " + String(VDGear.ITEMS[by_slot[slot]].name)
		else:
			name += ": пусто"
			s.placeholder = VDUI.icon(&"action_put")
		s.tapped.connect(func(_s: VDSlot) -> void: _picked.text = name)
		g.add_child(s)
	return g
