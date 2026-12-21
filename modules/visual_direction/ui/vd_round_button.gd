class_name VDRoundButton
extends Control
## Round glass action button for thumbs: icon, optional badge, active ring, hold / cooldown arc,
## attention pulse. Works with multi-touch (screen touch events) and the mouse.

signal pressed
signal released
signal long_pressed

@export var icon: Texture2D
@export var diameter := 54.0
@export var icon_scale := 0.62
@export var badge := ""
@export var active := false
@export var dimmed := false
@export var pulse := false
@export var tint := Color.WHITE
var progress := -1.0          ## 0..1 draws an arc (hold, cooldown); < 0 hides it
var accent := VDUI.ACCENT_HI
var _down := false
var _down_t := 0.0
var _touch := -1
var _t := 0.0


func _init(p_icon: Texture2D = null, p_diameter := 54.0) -> void:
	icon = p_icon
	diameter = p_diameter
	custom_minimum_size = Vector2(p_diameter, p_diameter)
	size = custom_minimum_size
	mouse_filter = Control.MOUSE_FILTER_STOP


func _process(delta: float) -> void:
	_t += delta
	if _down:
		_down_t += delta
		if _down_t > 0.5 and _down_t - delta <= 0.5:
			long_pressed.emit()
	if pulse or _down:
		queue_redraw()


func _has_point(p: Vector2) -> bool:
	return p.distance_to(size * 0.5) <= diameter * 0.5 + 8.0


func _gui_input(e: InputEvent) -> void:
	if e is InputEventScreenTouch:
		if e.pressed and _touch < 0:
			_touch = e.index
			_press()
		elif not e.pressed and e.index == _touch:
			_touch = -1
			_release()
		accept_event()
	elif e is InputEventMouseButton and e.button_index == MOUSE_BUTTON_LEFT and not DisplayServer.is_touchscreen_available():
		if e.pressed:
			_press()
		else:
			_release()
		accept_event()


func _press() -> void:
	_down = true
	_down_t = 0.0
	pressed.emit()
	queue_redraw()


func _release() -> void:
	if _down:
		_down = false
		released.emit()
		queue_redraw()


func _draw() -> void:
	var c := size * 0.5
	var r := diameter * 0.5
	var s := 0.94 if _down else 1.0
	if pulse:
		var k := 0.5 + 0.5 * sin(_t * 4.0)
		draw_circle(c, r * (1.08 + 0.08 * k), Color(accent, 0.22 * (1.0 - k)))
	draw_circle(c + Vector2(0, 2), r * s, Color(0, 0, 0, 0.25))
	draw_circle(c, r * s, VDUI.GLASS_HI if _down else VDUI.GLASS)
	draw_arc(c, r * s - 0.5, 0, TAU, 48, VDUI.ACCENT_HI if active else VDUI.RIM_HI if _down else VDUI.RIM, 2.0 if active else 1.2, true)
	if active:
		draw_arc(c, r * s + 3.0, 0, TAU, 48, Color(VDUI.ACCENT, 0.45), 2.0, true)
	if icon:
		var isz := diameter * icon_scale * s
		var col := tint
		if dimmed:
			col = Color(1, 1, 1, 0.35)
		draw_texture_rect(icon, Rect2(c - Vector2(isz, isz) * 0.5, Vector2(isz, isz)), false, col)
	if progress >= 0.0:
		draw_arc(c, r * s - 3.0, -PI * 0.5, -PI * 0.5 + TAU * clampf(progress, 0.0, 1.0), 48, VDUI.ACCENT_HI, 3.0, true)
	if badge != "":
		var f := VDUI.font(true)
		var bs := f.get_string_size(badge, HORIZONTAL_ALIGNMENT_LEFT, -1, 13)
		var bc := c + Vector2(r * 0.68, -r * 0.68)
		var bw := maxf(bs.x + 10.0, 20.0)
		draw_style_box(VDUI.box(VDUI.ACCENT.darkened(0.2), 10, VDUI.ACCENT_HI), Rect2(bc - Vector2(bw * 0.5, 10), Vector2(bw, 20)))
		draw_string(f, bc + Vector2(-bs.x * 0.5, 5), badge, HORIZONTAL_ALIGNMENT_LEFT, -1, 13, VDUI.TEXT)
