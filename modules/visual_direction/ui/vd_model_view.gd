class_name VDModelView
extends SubViewportContainer
## Model viewer of the menus: drag turns the model, two fingers or the wheel zoom, a double tap
## resets (TASK-ART-011). Works with any Node3D and frames it by its real size. One light with
## shadows, one without; the view renders only while it is on the screen.

const ZOOM := Vector2(0.45, 1.6)

var model: Node3D
var yaw := -25.0
var zoom := 1.0             ## 1 = the whole model, smaller = closer
var focus_y := 0.5          ## height of the point the camera looks at, share of the model height
var background := Color("1b1a20")
var floor_color := Color("34372f")
var _view: SubViewport
var _stage: Node3D
var _cam: Camera3D
var _disc: MeshInstance3D
var _box := AABB(Vector3(-0.5, 0, -0.5), Vector3.ONE)
var _yaw := -25.0
var _zoom := 1.0
var _ptrs := {}
var _tap_ms := -1000
var _settle := 0            ## frames left to measure again: skinned bodies and gear are built on the first ones


func _init() -> void:
	stretch = true
	size_flags_vertical = Control.SIZE_EXPAND_FILL
	size_flags_horizontal = Control.SIZE_EXPAND_FILL
	add_to_group(VDTouchScroll.NO_SCROLL)
	_view = SubViewport.new()
	_view.own_world_3d = true
	_view.msaa_3d = Viewport.MSAA_DISABLED if OS.has_feature("mobile") else Viewport.MSAA_2X
	_view.render_target_update_mode = SubViewport.UPDATE_WHEN_VISIBLE
	add_child(_view)
	_stage = Node3D.new()
	_view.add_child(_stage)
	_cam = Camera3D.new()
	_cam.fov = 28.0
	_stage.add_child(_cam)


func _ready() -> void:
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = background
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color("a8a8a6")
	env.ambient_light_energy = 0.45
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	env.tonemap_white = 6.0
	var we := WorldEnvironment.new()
	we.environment = env
	_stage.add_child(we)
	for l: Array in [[Vector3(-38, 28, 0), 1.0, Color("fff1dc"), true], [Vector3(-18, 205, 0), 0.3, Color("c9cfe8"), false]]:
		var d := DirectionalLight3D.new()
		d.rotation_degrees = l[0]
		d.light_energy = l[1]
		d.light_color = l[2]
		d.shadow_enabled = l[3]
		_stage.add_child(d)
	_disc = MeshInstance3D.new()
	var cm := CylinderMesh.new()
	cm.top_radius = 1.0
	cm.bottom_radius = 1.04
	cm.height = 0.04
	cm.radial_segments = 40
	_disc.mesh = cm
	var dm := StandardMaterial3D.new()
	dm.albedo_color = floor_color
	dm.roughness = 0.95
	_disc.material_override = dm
	_stage.add_child(_disc)
	_fit()


## Takes ownership of the node; the previous model is freed.
func show_model(n: Node3D) -> void:
	if model and is_instance_valid(model):
		model.queue_free()
	model = n
	if n == null:
		return
	_stage.add_child(n)
	_measure()
	_settle = 3


func _measure() -> void:
	_box = _bounds(model)
	if model.has_method(&"get_height"):   # a hero: the bind pose box includes the spread arms
		var h := float(model.call(&"get_height")) * model.scale.y
		_box = AABB(Vector3(-h * 0.2, 0, -h * 0.2), Vector3(h * 0.4, h, h * 0.4))
	_fit()


func reset_view() -> void:
	yaw = -25.0
	zoom = 1.0


func _fit() -> void:
	if _disc:
		var r := maxf(maxf(_box.size.x, _box.size.z) * 0.62, _box.size.y * 0.34)
		_disc.scale = Vector3(r, 1.0, r)
		_disc.position.y = _box.position.y - 0.02


static func _bounds(root: Node3D) -> AABB:
	var out := AABB()
	var first := true
	for n: Node in [root] + root.find_children("*", "VisualInstance3D", true, false):
		if not n is GeometryInstance3D or not (n as Node3D).visible:
			continue
		var t := Transform3D.IDENTITY
		var p: Node = n
		while p is Node3D:   # up to and including the model's own scale
			t = (p as Node3D).transform * t
			if p == root:
				break
			p = p.get_parent()
		var b := t * (n as GeometryInstance3D).get_aabb()
		if b.size.length() < 0.001 or b.size.length() > 60.0:
			continue
		out = b if first else out.merge(b)
		first = false
	return AABB(Vector3(-0.5, 0, -0.5), Vector3.ONE) if first else out


func _gui_input(e: InputEvent) -> void:
	if e.device == InputEvent.DEVICE_ID_EMULATION:
		return
	if e is InputEventMouseButton and e.pressed and e.button_index in [MOUSE_BUTTON_WHEEL_UP, MOUSE_BUTTON_WHEEL_DOWN]:
		_set_zoom(zoom * (0.9 if e.button_index == MOUSE_BUTTON_WHEEL_UP else 1.1))
	elif e is InputEventScreenTouch or (e is InputEventMouseButton and e.button_index == MOUSE_BUTTON_LEFT):
		var id: int = e.index if e is InputEventScreenTouch else -1
		if e.pressed:
			_ptrs[id] = e.position
			var now := Time.get_ticks_msec()
			if _ptrs.size() == 1:
				if now - _tap_ms < 300:
					reset_view()
				_tap_ms = now
		else:
			_ptrs.erase(id)
	elif (e is InputEventScreenDrag or e is InputEventMouseMotion) and _ptrs.has(e.index if e is InputEventScreenDrag else -1):
		var id: int = e.index if e is InputEventScreenDrag else -1
		var was: Vector2 = _ptrs[id]
		if _ptrs.size() >= 2:
			var ids: Array = _ptrs.keys()
			var other: Vector2 = _ptrs[ids[1] if ids[0] == id else ids[0]]
			_set_zoom(zoom * maxf(was.distance_to(other), 1.0) / maxf(e.position.distance_to(other), 1.0))
		else:
			yaw += (e.position.x - was.x) * 0.6
		_ptrs[id] = e.position
	else:
		return
	accept_event()


func _set_zoom(z: float) -> void:
	zoom = clampf(z, ZOOM.x, ZOOM.y)


func _process(delta: float) -> void:
	if model == null or not is_instance_valid(model):
		return
	if _settle > 0:
		_settle -= 1
		_measure()
	var k := clampf(delta * 9.0, 0.0, 1.0)
	_yaw = lerpf(_yaw, yaw, k)
	_zoom = lerpf(_zoom, zoom, k)
	model.rotation.y = deg_to_rad(_yaw)
	# distance that fits the height and, in a narrow view, the width
	var tan_v := tan(deg_to_rad(_cam.fov * 0.5))
	var aspect := maxf(size.x / maxf(size.y, 1.0), 0.1)
	var wide := maxf(_box.size.x, _box.size.z)
	var dist := maxf(_box.size.y * 0.58 / tan_v, wide * 0.56 / (tan_v * aspect)) * _zoom + wide * 0.5
	# closer looks move up to the head
	var h := _box.position.y + _box.size.y * lerpf(0.82, focus_y, clampf((_zoom - ZOOM.x) / (1.0 - ZOOM.x), 0.0, 1.0))
	var f := Vector3(0, h, 0)
	_cam.look_at_from_position(f + Vector3(0, 0.24, 1.0).normalized() * dist, f, Vector3.UP)
