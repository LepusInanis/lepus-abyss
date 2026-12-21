class_name VDCharacter
extends VDMenu
## Character window prototype (opened by the heart): attributes, overall level, practical skills,
## development paths (any mix: hybrid builds), talents (opens the tree), active effects and
## statistics. Appearance is changed in the settings, not here. Demo data only.

const SKILLS := [
	[&"skill_logging", "Лесное дело", 18, 0.62], [&"skill_mining", "Горное дело", 11, 0.35], [&"skill_building", "Строительство", 9, 0.8],
	[&"skill_craft", "Ремесло", 14, 0.1], [&"skill_farm", "Земледелие", 7, 0.55], [&"skill_fish", "Рыбалка", 21, 0.9],
	[&"skill_explore", "Исследование", 6, 0.4], [&"action_attack", "Бой", 4, 0.2],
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


func _init() -> void:
	title = "Путник · 12 уровень"
	icon_id = &"outfit_traveler"
	tabs = [[&"attr", "Характеристики"], [&"level", "Общий уровень"], [&"skills", "Навыки"], [&"paths", "Направления"],
		[&"talents", "Таланты"], [&"effects", "Эффекты"], [&"stats", "Статистика"]]


func _build_tab(id: StringName) -> void:
	var scroll := ScrollContainer.new()
	fill(scroll)
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	body.add_child(scroll)
	var v := vbox(10)
	v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.add_child(v)
	match id:
		&"attr":
			_attributes(v)
		&"level":
			_level(v)
		&"skills":
			_skills(v)
		&"paths":
			_paths(v)
		&"talents":
			_talents(v)
		&"effects":
			_effects(v)
		&"stats":
			for s in STATS:
				v.add_child(_kv(s[0], s[1]))


func _kv(k: String, val: String, col := VDUI.TEXT) -> Control:
	var h := hbox(8)
	h.add_child(expand(VDUI.label(k, 15, VDUI.TEXT_DIM)))
	h.add_child(VDUI.label(val, 15, col, true))
	return h


func _attributes(v: VBoxContainer) -> void:
	var row := hbox(16)
	v.add_child(row)
	var a := vbox(10)
	row.add_child(expand(a))
	a.add_child(VDUI.label("Основные", 13, VDUI.TEXT_MUTE))
	for e in [["Сила", 12], ["Ловкость", 9], ["Выносливость", 14], ["Ум", 7], ["Удача", 5]]:
		var h := hbox(10)
		var l := VDUI.label(e[0], 15, VDUI.TEXT_DIM)
		l.custom_minimum_size.x = 130
		h.add_child(l)
		h.add_child(expand(meter(float(e[1]) / 20.0, VDUI.ACCENT, 160, 8)))
		h.add_child(VDUI.label(str(e[1]), 15, VDUI.TEXT, true))
		a.add_child(h)
	var b := vbox(10)
	row.add_child(expand(b))
	b.add_child(VDUI.label("Производные", 13, VDUI.TEXT_MUTE))
	for e in [["Здоровье", "100"], ["Выносливость", "100"], ["Защита", "6"], ["Переносимый вес", "60 кг"], ["Скорость", "4.6 м/с"], ["Сопротивление холоду", "12%"]]:
		b.add_child(_kv(e[0], e[1]))


func _level(v: VBoxContainer) -> void:
	var row := hbox(24)
	v.add_child(row)
	var ring := Control.new()
	ring.custom_minimum_size = Vector2(170, 170)
	ring.draw.connect(func() -> void:
		var c := Vector2(85, 85)
		ring.draw_arc(c, 70, 0, TAU, 96, Color(1, 1, 1, 0.08), 12, true)
		ring.draw_arc(c, 70, -PI * 0.5, -PI * 0.5 + TAU * 0.71, 96, VDUI.ACCENT_HI, 12, true)
		var f := VDUI.font(true)
		ring.draw_string(f, c + Vector2(-60, 14), "12", HORIZONTAL_ALIGNMENT_CENTER, 120, 44, VDUI.TEXT)
		ring.draw_string(VDUI.font(), c + Vector2(-60, 40), "1840 / 2600", HORIZONTAL_ALIGNMENT_CENTER, 120, 13, VDUI.TEXT_DIM))
	row.add_child(ring)
	var info := vbox(8)
	row.add_child(expand(info))
	info.add_child(VDUI.label("Общий уровень растёт от любого опыта: работы, путешествий и сражений.", 14, VDUI.TEXT_DIM))
	info.add_child(_kv("Свободные очки талантов", "3", VDUI.GOLD))
	info.add_child(_kv("Свободные очки характеристик", "1", VDUI.GOLD))
	info.add_child(VDUI.label("Следующий уровень", 13, VDUI.TEXT_MUTE))
	for e in [[&"skill_explore", "+1 очко таланта"], [&"gear_backpack", "+5 кг переносимого веса"], [&"action_map", "Доступ к Туманной гряде"]]:
		var h := hbox(8)
		h.add_child(icon_rect(e[0], 28))
		h.add_child(VDUI.label(e[1], 14))
		info.add_child(h)


func _skills(v: VBoxContainer) -> void:
	var g := GridContainer.new()
	g.columns = 2
	g.add_theme_constant_override(&"h_separation", 12)
	g.add_theme_constant_override(&"v_separation", 10)
	v.add_child(g)
	for s in SKILLS:
		var c := card(Color(1, 1, 1, 0.04), 12)
		c.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		var h := hbox(10)
		c.add_child(h)
		h.add_child(icon_rect(s[0], 40))
		var t := vbox(4)
		var top := hbox(6)
		top.add_child(expand(VDUI.label(s[1], 15, VDUI.TEXT, true)))
		top.add_child(VDUI.label("ур. %d" % s[2], 14, VDUI.GOLD))
		t.add_child(top)
		t.add_child(meter(s[3], VDUI.ACCENT, 220, 6))
		h.add_child(expand(t))
		g.add_child(c)


func _paths(v: VBoxContainer) -> void:
	var note := VDUI.label("Направления не исключают друг друга: можно быть кузнецом и искателем приключений одновременно.", 14, VDUI.TEXT_DIM)
	note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	v.add_child(note)
	for p in PATHS:
		var c := card(Color(1, 1, 1, 0.04), 12)
		var h := hbox(12)
		c.add_child(h)
		h.add_child(icon_rect(p[0], 44))
		var t := vbox(4)
		t.add_child(VDUI.label(p[1], 16, VDUI.TEXT, true))
		t.add_child(VDUI.label(p[2], 13, VDUI.TEXT_DIM))
		h.add_child(expand(t))
		var pr := vbox(2)
		pr.add_child(VDUI.label("%d%%" % int(p[3] * 100), 15, VDUI.ACCENT_HI, true))
		pr.add_child(meter(p[3], VDUI.ACCENT, 120, 6))
		h.add_child(pr)
		v.add_child(c)


func _talents(v: VBoxContainer) -> void:
	v.add_child(_kv("Свободные очки", "3", VDUI.GOLD))
	v.add_child(_kv("Изучено талантов", "17 из 412"))
	v.add_child(_kv("Активные специализации", "Рыболов, Кузнец"))
	var b := VDUI.button("Открыть дерево талантов", true, 16)
	b.custom_minimum_size = Vector2(280, 52)
	b.pressed.connect(func() -> void:
		if app:
			app.open_panel(&"talents"))
	v.add_child(b)


func _effects(v: VBoxContainer) -> void:
	for e in EFFECTS:
		var c := card(Color(1, 1, 1, 0.04), 12)
		var h := hbox(12)
		c.add_child(h)
		var frame := PanelContainer.new()
		frame.add_theme_stylebox_override(&"panel", VDUI.box(Color(0, 0, 0, 0.25), 10, VDUI.GOOD if e[4] else VDUI.BAD, 2))
		frame.add_child(icon_rect(e[0], 36))
		h.add_child(frame)
		var t := vbox(2)
		t.add_child(VDUI.label(e[1], 15, VDUI.TEXT, true))
		t.add_child(VDUI.label(e[2], 13, VDUI.GOOD if e[4] else VDUI.BAD))
		h.add_child(expand(t))
		h.add_child(VDUI.label(e[3], 14, VDUI.TEXT_DIM))
		v.add_child(c)
