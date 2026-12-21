class_name VLIsoCamera
extends Node3D
## Demo-only isometric camera rig (orthographic). Mouse: wheel zoom, left drag pan,
## right drag rotate. Keys: WASD / arrows pan, Q / E rotate, Z / X zoom.
## Touch: one finger pan, two fingers pinch zoom. The game owns its real camera;
## this rig only exists to inspect the visual library.

@export var yaw_deg := 45.0
@export var pitch_deg := 38.0
@export var distance := 60.0
@export var ortho_size := 28.0
@export var min_size := 6.0
@export var max_size := 90.0
@export var pan_speed := 18.0

var camera: Camera3D
var _drag_pan := false
var _drag_rot := false
var _touches := {}
var _pinch_start := 0.0
var _size_start := 0.0


func _ready() -> void:
	camera = Camera3D.new()
	camera.name = "Camera"
	camera.projection = Camera3D.PROJECTION_ORTHOGONAL
	camera.near = 0.5
	camera.far = distance + 160.0
	add_child(camera)
	camera.make_current()
	_update()


func focus_point() -> Vector3:
	return global_position


func _update() -> void:
	camera.size = ortho_size
	var basis := Basis(Vector3.UP, deg_to_rad(yaw_deg)) * Basis(Vector3.RIGHT, -deg_to_rad(pitch_deg))
	camera.transform = Transform3D(basis, basis * Vector3(0, 0, distance))
	VLMaterials.set_grass_fade(global_position, ortho_size * 0.9, ortho_size * 1.3)


func _process(delta: float) -> void:
	var move := Vector2.ZERO
	if Input.is_key_pressed(KEY_W) or Input.is_key_pressed(KEY_UP):
		move.y -= 1
	if Input.is_key_pressed(KEY_S) or Input.is_key_pressed(KEY_DOWN):
		move.y += 1
	if Input.is_key_pressed(KEY_A) or Input.is_key_pressed(KEY_LEFT):
		move.x -= 1
	if Input.is_key_pressed(KEY_D) or Input.is_key_pressed(KEY_RIGHT):
		move.x += 1
	var changed := false
	if move != Vector2.ZERO:
		_pan(move.normalized() * pan_speed * delta * (ortho_size / 28.0))
		changed = true
	if Input.is_key_pressed(KEY_Q):
		yaw_deg -= 60.0 * delta
		changed = true
	if Input.is_key_pressed(KEY_E):
		yaw_deg += 60.0 * delta
		changed = true
	if Input.is_key_pressed(KEY_Z):
		ortho_size = clampf(ortho_size * (1.0 - delta), min_size, max_size)
		changed = true
	if Input.is_key_pressed(KEY_X):
		ortho_size = clampf(ortho_size * (1.0 + delta), min_size, max_size)
		changed = true
	if changed:
		_update()


func _pan(screen_delta: Vector2) -> void:
	var yaw := deg_to_rad(yaw_deg)
	var right := Vector3(cos(yaw), 0, -sin(yaw))
	var fwd := Vector3(sin(yaw), 0, cos(yaw))
	global_position += right * screen_delta.x + fwd * screen_delta.y


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventMouseButton:
		var mb := event as InputEventMouseButton
		if mb.button_index == MOUSE_BUTTON_WHEEL_UP and mb.pressed:
			ortho_size = clampf(ortho_size * 0.9, min_size, max_size)
			_update()
		elif mb.button_index == MOUSE_BUTTON_WHEEL_DOWN and mb.pressed:
			ortho_size = clampf(ortho_size * 1.1, min_size, max_size)
			_update()
		elif mb.button_index == MOUSE_BUTTON_LEFT:
			_drag_pan = mb.pressed
		elif mb.button_index == MOUSE_BUTTON_RIGHT:
			_drag_rot = mb.pressed
	elif event is InputEventMouseMotion:
		var mm := event as InputEventMouseMotion
		if _drag_pan:
			var k := ortho_size / float(get_viewport().get_visible_rect().size.y)
			_pan(Vector2(-mm.relative.x, -mm.relative.y / sin(deg_to_rad(pitch_deg))) * k)
			_update()
		elif _drag_rot:
			yaw_deg -= mm.relative.x * 0.3
			pitch_deg = clampf(pitch_deg - mm.relative.y * 0.2, 20.0, 75.0)
			_update()
	elif event is InputEventScreenTouch:
		var st := event as InputEventScreenTouch
		if st.pressed:
			_touches[st.index] = st.position
		else:
			_touches.erase(st.index)
		if _touches.size() == 2:
			var pts := _touches.values()
			_pinch_start = (pts[0] as Vector2).distance_to(pts[1])
			_size_start = ortho_size
	elif event is InputEventScreenDrag:
		var sd := event as InputEventScreenDrag
		_touches[sd.index] = sd.position
		if _touches.size() == 1:
			var k := ortho_size / float(get_viewport().get_visible_rect().size.y)
			_pan(Vector2(-sd.relative.x, -sd.relative.y / sin(deg_to_rad(pitch_deg))) * k)
			_update()
		elif _touches.size() == 2 and _pinch_start > 0.0:
			var pts := _touches.values()
			var d := (pts[0] as Vector2).distance_to(pts[1])
			ortho_size = clampf(_size_start * _pinch_start / maxf(d, 1.0), min_size, max_size)
			_update()
