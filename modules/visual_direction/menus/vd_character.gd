class_name VDCharacter
extends VDMenu
## Character window prototype (opened by the heart; TASK-ART-010 stage 5): a header with level,
## XP and free points, and 8 tabs — Характеристики, Экипировка (rotatable hero with the worn
## kit and every slot), Практические навыки (progress rows, not ability buttons: they grow by
## doing), Направления развития (any mix: hybrid builds), Таланты (opens the tree), Эффекты,
## Репутация (known factions only), Статистика. Appearance is changed in the settings, not here.
## DEMO data only.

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


var _view: SubViewport
var _hero: VDHero
var _cam: Camera3D
var _yaw := -20.0
var _drag := false


func _init() -> void:
	title = "Путник · 12 уровень"
	icon_id = &"outfit_traveler"
	tabs = [[&"attr", "Характеристики"], [&"gear", "Экипировка"], [&"skills", "Практические навыки"], [&"paths", "Направления развития"],
		[&"talents", "Таланты"], [&"effects", "Эффекты"], [&"rep", "Репутация"], [&"stats", "Статистика"]]


func setup(p_app: Node) -> void:
	super.setup(p_app)
	var l: Variant = p_app.get("hero_look")
	var race := StringName((l as Dictionary).get("race", "lepus")) if l is Dictionary and not (l as Dictionary).is_empty() else &"lepus"
	title = "%s · 12 уровень" % VDRaces.get_def(race).name


func _look() -> Dictionary:
	var l: Variant = app.get("hero_look") if app else null
	return (l as Dictionary) if l is Dictionary and not (l as Dictionary).is_empty() else VDRaces.default_appearance(&"lepus")


func _kit() -> StringName:
	var k: Variant = app.get("hero_kit") if app else null
	return StringName(k) if k != null else &"traveller"


## Level, XP and free points stay visible on every tab.
func _header() -> Control:
	var c := card(Color(1, 1, 1, 0.05), 12)
	var h := hbox(14)
	c.add_child(h)
	var ring := Control.new()
	ring.custom_minimum_size = Vector2(46, 46)
	ring.draw.connect(func() -> void:
		var cc := Vector2(23, 23)
		ring.draw_arc(cc, 19, 0, TAU, 48, Color(1, 1, 1, 0.1), 5, true)
		ring.draw_arc(cc, 19, -PI * 0.5, -PI * 0.5 + TAU * 0.71, 48, VDUI.ACCENT_HI, 5, true)
		ring.draw_string(VDUI.font(true), cc + Vector2(-20, 7), "12", HORIZONTAL_ALIGNMENT_CENTER, 40, 18, VDUI.TEXT))
	h.add_child(ring)
	var xp := vbox(2)
	xp.add_child(VDUI.label("Общий уровень 12 · опыт 1840 / 2600", 13, VDUI.TEXT))
	xp.add_child(meter(0.71, VDUI.ACCENT_HI, 240, 6))
	h.add_child(xp)
	h.add_child(_pill("Очки талантов", "3"))
	h.add_child(_pill("Очки характеристик", "1"))
	var sp := Control.new()
	sp.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	h.add_child(sp)
	h.add_child(VDUI.label("Внешность — в настройках", 12, VDUI.TEXT_MUTE))
	return c


func _pill(k: String, v: String) -> Control:
	var p := PanelContainer.new()
	p.add_theme_stylebox_override(&"panel", VDUI.box(Color(0.89, 0.72, 0.35, 0.12), 14, Color(VDUI.GOLD, 0.6)))
	var h := hbox(6)
	p.add_child(h)
	h.add_child(VDUI.label(k, 12, VDUI.TEXT_DIM))
	h.add_child(VDUI.label(v, 15, VDUI.GOLD, true))
	return p


func _build_tab(id: StringName) -> void:
	_view = null
	_hero = null
	var outer := vbox(8)
	fill(outer)
	body.add_child(outer)
	outer.add_child(_header())
	if id == &"gear":
		var g := _gear_tab()
		g.size_flags_vertical = Control.SIZE_EXPAND_FILL
		outer.add_child(g)
		return
	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	outer.add_child(scroll)
	var v := vbox(10)
	v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.add_child(v)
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


func _skills(v: VBoxContainer) -> void:
	var note := VDUI.label("Практические навыки растут сами, когда вы делаете дело. Это не способности: их не нужно нажимать.", 13, VDUI.TEXT_DIM)
	note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	v.add_child(note)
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
		t.add_child(VDUI.label("Растёт: " + String(SKILL_HOW.get(s[0], "")) + " · %d%% до ур. %d" % [int(s[3] * 100), int(s[2]) + 1], 12, VDUI.TEXT_MUTE))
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


func _reputation(v: VBoxContainer) -> void:
	var note := VDUI.label("Показаны только сообщества, с которыми герой уже встречался.", 13, VDUI.TEXT_DIM)
	v.add_child(note)
	for r in REPUTATION:
		var c := card(Color(1, 1, 1, 0.04), 12)
		var h := hbox(12)
		c.add_child(h)
		h.add_child(icon_rect(r[0], 36))
		var t := vbox(3)
		t.add_child(VDUI.label(r[1], 15, VDUI.TEXT if r[4] else VDUI.TEXT_MUTE, true))
		t.add_child(VDUI.label(r[3], 12, VDUI.GOOD if float(r[2]) > 0.3 else (VDUI.BAD if float(r[2]) < 0.0 else VDUI.TEXT_DIM)))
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

const GEAR_SLOTS := [&"head", &"shoulders", &"chest", &"arms", &"legs", &"cloak", &"back", &"belt_l", &"belt_r", &"extra", &"profession"]


func _gear_tab() -> Control:
	var row := hbox(12)
	var left := vbox(4)
	row.add_child(expand(left, 1.0))
	var kit: Array = VDGear.KITS.get(_kit(), [])
	var by_slot := {}
	for id in kit:
		by_slot[VDGear.slot_of(id)] = id
	var grid := GridContainer.new()
	grid.columns = 2
	grid.add_theme_constant_override(&"h_separation", 8)
	grid.add_theme_constant_override(&"v_separation", 6)
	left.add_child(grid)
	for slot in GEAR_SLOTS:
		var h := hbox(6)
		var s := VDSlot.new(48.0)
		if by_slot.has(slot):
			s.set_item({"id": by_slot[slot], "icon": VDUI.icon(by_slot[slot]), "quality": 1})
		h.add_child(s)
		var t := vbox(0)
		t.add_child(VDUI.label(String(VDGear.SLOTS[slot]), 11, VDUI.TEXT_MUTE))
		t.add_child(VDUI.label(String(VDGear.ITEMS[by_slot[slot]].name) if by_slot.has(slot) else "—", 13, VDUI.TEXT))
		h.add_child(t)
		h.custom_minimum_size.x = 210
		grid.add_child(h)
	var mid := vbox(4)
	row.add_child(expand(mid, 1.15))
	var svc := SubViewportContainer.new()
	svc.stretch = true
	svc.size_flags_vertical = Control.SIZE_EXPAND_FILL
	svc.gui_input.connect(func(e: InputEvent) -> void:
		if (e is InputEventMouseButton and e.button_index == MOUSE_BUTTON_LEFT) or e is InputEventScreenTouch:
			_drag = e.pressed
		elif (e is InputEventMouseMotion and _drag) or e is InputEventScreenDrag:
			_yaw += e.relative.x * 0.6)
	mid.add_child(svc)
	_view = SubViewport.new()
	_view.own_world_3d = true
	_view.msaa_3d = Viewport.MSAA_2X if not OS.has_feature("mobile") else Viewport.MSAA_DISABLED
	svc.add_child(_view)
	_studio()
	mid.add_child(VDUI.label("Проведите по фигуре, чтобы повернуть", 11, VDUI.TEXT_MUTE))
	var right := vbox(6)
	row.add_child(expand(right, 0.8))
	right.add_child(VDUI.label("Оружие", 13, VDUI.TEXT_DIM))
	for w in VDGear.KIT_WEAPONS.get(_kit(), []):
		var h := hbox(6)
		var s := VDSlot.new(48.0)
		s.set_item({"id": w, "icon": VDUI.icon(w), "quality": 2})
		h.add_child(s)
		var cls: StringName = WeaponLibrary.info(VDGear.WEAPONS[w][0]).get("class", &"1h")
		h.add_child(VDUI.label("%s\n%s" % [VDGear.WEAPON_NAMES[w], "в левой руке" if cls in [&"shield", &"bow"] else "в правой руке"], 12))
		right.add_child(h)
	right.add_child(_kv("Вес снаряжения", "%.1f кг" % (VDGear.grams(kit) / 1000.0)))
	right.add_child(_kv("Защита (демо)", "%d" % (kit.size() * 2)))
	var note := VDUI.label("Комплект меняется в «Создании персонажа». Рюкзак и сумки — окно «Рюкзак и сумки». Числа — демо.", 11, VDUI.TEXT_MUTE)
	note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	note.custom_minimum_size.x = 160
	right.add_child(note)
	return row


func _studio() -> void:
	var root := Node3D.new()
	_view.add_child(root)
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color("1a1720")
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color("a6a2ae")
	env.ambient_light_energy = 0.5
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	env.tonemap_white = 6.0
	var we := WorldEnvironment.new()
	we.environment = env
	root.add_child(we)
	var key := DirectionalLight3D.new()
	key.rotation_degrees = Vector3(-38, 28, 0)
	key.light_energy = 1.05
	key.shadow_enabled = true
	root.add_child(key)
	var rim := DirectionalLight3D.new()
	rim.rotation_degrees = Vector3(-18, 205, 0)
	rim.light_energy = 0.3
	rim.light_color = Color("c9cfe8")
	root.add_child(rim)
	_hero = VDHero.new()
	_hero.look = _look()
	root.add_child(_hero)
	_hero.wear(VDGear.KITS.get(_kit(), []))
	_hero.set_weapons(VDGear.KIT_WEAPONS.get(_kit(), []), false)
	_cam = Camera3D.new()
	_cam.fov = 30.0
	root.add_child(_cam)


func _process(delta: float) -> void:
	if _hero == null or _cam == null or not is_instance_valid(_hero):
		return
	_hero.rotation.y = lerp_angle(_hero.rotation.y, deg_to_rad(_yaw), clampf(delta * 8.0, 0.0, 1.0))
	var h := _hero.get_height()
	var f := Vector3(0, h * 0.5, 0)
	_cam.look_at_from_position(f + Vector3(0, 0.22, 1.0).normalized() * (h * 1.25 + 0.8), f, Vector3.UP)
