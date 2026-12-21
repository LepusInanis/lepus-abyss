class_name ULQuality
extends RefCounted
## Four quality tiers for the underground library (LOW, MEDIUM, HIGH, ULTRA).
##   ULQuality.set_level(ULQuality.MEDIUM)   # before or after building: live nodes follow
## Settings scale LOD distances, scatter density, the dynamic-light budget, particles and
## post-processing. Nothing here touches project settings.

enum { LOW, MEDIUM, HIGH, ULTRA }
const NAMES := ["low", "medium", "high", "ultra"]

const SETTINGS := {
	"lod_scale": [0.6, 0.85, 1.0, 1.4],          ## multiplies every LOD / draw distance
	"draw_distance": [45.0, 60.0, 80.0, 120.0],  ## end of the last LOD (m, + camera offset)
	"density": [0.35, 0.6, 1.0, 1.5],           ## scatter (MultiMesh) instance density
	"max_lights": [2, 4, 8, 12],                ## dynamic OmniLights enabled at once (ULLightBudget)
	"light_shadows": [0, 0, 0, 2],              ## lights of priority >= this... count with shadows
	"particles": [0.0, 0.5, 1.0, 1.5],          ## particle amount multiplier (0 = none)
	"glow": [false, true, true, true],          ## Environment glow (bloom) of crystals, lava, runes
	"fog": [true, true, true, true],            ## depth fog (cheap, also hides the draw distance)
	"ssao": [false, false, false, true],        ## Forward+ only, ignored elsewhere
	"fill_shadows": [false, true, true, true],  ## shadows of the directional fill light
}

static var level := HIGH
static var _listeners: Array[Callable] = []


static func set_level(l: int) -> void:
	level = clampi(l, LOW, ULTRA)
	ULMaterials.apply_quality(level)
	for c in _listeners.duplicate():
		if c.is_valid():
			c.call(level)
		else:
			_listeners.erase(c)


static func get_setting(key: String) -> Variant:
	return SETTINGS[key][level]


## Live nodes (scatter, light budget, atmosphere) re-apply themselves when the tier changes.
static func listen(c: Callable) -> void:
	if not _listeners.has(c):
		_listeners.append(c)


static func unlisten(c: Callable) -> void:
	_listeners.erase(c)


## Sensible default per platform: desktop HIGH; mobile MEDIUM, LOW with the Compatibility renderer.
static func detect_default() -> int:
	if OS.has_feature("mobile") or OS.has_feature("android") or OS.has_feature("ios"):
		var compat := str(ProjectSettings.get_setting("rendering/renderer/rendering_method.mobile", "")) == "gl_compatibility"
		return LOW if compat else MEDIUM
	if OS.has_feature("web"):
		return MEDIUM
	return HIGH
