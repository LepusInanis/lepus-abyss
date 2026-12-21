class_name VDCamera
extends Camera3D
## Fixed-angle RPG camera (high, slightly rotated perspective, narrow FOV) that follows a target.
## Zoom: mouse wheel, +/- keys, pinch (two fingers) or zoom_by(). Rotation is fixed on purpose:
## the same framing is used for the A / B / C comparison.

@export var target: Node3D
@export var distance := 27.0
@export var min_distance := 11.0
@export var max_distance := 46.0
@export var pitch_deg := 52.0
@export var yaw_deg := 18.0
@export var follow_speed := 6.0
## Extra look-at offset above the target's feet.
@export var look_height := 0.9

var focus := Vector3.ZERO
var _touches := {}
var _pinch := 0.0


func _ready() -> void:
	fov = 30.0
	near = 0.3
	far = 220.0
	if target:
		focus = target.global_position
	snap()


func snap() -> void:
	if target and target.is_inside_tree():
		focus = target.global_position
	_place()


func zoom_by(factor: float) -> void:
	distance = clampf(distance * factor, min_distance, max_distance)


func _process(delta: float) -> void:
	if target and target.is_inside_tree():
		focus = focus.lerp(target.global_position, clampf(delta * follow_speed, 0.0, 1.0))
	_place()


func _place() -> void:
	var p := deg_to_rad(pitch_deg)
	var y := deg_to_rad(yaw_deg)
	var look := focus + Vector3(0, look_height, 0)
	var off := Vector3(sin(y) * cos(p), sin(p), cos(y) * cos(p)) * distance
	look_at_from_position(look + off, look, Vector3.UP)


func _unhandled_input(e: InputEvent) -> void:
	if e is InputEventMouseButton and e.pressed:
		if e.button_index == MOUSE_BUTTON_WHEEL_UP:
			zoom_by(0.9)
		elif e.button_index == MOUSE_BUTTON_WHEEL_DOWN:
			zoom_by(1.1)
	elif e is InputEventMagnifyGesture:
		zoom_by(1.0 / e.factor)
	elif e is InputEventScreenTouch:
		if e.pressed:
			_touches[e.index] = e.position
		else:
			_touches.erase(e.index)
		_pinch = _span()
	elif e is InputEventScreenDrag and _touches.has(e.index):
		_touches[e.index] = e.position
		if _touches.size() == 2:
			var s := _span()
			if _pinch > 1.0 and s > 1.0:
				zoom_by(_pinch / s)
			_pinch = s


func _span() -> float:
	if _touches.size() < 2:
		return 0.0
	var v: Array = _touches.values()
	return (v[0] as Vector2).distance_to(v[1])
