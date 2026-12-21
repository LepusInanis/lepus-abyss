class_name ILTutorial
extends Control
## Interactive tutorial step: dims the screen, cuts a spotlight around a target, pulses a ring
## on it and shows a callout with an arrow, title, text and step counter.
##
##   var tut := ILTutorial.new()
##   add_child(tut)                                  # full-rect overlay, put it on a CanvasLayer
##   tut.show_step(bag_button, "Сумка", "Нажмите, чтобы открыть инвентарь.", 1, 4)
##   tut.next_pressed.connect(...); tut.skipped.connect(...)
##
## The spotlight lets touches through (the player taps the real button); everything else is
## blocked while `block_outside` is true. `target` may be a Control, a Node3D (followed on
## screen through the active camera) or a Rect2 in viewport coordinates.

signal next_pressed
signal skipped
signal target_touched

@export var block_outside := true
@export var dim := 0.55
@export var show_next := true

var target: Variant = null
var _rect := Rect2()
var _panel: PanelContainer
var _title: Label
var _text: Label
var _step: Label
var _next: Button
var _skip: Button
var _t := 0.0


func _init() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	visible = false
	_panel = PanelContainer.new()
	var box := ILStyle.box(Color(ILStyle.BG_DEEP, 0.97), ILStyle.ACCENT, 2.0, ILStyle.RADIUS + 2.0, 14.0)
	box.shadow_color = Color(0, 0, 0, 0.5)
	box.shadow_size = ILStyle.ipx(12)
	_panel.add_theme_stylebox_override(&"panel", box)
	_panel.custom_minimum_size = Vector2(ILStyle.px(260), 0)
	add_child(_panel)
	var v := VBoxContainer.new()
	v.add_theme_constant_override(&"separation", ILStyle.ipx(6))
	_panel.add_child(v)
	var head := HBoxContainer.new()
	v.add_child(head)
	_title = Label.new()
	_title.label_settings = ILStyle.title_settings(ILStyle.FONT + 2, ILStyle.WHITE)
	_title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	head.add_child(_title)
	_step = Label.new()
	_step.add_theme_color_override(&"font_color", ILStyle.ACCENT_HI)
	_step.add_theme_font_size_override(&"font_size", ILStyle.ipx(ILStyle.FONT_SMALL))
	head.add_child(_step)
	_text = Label.new()
	_text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_text.custom_minimum_size = Vector2(ILStyle.px(240), 0)
	_text.add_theme_color_override(&"font_color", ILStyle.TEXT)
	v.add_child(_text)
	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_END
	row.add_theme_constant_override(&"separation", ILStyle.ipx(8))
	v.add_child(row)
	_skip = Button.new()
	_skip.text = "Пропустить"
	_skip.flat = true
	_skip.add_theme_color_override(&"font_color", ILStyle.TEXT_DIM)
	_skip.pressed.connect(func() -> void: hide(); skipped.emit())
	row.add_child(_skip)
	_next = Button.new()
	_next.text = "Далее"
	_next.custom_minimum_size = Vector2(ILStyle.px(96), ILStyle.px(ILStyle.TOUCH_MIN - 6))
	for st in [&"normal", &"hover", &"pressed"]:
		_next.add_theme_stylebox_override(st, ILStyle.button_box(st, &"primary"))
	_next.pressed.connect(func() -> void: next_pressed.emit())
	row.add_child(_next)


func show_step(p_target: Variant, title: String, text: String, step := 0, steps := 0) -> void:
	target = p_target
	_title.text = title
	_text.text = text
	_step.text = "%d / %d" % [step, steps] if steps > 0 else ""
	_next.visible = show_next
	_next.text = "Готово" if steps > 0 and step >= steps else "Далее"
	show()
	_t = 0.0
	set_process(true)
	_update_rect()
	_place_panel()


func _update_rect() -> void:
	var r := Rect2()
	if target is Control and is_instance_valid(target):
		r = (target as Control).get_global_rect()
	elif target is Node3D and is_instance_valid(target):
		var cam := get_viewport().get_camera_3d()
		if cam and not cam.is_position_behind((target as Node3D).global_position):
			var p := cam.unproject_position((target as Node3D).global_position)
			r = Rect2(p - Vector2.ONE * ILStyle.px(40), Vector2.ONE * ILStyle.px(80))
	elif target is Rect2:
		r = target
	_rect = Rect2(r.position - global_position, r.size).grow(ILStyle.px(8))


func _place_panel() -> void:
	_panel.reset_size()
	var ps := _panel.size
	var m := ILStyle.px(16)
	var p := Vector2(_rect.get_center().x - ps.x * 0.5, _rect.end.y + ILStyle.px(22))
	if _rect.size == Vector2.ZERO:
		p = (size - ps) * 0.5
	elif p.y + ps.y > size.y - m:
		p.y = _rect.position.y - ps.y - ILStyle.px(22)
	p.x = clampf(p.x, m, size.x - ps.x - m)
	p.y = clampf(p.y, m, size.y - ps.y - m)
	_panel.position = p


func _process(delta: float) -> void:
	_t += delta
	_update_rect()
	_place_panel()
	queue_redraw()


## Touches inside the spotlight go to the game; the rest is swallowed (or not).
func _has_point(p: Vector2) -> bool:
	if _rect.size != Vector2.ZERO and _rect.has_point(p):
		return false
	return block_outside


func _gui_input(e: InputEvent) -> void:
	if (e is InputEventMouseButton or e is InputEventScreenTouch) and e.pressed:
		accept_event()


func _input(e: InputEvent) -> void:
	if not visible:
		return
	if (e is InputEventMouseButton or e is InputEventScreenTouch) and e.pressed:
		var p: Vector2 = e.position - global_position
		if _rect.has_point(p):
			target_touched.emit()


func _draw() -> void:
	var full := Rect2(Vector2.ZERO, size)
	var col := Color(ILStyle.BG_DEEP, dim)
	if _rect.size == Vector2.ZERO:
		draw_rect(full, col)
		return
	var r := _rect
	# four rectangles around the spotlight
	draw_rect(Rect2(0, 0, size.x, r.position.y), col)
	draw_rect(Rect2(0, r.end.y, size.x, size.y - r.end.y), col)
	draw_rect(Rect2(0, r.position.y, r.position.x, r.size.y), col)
	draw_rect(Rect2(r.end.x, r.position.y, size.x - r.end.x, r.size.y), col)
	# pulsing frame
	var k := 0.5 + 0.5 * sin(_t * 4.0)
	var sb := StyleBoxFlat.new()
	sb.draw_center = false
	sb.anti_aliasing = true
	sb.set_corner_radius_all(ILStyle.ipx(ILStyle.RADIUS + 2))
	sb.border_color = Color(ILStyle.ACCENT_HI, 0.9)
	sb.set_border_width_all(ILStyle.ipx(3))
	draw_style_box(sb, r)
	sb.border_color = Color(ILStyle.ACCENT_HI, 0.45 * (1.0 - k))
	sb.set_border_width_all(ILStyle.ipx(2))
	draw_style_box(sb, r.grow(ILStyle.px(4 + 8 * k)))
	# arrow from the panel to the spotlight
	var pc := _panel.position + _panel.size * 0.5
	var below := _panel.position.y > r.end.y
	var tip := Vector2(clampf(pc.x, r.position.x + 12, r.end.x - 12), r.end.y + ILStyle.px(4) if below else r.position.y - ILStyle.px(4))
	tip.y += (ILStyle.px(6) * sin(_t * 5.0)) * (1.0 if below else -1.0)
	var base_y := _panel.position.y if below else _panel.position.y + _panel.size.y
	var w := ILStyle.px(12)
	var tri := PackedVector2Array([tip, Vector2(tip.x - w, base_y), Vector2(tip.x + w, base_y)])
	draw_colored_polygon(tri, ILStyle.ACCENT)
