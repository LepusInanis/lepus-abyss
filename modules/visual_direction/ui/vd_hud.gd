class_name VDHud
extends Control
## Compact mobile RPG HUD prototype (landscape, two thumbs).
##   left thumb : floating movement stick (bottom-left zone)
##   right thumb: big "use" button with the active item, pick-up, context action, dodge, block
##   top-left   : heart portrait (opens the character menu), health and stamina bars, effects
##   top-right  : inventory, building, encyclopedia, settings (icons only)
##   bottom     : quick bar of 8 slots with durability on the slots; tapping the active slot puts
##                the item away (empty hand), a long press opens the inventory to reassign it.
## No permanent text above the quick bar: names and exact values are in the item card.

signal open_menu(id: StringName)   ## inventory, build, book, settings, character
signal use_item(slot: int, item: Dictionary)
signal pick_up
signal interact
signal dodge
signal block(active: bool)
signal slot_changed(slot: int)

const SLOTS := 8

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
	for e in [[&"inventory", &"action_bag"], [&"build", &"action_build"], [&"book", &"action_recipes"], [&"settings", &"action_settings"]]:
		var b := VDRoundButton.new(VDUI.icon(e[1]), 48.0)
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


func _layout() -> void:
	var vs := get_viewport_rect().size
	_margins = VDUI.safe_margins(get_viewport())
	var l := _margins.position.x
	var t := _margins.position.y
	var r := vs.x - _margins.size.x
	var b := vs.y - _margins.size.y
	heart.position = Vector2(l, t)
	health_bar.position = Vector2(l + 78, t + 14)
	stamina_bar.position = Vector2(l + 78, t + 31)
	effects.position = Vector2(l + 78, t + 44)
	top_buttons.size = top_buttons.get_combined_minimum_size()
	top_buttons.position = Vector2(r - top_buttons.size.x, t)
	joystick.position = Vector2(0, vs.y * 0.35)
	joystick.size = Vector2(vs.x * 0.36, vs.y * 0.65)
	joystick.rest = Vector2(l + 96, joystick.size.y - (vs.y - b) - 92)
	joystick._stop()
	hotbar.size = hotbar.get_combined_minimum_size()
	hotbar.position = Vector2((vs.x - hotbar.size.x) * 0.5, b - hotbar.size.y)
	var main_c := Vector2(r - VDUI.MAIN_BUTTON * 0.5 - 8, b - VDUI.MAIN_BUTTON * 0.5 - 8)
	use_button.position = main_c - use_button.size * 0.5
	# right-thumb arc around the main button (from left to top)
	var arc := [[dodge_button, 200.0, 98.0], [block_button, 238.0, 100.0], [pickup_button, 276.0, 100.0]]
	for e in arc:
		var btn: VDRoundButton = e[0]
		var a := deg_to_rad(float(e[1]))
		btn.position = main_c + Vector2(cos(a), sin(a)) * float(e[2]) - btn.size * 0.5
	interact_button.position = main_c + Vector2(-48, -168) - interact_button.size * 0.5
	_toast_box.position = Vector2(r - 380, t + 60)
	_toast_box.size = Vector2(380, 200)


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
		&"stick":
			return Rect2(joystick.global_position + joystick.rest - Vector2(76, 76), Vector2(152, 152))
		&"use":
			return use_button.get_global_rect()
		&"pickup":
			return pickup_button.get_global_rect()
		&"interact":
			return interact_button.get_global_rect()
		&"hotbar":
			return hotbar.get_global_rect()
		&"heart":
			return heart.get_global_rect()
		&"inventory":
			return top_buttons.get_child(0).get_global_rect()
		&"build":
			return top_buttons.get_child(1).get_global_rect()
	return Rect2()
