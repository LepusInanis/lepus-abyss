class_name VLPalette
extends Resource
## Biome colour palette. Generators read colours by key (`c(&"leaf_a")`), shaders read the
## cover / water / atmosphere values. Create custom biomes by duplicating a preset and
## overriding keys, or by saving a .tres with your own `colors` dictionary.

## Lepus Inanis brand accents (black, white, violet) shared by every palette.
const LEPUS_INK := Color(0.07, 0.06, 0.09)
const LEPUS_BONE := Color(0.94, 0.93, 0.96)
const LEPUS_VIOLET := Color(0.52, 0.30, 0.86)
const LEPUS_VIOLET_GLOW := Color(0.74, 0.50, 1.0)

@export var biome_id: StringName = &"meadow"
@export var colors: Dictionary = {}
## Colour that covers upward-facing surfaces of props (moss, snow, sand dust).
@export var cover_color := Color(0.27, 0.42, 0.16)
@export_range(0.0, 1.0) var cover_amount := 0.35
## Permanent snow on every upward surface (buildings included), e.g. tundra.
@export_range(0.0, 1.0) var snow_amount := 0.0
@export var water_shallow := Color(0.30, 0.72, 0.70)
@export var water_deep := Color(0.07, 0.28, 0.42)
@export var sky_top := Color(0.36, 0.58, 0.86)
@export var sky_horizon := Color(0.78, 0.86, 0.92)
@export var fog_color := Color(0.75, 0.83, 0.90)
@export var sun_color := Color(1.0, 0.95, 0.85)
@export var ambient_color := Color(0.62, 0.68, 0.78)

const BASE := {
	&"bark": Color(0.40, 0.29, 0.21), &"bark_dark": Color(0.27, 0.19, 0.14),
	&"wood": Color(0.62, 0.45, 0.30), &"wood_light": Color(0.86, 0.70, 0.50), &"wood_dark": Color(0.40, 0.27, 0.18),
	&"leaf_a": Color(0.25, 0.50, 0.20), &"leaf_b": Color(0.38, 0.62, 0.24), &"leaf_c": Color(0.58, 0.76, 0.32),
	&"conifer_a": Color(0.14, 0.34, 0.25), &"conifer_b": Color(0.24, 0.48, 0.32),
	&"birch_leaf": Color(0.55, 0.72, 0.28),
	&"grass_root": Color(0.20, 0.40, 0.14), &"grass_tip": Color(0.56, 0.76, 0.30), &"grass_dry": Color(0.76, 0.70, 0.40),
	&"flower_1": Color(0.96, 0.95, 0.92), &"flower_2": Color(0.98, 0.78, 0.25), &"flower_3": Color(0.90, 0.36, 0.42),
	&"flower_4": Color(0.58, 0.40, 0.90), &"flower_center": Color(0.98, 0.82, 0.30),
	&"mushroom_cap": Color(0.82, 0.24, 0.18), &"mushroom_cap_b": Color(0.72, 0.52, 0.32), &"mushroom_stem": Color(0.93, 0.90, 0.82),
	&"rock": Color(0.52, 0.52, 0.53), &"rock_dark": Color(0.36, 0.36, 0.39), &"rock_light": Color(0.68, 0.67, 0.65),
	&"moss": Color(0.34, 0.50, 0.20),
	&"soil": Color(0.43, 0.31, 0.22), &"soil_dark": Color(0.30, 0.21, 0.15),
	&"sand": Color(0.90, 0.81, 0.60), &"snow": Color(0.93, 0.96, 1.0),
	&"berry": Color(0.80, 0.16, 0.30), &"fruit": Color(0.95, 0.45, 0.20),
	&"reed": Color(0.52, 0.60, 0.30), &"cattail": Color(0.38, 0.24, 0.15),
	&"cactus": Color(0.30, 0.55, 0.35),
	&"stone_block": Color(0.60, 0.59, 0.57), &"mortar": Color(0.42, 0.40, 0.38),
	&"thatch": Color(0.80, 0.66, 0.36), &"shingle": Color(0.47, 0.30, 0.24),
	&"iron": Color(0.22, 0.22, 0.25), &"cloth": Color(0.92, 0.90, 0.86),
	&"accent": LEPUS_VIOLET, &"accent_glow": LEPUS_VIOLET_GLOW, &"ink": LEPUS_INK, &"bone": LEPUS_BONE,
	&"crystal": Color(0.62, 0.42, 0.95), &"glow_warm": Color(1.0, 0.72, 0.36),
	&"ore_copper": Color(0.86, 0.48, 0.24), &"ore_copper_patina": Color(0.30, 0.70, 0.60),
	&"ore_iron": Color(0.62, 0.34, 0.24), &"ore_gold": Color(1.0, 0.80, 0.26),
	&"ore_coal": Color(0.10, 0.10, 0.11), &"ore_silver": Color(0.84, 0.88, 0.92),
}

static var _presets: Dictionary = {}


func c(key: StringName) -> Color:
	if colors.has(key):
		return colors[key]
	if BASE.has(key):
		return BASE[key]
	push_warning("VLPalette: unknown colour key '%s'" % key)
	return Color.MAGENTA


## Colour jittered in HSV, deterministic through the given rng.
func cj(key: StringName, rng: RandomNumberGenerator, hue := 0.02, sat := 0.06, val := 0.08) -> Color:
	return jitter(c(key), rng, hue, sat, val)


static func jitter(col: Color, rng: RandomNumberGenerator, hue := 0.02, sat := 0.06, val := 0.08) -> Color:
	var h := fposmod(col.h + rng.randf_range(-hue, hue), 1.0)
	var s := clampf(col.s + rng.randf_range(-sat, sat), 0.0, 1.0)
	var v := clampf(col.v + rng.randf_range(-val, val), 0.0, 1.0)
	return Color.from_hsv(h, s, v, col.a)


static func list_presets() -> PackedStringArray:
	return PackedStringArray(["meadow", "forest", "autumn", "beach", "desert", "tundra", "swamp", "abyss"])


static func preset(id: StringName) -> VLPalette:
	if _presets.has(id):
		return _presets[id]
	var p := VLPalette.new()
	p.biome_id = id
	match id:
		&"meadow":
			p.colors = {}
			p.cover_amount = 0.30
		&"forest":
			p.colors = {
				&"leaf_a": Color(0.13, 0.36, 0.18), &"leaf_b": Color(0.20, 0.47, 0.22), &"leaf_c": Color(0.36, 0.60, 0.26),
				&"grass_root": Color(0.12, 0.30, 0.12), &"grass_tip": Color(0.36, 0.58, 0.24),
				&"conifer_a": Color(0.09, 0.27, 0.21), &"conifer_b": Color(0.17, 0.40, 0.28),
				&"soil": Color(0.33, 0.24, 0.17),
			}
			p.cover_color = Color(0.24, 0.44, 0.18)
			p.cover_amount = 0.55
			p.fog_color = Color(0.62, 0.74, 0.70)
			p.ambient_color = Color(0.52, 0.62, 0.62)
		&"autumn":
			p.colors = {
				&"leaf_a": Color(0.78, 0.32, 0.14), &"leaf_b": Color(0.92, 0.55, 0.18), &"leaf_c": Color(0.98, 0.78, 0.32),
				&"birch_leaf": Color(0.96, 0.78, 0.24),
				&"grass_root": Color(0.40, 0.42, 0.16), &"grass_tip": Color(0.80, 0.70, 0.36),
				&"flower_3": Color(0.86, 0.30, 0.22),
			}
			p.cover_color = Color(0.62, 0.42, 0.18)
			p.cover_amount = 0.30
			p.sky_horizon = Color(0.95, 0.85, 0.72)
			p.fog_color = Color(0.92, 0.82, 0.70)
			p.sun_color = Color(1.0, 0.86, 0.66)
		&"beach":
			p.colors = {
				&"grass_root": Color(0.44, 0.56, 0.24), &"grass_tip": Color(0.80, 0.82, 0.48),
				&"leaf_a": Color(0.20, 0.52, 0.26), &"leaf_b": Color(0.32, 0.66, 0.30), &"leaf_c": Color(0.54, 0.80, 0.36),
				&"rock": Color(0.70, 0.64, 0.56), &"rock_dark": Color(0.52, 0.47, 0.42), &"rock_light": Color(0.84, 0.79, 0.70),
				&"soil": Color(0.82, 0.70, 0.50),
			}
			p.cover_color = Color(0.92, 0.84, 0.64)
			p.cover_amount = 0.25
			p.water_shallow = Color(0.28, 0.86, 0.80)
			p.water_deep = Color(0.05, 0.38, 0.58)
			p.sky_top = Color(0.30, 0.60, 0.92)
		&"desert":
			p.colors = {
				&"grass_root": Color(0.60, 0.56, 0.30), &"grass_tip": Color(0.86, 0.78, 0.50),
				&"rock": Color(0.78, 0.52, 0.36), &"rock_dark": Color(0.60, 0.38, 0.26), &"rock_light": Color(0.90, 0.68, 0.50),
				&"soil": Color(0.80, 0.58, 0.38), &"sand": Color(0.94, 0.78, 0.52),
				&"leaf_a": Color(0.42, 0.50, 0.26), &"leaf_b": Color(0.56, 0.60, 0.32), &"leaf_c": Color(0.70, 0.72, 0.42),
			}
			p.cover_color = Color(0.94, 0.80, 0.56)
			p.cover_amount = 0.40
			p.sky_horizon = Color(0.96, 0.88, 0.74)
			p.fog_color = Color(0.94, 0.84, 0.70)
			p.sun_color = Color(1.0, 0.92, 0.78)
		&"tundra":
			p.colors = {
				&"leaf_a": Color(0.20, 0.36, 0.32), &"leaf_b": Color(0.30, 0.46, 0.40), &"leaf_c": Color(0.62, 0.74, 0.72),
				&"conifer_a": Color(0.10, 0.26, 0.26), &"conifer_b": Color(0.18, 0.36, 0.34),
				&"grass_root": Color(0.40, 0.48, 0.42), &"grass_tip": Color(0.80, 0.84, 0.78),
				&"rock": Color(0.50, 0.54, 0.60), &"rock_dark": Color(0.34, 0.37, 0.44), &"rock_light": Color(0.70, 0.74, 0.80),
				&"soil": Color(0.40, 0.38, 0.40),
			}
			p.cover_color = Color(0.95, 0.97, 1.0)
			p.cover_amount = 0.75
			p.snow_amount = 0.5
			p.water_shallow = Color(0.46, 0.74, 0.84)
			p.water_deep = Color(0.10, 0.26, 0.40)
			p.sky_top = Color(0.52, 0.66, 0.86)
			p.sky_horizon = Color(0.86, 0.90, 0.96)
			p.fog_color = Color(0.86, 0.90, 0.96)
			p.sun_color = Color(0.92, 0.95, 1.0)
			p.ambient_color = Color(0.70, 0.76, 0.86)
		&"swamp":
			p.colors = {
				&"leaf_a": Color(0.22, 0.32, 0.14), &"leaf_b": Color(0.34, 0.42, 0.18), &"leaf_c": Color(0.50, 0.56, 0.24),
				&"grass_root": Color(0.20, 0.26, 0.12), &"grass_tip": Color(0.48, 0.54, 0.24),
				&"bark": Color(0.30, 0.26, 0.20), &"bark_dark": Color(0.20, 0.17, 0.13),
				&"soil": Color(0.26, 0.22, 0.16), &"rock": Color(0.40, 0.42, 0.38),
				&"mushroom_cap": Color(0.60, 0.70, 0.30),
			}
			p.cover_color = Color(0.30, 0.40, 0.16)
			p.cover_amount = 0.70
			p.water_shallow = Color(0.36, 0.46, 0.26)
			p.water_deep = Color(0.12, 0.18, 0.12)
			p.sky_horizon = Color(0.74, 0.80, 0.70)
			p.fog_color = Color(0.58, 0.66, 0.54)
			p.ambient_color = Color(0.52, 0.58, 0.50)
		&"abyss":
			p.colors = {
				&"bark": Color(0.12, 0.10, 0.15), &"bark_dark": Color(0.06, 0.05, 0.08),
				&"leaf_a": Color(0.30, 0.16, 0.48), &"leaf_b": Color(0.46, 0.26, 0.70), &"leaf_c": Color(0.70, 0.52, 0.92),
				&"conifer_a": Color(0.14, 0.10, 0.24), &"conifer_b": Color(0.28, 0.18, 0.44),
				&"grass_root": Color(0.12, 0.10, 0.20), &"grass_tip": Color(0.56, 0.44, 0.80),
				&"rock": Color(0.20, 0.19, 0.24), &"rock_dark": Color(0.10, 0.09, 0.13), &"rock_light": Color(0.36, 0.34, 0.42),
				&"soil": Color(0.27, 0.21, 0.34), &"soil_dark": Color(0.15, 0.12, 0.20),
				&"flower_1": Color(0.96, 0.94, 1.0), &"flower_2": Color(0.80, 0.66, 1.0),
				&"mushroom_cap": Color(0.62, 0.36, 0.96), &"mushroom_stem": Color(0.88, 0.86, 0.95),
				&"sand": Color(0.36, 0.32, 0.42),
			}
			p.cover_color = Color(0.86, 0.84, 0.96)
			p.cover_amount = 0.20
			p.water_shallow = Color(0.44, 0.30, 0.72)
			p.water_deep = Color(0.06, 0.04, 0.12)
			p.sky_top = Color(0.10, 0.07, 0.18)
			p.sky_horizon = Color(0.40, 0.28, 0.56)
			p.fog_color = Color(0.30, 0.22, 0.42)
			p.sun_color = Color(0.80, 0.74, 1.0)
			p.ambient_color = Color(0.42, 0.36, 0.60)
		_:
			push_warning("VLPalette: unknown preset '%s', using meadow" % id)
			return preset(&"meadow")
	_presets[id] = p
	return p
