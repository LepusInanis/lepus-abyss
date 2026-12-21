class_name VDCreatureGallery
extends VDMenu
## Concept creature gallery: the six concepts stand in one line-up (scale and silhouettes side by
## side) in a small studio scene of their own; the camera flies to the selected one, a drag turns
## it. Shown in the current art style of the preview. Not a monster library: the concepts wait
## for the owner's approval of the art direction.

var style: StringName = &"A"
var selected: StringName = &"slime"
var _view: SubViewport
var _cam: Camera3D
var _nodes := {}
var _spots := {}
var _yaw := {}
var _focus := Vector3.ZERO
var _dist := 6.0
var _info: VBoxContainer
var _chips := {}
var _drag := false


func _init() -> void:
	title = "Галерея существ"
	icon_id = &"skill_explore"


func setup(p_app: Node) -> void:
	super.setup(p_app)
	style = p_app.style


func _build_tab(_id: StringName) -> void:
	var row := hbox(12)
	fill(row)
	body.add_child(row)
	var left := vbox(8)
	row.add_child(expand(left, 2.2))
	var svc := SubViewportContainer.new()
	svc.stretch = true
	svc.size_flags_vertical = Control.SIZE_EXPAND_FILL
	svc.gui_input.connect(_on_view_input)
	left.add_child(svc)
	_view = SubViewport.new()
	_view.own_world_3d = true
	_view.msaa_3d = Viewport.MSAA_2X if not OS.has_feature("mobile") else Viewport.MSAA_DISABLED
	svc.add_child(_view)
	_build_studio()
	var chips := hbox(4)
	for id in VDCreatures.IDS:
		var b := VDUI.chip(VDCreatures.INFO[id].name, id == selected, 13)
		var cid: StringName = id
		b.pressed.connect(func() -> void: select(cid))
		chips.add_child(b)
		_chips[id] = b
	left.add_child(chips)
	var c := card()
	_info = vbox(8)
	c.add_child(_info)
	row.add_child(expand(c, 1.0))
	select(selected)


func _build_studio() -> void:
	var root := Node3D.new()
	_view.add_child(root)
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color("17141d")
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color("9a98a2")
	env.ambient_light_energy = 0.42
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	var we := WorldEnvironment.new()
	we.environment = env
	root.add_child(we)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-48, 32, 0)
	sun.light_energy = 0.95
	sun.shadow_enabled = true
	root.add_child(sun)
	var rim := DirectionalLight3D.new()
	rim.rotation_degrees = Vector3(-20, 200, 0)
	rim.light_energy = 0.3
	rim.light_color = Color("c6a6ff")
	root.add_child(rim)
	var ground := MeshInstance3D.new()
	var disc := CylinderMesh.new()
	disc.top_radius = 16.0
	disc.bottom_radius = 16.0
	disc.height = 0.1
	disc.radial_segments = 48
	ground.mesh = disc
	var gm := StandardMaterial3D.new()
	gm.albedo_color = Color("1f1c24")
	gm.roughness = 0.95
	ground.material_override = gm
	ground.position.y = -0.05
	root.add_child(ground)
	var x := 0.0
	for id in VDCreatures.IDS:
		var s: float = VDCreatures.INFO[id].size
		x += s * 0.5 + 0.6
		var n := VDCreatures.create(id, style)
		root.add_child(n)
		n.position = Vector3(x - 9.0, 0, 0)
		n.rotation.y = deg_to_rad(-25.0)
		_nodes[id] = n
		_spots[id] = Vector3(x - 9.0, s * 0.42, 0)
		_yaw[id] = -25.0
		x += s * 0.5 + 0.6
	_cam = Camera3D.new()
	_cam.fov = 34.0
	root.add_child(_cam)


func select(id: StringName) -> void:
	selected = id
	for k in _chips:
		(_chips[k] as Button).button_pressed = k == id
	_dist = maxf(3.2, float(VDCreatures.INFO[id].size) * 2.3)
	for c in _info.get_children():
		c.queue_free()
	var info: Dictionary = VDCreatures.INFO[id]
	_info.add_child(VDUI.label(info.role, 13, VDUI.ACCENT_HI))
	_info.add_child(VDUI.label(info.name, 22, VDUI.TEXT, true))
	var t := VDUI.label(info.text, 14, VDUI.TEXT_DIM)
	t.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	t.custom_minimum_size.x = 240
	_info.add_child(t)
	_info.add_child(_kv("Рост", "%.1f м" % info.size))
	_info.add_child(_kv("Стиль", VDStyle.display_name(style)))
	var sp := Control.new()
	sp.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_info.add_child(sp)
	var all := VDUI.button("Показать всех", false, 14)
	all.pressed.connect(func() -> void:
		_dist = 15.0
		selected = &"")
	_info.add_child(all)
	var note := VDUI.label("Концепты для утверждения стиля. Проведите по сцене, чтобы повернуть.", 12, VDUI.TEXT_MUTE)
	note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	note.custom_minimum_size.x = 240
	_info.add_child(note)


func _kv(k: String, v: String) -> Control:
	var h := hbox(8)
	h.add_child(expand(VDUI.label(k, 13, VDUI.TEXT_DIM)))
	h.add_child(VDUI.label(v, 13))
	return h


func _process(delta: float) -> void:
	if _cam == null:
		return
	var target: Vector3 = _spots.get(selected, Vector3(0, 1.2, 0))
	_focus = _focus.lerp(target, clampf(delta * 5.0, 0.0, 1.0)) if _focus != Vector3.ZERO else target
	var dir := Vector3(0.28, 0.34, 1.0).normalized()
	_cam.look_at_from_position(_focus + dir * _dist, _focus, Vector3.UP)
	if selected != &"" and _nodes.has(selected):
		(_nodes[selected] as Node3D).rotation.y = lerp_angle((_nodes[selected] as Node3D).rotation.y, deg_to_rad(_yaw[selected]), clampf(delta * 8.0, 0.0, 1.0))


func _on_view_input(e: InputEvent) -> void:
	if (e is InputEventMouseButton and e.button_index == MOUSE_BUTTON_LEFT) or e is InputEventScreenTouch:
		_drag = e.pressed
	elif (e is InputEventMouseMotion and _drag) or e is InputEventScreenDrag:
		if selected != &"":
			_yaw[selected] = float(_yaw[selected]) + e.relative.x * 0.6
	elif e is InputEventMouseButton and e.pressed:
		if e.button_index == MOUSE_BUTTON_WHEEL_UP:
			_dist = maxf(2.5, _dist * 0.9)
		elif e.button_index == MOUSE_BUTTON_WHEEL_DOWN:
			_dist = minf(20.0, _dist * 1.1)
