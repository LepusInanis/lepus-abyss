extends Node3D
## Interface library demo: a game HUD over a small camp, the bag with tabs, tooltips,
## drag & drop, action buttons, an objective marker, toasts and a four-step tutorial.
## Independent of the game; uses visual_library and character_library for the 3D backdrop.
##
## Mouse/touch: tap slots, hold a slot (or hover) for the tooltip, drag items between slots.
## Keys: I = bag, T = tutorial, H = hit, J = heal, P = pick up, U = UI scale 1.0 / 1.25.

const BAG := [
	{"id": &"wood", "count": 24}, {"id": &"stone", "count": 12}, {"id": &"board", "count": 6}, {"id": &"fiber", "count": 9},
	{"id": &"radish", "count": 4}, {"id": &"wheat", "count": 7}, {"id": &"berry", "count": 15}, {"id": &"seed_radish", "count": 10},
	{"id": &"perch", "count": 3}, {"id": &"trout", "count": 1}, {"id": &"moonfish", "count": 1}, {"id": &"supper", "count": 2},
	{"id": &"stew", "count": 1}, {"id": &"quartz", "count": 3}, {"id": &"resin", "count": 5}, {"id": &"shell", "count": 8},
	{"id": &"bait", "count": 20}, {"id": &"meat", "count": 2}, {"id": &"tool_pick_1", "count": 1, "durability": 0.55},
	{"id": &"gem_amethyst", "count": 1}, {}, {}, {}, {},
]
const HOTBAR := [&"tool_axe_2", &"tool_pick_1", &"tool_spade_0", &"tool_hoe_1", &"tool_rod_2", &"piece_wall", &"supper", &""]
const DESCRIPTIONS := {
	&"tool_axe_2": ["Рубит деревья. Усиленное лезвие служит дольше.", [["Прочность", "30/36"], ["Бонус добычи", "+3", ILStyle.GOOD]]],
	&"moonfish": ["Редкая рыба, светится в темноте. Из неё выходит двойная уха.", [["Редкость", "Редкая", ILStyle.QUALITY[2]]]],
	&"wood": ["Основной строительный материал.", [["Стопка", "до 99"]]],
	&"supper": ["Горячая уха восстанавливает сытость и согревает.", [["Сытость", "+35", ILStyle.GOOD], ["Тепло", "+10", ILStyle.GOOD]]],
}

var ui: Control
var hud: Control
var hp: ILMeter
var st: ILMeter
var xp: ILMeter
var needs := {}
var hotbar: Array[ILSlot] = []
var bag_panel: ILPanel
var grid: ILInventoryGrid
var tip: ILTooltip
var toasts: ILToast
var marker: ILObjectiveMarker
var tutorial: ILTutorial
var buttons := {}
var bag_button: Button
var cam: Camera3D
var hero: Node3D
var chest: Node3D
var stacks: Array = []
var tut_step := 0
var shot_mode := false


func _ready() -> void:
	stacks = BAG.duplicate(true)
	_world()
	_ui()


# --- 3D backdrop ---------------------------------------------------------------------------

func _world() -> void:
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color(0.55, 0.70, 0.80)
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.72, 0.74, 0.84)
	env.ambient_light_energy = 0.45
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	var we := WorldEnvironment.new()
	we.environment = env
	add_child(we)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-52, -38, 0)
	sun.light_energy = 0.95
	sun.shadow_enabled = true
	add_child(sun)
	var ground := MeshInstance3D.new()
	var pm := PlaneMesh.new()
	pm.size = Vector2(60, 60)
	var gm := StandardMaterial3D.new()
	gm.albedo_color = Color(0.17, 0.27, 0.11)
	gm.roughness = 1.0
	pm.material = gm
	ground.mesh = pm
	add_child(ground)
	var props := [[&"tree_oak", Vector3(-6, 0, -5), 1], [&"tree_pine", Vector3(-9, 0, 1), 2], [&"tree_birch", Vector3(5, 0, -7), 0],
		[&"tree_oak", Vector3(9, 0, -2), 3], [&"campfire", Vector3(0, 0, 0), 0], [&"rock_boulder", Vector3(4, 0, 3), 1],
		[&"bush_berry", Vector3(-3, 0, 4), 0], [&"shelter_lean_to", Vector3(-3.5, 0, -2.5), 0], [&"workbench", Vector3(2.5, 0, -2.5), 0],
		[&"flower_patch", Vector3(1, 0, 4), 2], [&"tree_pine", Vector3(12, 0, 6), 4], [&"log_fallen", Vector3(7, 0, 4), 0]]
	for p in props:
		var n := VisualLibrary.create(p[0], p[2])
		n.position = p[1]
		add_child(n)
	chest = VisualLibrary.create(&"chest_wood", 0)
	chest.position = Vector3(10, 0, 9)
	add_child(chest)
	hero = CharacterLibrary.create_character(&"traveler")
	hero.position = Vector3(1.4, 0, 1.6)
	hero.rotation.y = 0.6
	add_child(hero)
	cam = Camera3D.new()
	cam.projection = Camera3D.PROJECTION_ORTHOGONAL
	cam.size = 15.0
	cam.rotation_degrees = Vector3(-38, 45, 0)
	cam.position = Vector3(14, 13, 14)
	cam.current = true
	add_child(cam)


# --- interface -----------------------------------------------------------------------------

func _ui() -> void:
	var layer := CanvasLayer.new()
	add_child(layer)
	ui = Control.new()
	ui.set_anchors_preset(Control.PRESET_FULL_RECT)
	ui.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ui.theme = ILStyle.theme()
	layer.add_child(ui)
	_build_ui()


func _build_ui() -> void:
	for c in ui.get_children():
		c.queue_free()
	hotbar.clear()
	buttons.clear()
	needs.clear()
	var m := ILStyle.px(16)
	# top-left: vitals
	var vit := PanelContainer.new()
	var vb := ILStyle.box(Color(ILStyle.BG_DEEP, 0.72), Color.TRANSPARENT, 0.0, ILStyle.RADIUS, 10.0)
	vit.add_theme_stylebox_override(&"panel", vb)
	ui.add_child(vit)
	_pin(vit, Vector2(0, 0), Vector2(m, m))
	var v := VBoxContainer.new()
	v.add_theme_constant_override(&"separation", ILStyle.ipx(4))
	vit.add_child(v)
	hp = ILMeter.create(&"health", 100, 72)
	hp.custom_minimum_size.x = ILStyle.px(220)
	v.add_child(hp)
	st = ILMeter.create(&"stamina", 60, 44)
	st.segments = 6
	v.add_child(st)
	var nrow := HBoxContainer.new()
	nrow.add_theme_constant_override(&"separation", ILStyle.ipx(6))
	v.add_child(nrow)
	for k in [&"food", &"water", &"fatigue"]:
		var nm := ILMeter.create(k, 100, {&"food": 64, &"water": 18, &"fatigue": 40}[k])
		nm.show_text = false
		nm.bar_height = 8
		nm.custom_minimum_size = Vector2(ILStyle.px(72), ILStyle.px(24))
		nrow.add_child(nm)
		needs[k] = nm
	var temp := ILMeter.create(&"temperature", 1.0, 0.38)
	temp.bar_height = 8
	v.add_child(temp)
	xp = ILMeter.create(&"xp", 250, 170)
	xp.level = 4
	v.add_child(xp)
	# top-right: bag button + toasts
	bag_button = Button.new()
	bag_button.icon = ILIcons.action(&"bag")
	bag_button.expand_icon = true
	bag_button.add_theme_constant_override(&"icon_max_width", ILStyle.ipx(34))
	bag_button.custom_minimum_size = Vector2.ONE * ILStyle.px(58)
	bag_button.tooltip_text = "Сумка (I)"
	bag_button.pressed.connect(_toggle_bag)
	ui.add_child(bag_button)
	_pin(bag_button, Vector2(1, 0), Vector2(-m, m), Control.GROW_DIRECTION_BEGIN)
	var map_button := Button.new()
	map_button.icon = ILIcons.action(&"map")
	map_button.expand_icon = true
	map_button.add_theme_constant_override(&"icon_max_width", ILStyle.ipx(34))
	map_button.custom_minimum_size = Vector2.ONE * ILStyle.px(58)
	ui.add_child(map_button)
	_pin(map_button, Vector2(1, 0), Vector2(-m - ILStyle.px(66), m), Control.GROW_DIRECTION_BEGIN)
	toasts = ILToast.new()
	ui.add_child(toasts)
	_pin(toasts, Vector2(1, 0), Vector2(-m, m + ILStyle.px(74)), Control.GROW_DIRECTION_BEGIN)
	# bottom-centre: hotbar
	var hb := HBoxContainer.new()
	hb.add_theme_constant_override(&"separation", ILStyle.ipx(6))
	ui.add_child(hb)
	_pin(hb, Vector2(0.5, 1), Vector2(0, -m), Control.GROW_DIRECTION_BOTH, Control.GROW_DIRECTION_BEGIN)
	for i in HOTBAR.size():
		var s := ILSlot.new()
		s.hotkey = str(i + 1)
		s.side = 58.0
		s.drag_enabled = false
		hb.add_child(s)
		s.set_item(HOTBAR[i], 1, -1, [0.8, 0.4, 0.95, 0.7, 0.9, -1.0, -1.0, -1.0][i])
		if HOTBAR[i] == &"supper":
			s.count = 2
		s.pressed.connect(_select_hotbar.bind(i))
		hotbar.append(s)
	hotbar[0].selected = true
	# bottom-right: action buttons
	var act := Control.new()
	act.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ui.add_child(act)
	_pin(act, Vector2(1, 1), Vector2.ZERO)
	var main_b := ILActionButton.create(&"chop", "Рубить", true)
	main_b.position = Vector2(-ILStyle.px(130), -ILStyle.px(140))
	act.add_child(main_b)
	buttons[&"main"] = main_b
	var specs := [[&"evade", "Уклон", Vector2(-230, -95)], [&"build", "Строить", Vector2(-215, -200)], [&"attack", "Атака", Vector2(-125, -245)]]
	for sp in specs:
		var b := ILActionButton.create(sp[0], sp[1])
		b.diameter = 62
		b.position = Vector2(ILStyle.px(sp[2].x), ILStyle.px(sp[2].y))
		act.add_child(b)
		buttons[sp[0]] = b
	buttons[&"evade"].cooldown_time = 1.2
	buttons[&"evade"].pressed.connect(func() -> void: buttons[&"evade"].set_cooldown(1.0); st.set_value(st.value - 10))
	buttons[&"attack"].badge = 0
	main_b.pressed.connect(func() -> void: toasts.item(&"wood", 1); xp.set_value(fmod(xp.value + 15, 250)))
	# objective marker on the chest
	marker = ILObjectiveMarker.new()
	marker.text = "Сундук с припасами"
	marker.set_icon(&"piece_chest")
	marker.track(chest)
	marker.from = hero
	ui.add_child(marker)
	# bag window
	_bag()
	# tooltip (shared)
	tip = ILTooltip.new()
	tip.hide()
	ui.add_child(tip)
	# tutorial overlay
	tutorial = ILTutorial.new()
	tutorial.next_pressed.connect(_tutorial_next)
	tutorial.skipped.connect(func() -> void: tut_step = 0)
	ui.add_child(tutorial)
	# demo buttons
	var demo := HBoxContainer.new()
	demo.add_theme_constant_override(&"separation", ILStyle.ipx(6))
	ui.add_child(demo)
	_pin(demo, Vector2(0.5, 0), Vector2(0, m), Control.GROW_DIRECTION_BOTH, Control.GROW_DIRECTION_END)
	for d in [["Урон", func() -> void: hp.set_value(hp.value - 18)], ["Лечение", func() -> void: hp.set_value(hp.value + 25)],
			["Находка", func() -> void: toasts.item([&"berry", &"stone", &"resin"][randi() % 3], 1 + randi() % 3)],
			["Обучение", func() -> void: tut_step = 0; _tutorial_next()]]:
		var b := Button.new()
		b.text = d[0]
		b.custom_minimum_size.y = ILStyle.px(ILStyle.TOUCH_MIN - 4)
		b.pressed.connect(d[1])
		demo.add_child(b)


func _bag() -> void:
	bag_panel = ILPanel.create("Сумка", &"action_bag")
	bag_panel.closed.connect(_toggle_bag)
	bag_panel.visible = false
	ui.add_child(bag_panel)
	var tabs := TabContainer.new()
	tabs.custom_minimum_size = Vector2(ILStyle.px(470), ILStyle.px(330))
	bag_panel.content.add_child(tabs)
	# items
	grid = ILInventoryGrid.new()
	grid.name = "Предметы"
	grid.columns = 6
	grid.slot_count = 24
	tabs.add_child(grid)
	grid.set_stacks(stacks)
	grid.moved.connect(_move)
	grid.slot_long_pressed.connect(func(i: int) -> void: _show_tip(grid.slots[i]))
	for s in grid.slots:
		s.mouse_entered.connect(func() -> void: _show_tip(s))
		s.mouse_exited.connect(func() -> void: tip.hide())
	grid.slots[10].is_new = true
	tabs.set_tab_icon(0, ILIcons.action(&"bag"))
	# equipment
	var eq := GridContainer.new()
	eq.name = "Снаряжение"
	eq.columns = 4
	eq.add_theme_constant_override(&"h_separation", ILStyle.ipx(8))
	eq.add_theme_constant_override(&"v_separation", ILStyle.ipx(8))
	tabs.add_child(eq)
	for e in [[&"outfit_traveler", &""], [&"", &"gear_backpack"], [&"weapon_sword_iron", &""], [&"", &"weapon_shield_wood"],
			[&"gear_lantern", &""], [&"", &"weapon_bow_wood"], [&"", &"outfit_miner"], [&"tool_rod_2", &""]]:
		var s := ILSlot.new()
		s.side = 72.0
		eq.add_child(s)
		if e[0] != &"":
			s.set_item(e[0])
		else:
			s.set_placeholder(e[1])
		s.mouse_entered.connect(func() -> void: if not s.is_empty(): _show_tip(s))
		s.mouse_exited.connect(func() -> void: tip.hide())
	tabs.set_tab_icon(1, ILIcons.get_icon(&"outfit_traveler"))
	# skills
	var sk := VBoxContainer.new()
	sk.name = "Навыки"
	sk.add_theme_constant_override(&"separation", ILStyle.ipx(4))
	tabs.add_child(sk)
	var lv := {&"logging": [3, 0.6], &"mining": [2, 0.3], &"building": [4, 0.8], &"craft": [1, 0.1], &"farm": [2, 0.5], &"fish": [5, 0.2], &"explore": [3, 0.9]}
	for k: StringName in lv:
		var row := HBoxContainer.new()
		row.add_theme_constant_override(&"separation", ILStyle.ipx(8))
		var ic := TextureRect.new()
		ic.texture = ILIcons.skill(k)
		ic.custom_minimum_size = Vector2.ONE * ILStyle.px(34)
		ic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		ic.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
		row.add_child(ic)
		var nm := Label.new()
		nm.text = ILIcons.name_of(StringName("skill_" + k))
		nm.custom_minimum_size.x = ILStyle.px(140)
		row.add_child(nm)
		var bar := ILMeter.create(&"xp", 100, lv[k][1] * 100)
		bar.level = lv[k][0]
		bar.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		row.add_child(bar)
		sk.add_child(row)
	tabs.set_tab_icon(2, ILIcons.skill(&"explore"))
	tabs.add_theme_constant_override(&"icon_max_width", ILStyle.ipx(22))
	_pin(bag_panel, Vector2(0.5, 0.5), Vector2(0, -ILStyle.px(10)), Control.GROW_DIRECTION_BOTH, Control.GROW_DIRECTION_BOTH)


## Anchors a control to a point of the screen (0..1) with an offset; it grows away from it.
func _pin(c: Control, anchor: Vector2, off: Vector2, gh := Control.GROW_DIRECTION_END, gv := Control.GROW_DIRECTION_END) -> void:
	c.anchor_left = anchor.x
	c.anchor_right = anchor.x
	c.anchor_top = anchor.y
	c.anchor_bottom = anchor.y
	c.grow_horizontal = gh
	c.grow_vertical = gv
	c.offset_left = off.x
	c.offset_right = off.x
	c.offset_top = off.y
	c.offset_bottom = off.y
	c.reset_size()


func _show_tip(s: ILSlot) -> void:
	if s.is_empty():
		return
	var d: Array = DESCRIPTIONS.get(s.item_id, ["", []])
	var stats: Array = d[1].duplicate()
	if s.durability >= 0.0:
		stats.append(["Износ", "%d%%" % roundi(s.durability * 100)])
	tip.set_item(s.item_id, d[0], stats, s.quality, "Удерживайте и перетащите, чтобы переложить")
	tip.show_near(s.get_global_rect())
	ui.move_child(tip, ui.get_child_count() - 2)


func _move(from: int, to: int) -> void:
	if from < 0 or to < 0:
		return
	var a = stacks[from]
	stacks[from] = stacks[to]
	stacks[to] = a
	grid.set_stacks(stacks)
	grid.select(to)


func _toggle_bag() -> void:
	bag_panel.visible = not bag_panel.visible
	tip.hide()


func _select_hotbar(_s: ILSlot, i: int) -> void:
	for k in hotbar.size():
		hotbar[k].selected = k == i
	var tool := String(hotbar[i].item_id)
	if tool.begins_with("tool_"):
		var action: StringName = {"axe": &"chop", "pick": &"mine", "spade": &"dig", "hoe": &"till", "rod": &"fish"}.get(tool.split("_")[1], &"interact")
		buttons[&"main"].set_action(action)
		buttons[&"main"].label = ILIconDB.ACTIONS[action]


func _tutorial_next() -> void:
	tut_step += 1
	match tut_step:
		1:
			tutorial.show_step(hotbar[0].get_parent(), "Панель быстрого доступа", "Нажмите на ячейку, чтобы взять инструмент в руки.", 1, 4)
		2:
			tutorial.show_step(bag_button, "Сумка", "Здесь хранятся ресурсы, еда и снаряжение. Удерживайте предмет, чтобы увидеть подробности.", 2, 4)
		3:
			tutorial.show_step(hp.get_parent().get_parent(), "Здоровье и силы", "Следите за здоровьем, выносливостью, сытостью и жаждой. Мигающая шкала требует внимания.", 3, 4)
		4:
			buttons[&"main"].highlight = true
			tutorial.show_step(buttons[&"main"], "Действие", "Главная кнопка выполняет действие выбранного инструмента.", 4, 4)
		_:
			tutorial.hide()
			tut_step = 0
			toasts.message("Обучение пройдено", &"action_confirm", ILStyle.GOOD)


func _unhandled_input(e: InputEvent) -> void:
	if e is InputEventKey and e.pressed and not e.echo:
		match (e as InputEventKey).keycode:
			KEY_I:
				_toggle_bag()
			KEY_T:
				tut_step = 0
				_tutorial_next()
			KEY_H:
				hp.set_value(hp.value - 18)
			KEY_J:
				hp.set_value(hp.value + 25)
			KEY_P:
				toasts.item(&"stone", 2)
			KEY_U:
				ILStyle.ui_scale = 1.25 if ILStyle.ui_scale < 1.1 else 1.0
				ui.theme = ILStyle.theme()
				_build_ui()
			KEY_1, KEY_2, KEY_3, KEY_4, KEY_5, KEY_6, KEY_7, KEY_8:
				var i: int = (e as InputEventKey).keycode - KEY_1
				_select_hotbar(hotbar[i], i)
