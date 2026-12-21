class_name ULAtmosphere
extends RefCounted
## Per-biome Environment + fill light. Underground scenes have no sky: ambient comes from a
## flat colour, depth comes from fog, and a weak directional "fill" keeps silhouettes readable
## on small screens. Glow (bloom) is enabled from MEDIUM up; it works on the Compatibility
## renderer. Use blend_into() to cross-fade between biomes without allocating new resources.

## Builds a new Environment for a biome at the current quality level.
static func environment(biome: StringName) -> Environment:
	var env := Environment.new()
	apply(env, ULPalette.preset(biome))
	return env


## Writes biome settings into an existing Environment (cheap; safe every frame).
static func apply(env: Environment, pal: ULPalette, q := -1) -> void:
	if q < 0:
		q = ULQuality.level
	env.background_mode = Environment.BG_COLOR
	env.background_color = pal.background
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = pal.ambient
	env.ambient_light_energy = pal.ambient_energy
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	# Mobile / Forward+ linearise vertex colours (see ul_common.gdshaderinc) and read darker.
	env.tonemap_exposure = 1.05 if _is_compat() else 1.3
	env.tonemap_white = 6.0
	# fog_mode first: on 4.7 setting it after the density re-sends stale fog parameters
	env.fog_mode = Environment.FOG_MODE_EXPONENTIAL
	env.fog_enabled = bool(ULQuality.SETTINGS.fog[q])
	env.fog_light_color = pal.fog
	env.fog_density = pal.fog_density
	env.fog_sky_affect = 1.0
	env.glow_enabled = bool(ULQuality.SETTINGS.glow[q])
	env.glow_intensity = 0.9
	env.glow_strength = 1.0
	env.glow_bloom = 0.05
	env.glow_hdr_threshold = 0.9
	env.glow_blend_mode = Environment.GLOW_BLEND_MODE_SOFTLIGHT if q == ULQuality.MEDIUM else Environment.GLOW_BLEND_MODE_SCREEN
	for i in 7:
		env.set_glow_level(i, 1.0 if i in [1, 2, 3] or (i == 4 and q >= ULQuality.HIGH) else 0.0)
	env.ssao_enabled = bool(ULQuality.SETTINGS.ssao[q])
	env.adjustment_enabled = true
	env.adjustment_saturation = 1.08
	env.adjustment_contrast = 1.06


## Cross-fade env (and optional fill light) from palette a to b by t (0..1).
static func blend_into(env: Environment, a: StringName, b: StringName, t: float, fill: DirectionalLight3D = null) -> void:
	var pa := ULPalette.preset(a)
	var pb := ULPalette.preset(b)
	apply(env, pb if t >= 0.5 else pa)
	env.background_color = pa.background.lerp(pb.background, t)
	env.ambient_light_color = pa.ambient.lerp(pb.ambient, t)
	env.ambient_light_energy = lerpf(pa.ambient_energy, pb.ambient_energy, t)
	env.fog_light_color = pa.fog.lerp(pb.fog, t)
	env.fog_density = lerpf(pa.fog_density, pb.fog_density, t)
	if fill:
		fill.light_color = _fill_color(pa).lerp(_fill_color(pb), t)


static func _is_compat() -> bool:
	return RenderingServer.get_current_rendering_method() == "gl_compatibility"


static func _fill_color(pal: ULPalette) -> Color:
	return pal.ambient.lerp(pal.light_color, 0.35).lightened(0.25)


## Weak top-down key/fill light (no shadows on LOW/MEDIUM). Add once per scene.
static func make_fill(biome: StringName) -> DirectionalLight3D:
	var pal := ULPalette.preset(biome)
	var d := DirectionalLight3D.new()
	d.name = "ULFill"
	d.light_color = _fill_color(pal)
	d.light_energy = 0.8
	d.rotation_degrees = Vector3(-62, -35, 0)
	d.shadow_enabled = bool(ULQuality.SETTINGS.fill_shadows[ULQuality.level])
	d.shadow_opacity = 0.6
	d.directional_shadow_max_distance = 40.0
	d.light_specular = 0.25
	return d


## WorldEnvironment + fill light for a biome, ready to add to a scene.
static func make(biome: StringName) -> Node3D:
	var root := Node3D.new()
	root.name = "ULAtmosphere"
	var we := WorldEnvironment.new()
	we.environment = environment(biome)
	root.add_child(we)
	root.add_child(make_fill(biome))
	return root
