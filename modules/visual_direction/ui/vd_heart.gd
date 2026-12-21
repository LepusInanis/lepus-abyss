class_name VDHeart
extends Control
## Heart-shaped character button: the hero portrait clipped to a heart, a thin rim that shows
## health, and the overall level. Opens the character menu.

signal pressed

var portrait: Texture2D
var level := 12
var health := 1.0
var _t := 0.0


func _init(p_size := 66.0) -> void:
	custom_minimum_size = Vector2(p_size, p_size)
	mouse_filter = Control.MOUSE_FILTER_STOP


func _gui_input(e: InputEvent) -> void:
	if (e is InputEventScreenTouch and e.pressed) or (e is InputEventMouseButton and e.pressed and e.button_index == MOUSE_BUTTON_LEFT and not DisplayServer.is_touchscreen_available()):
		pressed.emit()
		accept_event()


func _process(delta: float) -> void:
	if health < 0.3:
		_t += delta
		queue_redraw()


func _draw() -> void:
	var c := size * 0.5 + Vector2(0, 2)
	var s := size.x * 0.98
	var outer := VDUI.heart_points(c, s * 1.06)
	var pts := VDUI.heart_points(c, s)
	draw_colored_polygon(VDUI.heart_points(c + Vector2(0, 2), s * 1.06), Color(0, 0, 0, 0.3))
	var rim := VDUI.HEALTH.lerp(Color.WHITE, 0.15)
	if health < 0.3:
		rim = rim.lerp(Color.WHITE, 0.5 + 0.5 * sin(_t * 8.0))
	draw_colored_polygon(outer, rim)
	if portrait:
		var uvs := PackedVector2Array()
		var box := Rect2(c - Vector2(s, s) * 0.5, Vector2(s, s))
		for p in pts:
			uvs.append(Vector2(0.5, 0.42) + (p - box.get_center()) / s * 0.82)
		var cols := PackedColorArray()
		cols.resize(pts.size())
		cols.fill(Color.WHITE)
		draw_colored_polygon(pts, Color("2a2433"))
		draw_polygon(pts, cols, uvs, portrait)
	else:
		draw_colored_polygon(pts, VDUI.PANEL_2)
	# health: the rim's lower part darkens with damage
	var f := VDUI.font(true)
	var lv := str(level)
	var w := f.get_string_size(lv, HORIZONTAL_ALIGNMENT_LEFT, -1, 13).x
	var bc := Vector2(size.x * 0.5, size.y - 4)
	draw_circle(bc, 11.0, VDUI.INK)
	draw_arc(bc, 11.0, 0, TAU, 24, VDUI.GOLD, 1.5, true)
	draw_string(f, bc + Vector2(-w * 0.5, 5), lv, HORIZONTAL_ALIGNMENT_LEFT, -1, 13, VDUI.GOLD)
