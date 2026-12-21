class_name ULPalette
extends RefCounted
## Colour identity and atmosphere of an underground biome. Generators read colours from here,
## ULAtmosphere reads the light / fog / ambient values. All colours are sRGB.
##
## Biomes: stone, crystal, fungal, lake, lava, ice, ruins, mine, abyss.

const BIOMES: Array[StringName] = [&"stone", &"crystal", &"fungal", &"lake", &"lava", &"ice", &"ruins", &"mine", &"abyss"]

var name: StringName
var rock: Color            ## main wall / rock colour
var rock_dark: Color       ## crevices, bases
var rock_light: Color      ## tops, worn edges
var floor_col: Color       ## cave floor
var floor_alt: Color       ## floor variation (sand, moss, ash, frost ...)
var accent: Color          ## signature colour (crystal, cap, molten rock, ice ...)
var accent2: Color         ## secondary signature colour
var glow: Color            ## emissive colour of the biome (crystals, spores, runes, lava)
var glow2: Color
var water: Color           ## lake / pool colour (lava colour in the lava biome)
var water_deep: Color
var plant: Color           ## underground vegetation
var plant_glow: Color
var wood: Color
var metal: Color
var light_color: Color     ## colour of point lights in the biome
var light_energy: float
var ambient: Color         ## ambient light
var ambient_energy: float
var fog: Color             ## depth fog and background
var fog_density: float
var background: Color

static var _cache := {}


static func preset(biome: StringName) -> ULPalette:
	if _cache.has(biome):
		return _cache[biome]
	var p := ULPalette.new()
	p.name = biome
	var d: Dictionary = _DATA.get(biome, _DATA[&"stone"])
	for k in d:
		p.set(k, d[k])
	_cache[biome] = p
	return p


static func list_presets() -> Array[StringName]:
	return BIOMES


## Every key of every preset (tests check completeness).
const KEYS := ["rock", "rock_dark", "rock_light", "floor_col", "floor_alt", "accent", "accent2", "glow", "glow2", "water", "water_deep",
	"plant", "plant_glow", "wood", "metal", "light_color", "light_energy", "ambient", "ambient_energy", "fog", "fog_density", "background"]

const _DATA := {
	# Plain limestone cave: warm greys and ochre, soft lantern light, dripping water.
	&"stone": {"rock": Color(0.47, 0.43, 0.39), "rock_dark": Color(0.25, 0.22, 0.20), "rock_light": Color(0.66, 0.61, 0.53), "floor_col": Color(0.38, 0.34, 0.30), "floor_alt": Color(0.50, 0.44, 0.34),
		"accent": Color(0.75, 0.62, 0.42), "accent2": Color(0.56, 0.60, 0.62), "glow": Color(1.0, 0.78, 0.45), "glow2": Color(0.55, 0.75, 1.0), "water": Color(0.22, 0.34, 0.38), "water_deep": Color(0.08, 0.12, 0.15),
		"plant": Color(0.35, 0.42, 0.30), "plant_glow": Color(0.70, 0.90, 0.55), "wood": Color(0.45, 0.32, 0.20), "metal": Color(0.50, 0.48, 0.46),
		"light_color": Color(1.0, 0.80, 0.55), "light_energy": 1.4, "ambient": Color(0.42, 0.40, 0.42), "ambient_energy": 0.7, "fog": Color(0.10, 0.09, 0.09), "fog_density": 0.018, "background": Color(0.05, 0.045, 0.045)},
	# Crystal cave: cool slate, violet and cyan crystals, high contrast glow.
	&"crystal": {"rock": Color(0.30, 0.30, 0.40), "rock_dark": Color(0.13, 0.12, 0.20), "rock_light": Color(0.46, 0.46, 0.58), "floor_col": Color(0.24, 0.23, 0.32), "floor_alt": Color(0.36, 0.30, 0.48),
		"accent": Color(0.62, 0.38, 0.95), "accent2": Color(0.30, 0.85, 0.95), "glow": Color(0.72, 0.45, 1.0), "glow2": Color(0.35, 0.95, 1.0), "water": Color(0.20, 0.25, 0.45), "water_deep": Color(0.05, 0.05, 0.14),
		"plant": Color(0.30, 0.30, 0.45), "plant_glow": Color(0.55, 0.85, 1.0), "wood": Color(0.36, 0.30, 0.34), "metal": Color(0.62, 0.62, 0.72),
		"light_color": Color(0.72, 0.55, 1.0), "light_energy": 1.6, "ambient": Color(0.30, 0.28, 0.45), "ambient_energy": 0.62, "fog": Color(0.07, 0.05, 0.13), "fog_density": 0.022, "background": Color(0.03, 0.02, 0.07)},
	# Glowing mushroom forest: deep teal earth, mossy floor, cyan-green and magenta bioluminescence.
	&"fungal": {"rock": Color(0.27, 0.30, 0.30), "rock_dark": Color(0.12, 0.14, 0.15), "rock_light": Color(0.40, 0.46, 0.40), "floor_col": Color(0.20, 0.26, 0.22), "floor_alt": Color(0.24, 0.36, 0.26),
		"accent": Color(0.30, 0.78, 0.70), "accent2": Color(0.86, 0.42, 0.72), "glow": Color(0.35, 1.0, 0.78), "glow2": Color(1.0, 0.45, 0.85), "water": Color(0.16, 0.30, 0.30), "water_deep": Color(0.03, 0.08, 0.09),
		"plant": Color(0.26, 0.44, 0.34), "plant_glow": Color(0.55, 1.0, 0.70), "wood": Color(0.62, 0.55, 0.44), "metal": Color(0.45, 0.50, 0.48),
		"light_color": Color(0.45, 1.0, 0.82), "light_energy": 1.3, "ambient": Color(0.26, 0.40, 0.40), "ambient_energy": 0.62, "fog": Color(0.04, 0.10, 0.10), "fog_density": 0.03, "background": Color(0.02, 0.05, 0.05)},
	# Underground lake: blue-green wet stone, calm deep water, pale glowing algae.
	&"lake": {"rock": Color(0.33, 0.38, 0.40), "rock_dark": Color(0.13, 0.17, 0.19), "rock_light": Color(0.52, 0.58, 0.58), "floor_col": Color(0.42, 0.40, 0.34), "floor_alt": Color(0.56, 0.52, 0.42),
		"accent": Color(0.45, 0.70, 0.78), "accent2": Color(0.86, 0.90, 0.82), "glow": Color(0.45, 0.85, 1.0), "glow2": Color(0.80, 1.0, 0.85), "water": Color(0.20, 0.56, 0.62), "water_deep": Color(0.05, 0.20, 0.28),
		"plant": Color(0.24, 0.40, 0.36), "plant_glow": Color(0.60, 0.95, 1.0), "wood": Color(0.42, 0.34, 0.26), "metal": Color(0.48, 0.52, 0.54),
		"light_color": Color(0.60, 0.85, 1.0), "light_energy": 1.3, "ambient": Color(0.30, 0.40, 0.46), "ambient_energy": 0.55, "fog": Color(0.05, 0.10, 0.13), "fog_density": 0.025, "background": Color(0.02, 0.05, 0.07)},
	# Lava cave: black basalt, rust, orange-red magma, ember light.
	&"lava": {"rock": Color(0.20, 0.17, 0.17), "rock_dark": Color(0.08, 0.06, 0.06), "rock_light": Color(0.38, 0.28, 0.24), "floor_col": Color(0.17, 0.14, 0.13), "floor_alt": Color(0.32, 0.18, 0.12),
		"accent": Color(1.0, 0.42, 0.10), "accent2": Color(1.0, 0.80, 0.25), "glow": Color(1.0, 0.45, 0.12), "glow2": Color(1.0, 0.85, 0.35), "water": Color(1.0, 0.38, 0.06), "water_deep": Color(0.55, 0.06, 0.02),
		"plant": Color(0.30, 0.22, 0.18), "plant_glow": Color(1.0, 0.55, 0.20), "wood": Color(0.25, 0.17, 0.12), "metal": Color(0.35, 0.30, 0.28),
		"light_color": Color(1.0, 0.52, 0.22), "light_energy": 2.0, "ambient": Color(0.45, 0.25, 0.20), "ambient_energy": 0.68, "fog": Color(0.16, 0.06, 0.03), "fog_density": 0.03, "background": Color(0.06, 0.02, 0.01)},
	# Ice cave: white-blue ice, pale stone, frost and aurora-cyan glow.
	&"ice": {"rock": Color(0.50, 0.58, 0.68), "rock_dark": Color(0.26, 0.32, 0.42), "rock_light": Color(0.88, 0.93, 0.98), "floor_col": Color(0.64, 0.72, 0.82), "floor_alt": Color(0.88, 0.92, 0.97),
		"accent": Color(0.30, 0.60, 0.92), "accent2": Color(0.70, 0.90, 1.0), "glow": Color(0.50, 0.90, 1.0), "glow2": Color(0.75, 0.65, 1.0), "water": Color(0.40, 0.70, 0.85), "water_deep": Color(0.10, 0.25, 0.40),
		"plant": Color(0.50, 0.62, 0.66), "plant_glow": Color(0.70, 0.95, 1.0), "wood": Color(0.45, 0.38, 0.32), "metal": Color(0.62, 0.68, 0.74),
		"light_color": Color(0.70, 0.88, 1.0), "light_energy": 1.2, "ambient": Color(0.55, 0.65, 0.78), "ambient_energy": 0.65, "fog": Color(0.22, 0.30, 0.40), "fog_density": 0.018, "background": Color(0.08, 0.11, 0.17)},
	# Ancient ruins: sand-coloured carved stone, verdigris bronze, gold and violet rune light.
	&"ruins": {"rock": Color(0.58, 0.52, 0.42), "rock_dark": Color(0.30, 0.26, 0.22), "rock_light": Color(0.76, 0.70, 0.58), "floor_col": Color(0.50, 0.45, 0.37), "floor_alt": Color(0.40, 0.48, 0.34),
		"accent": Color(0.30, 0.62, 0.55), "accent2": Color(0.85, 0.68, 0.30), "glow": Color(1.0, 0.80, 0.40), "glow2": Color(0.62, 0.42, 1.0), "water": Color(0.20, 0.38, 0.40), "water_deep": Color(0.05, 0.10, 0.12),
		"plant": Color(0.32, 0.46, 0.28), "plant_glow": Color(0.75, 0.95, 0.55), "wood": Color(0.40, 0.30, 0.20), "metal": Color(0.36, 0.58, 0.50),
		"light_color": Color(1.0, 0.82, 0.58), "light_energy": 1.4, "ambient": Color(0.46, 0.42, 0.40), "ambient_energy": 0.55, "fog": Color(0.12, 0.10, 0.08), "fog_density": 0.016, "background": Color(0.05, 0.04, 0.035)},
	# Abandoned mine: brown earth, timber, rusty iron, ore veins, warm lantern light.
	&"mine": {"rock": Color(0.40, 0.33, 0.27), "rock_dark": Color(0.20, 0.15, 0.12), "rock_light": Color(0.56, 0.46, 0.36), "floor_col": Color(0.33, 0.27, 0.22), "floor_alt": Color(0.42, 0.34, 0.26),
		"accent": Color(0.85, 0.62, 0.25), "accent2": Color(0.55, 0.32, 0.20), "glow": Color(1.0, 0.70, 0.35), "glow2": Color(0.45, 0.85, 0.55), "water": Color(0.25, 0.30, 0.28), "water_deep": Color(0.08, 0.08, 0.07),
		"plant": Color(0.38, 0.40, 0.28), "plant_glow": Color(0.75, 0.90, 0.50), "wood": Color(0.52, 0.38, 0.24), "metal": Color(0.46, 0.36, 0.30),
		"light_color": Color(1.0, 0.72, 0.42), "light_energy": 1.6, "ambient": Color(0.40, 0.34, 0.30), "ambient_energy": 0.62, "fog": Color(0.10, 0.07, 0.05), "fog_density": 0.022, "background": Color(0.04, 0.03, 0.02)},
	# The Abyss: obsidian black, bone white, Lepus violet; impossible geometry and void light.
	&"abyss": {"rock": Color(0.17, 0.15, 0.21), "rock_dark": Color(0.06, 0.05, 0.08), "rock_light": Color(0.36, 0.32, 0.44), "floor_col": Color(0.14, 0.12, 0.19), "floor_alt": Color(0.26, 0.20, 0.36),
		"accent": Color(0.52, 0.30, 0.86), "accent2": Color(0.95, 0.94, 0.97), "glow": Color(0.62, 0.38, 1.0), "glow2": Color(0.95, 0.92, 1.0), "water": Color(0.10, 0.06, 0.18), "water_deep": Color(0.0, 0.0, 0.02),
		"plant": Color(0.20, 0.16, 0.28), "plant_glow": Color(0.75, 0.50, 1.0), "wood": Color(0.20, 0.18, 0.22), "metal": Color(0.80, 0.78, 0.86),
		"light_color": Color(0.66, 0.45, 1.0), "light_energy": 1.8, "ambient": Color(0.38, 0.30, 0.56), "ambient_energy": 0.85, "fog": Color(0.05, 0.02, 0.09), "fog_density": 0.03, "background": Color(0.015, 0.0, 0.03)},
}
