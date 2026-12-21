class_name VLQuality
extends RefCounted
## Scalable quality presets. Nothing here measures performance: tiers are budgets that the
## game picks (e.g. LOW for old Android GPUs, MEDIUM default on Android, HIGH/ULTRA on Windows).

enum Level { LOW, MEDIUM, HIGH, ULTRA }

const PRESETS := {
	Level.LOW: {
		"max_variants": 2,           # distinct meshes per scattered asset (draw calls!)
		"name": "low",
		"density_scale": 0.45,        # scatter density multiplier
		"lod_distance_scale": 0.6,    # multiplies every visibility range
		"grass_distance": 16.0,       # grass ring radius around the camera focus
		"max_lod": 1,                 # finest LOD index allowed (1 = never use LOD0 detail)
		"tree_shadows": false,
		"prop_shadows": false,
		"light_shadows": false,
		"water_high": false,
		"particles_scale": 0.35,
		"fire_embers": false,
		"fog_quality": 0,             # 0 depth fog, 1 + height fog, 2 + volumetric (Forward+ only)
		"glow": false,
		"ssao": false,
		"wind": true,
		"max_lights": 2,
	},
	Level.MEDIUM: {
		"max_variants": 3,           # distinct meshes per scattered asset (draw calls!)
		"name": "medium",
		"density_scale": 0.7,
		"lod_distance_scale": 0.8,
		"grass_distance": 26.0,
		"max_lod": 0,
		"tree_shadows": true,
		"prop_shadows": false,
		"light_shadows": false,
		"water_high": true,
		"particles_scale": 0.6,
		"fire_embers": true,
		"fog_quality": 1,
		"glow": false,
		"ssao": false,
		"wind": true,
		"max_lights": 4,
	},
	Level.HIGH: {
		"max_variants": 4,           # distinct meshes per scattered asset (draw calls!)
		"name": "high",
		"density_scale": 1.0,
		"lod_distance_scale": 1.0,
		"grass_distance": 40.0,
		"max_lod": 0,
		"tree_shadows": true,
		"prop_shadows": true,
		"light_shadows": false,
		"water_high": true,
		"particles_scale": 1.0,
		"fire_embers": true,
		"fog_quality": 1,
		"glow": true,
		"ssao": false,
		"wind": true,
		"max_lights": 8,
	},
	Level.ULTRA: {
		"max_variants": 6,           # distinct meshes per scattered asset (draw calls!)
		"name": "ultra",
		"density_scale": 1.3,
		"lod_distance_scale": 1.5,
		"grass_distance": 60.0,
		"max_lod": 0,
		"tree_shadows": true,
		"prop_shadows": true,
		"light_shadows": true,
		"water_high": true,
		"particles_scale": 1.5,
		"fire_embers": true,
		"fog_quality": 2,
		"glow": true,
		"ssao": true,
		"wind": true,
		"max_lights": 16,
	},
}

static var level: Level = Level.MEDIUM
## Callables invoked with the new level after set_level() (e.g. scatter nodes rebuilding).
static var listeners: Array[Callable] = []


static func get_setting(key: String) -> Variant:
	return PRESETS[level][key]


static func set_level(new_level: Level) -> void:
	level = new_level
	VLMaterials.set_water_high_quality(get_setting("water_high"))
	for c in listeners.duplicate():
		if c.is_valid():
			c.call(new_level)
		else:
			listeners.erase(c)


## Reasonable default: MEDIUM on mobile / web, HIGH on desktop, LOW when the Compatibility
## renderer runs on a mobile OS (usually the weakest devices).
static func detect_default() -> Level:
	var mobile := OS.has_feature("mobile") or OS.has_feature("android") or OS.has_feature("ios")
	var method := str(ProjectSettings.get_setting("rendering/renderer/rendering_method", "forward_plus"))
	if mobile:
		if method == "gl_compatibility":
			return Level.LOW
		return Level.MEDIUM
	if OS.has_feature("web"):
		return Level.MEDIUM
	return Level.HIGH


static func level_name(l: Level) -> String:
	return PRESETS[l]["name"]


static func is_forward_plus() -> bool:
	return RenderingServer.get_current_rendering_method() == "forward_plus"
