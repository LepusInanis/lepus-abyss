class_name VLAtmosphere
extends Node3D
## Sky, sun / moon, ambient light, tonemapping and fog for one biome, with a day-night cycle.
## Drop one into the scene (it creates its own WorldEnvironment + DirectionalLight3D) or call
## `apply_to(env, sun)` to drive nodes the game already owns.
## Quality-dependent extras: glow (HIGH+), SSAO and volumetric fog (ULTRA, Forward+ only).

@export var biome: StringName = &"meadow":
	set(v):
		biome = v
		if is_inside_tree():
			_apply()
## 0.0 = midnight, 0.25 = sunrise, 0.5 = noon, 0.75 = sunset.
@export_range(0.0, 1.0) var time_of_day := 0.4:
	set(v):
		time_of_day = fposmod(v, 1.0)
		if is_inside_tree():
			_apply()
## Seconds for a full day when `advance_time` is on.
@export var day_length := 600.0
@export var advance_time := false
## Extra fog from weather, 0..1.
@export_range(0.0, 1.0) var fog_amount := 0.0:
	set(v):
		fog_amount = clampf(v, 0.0, 1.0)
		if is_inside_tree():
			_apply()
## Weather darkening (clouds), 0..1.
@export_range(0.0, 1.0) var overcast := 0.0:
	set(v):
		overcast = clampf(v, 0.0, 1.0)
		if is_inside_tree():
			_apply()
## Shadow distance for the sun (metres), measured from the camera.
@export var shadow_distance := 90.0
## Distance from the camera to its focus point. Depth fog starts behind the focus so an
## isometric view stays crisp in clear weather.
@export var camera_distance := 40.0

var world_env: WorldEnvironment
var sun: DirectionalLight3D
var environment: Environment
var sky_material: ProceduralSkyMaterial


func _ready() -> void:
	world_env = WorldEnvironment.new()
	world_env.name = "WorldEnvironment"
	environment = Environment.new()
	sky_material = ProceduralSkyMaterial.new()
	var sky := Sky.new()
	sky.sky_material = sky_material
	sky.radiance_size = Sky.RADIANCE_SIZE_64
	environment.sky = sky
	environment.background_mode = Environment.BG_SKY
	world_env.environment = environment
	add_child(world_env)
	sun = DirectionalLight3D.new()
	sun.name = "Sun"
	add_child(sun)
	_apply()


func _process(delta: float) -> void:
	if advance_time and day_length > 0.0:
		time_of_day = time_of_day + delta / day_length


## Daylight factor: 1 at noon, 0 at night, smooth at dawn / dusk.
func daylight() -> float:
	var sun_h := -cos(time_of_day * TAU)
	return smoothstep(-0.15, 0.25, sun_h)


func _apply() -> void:
	if environment == null:
		return
	apply_to(environment, sun)


## Configures an existing Environment + light (the game can own them).
func apply_to(env: Environment, light: DirectionalLight3D) -> void:
	var pal := VLPalette.preset(biome)
	var day := daylight()
	var sun_h := -cos(time_of_day * TAU)
	var dusk := clampf(1.0 - absf(sun_h) * 3.0, 0.0, 1.0) * smoothstep(-0.2, 0.05, sun_h)
	var night_sky_top := Color(0.03, 0.04, 0.10).lerp(VLPalette.LEPUS_INK, 0.3)
	var night_horizon := Color(0.10, 0.10, 0.22).lerp(VLPalette.LEPUS_VIOLET, 0.12)
	var dusk_horizon := Color(0.98, 0.58, 0.38).lerp(VLPalette.LEPUS_VIOLET_GLOW, 0.15)
	var top := night_sky_top.lerp(pal.sky_top, day)
	var horizon := night_horizon.lerp(pal.sky_horizon, day).lerp(dusk_horizon, dusk * 0.7)
	var grey := Color(0.55, 0.58, 0.62).lerp(night_sky_top, 1.0 - day)
	top = top.lerp(grey, overcast * 0.7)
	horizon = horizon.lerp(grey.lightened(0.1), overcast * 0.6)
	if sky_material != null and env.sky != null and env.sky.sky_material == sky_material:
		sky_material.sky_top_color = top
		sky_material.sky_horizon_color = horizon
		sky_material.ground_horizon_color = horizon.darkened(0.1)
		sky_material.ground_bottom_color = pal.c(&"soil").lerp(top, 0.3).darkened(0.4)
		sky_material.sun_angle_max = 20.0
		sky_material.sky_curve = 0.12
		sky_material.sky_energy_multiplier = lerpf(0.4, 1.0, day)
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	var amb := Color(0.16, 0.17, 0.30).lerp(pal.ambient_color, day).lerp(grey, overcast * 0.4)
	env.ambient_light_color = amb
	env.ambient_light_energy = lerpf(0.55, 0.75, day)
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	env.tonemap_exposure = 1.0
	env.tonemap_white = 6.0
	env.adjustment_enabled = true
	env.adjustment_saturation = lerpf(1.05, 0.85, overcast)
	env.adjustment_contrast = 1.05
	# glow makes crystals, lanterns and fire pop - HIGH and above
	env.glow_enabled = bool(VLQuality.get_setting("glow"))
	env.glow_intensity = 0.6
	env.glow_bloom = 0.05
	env.glow_hdr_threshold = 1.0
	env.glow_blend_mode = Environment.GLOW_BLEND_MODE_SOFTLIGHT
	var forward_plus := VLQuality.is_forward_plus()
	env.ssao_enabled = forward_plus and bool(VLQuality.get_setting("ssao"))
	env.ssao_radius = 1.5
	env.ssao_intensity = 1.2
	# fog: light depth fog always, height fog (ground mist) from MEDIUM, volumetric on ULTRA Forward+
	var fq := int(VLQuality.get_setting("fog_quality"))
	var fog_col := pal.fog_color.lerp(horizon, 0.5).lerp(grey, overcast * 0.5)
	env.fog_enabled = true
	env.fog_mode = Environment.FOG_MODE_DEPTH
	env.fog_light_color = fog_col
	env.fog_light_energy = lerpf(0.35, 1.0, day)
	env.fog_sun_scatter = 0.15 * day
	env.fog_depth_begin = camera_distance + lerpf(25.0, -camera_distance * 0.6, fog_amount)
	env.fog_depth_end = env.fog_depth_begin + lerpf(140.0, 45.0, fog_amount)
	env.fog_depth_curve = 1.4
	env.fog_density = lerpf(0.55, 0.92, fog_amount)
	env.fog_aerial_perspective = 0.0
	env.fog_sky_affect = 0.25 + fog_amount * 0.6
	if fq >= 1 and fog_amount > 0.01:
		# ground mist hugging the terrain (weather fog / rain)
		env.fog_height = 0.4 + fog_amount * 1.6
		env.fog_height_density = fog_amount * 0.35
	else:
		env.fog_height_density = 0.0
	env.volumetric_fog_enabled = forward_plus and fq >= 2 and fog_amount > 0.05
	if env.volumetric_fog_enabled:
		env.volumetric_fog_density = 0.01 + fog_amount * 0.04
		env.volumetric_fog_albedo = fog_col
		env.volumetric_fog_length = 48.0
	if light == null:
		return
	# sun path: rises in the east (+X), sets in the west, tilted towards the south
	var is_night := sun_h < -0.05
	var angle := time_of_day * TAU
	var elevation := sun_h if not is_night else -sun_h * 0.6
	var dir := Vector3(sin(angle) * 0.8, -maxf(elevation, 0.12), 0.55).normalized()
	if is_night:
		dir = Vector3(-sin(angle) * 0.6, -maxf(elevation, 0.25), 0.5).normalized()
	light.basis = Basis.looking_at(dir, Vector3.UP if absf(dir.y) < 0.99 else Vector3.FORWARD)
	var sun_col := pal.sun_color.lerp(Color(1.0, 0.62, 0.38), dusk)
	var moon_col := Color(0.62, 0.66, 0.95).lerp(VLPalette.LEPUS_VIOLET_GLOW, 0.2)
	light.light_color = moon_col if is_night else sun_col
	light.light_energy = (0.22 if is_night else lerpf(0.25, 1.15, day)) * lerpf(1.0, 0.45, overcast)
	light.shadow_enabled = bool(VLQuality.get_setting("tree_shadows"))
	light.shadow_opacity = lerpf(0.85, 0.5, overcast)
	light.directional_shadow_max_distance = shadow_distance
	light.directional_shadow_mode = DirectionalLight3D.SHADOW_PARALLEL_2_SPLITS
	light.shadow_blur = 1.5
	light.shadow_bias = 0.04
	light.shadow_normal_bias = 1.2
