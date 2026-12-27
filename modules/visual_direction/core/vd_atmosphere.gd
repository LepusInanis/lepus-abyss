class_name VDAtmosphere
extends Node3D
## Sun / moon, ambient light, fog, exposure and glow of the approved looks, for any scene of the
## game (TASK-ART-011). One node per world; every change is a value update, never another shader
## variant, so dusk costs the same as noon.
##
##   var air := VDAtmosphere.new(); add_child(air)
##   air.setup(VDQuality.HIGH)                       # again after a preset change
##   air.apply(&"B", abyss, dusk, &"surface")        # 0..1 each; may run every frame
##
## Places without sky (`place`): &"dungeon", &"cave", &"tower", &"abyss". They keep the B / C
## grading but replace sun and ambient light, and ignore the time of day. Local colour comes from
## VDLightBudget sources. An interior inside the open world is &"surface": the roof opens, the
## light of the world stays.

## Values laid over the look of the place (keys of VDStyle.LIGHT).
const PLACES := {
	&"surface": {},
	&"dungeon": {"sun": "b9c2dc", "sun_energy": 0.42, "sun_angle": Vector2(-64, -30), "ambient": "59607c", "ambient_energy": 0.62,
		"bg": "0f1118", "fog": "1a1e2a", "fog_density": 0.014, "exposure": 1.08, "glow": 0.7, "shadow_opacity": 0.7},
	&"cave": {"sun": "a8c4c8", "sun_energy": 0.36, "sun_angle": Vector2(-68, -24), "ambient": "4a5f66", "ambient_energy": 0.62,
		"bg": "0b1113", "fog": "15211f", "fog_density": 0.018, "exposure": 1.1, "glow": 0.7, "shadow_opacity": 0.65},
	&"tower": {"sun": "f0dcc0", "sun_energy": 0.6, "sun_angle": Vector2(-56, -40), "ambient": "77728a", "ambient_energy": 0.58,
		"bg": "17151d", "fog": "2a2632", "fog_density": 0.008, "exposure": 1.05, "glow": 0.6, "shadow_opacity": 0.75},
	&"abyss": {"sun": "b79bff", "sun_energy": 0.5, "sun_angle": Vector2(-60, -24), "ambient": "4b3d86", "ambient_energy": 0.8,
		"bg": "100a22", "fog": "241a44", "fog_density": 0.015, "exposure": 1.12, "glow": 1.0, "shadow_opacity": 0.7},
}

static var _own_places := {}

var sun: DirectionalLight3D
var env: Environment
var preset: Dictionary = VDQuality.get_preset(VDQuality.HIGH)
## The light in use now (VDStyle.LIGHT keys, colours as Color); materials take their grading from it.
var light := {}
var _pipeline := []


static func register_place(id: StringName, values: Dictionary) -> void:
	_own_places[id] = values


func _init() -> void:
	sun = DirectionalLight3D.new()
	sun.name = "Sun"
	add_child(sun)
	env = Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	env.tonemap_white = 6.0
	env.fog_sky_affect = 0.0
	env.glow_strength = 0.9
	env.glow_bloom = 0.0
	env.glow_hdr_threshold = 1.0
	env.glow_blend_mode = Environment.GLOW_BLEND_MODE_SOFTLIGHT
	var w := WorldEnvironment.new()
	w.name = "Environment"
	w.environment = env
	add_child(w)


func setup(quality: int, trace: Callable = Callable()) -> void:
	# Glow is owned by this class and described by the incoming preset.
	# Use the new policy, not the previous frame's glow_enabled.
	var post := VDRenderTarget.needs_post(env, false)
	preset = VDQuality.get_preset(quality, VDQuality.is_mobile(), post)
	# on from MEDIUM up even at density 0: switching fog at dusk would give every material another
	# shader variant in that frame
	env.fog_enabled = quality >= VDQuality.MEDIUM
	# Skip viewport / shadow atlas setup on energy-only and time-of-day changes.
	var pipeline := [quality, preset.scale, preset.msaa, preset.shadow, preset.sun_shadow, preset.shadow_dist]
	if is_inside_tree() and pipeline != _pipeline:
		VDQuality.apply(get_viewport(), sun, quality, trace, post)
		_pipeline = pipeline


## style: B or C geometry ids ("A" only for the archive); abyss 0 B .. 1 C; dusk 0 day .. 1 night.
func apply(style: StringName, abyss: float, dusk: float, place: StringName = &"surface") -> void:
	light = VDStyle.look_light(style, abyss, 1.0 if has_no_sky(place) else dusk)
	var over: Dictionary = _own_places.get(place, PLACES.get(place, {}))
	for k: String in over:
		light[k] = Color.html(over[k]) if over[k] is String else over[k]
	sun.light_color = VDStyle.lc(light.sun)
	# Reapply during time/style blends. Hiding the node would change GLES3
	# specializations for the entire scene, including the warm-up viewport.
	sun.light_energy = float(preset.get("sun_energy", light.sun_energy)) if preset.sun else 0.0
	var ang: Vector2 = light.sun_angle
	sun.rotation_degrees = Vector3(ang.x, ang.y, 0)
	sun.shadow_opacity = light.shadow_opacity
	env.background_color = VDStyle.lc(light.bg)
	env.ambient_light_color = VDStyle.lc(light.ambient)
	env.ambient_light_energy = light.ambient_energy
	# without the glow post effect (mobile policy) its soft-light lift is replaced by exposure
	env.tonemap_exposure = light.exposure * (1.0 + 0.28 * (light.glow if not preset.glow else 0.0))
	env.fog_light_color = VDStyle.lc(light.fog)
	env.fog_density = light.fog_density
	env.glow_enabled = preset.glow and light.glow > 0.01
	env.glow_intensity = light.glow


static func has_no_sky(place: StringName) -> bool:
	return place != &"surface" and (PLACES.has(place) or _own_places.has(place))
