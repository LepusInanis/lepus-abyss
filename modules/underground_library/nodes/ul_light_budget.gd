class_name ULLightBudget
extends Node
## Keeps the number of dynamic lights within the quality budget (ULQuality "max_lights": 2 / 4 / 8 / 12).
## Add ONE to the scene:  add_child(ULLightBudget.new())
## Every `interval` seconds it ranks the library's OmniLights (group "ul_lights") by priority and
## distance to the focus (the `focus` node, else the current camera) and enables only the best N.
## Disabled lights cost nothing; their emissive meshes keep glowing, so caves stay readable.
## On ULTRA the nearest key lights (priority 2) also get shadows.
## Without a budget node every light stays on and fades out with distance (distance_fade).

const GROUP := &"ul_lights"

@export var focus: Node3D
@export var interval := 0.2
var max_lights := 8
var _t := 0.0


func _ready() -> void:
	ULQuality.listen(_on_quality)
	_on_quality(ULQuality.level)


func _exit_tree() -> void:
	ULQuality.unlisten(_on_quality)


func _on_quality(_l: int) -> void:
	max_lights = ULQuality.get_setting("max_lights")
	refresh()


static func make_light(d: Dictionary) -> OmniLight3D:
	var l := OmniLight3D.new()
	l.name = "Light"
	l.position = d.pos
	l.light_color = d.color
	l.light_energy = d.energy
	l.omni_range = d.range
	l.omni_attenuation = 1.3
	l.shadow_enabled = false
	l.light_specular = 0.4
	l.distance_fade_enabled = true
	l.distance_fade_begin = 30.0
	l.distance_fade_length = 10.0
	l.set_meta(&"priority", int(d.get("priority", 1)))
	l.add_to_group(GROUP)
	return l


func _process(delta: float) -> void:
	_t += delta
	if _t >= interval:
		_t = 0.0
		refresh()


## Ranks and toggles the lights now. Returns the number enabled.
func refresh() -> int:
	if not is_inside_tree():
		return 0
	var center := Vector3.ZERO
	var cam := get_viewport().get_camera_3d()
	if focus:
		center = focus.global_position
	elif cam:
		# orthographic / isometric cameras: rank around the point the camera looks at
		center = cam.global_position - cam.global_basis.z * (cam.global_position.y / maxf(cam.global_basis.z.y, 0.2))
	var ranked := []
	for n in get_tree().get_nodes_in_group(GROUP):
		var l := n as Light3D
		if l == null or not l.is_inside_tree():
			continue
		var pr := int(l.get_meta(&"priority", 1))
		var dist := l.global_position.distance_to(center)
		ranked.append([dist / (1.0 + 0.75 * pr), l, pr])
	ranked.sort_custom(func(a: Array, b: Array) -> bool: return a[0] < b[0])
	var shadow_left := 2 if ULQuality.get_setting("light_shadows") > 0 else 0
	var on := 0
	for i in ranked.size():
		var l: Light3D = ranked[i][1]
		var enable := i < max_lights
		l.visible = enable
		var sh := enable and shadow_left > 0 and int(ranked[i][2]) >= 2
		if sh:
			shadow_left -= 1
		l.shadow_enabled = sh
		if enable:
			on += 1
	return on


func active_count() -> int:
	var n := 0
	for l in get_tree().get_nodes_in_group(GROUP):
		if (l as Node3D).visible:
			n += 1
	return n
