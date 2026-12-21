class_name VDBuild
extends Control
## Building mode prototype (continuous): the world stays visible and the hero keeps walking with
## the left stick. A transparent preview of the selected piece stands in front of the hero on a
## 0.5 m grid (green: can be placed, red: blocked). Right thumb: confirm (stays in the mode with
## the same piece), rotate 90°, exit. Bottom: categories and piece cards with an image, cost and
## requirements (a locked card shows what is missing). Demo data; nothing is consumed for real.

signal closed

const CATEGORIES := [[&"storage", "Хранение", &"piece_chest"], [&"light", "Свет и огонь", &"piece_lantern"], [&"fence", "Ограды", &"piece_fence"], [&"station", "Станции", &"piece_bench"]]
const PIECES := [
	{"id": &"crate", "cat": &"storage", "name": "Ящик", "icon": &"piece_chest", "cost": [[&"board", 4]]},
	{"id": &"barrel", "cat": &"storage", "name": "Бочка", "icon": &"piece_chest", "cost": [[&"board", 6], [&"fiber", 2]]},
	{"id": &"woodpile", "cat": &"storage", "name": "Поленница", "icon": &"wood", "cost": [[&"wood", 10]]},
	{"id": &"lantern", "cat": &"light", "name": "Фонарь", "icon": &"piece_lantern", "cost": [[&"board", 2], [&"resin", 2], [&"quartz", 1]]},
	{"id": &"campfire", "cat": &"light", "name": "Костёр", "icon": &"piece_fire", "cost": [[&"stone", 8], [&"wood", 4]]},
	{"id": &"fence", "cat": &"fence", "name": "Забор", "icon": &"piece_fence", "cost": [[&"board", 3]]},
	{"id": &"forge", "cat": &"station", "name": "Кузница", "icon": &"piece_bench", "cost": [[&"stone", 40], [&"ore_iron", 6]],
		"locked": "Строительство 5 · Кузнечное дело 2"},
]
const STOCK := {&"board": 12, &"fiber": 9, &"resin": 4, &"quartz": 2, &"stone": 31, &"wood": 46, &"ore_iron": 3}

var allows_movement := true
var app: Node
var category: StringName = &"storage"
var piece: Dictionary = PIECES[0]
var yaw := 0.0
var placed: Array[Node3D] = []
var _ghost: MeshInstance3D
var _ghost_mat: StandardMaterial3D
var _valid := true
var _cards: HBoxContainer
var _chips: HBoxContainer
var _confirm: VDRoundButton
var _rotate: VDRoundButton
var _exit: VDRoundButton
var _hint: Label
var _strip: PanelContainer
var _mesh_cache := {}


func setup(p_app: Node) -> void:
	app = p_app


func _ready() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_strip = PanelContainer.new()
	_strip.add_theme_stylebox_override(&"panel", VDUI.box(VDUI.GLASS, 18, VDUI.RIM))
	add_child(_strip)
	var v := VDMenu.vbox(6)
	_strip.add_child(v)
	_chips = VDMenu.hbox(4)
	v.add_child(_chips)
	for c in CATEGORIES:
		var b := VDUI.chip(c[1], c[0] == category, 14)
		var cid: StringName = c[0]
		b.pressed.connect(func() -> void: _set_category(cid))
		_chips.add_child(b)
	_cards = VDMenu.hbox(8)
	v.add_child(_cards)
	_confirm = VDRoundButton.new(VDUI.icon(&"action_confirm"), VDUI.MAIN_BUTTON)
	_confirm.pressed.connect(_place)
	_rotate = VDRoundButton.new(VDUI.icon(&"action_rotate"), VDUI.SMALL_BUTTON)
	_rotate.pressed.connect(func() -> void: yaw = fmod(yaw + PI * 0.5, TAU))
	_exit = VDRoundButton.new(VDUI.icon(&"action_close"), VDUI.SMALL_BUTTON)
	_exit.pressed.connect(func() -> void: closed.emit())
	for b in [_confirm, _rotate, _exit]:
		add_child(b)
	_hint = VDUI.label("", 14, VDUI.TEXT)
	_hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	add_child(_hint)
	_ghost_mat = StandardMaterial3D.new()
	_ghost_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_ghost_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_ghost_mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	_ghost_mat.no_depth_test = false
	_ghost_mat.render_priority = 1
	_ghost = MeshInstance3D.new()
	_ghost.material_override = _ghost_mat
	_ghost.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	if app:
		app.location.add_child(_ghost)
	_set_category(category)
	get_viewport().size_changed.connect(_layout)
	_layout()


func _exit_tree() -> void:
	if is_instance_valid(_ghost):
		_ghost.queue_free()


func _layout() -> void:
	var vs := get_viewport_rect().size
	var m := VDUI.safe_margins(get_viewport())
	var r := vs.x - m.size.x
	var b := vs.y - m.size.y
	_strip.size = _strip.get_combined_minimum_size()
	_strip.position = Vector2((vs.x - _strip.size.x) * 0.5, b - _strip.size.y)
	var c := Vector2(r - VDUI.MAIN_BUTTON * 0.5 - 8, b - VDUI.MAIN_BUTTON * 0.5 - 8)
	_confirm.position = c - _confirm.size * 0.5
	_rotate.position = c + Vector2(cos(deg_to_rad(215.0)), sin(deg_to_rad(215.0))) * 100 - _rotate.size * 0.5
	_exit.position = c + Vector2(cos(deg_to_rad(265.0)), sin(deg_to_rad(265.0))) * 104 - _exit.size * 0.5
	_hint.size = Vector2(420, 24)
	_hint.position = Vector2((vs.x - 420) * 0.5, _strip.position.y - 34)


func _set_category(id: StringName) -> void:
	category = id
	for i in _chips.get_child_count():
		(_chips.get_child(i) as Button).button_pressed = CATEGORIES[i][0] == id
	for c in _cards.get_children():
		c.queue_free()
	var first := {}
	for p: Dictionary in PIECES:
		if p.cat != id:
			continue
		if first.is_empty():
			first = p
		_cards.add_child(_card(p))
	if not first.is_empty() and piece.cat != id:
		_select(first)
	else:
		_select(piece)
	_layout.call_deferred()


func _card(p: Dictionary) -> Control:
	var btn := Button.new()
	btn.focus_mode = Control.FOCUS_NONE
	btn.custom_minimum_size = Vector2(132, 96)
	btn.toggle_mode = true
	btn.button_pressed = p == piece
	var on := VDUI.box(Color(VDUI.ACCENT, 0.26), 14, VDUI.ACCENT_HI, 2)
	btn.add_theme_stylebox_override(&"normal", VDUI.box(Color(1, 1, 1, 0.05), 14, VDUI.RIM))
	btn.add_theme_stylebox_override(&"hover", VDUI.box(Color(1, 1, 1, 0.09), 14, VDUI.RIM_HI))
	btn.add_theme_stylebox_override(&"pressed", on)
	btn.add_theme_stylebox_override(&"hover_pressed", on)
	btn.add_theme_stylebox_override(&"focus", StyleBoxEmpty.new())
	var v := VDMenu.vbox(2)
	VDMenu.fill(v)
	v.mouse_filter = Control.MOUSE_FILTER_IGNORE
	v.offset_left = 6
	v.offset_right = -6
	v.offset_top = 4
	var top := VDMenu.hbox(4)
	top.mouse_filter = Control.MOUSE_FILTER_IGNORE
	top.add_child(VDMenu.icon_rect(p.icon, 40))
	var nm := VDUI.label(p.name, 13, VDUI.TEXT if not p.has("locked") else VDUI.TEXT_MUTE, true)
	nm.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	nm.custom_minimum_size.x = 76
	top.add_child(nm)
	v.add_child(top)
	if p.has("locked"):
		var lk := VDMenu.hbox(4)
		lk.mouse_filter = Control.MOUSE_FILTER_IGNORE
		lk.add_child(VDMenu.icon_rect(&"action_lock", 16))
		var l := VDUI.label(p.locked, 11, VDUI.BAD)
		l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		l.custom_minimum_size.x = 84
		lk.add_child(l)
		v.add_child(lk)
	else:
		var cost := VDMenu.hbox(6)
		cost.mouse_filter = Control.MOUSE_FILTER_IGNORE
		for c in p.cost:
			var h := VDMenu.hbox(1)
			h.mouse_filter = Control.MOUSE_FILTER_IGNORE
			h.add_child(VDMenu.icon_rect(c[0], 20))
			var enough: bool = int(STOCK.get(c[0], 0)) >= int(c[1])
			h.add_child(VDUI.label(str(c[1]), 12, VDUI.TEXT_DIM if enough else VDUI.BAD))
			cost.add_child(h)
		v.add_child(cost)
	btn.add_child(v)
	btn.pressed.connect(func() -> void: _select(p))
	return btn


func _select(p: Dictionary) -> void:
	piece = p
	var i := 0
	for q: Dictionary in PIECES:
		if q.cat == category:
			if i < _cards.get_child_count():
				(_cards.get_child(i) as Button).button_pressed = q == p
			i += 1
	_ghost.mesh = _mesh_for(p.id)


func _mesh_for(id: StringName) -> Mesh:
	var style: StringName = app.style if app else &"A"
	var key := "%s|%s" % [id, style]
	if not _mesh_cache.has(key):
		var parts := VDBuildings.get_parts(id, style, 1)
		_mesh_cache[key] = VDBuildings.meshes(parts, style).mesh
	return _mesh_cache[key]


func _process(_delta: float) -> void:
	if app == null or not is_instance_valid(app.location.hero):
		return
	var hero: Node3D = app.location.hero
	var f := Vector3(sin(hero.rotation.y), 0, cos(hero.rotation.y))
	var p := hero.position + f * 2.6
	p.x = snappedf(p.x, 0.5)
	p.z = snappedf(p.z, 0.5)
	p.y = VDLocation.height(p.x, p.z)
	_ghost.position = p
	_ghost.rotation.y = yaw
	_valid = not piece.has("locked") and app._walkable(p.x, p.z) and _affordable()
	for n in placed:
		if n.position.distance_to(p) < 1.1:
			_valid = false
	var t := Time.get_ticks_msec() * 0.004
	_ghost_mat.albedo_color = (Color(0.55, 1.0, 0.72) if _valid else Color(1.0, 0.38, 0.34)) * Color(1, 1, 1, 0.55 + 0.1 * sin(t))
	_confirm.dimmed = not _valid
	_hint.text = "Требуется: %s" % piece.locked if piece.has("locked") else ("" if _valid else "Здесь нельзя поставить")


func _affordable() -> bool:
	for c in piece.get("cost", []):
		if int(STOCK.get(c[0], 0)) < int(c[1]):
			return false
	return true


func _place() -> void:
	if not _valid or app == null:
		return
	var mi := MeshInstance3D.new()
	mi.mesh = _ghost.mesh
	mi.transform = _ghost.transform
	app.location.content.add_child(mi)
	placed.append(mi)
	mi.scale = Vector3(1, 0.2, 1)
	var tw := mi.create_tween()
	tw.tween_property(mi, "scale", Vector3.ONE, 0.25).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	app.location.hero.do_action(&"build")
	var parts := PackedStringArray()
	for c in piece.cost:
		parts.append("−%d %s" % [c[1], ILIcons.name_of(c[0])])
	if app.hud:
		app.hud.toast(", ".join(parts), piece.icon)
