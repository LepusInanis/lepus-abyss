class_name VDHud
extends Control
## Compact mobile RPG HUD prototype (landscape, two thumbs).
##   left thumb : floating movement stick (bottom-left zone)
##   right thumb: big "use" button with the active item, pick-up, context action, dodge, block
##   top-left   : heart portrait (opens the character menu), health and stamina bars, effects
##   top-right  : backpack, building, map, encyclopedia, settings (icons only)
##   bottom     : quick bar of 8 slots with durability on the slots; tapping the active slot puts
##                the item away (empty hand), a long press opens the inventory to reassign it.
## No permanent text above the quick bar: names and exact values are in the item card.

signal open_menu(id: StringName)   ## inventory, build, map, book, settings, character
signal use_item(slot: int, item: Dictionary)
signal pick_up
signal interact
signal dodge
signal block(active: bool)
signal slot_changed(slot: int)

const SLOTS := 8
const MENU_BUTTON := 52.0

var joystick: VDJoystick
var heart: VDHeart
var health_bar: VDBar
var stamina_bar: VDBar
var hotbar: HBoxContainer
var slots: Array[VDSlot] = []
var use_button: VDRoundButton
var pickup_button: VDRoundButton
var interact_button: VDRoundButton
var dodge_button: VDRoundButton
var block_button: VDRoundButton
var effects: HBoxContainer
var top_buttons: HBoxContainer
var active_slot := 0
var items: Array = []           ## SLOTS dictionaries (or {})
var _toast_box: VBoxContainer
var _margins := Rect2(16, 10, 16, 10)
var _custom := VDHudLayout.defaults()   ## the player's positions and sizes
var _rects := {}                        ## element id -> screen rectangle after the layout


func _ready() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_build()
	if items.is_empty():
		items = demo_items()
	refresh()
	get_viewport().size_changed.connect(_layout)
	_layout()


static func demo_items() -> Array:
	return [
		{"id": "tool_axe_2", "name": "Усиленный топор", "quality": 2, "durability": 61, "max_durability": 84, "action": "chop"},
		{"id": "tool_pick_1", "name": "Каменная кирка", "quality": 1, "durability": 14, "max_durability": 60, "action": "mine"},
		{"id": "tool_hoe_1", "name": "Каменная мотыга", "quality": 1, "durability": 52, "max_durability": 60, "action": "hoe"},
		{"id": "tool_watering_can", "name": "Лейка", "quality": 0, "durability": 40, "max_durability": 40, "action": "water"},
		{"id": "seed_radish", "name": "Семена редиса", "quality": 0, "count": 12, "action": "plant"},
		{"id": "tool_rod_2", "name": "Усиленная удочка", "quality": 3, "durability": 77, "max_durability": 90, "action": "fish_cast"},
		{"id": "stew", "name": "Рагу", "quality": 1, "count": 3, "action": "eat"},
		{},
	]


func _build() -> void:
	joystick = VDJoystick.new()
	joystick.name = "Stick"
	add_child(joystick)
	heart = VDHeart.new(68.0)
	heart.portrait = VDUI.icon(&"outfit_traveler")
	heart.pressed.connect(func() -> void: open_menu.emit(&"character"))
	add_child(heart)
	health_bar = VDBar.new(VDUI.HEALTH, 190.0, 11.0)
	stamina_bar = VDBar.new(VDUI.STAMINA, 160.0, 8.0)
	add_child(health_bar)
	add_child(stamina_bar)
	health_bar.set_value(82)
	stamina_bar.set_value(64)
	effects = HBoxContainer.new()
	effects.add_theme_constant_override(&"separation", 4)
	for id in [&"need_food", &"need_temperature"]:
		var t := TextureRect.new()
		t.texture = VDUI.icon(id)
		t.custom_minimum_size = Vector2(24, 24)
		t.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		t.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		t.mouse_filter = Control.MOUSE_FILTER_IGNORE
		effects.add_child(t)
	add_child(effects)
	top_buttons = HBoxContainer.new()
	top_buttons.add_theme_constant_override(&"separation", 10)
	for e in [[&"inventory", &"action_bag"], [&"build", &"action_build"], [&"map", &"action_map"], [&"book", &"action_recipes"], [&"settings", &"action_settings"]]:
		var b := VDRoundButton.new(VDUI.icon(e[1]), MENU_BUTTON)
		b.name = "Top_%s" % e[0]
		var id: StringName = e[0]
		b.pressed.connect(func() -> void: open_menu.emit(id))
		top_buttons.add_child(b)
	add_child(top_buttons)
	hotbar = HBoxContainer.new()
	hotbar.add_theme_constant_override(&"separation", 6)
	for i in SLOTS:
		var s := VDSlot.new(VDUI.SLOT)
		s.index = i
		s.placeholder = VDUI.icon(&"action_put")
		s.tapped.connect(_on_slot)
		s.long_pressed.connect(func(_s: VDSlot) -> void: open_menu.emit(&"inventory"))
		hotbar.add_child(s)
		slots.append(s)
	add_child(hotbar)
	use_button = VDRoundButton.new(null, VDUI.MAIN_BUTTON)
	use_button.icon_scale = 0.66
	use_button.pressed.connect(func() -> void: use_item.emit(active_slot, items[active_slot] if active_slot >= 0 else {}))
	add_child(use_button)
	pickup_button = VDRoundButton.new(VDUI.icon(&"action_take"), VDUI.SMALL_BUTTON)
	pickup_button.badge = "2"
	pickup_button.pressed.connect(func() -> void: pick_up.emit())
	add_child(pickup_button)
	interact_button = VDRoundButton.new(VDUI.icon(&"action_sit"), VDUI.SMALL_BUTTON + 6.0)
	interact_button.pulse = true
	interact_button.pressed.connect(func() -> void: interact.emit())
	add_child(interact_button)
	dodge_button = VDRoundButton.new(VDUI.icon(&"action_evade"), VDUI.SMALL_BUTTON)
	dodge_button.pressed.connect(func() -> void: dodge.emit())
	add_child(dodge_button)
	block_button = VDRoundButton.new(VDUI.icon(&"action_block"), VDUI.SMALL_BUTTON)
	block_button.pressed.connect(func() -> void: block.emit(true))
	block_button.released.connect(func() -> void: block.emit(false))
	add_child(block_button)
	_toast_box = VBoxContainer.new()
	_toast_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_toast_box.alignment = BoxContainer.ALIGNMENT_END
	add_child(_toast_box)


func set_custom(d: Variant) -> void:
	_custom = VDHudLayout.normalize(d)
	if is_inside_tree() and heart:
		_layout()


func custom() -> Dictionary:
	return _custom.duplicate(true)


## Screen rectangle of an element (VDHudLayout.ELEMENTS), for the editor and the tutorial.
func element_rect(id: StringName) -> Rect2:
	return _rects.get(id, Rect2())


## Default places first, then the player's scale, mirror and offsets; always inside the safe area.
func _layout() -> void:
	var vs := get_viewport_rect().size
	_margins = VDUI.safe_margins(get_viewport())
	var l := _margins.position.x
	var t := _margins.position.y
	var r := vs.x - _margins.size.x
	var b := vs.y - _margins.size.y
	var g: float = _custom.scale
	_rects.clear()
	top_buttons.size = top_buttons.get_combined_minimum_size()
	hotbar.size = hotbar.get_combined_minimum_size()
	# id, base rectangle, anchor (the point that stays when the size changes), [[control, position in the rectangle]]
	_place(&"status", Rect2(l, t, 270, 70), Vector2(0, 0), [[heart, Vector2.ZERO], [health_bar, Vector2(78, 14)],
		[stamina_bar, Vector2(78, 31)], [effects, Vector2(78, 44)]])
	_place(&"menu", Rect2(Vector2(r - top_buttons.size.x, t), top_buttons.size), Vector2(1, 0), [[top_buttons, Vector2.ZERO]])
	_place(&"hotbar", Rect2(Vector2((vs.x - hotbar.size.x) * 0.5, b - hotbar.size.y), hotbar.size), Vector2(0.5, 1), [[hotbar, Vector2.ZERO]])
	# right-thumb cluster: an arc around the main button, scaled as a whole about the corner
	var left_hand: bool = _custom.lefty
	var main_c := Vector2(r - (VDUI.MAIN_BUTTON * 0.5 + 8) * g, b - (VDUI.MAIN_BUTTON * 0.5 + 8) * g)
	for e: Array in [[&"use", use_button, 0.0, 0.0], [&"dodge", dodge_button, 200.0, 98.0], [&"block", block_button, 238.0, 100.0],
			[&"pickup", pickup_button, 276.0, 100.0], [&"interact", interact_button, 254.0, 175.0]]:
		var btn: VDRoundButton = e[1]
		var a := deg_to_rad(float(e[2]))
		var c := main_c + Vector2(cos(a), sin(a)) * float(e[3]) * g
		if left_hand:
			c.x = l + r - c.x
		_place(e[0], Rect2(c - btn.size * 0.5, btn.size), Vector2(0.5, 0.5), [[btn, Vector2.ZERO]])
	# the stick: its zone is wide (the thumb may land anywhere), the element is the drawn base
	var rad := VDJoystick.RADIUS + 12.0
	var home := Vector2(l + 96 * g, b - 92 * g)
	if left_hand:
		home.x = l + r - home.x
	_place(&"stick", Rect2(home - Vector2(rad, rad), Vector2(rad, rad) * 2.0), Vector2(0.5, 0.5), [])
	var sr: Rect2 = _rects[&"stick"]
	joystick.radius = VDJoystick.RADIUS * sr.size.x / (rad * 2.0)
	var on_left := sr.get_center().x < vs.x * 0.5
	var zone := Rect2(0 if on_left else vs.x * 0.64, vs.y * 0.35, vs.x * 0.36, vs.y * 0.65).merge(sr)
	joystick.position = zone.position
	joystick.size = zone.size
	joystick.rest = sr.get_center() - zone.position
	joystick._stop()
	var menu: Rect2 = _rects[&"menu"]
	_toast_box.position = Vector2(clampf(menu.end.x, l + 380, r) - 380, menu.end.y + 12 if menu.position.y < vs.y * 0.4 else t + 60)
	_toast_box.size = Vector2(380, 200)
	for c: CanvasItem in [heart, health_bar, stamina_bar, effects, top_buttons, hotbar, use_button, dodge_button, block_button,
			pickup_button, interact_button, joystick]:
		c.modulate.a = _custom.opacity


func _place(id: StringName, base: Rect2, anchor: Vector2, parts: Array) -> void:
	var vs := get_viewport_rect().size
	var it := VDHudLayout.item(_custom, id)
	var k := float(_custom.scale) * float(it.s)
	var pin := base.position + base.size * anchor
	var out := Rect2(pin - base.size * k * anchor + Vector2(it.dx, it.dy) * vs, base.size * k)
	var lo := _margins.position
	var hi := vs - _margins.size - out.size
	out.position = Vector2(clampf(out.position.x, lo.x, maxf(lo.x, hi.x)), clampf(out.position.y, lo.y, maxf(lo.y, hi.y)))
	_rects[id] = out
	for p: Array in parts:
		var c: Control = p[0]
		c.scale = Vector2(k, k)
		c.position = out.position + (p[1] as Vector2) * k


func refresh() -> void:
	for i in SLOTS:
		var it: Dictionary = items[i] if i < items.size() else {}
		var d := it.duplicate()
		if not d.is_empty():
			d.icon = VDUI.icon(StringName(d.id))
		slots[i].set_item(d)
		slots[i].selected = i == active_slot and not d.is_empty()
		slots[i].queue_redraw()
	var cur: Dictionary = items[active_slot] if active_slot >= 0 and active_slot < items.size() else {}
	use_button.icon = VDUI.icon(StringName(cur.id)) if not cur.is_empty() else VDUI.icon(&"station_hand")
	use_button.queue_redraw()


func _on_slot(s: VDSlot) -> void:
	if s.item.is_empty():
		open_menu.emit(&"inventory")
		return
	active_slot = -1 if active_slot == s.index else s.index   # second tap puts the item away
	refresh()
	slot_changed.emit(active_slot)


## Compact mode (building): only the stick, the heart and the bars stay; the rest makes room
## for the mode's own controls.
func set_compact(on: bool) -> void:
	for c in [hotbar, use_button, pickup_button, dodge_button, block_button, top_buttons, effects]:
		(c as CanvasItem).visible = not on
	if on:
		interact_button.visible = false


## Short notification (pick-ups, results). Fades out by itself; identical ones merge.
func toast(text: String, icon_id: StringName = &"") -> void:
	var row := HBoxContainer.new()
	row.add_theme_constant_override(&"separation", 8)
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var pc := PanelContainer.new()
	pc.add_theme_stylebox_override(&"panel", VDUI.box(VDUI.GLASS_HI, 18, VDUI.RIM))
	pc.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var h := HBoxContainer.new()
	h.add_theme_constant_override(&"separation", 8)
	if icon_id != &"":
		var tr := TextureRect.new()
		tr.texture = VDUI.icon(icon_id)
		tr.custom_minimum_size = Vector2(28, 28)
		tr.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		tr.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		h.add_child(tr)
	var l := VDUI.label(text, 16)
	if text.length() > 30:
		l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		l.custom_minimum_size.x = 300
	h.add_child(l)
	pc.add_child(h)
	row.alignment = BoxContainer.ALIGNMENT_END
	row.add_child(pc)
	_toast_box.add_child(row)
	row.modulate.a = 0.0
	var tw := create_tween()
	tw.tween_property(row, "modulate:a", 1.0, 0.18)
	tw.tween_interval(1.8)
	tw.tween_property(row, "modulate:a", 0.0, 0.4)
	tw.tween_callback(row.queue_free)


## Screen rectangles the tutorial can point at.
func target_rect(id: StringName) -> Rect2:
	match id:
		&"heart":
			return heart.get_global_rect()
		&"inventory", &"build", &"map", &"book", &"settings":
			return (top_buttons.get_node("Top_%s" % id) as Control).get_global_rect()
	return element_rect(id)
