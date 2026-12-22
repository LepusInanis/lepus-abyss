class_name VDStyle
extends RefCounted
## The three art-direction prototypes. One location, one camera, one set of objects; a style
## changes palettes, shape detail, vegetation and lighting only.
##   A Classic Fantasy  - soft colours, clean readable shapes, bright even light.
##   B Detailed Fantasy - richer materials and vegetation, warm directional light, deeper water.
##   C Abyss Fantasy    - natural world with restrained violet Abyss elements and mystery.
## Colours are sRGB hex strings (vertex colours, see vd_common.gdshaderinc).
##
## TASK-ART-009A (owner's decision): B is the main style, C a selectable look, A is archived.
## Geometry exists only for A (archive) and B; C is B's geometry with C's light, fog, grading and an
## abyss layer (crystals, runes, motes, violet light) - so B <-> C can blend smoothly at any quality
## preset (see look_light() and VDLocation.set_look()).

const IDS := [&"A", &"B", &"C"]
const NAMES := {&"A": "Classic Fantasy (archive)", &"B": "Detailed Fantasy", &"C": "Abyss Fantasy",
	&"auto": "Auto: B by day, C in the evening and at night"}
const NAMES_RU := {&"A": "Классическое фэнтези (архив)", &"B": "Детальное фэнтези", &"C": "Фэнтези Бездны",
	&"auto": "Авто: B днём, C вечером и ночью"}
## Looks offered to players (A stays in the development archive).
const LOOKS := [&"B", &"C", &"auto"]

## Palettes. Keys are used by the builders (VDNature, VDBuildings, VDLocation).
const PAL := {
	&"A": {
		"grass": "79a64e", "grass2": "8bb656", "grass_dark": "5f9440", "grass_dry": "b5b766",
		"grass_tip": "b7d872", "dirt": "c4a06c", "path": "d2b27d", "soil": "7a5638", "soil_wet": "5c3f2a",
		"sand": "e2cf98", "sand_wet": "b9a678", "lakebed": "8d8a5e",
		"rock": "aea89c", "rock_dark": "8a857c", "moss": "8fb257",
		"bark": "6e4f36", "bark_dark": "4e3726", "leaf_dark": "3f7a3a", "leaf": "62a046", "leaf_light": "88bb56",
		"pine_dark": "2f5f45", "pine": "3f7a52", "pine_light": "6ea56a",
		"birch": "eae6dc", "birch_mark": "3a3530", "birch_leaf": "8cc357", "birch_leaf_light": "a6cc62",
		"plank": "a8774c", "plank_dark": "7c5535", "beam": "6a4a30", "roof": "8f4d3a", "roof_dark": "6c3a2c",
		"stone": "b8ad9b", "stone_dark": "908676", "metal": "6c6e74", "metal_light": "a9adb5",
		"cloth": "e9e2cf", "rope": "c7ad7a", "window": "ffd27a", "ember": "ff8a3a",
		"water_shallow": "6cbfba", "water_deep": "246f8e", "foam": "f4fbf6",
		"flower1": "f4f1e6", "flower2": "f2c94c", "flower3": "c98fe0", "berry": "c9384a",
		"crop": "6fae3f", "crop_ripe": "e0b84a", "radish": "d94b6a",
		"abyss": "9b6cf0", "abyss_glow": "c6a6ff", "obsidian": "4a4552",
		"slime": "7fd6a8", "slime_core": "f4f8e0",
	},
	&"B": {
		"grass": "6f9a3f", "grass2": "8fb04c", "grass_dark": "4c7432", "grass_dry": "b3a65e",
		"grass_tip": "c0cf6a", "dirt": "9c7a52", "path": "b08d5f", "soil": "5f4230", "soil_wet": "45301f",
		"sand": "d6c08a", "sand_wet": "a79469", "lakebed": "6e6a48",
		"rock": "8f918c", "rock_dark": "6a6c69", "moss": "6d8a3a",
		"bark": "5d4432", "bark_dark": "3c2b20", "leaf_dark": "2f5a2a", "leaf": "4f8a36", "leaf_light": "83a94a",
		"pine_dark": "234a37", "pine": "336448", "pine_light": "5f9160",
		"birch": "e8e4da", "birch_mark": "2e2a26", "birch_leaf": "86b64e", "birch_leaf_light": "b5b556",
		"plank": "99693f", "plank_dark": "6b4628", "beam": "5a3d27", "roof": "6e4c3a", "roof_dark": "4c3328",
		"stone": "a39a8a", "stone_dark": "7c7365", "metal": "5d6066", "metal_light": "a3a8b1",
		"cloth": "e4dcc6", "rope": "b99c69", "window": "ffcb6b", "ember": "ff7a2a",
		"water_shallow": "5fb9ae", "water_deep": "164b63", "foam": "eef6ee",
		"flower1": "f6f3ea", "flower2": "f0b53c", "flower3": "b47ad6", "berry": "b82e3f",
		"crop": "5f9a34", "crop_ripe": "d8aa3e", "radish": "c8405f",
		"abyss": "9b6cf0", "abyss_glow": "c6a6ff", "obsidian": "45404d",
		"slime": "73c99c", "slime_core": "f1f5d8",
	},
	&"C": {
		"grass": "638f55", "grass2": "7ca35f", "grass_dark": "45704a", "grass_dry": "9fa070",
		"grass_tip": "a9c98a", "dirt": "8e7660", "path": "a58c70", "soil": "564236", "soil_wet": "3d2f28",
		"sand": "cfc3a0", "sand_wet": "9d927a", "lakebed": "5d5a50",
		"rock": "8d8c94", "rock_dark": "66646e", "moss": "5f8a55",
		"bark": "4f4038", "bark_dark": "302724", "leaf_dark": "2c5240", "leaf": "467e57", "leaf_light": "73a46c",
		"pine_dark": "1f4038", "pine": "2c5a4a", "pine_light": "578a72",
		"birch": "efedf2", "birch_mark": "221f26", "birch_leaf": "7fb07a", "birch_leaf_light": "a0c48a",
		"plank": "8d6a4f", "plank_dark": "5e4535", "beam": "4b3a30", "roof": "4f4a5c", "roof_dark": "37334a",
		"stone": "9c98a0", "stone_dark": "74717c", "metal": "55565e", "metal_light": "a6a8b4",
		"cloth": "e6e2ea", "rope": "aa9675", "window": "ffd08a", "ember": "ff7f3a",
		"water_shallow": "5aaeb0", "water_deep": "1a3352", "foam": "eef2f8",
		"flower1": "f4f2fa", "flower2": "e6c46a", "flower3": "a77bff", "berry": "9e3a6a",
		"crop": "5a9248", "crop_ripe": "cfae55", "radish": "b8436e",
		"abyss": "9b6cf0", "abyss_glow": "c6a6ff", "obsidian": "26222d",
		"slime": "8f7ae8", "slime_core": "f0ecff",
	},
}

## Shape and vegetation parameters (multiplied with the quality preset where it says so).
const SHAPE := {
	# canopy: icosphere subdivision, displacement, number of lobes; fringe = extra small lobes
	&"A": {"canopy_subdiv": 2, "canopy_bumps": 0.07, "lobes": 5, "fringe": 0, "grass": 0.55, "flowers": 0.45,
		"rock_cuts": 6, "moss": 0.35, "detail": 0.10, "terrain_noise": 0.35, "abyss": false, "motes": 0},
	&"B": {"canopy_subdiv": 2, "canopy_bumps": 0.13, "lobes": 8, "fringe": 6, "grass": 1.45, "flowers": 1.0,
		"rock_cuts": 9, "moss": 0.6, "detail": 0.22, "terrain_noise": 1.0, "abyss": false, "motes": 0},
	&"C": {"canopy_subdiv": 2, "canopy_bumps": 0.12, "lobes": 7, "fringe": 4, "grass": 1.1, "flowers": 0.7,
		"rock_cuts": 8, "moss": 0.55, "detail": 0.18, "terrain_noise": 0.85, "abyss": true, "motes": 40},
}

## Lighting per style and time of day. Angles in degrees (pitch, yaw) of the sun / moon.
const LIGHT := {
	&"A": {
		"day": {"sun": "fff3e0", "sun_energy": 1.05, "sun_angle": Vector2(-52, -38), "ambient": "b9cde0", "ambient_energy": 0.55,
			"bg": "a8cbd6", "fog": "cfe2e6", "fog_density": 0.0, "saturation": 0.94, "tint": "ffffff", "exposure": 1.0,
			"glow": 0.0, "shadow_opacity": 0.72, "lamps": 0.0},
		"evening": {"sun": "ffc08a", "sun_energy": 0.9, "sun_angle": Vector2(-20, -66), "ambient": "a99aa8", "ambient_energy": 0.55,
			"bg": "e2bfa2", "fog": "e0c4ac", "fog_density": 0.0, "saturation": 0.95, "tint": "fff2e4", "exposure": 1.0,
			"glow": 0.25, "shadow_opacity": 0.66, "lamps": 0.6},
		"night": {"sun": "9db4ff", "sun_energy": 0.32, "sun_angle": Vector2(-60, 40), "ambient": "4c5f8e", "ambient_energy": 0.7,
			"bg": "1c2742", "fog": "26324f", "fog_density": 0.0, "saturation": 0.85, "tint": "dfe6ff", "exposure": 1.05,
			"glow": 0.5, "shadow_opacity": 0.6, "lamps": 1.0},
	},
	&"B": {
		"day": {"sun": "ffe2b8", "sun_energy": 1.3, "sun_angle": Vector2(-40, -48), "ambient": "9fb6cf", "ambient_energy": 0.42,
			"bg": "b9cfd2", "fog": "c9d8d6", "fog_density": 0.0, "saturation": 1.05, "tint": "fff8ee", "exposure": 1.0,
			"glow": 0.0, "shadow_opacity": 0.92, "lamps": 0.0},
		"evening": {"sun": "ffb27a", "sun_energy": 1.05, "sun_angle": Vector2(-19, -70), "ambient": "9a8ea6", "ambient_energy": 0.46,
			"bg": "dcb497", "fog": "d6b49c", "fog_density": 0.0, "saturation": 1.04, "tint": "fff0e2", "exposure": 1.0,
			"glow": 0.3, "shadow_opacity": 0.86, "lamps": 0.6},
		"night": {"sun": "8fa8ff", "sun_energy": 0.3, "sun_angle": Vector2(-55, -28), "ambient": "3a4a78", "ambient_energy": 0.6,
			"bg": "141c33", "fog": "1d2742", "fog_density": 0.01, "saturation": 0.85, "tint": "dfe4ff", "exposure": 1.1,
			"glow": 0.8, "shadow_opacity": 0.75, "lamps": 1.0},
	},
	&"C": {
		"day": {"sun": "f6eeff", "sun_energy": 1.1, "sun_angle": Vector2(-46, -30), "ambient": "9ea4d6", "ambient_energy": 0.5,
			"bg": "a9aed0", "fog": "c2bfdc", "fog_density": 0.0, "saturation": 0.98, "tint": "f6f4ff", "exposure": 1.0,
			"glow": 0.0, "shadow_opacity": 0.85, "lamps": 0.0},
		"evening": {"sun": "ffaa8c", "sun_energy": 0.95, "sun_angle": Vector2(-21, -62), "ambient": "8a80b8", "ambient_energy": 0.52,
			"bg": "a58fc0", "fog": "a998c8", "fog_density": 0.0, "saturation": 0.98, "tint": "f6ecff", "exposure": 1.02,
			"glow": 0.55, "shadow_opacity": 0.8, "lamps": 0.7},
		"night": {"sun": "b8a2ff", "sun_energy": 0.36, "sun_angle": Vector2(-58, -24), "ambient": "3d3470", "ambient_energy": 0.75,
			"bg": "150f2a", "fog": "211a3d", "fog_density": 0.012, "saturation": 0.9, "tint": "e6dcff", "exposure": 1.1,
			"glow": 1.0, "shadow_opacity": 0.7, "lamps": 1.0},
	},
}


## Palettes of natural zones over B: zone id -> {key: colour} (VDZone). Style ids "B.<zone>".
static var zone_palettes := {}


## Base style of an id: "B.autumn" -> B.
static func base(style: StringName) -> StringName:
	return StringName(String(style).get_slice(".", 0)) if String(style).contains(".") else style


static func c(style: StringName, key: String) -> Color:
	if not PAL.has(style) and String(style).contains("."):
		var z: Dictionary = zone_palettes.get(StringName(String(style).get_slice(".", 1)), {})
		if z.has(key):
			return Color.html(z[key])
		style = base(style)
	var p: Dictionary = PAL.get(style, PAL[&"A"])
	return Color.html(p.get(key, "ff00ff"))


static func shape(style: StringName) -> Dictionary:
	return SHAPE.get(base(style), SHAPE[&"A"])


static func light(style: StringName, night: bool) -> Dictionary:
	return LIGHT.get(style, LIGHT[&"A"])["night" if night else "day"]


## Geometry style of a look: A (archive) or B (B and C share it).
static func geo(style: StringName) -> StringName:
	return &"A" if style == &"A" else &"B"


## Light of one style at a time of day: dusk 0 = day, 0.5 = evening, 1 = night (blended between).
static func light_at(style: StringName, dusk: float) -> Dictionary:
	var set: Dictionary = LIGHT.get(style, LIGHT[&"A"])
	if dusk <= 0.5:
		return blend_light(set.day, set.evening, smoothstep(0.0, 0.5, dusk))
	return blend_light(set.evening, set.night, smoothstep(0.5, 1.0, dusk))


## Light of the B / C look: abyss 0 = B, 1 = C. Style A ignores abyss.
static func look_light(geo_style: StringName, abyss: float, dusk: float) -> Dictionary:
	if geo_style == &"A":
		return light_at(&"A", dusk)
	return blend_light(light_at(&"B", dusk), light_at(&"C", dusk), abyss)


## Blends two light dictionaries: colours (hex strings or Color), numbers and Vector2 angles.
## Colours come back as Color.
static func blend_light(a: Dictionary, b: Dictionary, t: float) -> Dictionary:
	var out := {}
	for k: String in a:
		var va: Variant = a[k]
		var vb: Variant = b.get(k, va)
		if va is String or va is Color:
			var ca: Color = Color.html(va) if va is String else va
			var cb: Color = Color.html(vb) if vb is String else vb
			out[k] = ca.lerp(cb, t)
		elif va is Vector2:
			out[k] = (va as Vector2).lerp(vb, t)
		else:
			out[k] = lerpf(float(va), float(vb), t)
	return out


## Colour of a light value (hex string or Color).
static func lc(v: Variant) -> Color:
	return Color.html(v) if v is String else v


static func display_name(style: StringName, ru := true) -> String:
	return (NAMES_RU if ru else NAMES).get(style, String(style))
