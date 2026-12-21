class_name ILActionButton
extends Control
## Round touch button for actions (chop, attack, build...).
##
##   var b := ILActionButton.create(&"chop", "Рубить")
##   b.pressed.connect(...)                # tap
##   b.held.connect(func(t): ...)          # every frame while held (hold actions, bow draw)
##   b.set_cooldown(0.6)                   # 0..1 dark sweep, counts down by itself with cooldown_time
##   b.hold_progress = 0.4                 # outer ring, e.g. charging a shot
##
## The hit area is the circle grown by `touch_margin`, so thumbs that land slightly outside
## still hit. Works with mouse, touch and (when focused) Enter / Space / gamepad A.

signal pressed
signal released(held_for: float)
signal held(held_for: float)

@export var action: StringName = &"interact"
@export var label := ""
@export var diameter := ILStyle.ACTION_BUTTON
@export var primary := false          ## larger, accent ring (main attack / use button)
@export var touch_margin := 10.0
@export var badge := 0                ## small counter (arrows left, charges)
@export var highlight := false        ## tutorial pulse

var disabled := false: set = set_disabled
var cooldown := 0.0                   ## 0..1 remaining
var cooldown_time := 0.0              ## seconds for a full cooldown (0 = manual)
var hold_progress := 0.0
var _icon: Texture2D
var _down := false
var _down_t := 0.0
var _touch := -1


static func create(p_action: StringName, p_label := "", p_primary := false) -> ILActionButton:
	var b := ILActionButton.new()
	b.action = p_action
	b.label = p_label
	b.primary = p_primary
	return b


func _ready() -> void:
	focus_mode = Control.FOCUS_ALL
	mouse_filter = Control.MOUSE_FILTER_STOP
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	set_action(action)
	var d := ILStyle.px(diameter * (1.25 if primary else 1.0))
	custom_minimum_size = Vector2(d, d + (ILStyle.px(18) if label != "" else 0.0))
	set_process(true)


func set_action(a: StringName) -> void:
	action = a
	_icon = ILIcons.action(a)
	queue_redraw()


func set_disabled(v: bool) -> void:
	disabled = v
	queue_redraw()


func set_cooldown(v: float) -> void:
	cooldown = clampf(v, 0.0, 1.0)
	queue_redraw()


func _centre() -> Vector2:
	var d := minf(size.x, size.y - (ILStyle.px(18) if label != "" else 0.0))
	return Vector2(size.x * 0.5, d * 0.5)


func _radius() -> float:
	return minf(size.x, size.y - (ILStyle.px(18) if label != "" else 0.0)) * 0.5


func _has_point(p: Vector2) -> bool:
	return p.distance_to(_centre()) <= _radius() + ILStyle.px(touch_margin)


func _gui_input(e: InputEvent) -> void:
	if e is InputEventScreenTouch:
		var t := e as InputEventScreenTouch
		if t.pressed and _touch < 0:
			_touch = t.index
			_press()
		elif not t.pressed and t.index == _touch:
			_touch = -1
			_release()
		accept_event()
	elif e is InputEventMouseButton and (e as InputEventMouseButton).button_index == MOUSE_BUTTON_LEFT:
		if e.pressed:
			_press()
		else:
			_release()
		accept_event()
	elif e.is_action_pressed(&"ui_accept"):
		_press()
		accept_event()
	elif e.is_action_released(&"ui_accept"):
		_release()
		accept_event()


func _press() -> void:
	if disabled or _down:
		return
	_down = true
	_down_t = 0.0
	highlight = false
	pressed.emit()
	queue_redraw()


func _release() -> void:
	if not _down:
		return
	_down = false
	released.emit(_down_t)
	queue_redraw()


func _process(delta: float) -> void:
	if _down:
		_down_t += delta
		held.emit(_down_t)
	if cooldown > 0.0 and cooldown_time > 0.0:
		cooldown = maxf(0.0, cooldown - delta / cooldown_time)
	queue_redraw()


func _draw() -> void:
	var c := _centre()
	var r := _radius()
	var ring := ILStyle.ACCENT if primary else ILStyle.LINE_HI
	if highlight:
		var k := 0.5 + 0.5 * sin(Time.get_ticks_msec() * 0.008)
		draw_circle(c, r + ILStyle.px(4 + 6 * k), Color(ILStyle.ACCENT_HI, 0.35 * (1.0 - k)))
		ring = ILStyle.ACCENT_HI
	var press := 0.94 if _down else 1.0
	var rr := r * press
	draw_circle(c + Vector2(0, ILStyle.px(3)), rr, Color(0, 0, 0, 0.35))
	draw_circle(c, rr, ILStyle.INK)
	var body := ILStyle.ACCENT_DARK if _down else (ILStyle.PANEL_HI if primary else ILStyle.PANEL)
	draw_circle(c, rr - ILStyle.px(2), Color(body, 0.92))
	# soft top light
	draw_circle(c - Vector2(0, rr * 0.18), rr * 0.72, Color(1, 1, 1, 0.04))
	draw_arc(c, rr - ILStyle.px(3), 0, TAU, 48, ring, ILStyle.px(2.5 if primary else 2.0), true)
	if _icon:
		var s := rr * 1.12
		var tint := ILStyle.TEXT_MUTE if disabled else (ILStyle.ACCENT_HI if _down else ILStyle.WHITE)
		draw_texture_rect(_icon, Rect2(c - Vector2(s, s) * 0.5, Vector2(s, s)), false, tint)
	if cooldown > 0.0:
		var pts := PackedVector2Array([c])
		var n := 32
		for i in n + 1:
			var a := -PI * 0.5 + TAU * cooldown * float(i) / n
			pts.append(c + Vector2(cos(a), sin(a)) * (rr - ILStyle.px(2)))
		if pts.size() >= 3:
			draw_colored_polygon(pts, Color(ILStyle.INK, 0.6))
	if hold_progress > 0.0:
		draw_arc(c, rr + ILStyle.px(3), -PI * 0.5, -PI * 0.5 + TAU * clampf(hold_progress, 0.0, 1.0), 48, ILStyle.GOLD, ILStyle.px(4), true)
	if disabled:
		draw_circle(c, rr - ILStyle.px(2), Color(ILStyle.INK, 0.45))
	if badge > 0:
		var bc := c + Vector2(rr * 0.72, -rr * 0.72)
		var font := get_theme_default_font()
		var fs := ILStyle.ipx(12)
		draw_circle(bc, ILStyle.px(11), ILStyle.INK)
		draw_circle(bc, ILStyle.px(9), ILStyle.ACCENT)
		var t := str(badge)
		var tw := font.get_string_size(t, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x
		draw_string(font, bc + Vector2(-tw * 0.5, fs * 0.36), t, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, ILStyle.WHITE)
	if label != "":
		var font := get_theme_default_font()
		var fs := ILStyle.ipx(ILStyle.FONT_SMALL)
		var tw := font.get_string_size(label, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x
		var p := Vector2(c.x - tw * 0.5, size.y - ILStyle.px(3))
		draw_string_outline(font, p, label, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, ILStyle.ipx(4), ILStyle.INK)
		draw_string(font, p, label, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, ILStyle.TEXT if not disabled else ILStyle.TEXT_MUTE)
