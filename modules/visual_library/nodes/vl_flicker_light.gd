class_name VLFlickerLight
extends OmniLight3D
## Warm (or violet) point light with a cheap smooth flicker. Shadows follow VLQuality.

@export var base_energy := 1.0
@export_range(0.0, 1.0) var flicker := 0.15
@export var flicker_speed := 7.0

var _t := 0.0
var _seed := 0.0


func _ready() -> void:
	_seed = fmod(absf(global_position.x * 13.1 + global_position.z * 7.7), 100.0)
	_t = _seed
	shadow_enabled = bool(VLQuality.get_setting("light_shadows"))
	light_energy = base_energy
	omni_attenuation = 1.4
	if light_color == Color.WHITE:
		light_color = Color(1.0, 0.72, 0.42)


func _process(delta: float) -> void:
	if flicker <= 0.0:
		return
	_t += delta * flicker_speed
	var n := sin(_t) * 0.5 + sin(_t * 2.31 + 1.7) * 0.3 + sin(_t * 5.17 + 0.3) * 0.2
	light_energy = base_energy * (1.0 + n * flicker)
