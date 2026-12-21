class_name OLQuality
extends RefCounted
## Four quality tiers for the ocean library (LOW, MEDIUM, HIGH, ULTRA).
##   OLQuality.set_level(OLQuality.MEDIUM)   # before or after building: live nodes follow
## Nothing here touches project settings.

enum { LOW, MEDIUM, HIGH, ULTRA }
const NAMES := ["low", "medium", "high", "ultra"]

const SETTINGS := {
	"lod_scale": [0.6, 0.85, 1.0, 1.4],          ## multiplies every LOD distance
	"draw_distance": [70.0, 100.0, 140.0, 220.0], ## end of the last LOD (m, + camera offset)
	"density": [0.35, 0.6, 1.0, 1.5],           ## scatter / school instance density
	"max_lights": [2, 4, 8, 12],                ## dynamic OmniLights at once (OLLightBudget)
	"light_shadows": [0, 0, 0, 2],              ## nearest key lights with shadows
	"particles": [0.0, 0.5, 1.0, 1.5],          ## particle amount multiplier (0 = none)
	"glow": [false, true, true, true],          ## Environment glow (bloom)
	"sun_shadows": [false, true, true, true],   ## directional sun shadows
	"ocean_step": [4.0, 3.0, 2.0, 1.5],         ## OLOcean grid spacing near the camera (m)
	"ocean_size": [120.0, 160.0, 220.0, 300.0], ## OLOcean detailed patch size (m); a flat skirt reaches the horizon
	"waves": [2, 3, 4, 4],                      ## Gerstner wave components
	"rays": [false, false, true, true],         ## underwater light shafts (OLLightRays)
	"fog": [true, true, true, true],
}

static var level := HIGH
static var _listeners: Array[Callable] = []


static func set_level(l: int) -> void:
	level = clampi(l, LOW, ULTRA)
	OLMaterials.apply_quality(level)
	for c in _listeners.duplicate():
		if c.is_valid():
			c.call(level)
		else:
			_listeners.erase(c)


static func get_setting(key: String) -> Variant:
	return SETTINGS[key][level]


static func listen(c: Callable) -> void:
	if not _listeners.has(c):
		_listeners.append(c)


static func unlisten(c: Callable) -> void:
	_listeners.erase(c)


## Desktop HIGH; mobile MEDIUM, LOW with the Compatibility renderer.
static func detect_default() -> int:
	if OS.has_feature("mobile") or OS.has_feature("android") or OS.has_feature("ios"):
		var compat := str(ProjectSettings.get_setting("rendering/renderer/rendering_method.mobile", "")) == "gl_compatibility"
		return LOW if compat else MEDIUM
	if OS.has_feature("web"):
		return MEDIUM
	return HIGH
