class_name VDTutorial
extends Control
## Interactive tutorial prototype. One current instruction at a time: a compact card (icon, one
## short line, progress dots), a soft dim with clear holes around the target AND the hero (the hero
## and the object are never covered), a bouncing arrow to the target. When the step is done the
## dim lifts, the card shows a check mark and the player sees the result for a moment before the
## next hint fades in. The world stays playable (allows_movement).
##
## Steps are data: {text, icon, target (HUD id from VDHud.target_rect or a world place), done}.

signal closed

const SHADER := "res://modules/visual_direction/shaders/vd_spotlight.gdshader"
const RESULT_TIME := 1.4   ## seconds the result stays visible before the next hint

var allows_movement := true
var full_hud := true      ## the whole HUD stays usable (the steps point at it)
var app: Node
var steps: Array = []
var step := -1
var _dim: ColorRect
var _dim_mat: ShaderMaterial
var _card: PanelContainer
var _icon: TextureRect
var _text: Label
var _dots: Control
var _check: Control
var _arrow: Control
var _state := &"idle"    ## show, wait, done
var _t := 0.0
var _start_pos := Vector3.ZERO
var _dim_alpha := 0.0
var _check_k := 0.0


func setup(p_app: Node) -> void:
	app = p_app


func _ready() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_dim = ColorRect.new()
	_dim.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_dim_mat = ShaderMaterial.new()
	_dim_mat.shader = load(SHADER)
	_dim.material = _dim_mat
	add_child(_dim)
	_arrow = Control.new()
	_arrow.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_arrow.draw.connect(_draw_arrow)
	add_child(_arrow)
	_card = PanelContainer.new()
	_card.add_theme_stylebox_override(&"panel", VDUI.box(VDUI.GLASS_HI, 22, Color(VDUI.ACCENT_HI, 0.55), 1))
	_card.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_card)
	var h := VDMenu.hbox(12)
	_card.add_child(h)
	_icon = VDMenu.icon_rect(&"action_info", 36)
	h.add_child(_icon)
	var v := VDMenu.vbox(4)
	h.add_child(v)
	_text = VDUI.label("", 17, VDUI.TEXT, true)
	v.add_child(_text)
	_dots = Control.new()
	_dots.custom_minimum_size = Vector2(120, 8)
	_dots.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_dots.draw.connect(_draw_dots)
	v.add_child(_dots)
	_check = Control.new()
	_check.custom_minimum_size = Vector2(36, 36)
	_check.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_check.draw.connect(_draw_check)
	h.add_child(_check)
	var skip := VDRoundButton.new(VDUI.icon(&"action_close"), 40.0)
	skip.pressed.connect(func() -> void: closed.emit())
	h.add_child(skip)
	_card.modulate.a = 0.0
	if steps.is_empty():
		steps = default_steps()
	_next()


## Demo course: move, walk to the campfire, sit, pick a tool from the quick bar.
func default_steps() -> Array:
	return [
		{"text": "Ведите пальцем по джойстику", "icon": &"action_map", "target": &"stick",
			"done": func() -> bool: return _hero_pos().distance_to(_start_pos) > 2.0},
		{"text": "Подойдите к костру", "icon": &"piece_fire", "target": &"place:campfire",
			"done": func() -> bool: return app._context == &"campfire"},
		{"text": "Сядьте отдохнуть", "icon": &"action_sit", "target": &"interact",
			"done": func() -> bool: return app.location.hero.action == &"sit" or app.location.hero.action == &"rest"},
		{"text": "Возьмите кирку", "icon": &"tool_pick_1", "target": &"slot:1",
			"done": func() -> bool: return app.hud.active_slot == 1},
	]


func _hero_pos() -> Vector3:
	return app.location.hero.position if app else Vector3.ZERO


func _next() -> void:
	step += 1
	if step >= steps.size():
		_text.text = "Обучение пройдено"
		_icon.texture = VDUI.icon(&"action_confirm")
		_state = &"finished"
		_t = 0.0
		return
	var s: Dictionary = steps[step]
	_text.text = s.text
	_icon.texture = VDUI.icon(s.icon)
	_start_pos = _hero_pos()
	_check_k = 0.0
	_state = &"show"
	_t = 0.0
	_dots.queue_redraw()


func _process(delta: float) -> void:
	_t += delta
	var vs := get_viewport_rect().size
	_dim.position = Vector2(-64, -64)
	_dim.size = vs + Vector2(128, 128)
	_dim_mat.set_shader_parameter(&"rect_size", _dim.size)
	match _state:
		&"show":
			_card.modulate.a = minf(1.0, _card.modulate.a + delta * 4.0)
			_dim_alpha = minf(1.0, _dim_alpha + delta * 2.0)
			if _t > 0.35:
				_state = &"wait"
		&"wait":
			_dim_alpha = minf(1.0, _dim_alpha + delta * 2.0)
			var s: Dictionary = steps[step]
			if app and (s.done as Callable).call():
				_state = &"done"
				_t = 0.0
		&"done":
			_dim_alpha = maxf(0.0, _dim_alpha - delta * 4.0)   # lift the dim: the result is visible
			_check_k = minf(1.0, _check_k + delta * 3.0)
			_check.queue_redraw()
			if _t > RESULT_TIME * 0.8:
				_card.modulate.a = maxf(0.0, _card.modulate.a - delta * 5.0)
			if _t > RESULT_TIME:
				_next()
		&"finished":
			_dim_alpha = maxf(0.0, _dim_alpha - delta * 4.0)
			_card.modulate.a = minf(1.0, _card.modulate.a + delta * 4.0)
			if _t > 2.2:
				closed.emit()
	_dim_mat.set_shader_parameter(&"alpha", 0.42 * _dim_alpha)
	_layout(vs)
	_arrow.queue_redraw()


## Target rectangle in canvas coordinates.
func _target() -> Rect2:
	if app == null or step < 0 or step >= steps.size():
		return Rect2()
	var id := String(steps[step].target)
	if id.begins_with("place:"):
		var pl: Array = VDLocation.PLACES[StringName(id.substr(6))]
		var p := Vector3(pl[0].x, VDLocation.height(pl[0].x, pl[0].y) + 0.4, pl[0].y)
		var cam := get_viewport().get_camera_3d()
		if cam == null or cam.is_position_behind(p):
			return Rect2()
		return Rect2(cam.unproject_position(p) - Vector2(56, 44), Vector2(112, 88))
	if id.begins_with("slot:"):
		return app.hud.slots[int(id.substr(5))].get_global_rect().grow(4)
	return app.hud.target_rect(StringName(id)).grow(6)


func _hero_rect() -> Rect2:
	var cam := get_viewport().get_camera_3d()
	if cam == null or app == null:
		return Rect2()
	var p: Vector3 = app.location.hero.global_position
	var a := cam.unproject_position(p)
	var b := cam.unproject_position(p + Vector3(0, 1.3, 0))
	var h := maxf(absf(a.y - b.y), 30.0)
	return Rect2(Vector2(a.x - h * 0.55, b.y - h * 0.25), Vector2(h * 1.1, h * 1.45))


func _layout(vs: Vector2) -> void:
	var tr := _target()
	var hr := _hero_rect()
	var off := Vector2(64, 64)   # the dim rect starts at -64, -64
	if tr.size != Vector2.ZERO:
		_dim_mat.set_shader_parameter(&"hole_a", Vector4(tr.get_center().x + off.x, tr.get_center().y + off.y, tr.size.x * 0.5, tr.size.y * 0.5))
	else:
		_dim_mat.set_shader_parameter(&"hole_a", Vector4(-9999, -9999, 0, 0))
	_dim_mat.set_shader_parameter(&"hole_b", Vector4(hr.get_center().x + off.x, hr.get_center().y + off.y, hr.size.x * 0.5 + 16, hr.size.y * 0.5 + 16))
	_dim_mat.set_shader_parameter(&"radius_b", minf(hr.size.x, hr.size.y) * 0.5 + 16)
	# the card: top centre (under the preview pill) unless the target is up there
	_card.size = _card.get_combined_minimum_size()
	var m := VDUI.safe_margins(get_viewport())
	var y := m.position.y + 58
	if tr.size != Vector2.ZERO and tr.position.y < y + _card.size.y + 20:
		y = vs.y * 0.62
	var x := (vs.x - _card.size.x) * 0.5
	var card_r := Rect2(Vector2(x, y), _card.size)
	if card_r.intersects(hr.grow(8)):   # never over the hero
		y = hr.position.y - _card.size.y - 18 if hr.position.y > vs.y * 0.5 else hr.end.y + 18
	_card.position = Vector2(x, y)
	_arrow.size = vs


func _draw_arrow() -> void:
	if _state != &"wait" and _state != &"show":
		return
	var tr := _target()
	if tr.size == Vector2.ZERO:
		return
	var from := _card.get_rect().get_center()
	var to := tr.get_center()
	var dir := (to - from).normalized()
	var bounce := sin(_t * 6.0) * 6.0
	var tip := to - dir * (minf(tr.size.x, tr.size.y) * 0.5 + 10.0 + bounce)
	var a := Color(VDUI.ACCENT_HI, _card.modulate.a)
	var side := Vector2(-dir.y, dir.x)
	_arrow.draw_colored_polygon(PackedVector2Array([tip, tip - dir * 22 + side * 12, tip - dir * 22 - side * 12]), a)
	_arrow.draw_line(tip - dir * 20, tip - dir * 52, a, 5.0, true)
	_arrow.draw_arc(tr.get_center(), maxf(tr.size.x, tr.size.y) * 0.5 + 6 + absf(bounce) * 0.5, 0, TAU, 64, Color(a, 0.6 * a.a), 2.0, true)


func _draw_dots() -> void:
	var n := steps.size()
	for i in n:
		var c := VDUI.ACCENT_HI if i < step else (VDUI.TEXT if i == step else Color(1, 1, 1, 0.2))
		_dots.draw_circle(Vector2(5 + i * 16, 4), 4.0 if i == step else 3.0, c)


func _draw_check() -> void:
	if _check_k <= 0.0:
		return
	var c := Vector2(18, 18)
	var r := 16.0 * minf(1.0, _check_k * 1.4)
	_check.draw_circle(c, r, Color(VDUI.GOOD, 0.9))
	var k := clampf(_check_k * 1.6 - 0.4, 0.0, 1.0)
	var p0 := c + Vector2(-7, 0)
	var p1 := c + Vector2(-2, 5)
	var p2 := c + Vector2(8, -6)
	if k > 0.0:
		_check.draw_line(p0, p0.lerp(p1, minf(1.0, k * 2.0)), Color.WHITE, 3.0, true)
	if k > 0.5:
		_check.draw_line(p1, p1.lerp(p2, (k - 0.5) * 2.0), Color.WHITE, 3.0, true)
