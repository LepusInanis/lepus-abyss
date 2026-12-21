class_name VBPresets
extends RefCounted
## One switch for the graphics presets of all four Lepus visual libraries.
## The libraries keep their own tier tables; this only sets the same tier everywhere.
## The character library has no tier table of its own: its demo gets the visual-library tier
## (environment) plus the LOD distance scale below.

enum { LOW, MEDIUM, HIGH, ULTRA }
const NAMES := ["LOW", "MEDIUM", "HIGH", "ULTRA"]
const CL_LOD_SCALE := [0.6, 0.85, 1.0, 1.4]

static var level := HIGH


static func apply(l: int) -> void:
	level = clampi(l, LOW, ULTRA)
	VLQuality.set_level(level as VLQuality.Level)
	ULQuality.set_level(level)
	OLQuality.set_level(level)


static func name_of(l: int) -> String:
	return NAMES[clampi(l, 0, 3)]


## Levels currently active in each library (for tests and the report).
static func snapshot() -> Dictionary:
	return {"visual": int(VLQuality.level), "underground": ULQuality.level, "ocean": OLQuality.level, "character_lod_scale": CL_LOD_SCALE[level]}


## Default for this device: the visual library's detection (mobile → lower tiers).
static func detect_default() -> int:
	return int(VLQuality.detect_default())
