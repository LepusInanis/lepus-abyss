class_name OLAtmosphere
extends Node3D
## Sky, sun, sea mist and the underwater look for one sea and weather.
## Above water: procedural sky (Compatibility-safe), a sun DirectionalLight3D, exponential sea fog.
## Under water: the background and fog turn into the sea's underwater colour and the sun dims and
## tints - set `underwater` yourself, or give a `camera` and it follows the camera's height against
## the water level. Storms darken the sky and thicken the fog; "foggy" is a dense coastal mist.
##
##   var atm := OLAtmosphere.new(); atm.sea = &"tropical"; atm.weather = &"calm"; atm.camera = cam
##   add_child(atm)
##   atm.blend_to(&"temperate", 0.4)      # cross-fade towards another sea (0..1)

const WEATHER := {
	# fog density multiplier, sun energy multiplier, darkening (0..1), sky desaturation
	&"calm": {"fog": 1.0, "sun": 1.0, "dark": 0.0},
	&"breezy": {"fog": 1.2, "sun": 0.95, "dark": 0.05},
	&"foggy": {"fog": 5.0, "sun": 0.65, "dark": 0.18},
	&"storm": {"fog": 2.6, "sun": 0.35, "dark": 0.55},
}
const STORM_GREY := Color(0.36, 0.39, 0.43)

@export var sea: StringName = &"tropical":
	set(v):
		sea = v
		_dirty = true
@export var weather: StringName = &"breezy":
	set(v):
		weather = v
		_dirty = true
@export var underwater := false:
	set(v):
		if v != underwater:
			underwater = v
			_dirty = true
@export var camera: Node3D           ## optional: underwater follows this node's height
@export var water_level := 0.0
@export var sun_rotation := Vector3(-48.0, -35.0, 0.0)
## Multiplies the palette's sea-mist density. Exponential fog grows with the camera distance, so
## a far isometric camera (60-90 m) wants ~0.3; a close third-person camera can use 1.0.
## Same for the underwater fog (the camera of an isometric view stays above the water).
@export var underwater_fog_scale := 0.15:
	set(v):
		underwater_fog_scale = v
		_dirty = true
@export var fog_scale := 0.3:
	set(v):
		fog_scale = v
		_dirty = true

var environment: Environment
var sun: DirectionalLight3D
var world_env: WorldEnvironment
var _sky_mat: ProceduralSkyMaterial
var _blend_sea: StringName = &""
var _blend_t := 0.0
var _dirty := true


func _ready() -> void:
	environment = Environment.new()
	_sky_mat = ProceduralSkyMaterial.new()
	var sky := Sky.new()
	sky.sky_material = _sky_mat
	sky.radiance_size = Sky.RADIANCE_SIZE_32
	sky.process_mode = Sky.PROCESS_MODE_QUALITY
	environment.sky = sky
	world_env = WorldEnvironment.new()
	world_env.name = "WorldEnvironment"
	world_env.environment = environment
	add_child(world_env)
	sun = DirectionalLight3D.new()
	sun.name = "Sun"
	add_child(sun)
	OLQuality.listen(_on_quality)
	apply()


func _exit_tree() -> void:
	OLQuality.unlisten(_on_quality)


func _on_quality(_l: int) -> void:
	_dirty = true


func _process(_d: float) -> void:
	if camera:
		underwater = camera.global_position.y < water_level
	if _dirty:
		apply()


## Cross-fade towards another sea (t 0..1); blend_to(&"", 0) cancels.
func blend_to(other: StringName, t: float) -> void:
	_blend_sea = other
	_blend_t = clampf(t, 0.0, 1.0)
	_dirty = true


## Mixed palette value of the current blend.
func _mix(key: String) -> Variant:
	var a: Variant = OLPalette.preset(sea).get(key)
	if _blend_sea == &"" or _blend_t <= 0.0:
		return a
	var b: Variant = OLPalette.preset(_blend_sea).get(key)
	if a is Color:
		return (a as Color).lerp(b, _blend_t)
	return lerpf(float(a), float(b), _blend_t)


func apply() -> void:
	_dirty = false
	if environment == null:
		return
	var q := OLQuality.level
	var w: Dictionary = WEATHER.get(weather, WEATHER[&"breezy"])
	var dark: float = w.dark
	var env := environment
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	env.tonemap_exposure = 0.9 if _is_compat() else 1.15
	env.tonemap_white = 6.0
	env.adjustment_enabled = true
	env.adjustment_saturation = 1.1 - dark * 0.35
	env.adjustment_contrast = 1.05
	env.glow_enabled = bool(OLQuality.get_setting("glow"))
	# additive bloom only above the HDR threshold: lanterns, beams, bioluminescence. Screen
	# blending would wash out a bright sunny beach.
	env.glow_intensity = 0.45
	env.glow_strength = 0.9
	env.glow_bloom = 0.0
	env.glow_hdr_threshold = 1.1
	env.glow_blend_mode = Environment.GLOW_BLEND_MODE_ADDITIVE
	for i in 7:
		env.set_glow_level(i, 1.0 if i in [1, 2, 3] or (i == 4 and q >= OLQuality.HIGH) else 0.0)
	# fog_mode first: on 4.7 setting it after the density re-sends stale fog parameters
	env.fog_mode = Environment.FOG_MODE_EXPONENTIAL
	env.fog_enabled = bool(OLQuality.get_setting("fog"))
	var sun_col: Color = _mix("sun_color")
	var sun_e: float = float(_mix("sun_energy")) * float(w.sun)
	var ambient: Color = _mix("ambient")
	var amb_e: float = float(_mix("ambient_energy"))
	if underwater:
		var uw: Color = _mix("underwater")
		env.background_mode = Environment.BG_COLOR
		env.background_color = uw.darkened(0.25 + dark * 0.3)
		env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
		env.ambient_light_color = uw.lightened(0.5).lerp(ambient, 0.35)
		env.ambient_light_energy = amb_e * (1.0 - dark * 0.5)
		env.fog_light_color = uw.darkened(dark * 0.3)
		env.fog_light_energy = 1.0
		env.fog_density = float(_mix("underwater_density")) * (1.0 + dark) * underwater_fog_scale
		env.fog_sky_affect = 1.0
		env.fog_enabled = true    # underwater distance fade is part of the look on every tier
		sun.light_color = sun_col.lerp(uw.lightened(0.5), 0.55)
		sun.light_energy = sun_e * 0.6
	else:
		var top: Color = _mix("sky_top")
		var hor: Color = _mix("sky_horizon")
		var grey := STORM_GREY.darkened(0.2)
		_sky_mat.sky_top_color = top.lerp(grey, dark)
		_sky_mat.sky_horizon_color = hor.lerp(STORM_GREY, dark)
		_sky_mat.ground_horizon_color = hor.lerp(STORM_GREY, dark)
		_sky_mat.ground_bottom_color = (_mix("water_abyss") as Color).lerp(grey, dark)
		_sky_mat.sun_angle_max = 12.0
		_sky_mat.sky_energy_multiplier = 1.0 - dark * 0.45
		env.background_mode = Environment.BG_SKY
		env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
		env.ambient_light_color = ambient.lerp(STORM_GREY, dark * 0.7)
		env.ambient_light_energy = amb_e * (1.0 - dark * 0.3)
		var fog: Color = _mix("fog")
		env.fog_light_color = fog.lerp(STORM_GREY, dark)
		env.fog_light_energy = 1.0
		env.fog_density = float(_mix("fog_density")) * float(w.fog) * fog_scale
		env.fog_sky_affect = 0.35 + 0.5 * clampf(float(w.fog) / 5.0, 0.0, 1.0)
		sun.light_color = sun_col.lerp(STORM_GREY.lightened(0.4), dark)
		sun.light_energy = sun_e
	sun.rotation_degrees = sun_rotation
	sun.shadow_enabled = bool(OLQuality.get_setting("sun_shadows")) and not underwater
	sun.shadow_opacity = 0.65
	sun.directional_shadow_max_distance = 60.0
	sun.light_specular = 0.6


static func _is_compat() -> bool:
	return RenderingServer.get_current_rendering_method() == "gl_compatibility"
