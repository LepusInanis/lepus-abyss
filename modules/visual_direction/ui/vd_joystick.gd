class_name VDJoystick
extends Control
## Floating movement stick for the left thumb: appears where the thumb lands inside its zone,
## returns to a faint rest position on release. `value` is a Vector2 in -1..1 (y down = forward).

signal moved(value: Vector2)

const RADIUS := 64.0

@export var radius := RADIUS
@export var dead_zone := 0.12
var value := Vector2.ZERO
var rest := Vector2.ZERO     ## rest position of the base (local); set by the HUD layout
var _base := Vector2.ZERO
var _knob := Vector2.ZERO
var _touch := -1
var _mouse := false


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_STOP
	_base = rest
	_knob = rest


func _gui_input(e: InputEvent) -> void:
	if e is InputEventScreenTouch:
		if e.pressed and _touch < 0:
			_touch = e.index
			_start(e.position)
		elif not e.pressed and e.index == _touch:
			_touch = -1
			_stop()
		accept_event()
	elif e is InputEventScreenDrag and e.index == _touch:
		_drag(e.position)
		accept_event()
	elif e.device != InputEvent.DEVICE_ID_EMULATION:   # a real mouse, also on touch laptops
		if e is InputEventMouseButton and e.button_index == MOUSE_BUTTON_LEFT:
			_mouse = e.pressed
			if e.pressed:
				_start(e.position)
			else:
				_stop()
			accept_event()
		elif e is InputEventMouseMotion and _mouse:
			_drag(e.position)
			accept_event()


func _start(p: Vector2) -> void:
	_base = p
	_knob = p
	queue_redraw()


func _drag(p: Vector2) -> void:
	var d := p - _base
	if d.length() > radius:
		d = d.normalized() * radius
	_knob = _base + d
	var v := d / radius
	value = Vector2.ZERO if v.length() < dead_zone else v
	moved.emit(value)
	queue_redraw()


func _stop() -> void:
	value = Vector2.ZERO
	_base = rest
	_knob = rest
	moved.emit(value)
	queue_redraw()


func is_active() -> bool:
	return _touch >= 0 or _mouse


func _draw() -> void:
	var on := is_active()
	draw_circle(_base, radius + 10.0, Color(0, 0, 0, 0.18 if on else 0.1))
	draw_arc(_base, radius + 10.0, 0, TAU, 64, Color(1, 1, 1, 0.28 if on else 0.14), 1.5, true)
	for i in 4:
		var a := PI * 0.5 * i
		draw_circle(_base + Vector2(cos(a), sin(a)) * (radius - 4.0), 2.0, Color(1, 1, 1, 0.3 if on else 0.15))
	draw_circle(_knob, radius * 0.41, Color(0.1, 0.09, 0.13, 0.85 if on else 0.45))
	draw_arc(_knob, radius * 0.41, 0, TAU, 40, VDUI.ACCENT_HI if on else Color(1, 1, 1, 0.3), 2.0, true)
