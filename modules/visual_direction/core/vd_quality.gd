class_name VDQuality
extends RefCounted
## Four graphics presets with visible differences. Android values are capped to settings that
## avoid the riskiest GPU load (see README "ULTRA on Android"): the shadow atlas never exceeds
## 2048 and MSAA never exceeds 2x on mobile, and the 3D resolution scale stays <= 1.0.
##
##   VDQuality.apply(viewport, sun, VDQuality.HIGH)   # viewport + directional light
##   VDQuality.get_preset(VDQuality.HIGH).grass         # vegetation density factor

enum { LOW, MEDIUM, HIGH, ULTRA }
const NAMES := ["LOW", "MEDIUM", "HIGH", "ULTRA"]
const MSAA := VDRenderTarget.MSAA

## lod: geometry level of trees / buildings (0 = finest); grass / flowers: density factors;
## shadow: atlas size (0 = no shadows); shadow_dist: metres; lights: dynamic OmniLight budget;
## scale: 3D render scale; msaa: 0/2/4; glow: post glow allowed; detail: terrain detail texture;
## water: wave detail; rim: rim light; motes: floating particles factor; fade_grass: metres.
const PRESETS := [
	{"lod": 2, "grass": 0.0, "flowers": 0.35, "shadow": 0, "shadow_dist": 0.0, "lights": 1, "scale": 0.75,
		"msaa": 0, "glow": false, "detail": false, "water": 0.0, "rim": 0.0, "motes": 0.0, "fade_grass": 0.0,
		"terrain_step": 1.0, "fire_cards": 2, "far": 70.0},
	{"lod": 1, "grass": 0.45, "flowers": 0.7, "shadow": 1024, "shadow_dist": 28.0, "lights": 3, "scale": 0.85,
		"msaa": 0, "glow": false, "detail": true, "water": 0.6, "rim": 0.0, "motes": 0.4, "fade_grass": 26.0,
		"terrain_step": 0.75, "fire_cards": 3, "far": 90.0},
	{"lod": 0, "grass": 1.0, "flowers": 1.0, "shadow": 2048, "shadow_dist": 40.0, "lights": 6, "scale": 1.0,
		"msaa": 2, "glow": true, "detail": true, "water": 1.0, "rim": 0.15, "motes": 1.0, "fade_grass": 34.0,
		"terrain_step": 0.5, "fire_cards": 4, "far": 120.0},
	{"lod": 0, "grass": 1.7, "flowers": 1.5, "shadow": 4096, "shadow_dist": 55.0, "lights": 10, "scale": 1.0,
		"msaa": 4, "glow": true, "detail": true, "water": 1.0, "rim": 0.25, "motes": 1.6, "fade_grass": 46.0,
		"terrain_step": 0.4, "fire_cards": 5, "far": 160.0},
]


## Diagnostic / safe-mode overrides laid over every preset (TASK-ART-010 night test). Keys:
## glow (bool), msaa (0/2/4), scale (float), omni (int, real point lights), sun_shadow (bool),
## sun (false = no direct contribution), sun_energy (absolute test value), shadow_dist (metres).
## VDAtmosphere applies energy every blend frame. Only sun_shadow changes the shadow pass.
static var overrides := {}
## Desktop runs that should use the mobile caps (screenshots, probes: --mobile).
static var simulate_mobile := false


static func is_mobile() -> bool:
	return simulate_mobile or OS.has_feature("mobile")


static func get_preset(level: int, mobile: bool = OS.has_feature("mobile"), post := false) -> Dictionary:
	var p: Dictionary = (PRESETS[clampi(level, 0, 3)] as Dictionary).duplicate()
	mobile = mobile or simulate_mobile
	p.sun_shadow = true
	p.sun = true
	if mobile:
		p.shadow = mini(p.shadow, 2048)
		p.msaa = mini(p.msaa, 2)
		# Night performance (TASK-ART-010): the glow post effect makes the Compatibility renderer
		# draw the 3D scene into intermediate (with MSAA: multisampled) buffers and resolve them
		# every frame; it only switched on in the evening and at night. On mobile the look keeps
		# its glow through emissive materials and VDLightBudget halos instead.
		p.glow = false
	# real point lights: VDLightBudget caps (mobile 0/1/2/3); every other source is a cheap fake
	p.omni = VDLightBudget.cap_for(level, mobile)
	for k in overrides:
		p[k] = overrides[k]
	p.lights = p.omni
	p.requested_msaa = int(p.msaa)
	p.post = post or bool(p.glow)
	p.msaa = VDRenderTarget.samples(p.requested_msaa, p.scale, p.post, VDRenderTarget.guarded(mobile))
	return p


static func apply(view: Viewport, sun: DirectionalLight3D, level: int,
		trace: Callable = Callable(), post := false) -> Dictionary:
	var p := get_preset(level, is_mobile(), post)
	if view:
		VDRenderTarget.apply(view, p.scale, p.requested_msaa, p.post, VDRenderTarget.guarded(is_mobile()), trace)
	if sun:
		# Keep the directional in the scene even at exactly zero energy.
		var shadows := int(p.shadow) > 0 and bool(p.sun_shadow)
		if sun.shadow_enabled != shadows:
			sun.shadow_enabled = shadows
		if p.shadow > 0:
			RenderingServer.directional_shadow_atlas_set_size(p.shadow, true)
			sun.directional_shadow_max_distance = p.shadow_dist
			sun.directional_shadow_mode = DirectionalLight3D.SHADOW_ORTHOGONAL if level < HIGH else DirectionalLight3D.SHADOW_PARALLEL_2_SPLITS
			sun.shadow_blur = 1.0 if level < ULTRA else 1.5
	RenderingServer.directional_soft_shadow_filter_set_quality(
		[RenderingServer.SHADOW_QUALITY_HARD, RenderingServer.SHADOW_QUALITY_SOFT_VERY_LOW,
		RenderingServer.SHADOW_QUALITY_SOFT_LOW, RenderingServer.SHADOW_QUALITY_SOFT_MEDIUM][level])
	return p
