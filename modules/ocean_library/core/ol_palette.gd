class_name OLPalette
extends RefCounted
## Ocean palettes ("seas"): water by depth, sky, sun, fog above and below the surface, beach,
## rock, vegetation, coral, wood, cloth and glow colours. Every asset can be built in every sea.
## Colours are sRGB.

const SEAS: Array[StringName] = [&"tropical", &"temperate", &"arctic", &"volcanic", &"coral", &"abyss"]

var name: StringName
var water_shallow: Color     ## 0-2 m deep
var water_deep: Color        ## ~10 m
var water_abyss: Color       ## open ocean
var foam: Color
var sky_top: Color
var sky_horizon: Color
var sun_color: Color
var sun_energy: float
var ambient: Color
var ambient_energy: float
var fog: Color               ## sea mist above the water
var fog_density: float
var underwater: Color        ## underwater fog / absorption colour
var underwater_density: float
var sand: Color
var sand_wet: Color
var seabed: Color
var rock: Color
var rock_dark: Color
var rock_light: Color
var grass: Color
var jungle: Color
var plant: Color             ## seaweed, seagrass
var plant2: Color            ## kelp, second seaweed
var coral1: Color
var coral2: Color
var coral3: Color
var wood: Color
var wood_dark: Color
var metal: Color
var cloth: Color             ## sails, canvas
var cloth2: Color            ## stripes, flags, trim
var paint: Color             ## boat / lighthouse paint
var glow: Color              ## bioluminescence, lanterns
var glow2: Color

const KEYS := ["water_shallow", "water_deep", "water_abyss", "foam", "sky_top", "sky_horizon", "sun_color", "sun_energy", "ambient", "ambient_energy",
	"fog", "fog_density", "underwater", "underwater_density", "sand", "sand_wet", "seabed", "rock", "rock_dark", "rock_light", "grass", "jungle",
	"plant", "plant2", "coral1", "coral2", "coral3", "wood", "wood_dark", "metal", "cloth", "cloth2", "paint", "glow", "glow2"]

static var _cache := {}


static func preset(sea: StringName) -> OLPalette:
	if _cache.has(sea):
		return _cache[sea]
	var p := OLPalette.new()
	p.name = sea
	var d: Dictionary = _DATA.get(sea, _DATA[&"tropical"])
	for k in KEYS:
		p.set(k, d[k])
	_cache[sea] = p
	return p


static func C(h: String) -> Color:
	return Color.html(h)


const _DATA := {
	# Turquoise lagoons, white sand, lush palms, bright corals.
	&"tropical": {"water_shallow": Color(0.26, 0.80, 0.76), "water_deep": Color(0.06, 0.50, 0.62), "water_abyss": Color(0.02, 0.22, 0.40), "foam": Color(0.97, 0.99, 1.0),
		"sky_top": Color(0.24, 0.52, 0.86), "sky_horizon": Color(0.70, 0.86, 0.95), "sun_color": Color(1.0, 0.95, 0.84), "sun_energy": 1.15, "ambient": Color(0.62, 0.74, 0.82), "ambient_energy": 0.7,
		"fog": Color(0.78, 0.88, 0.94), "fog_density": 0.002, "underwater": Color(0.05, 0.42, 0.52), "underwater_density": 0.05,
		"sand": Color(0.95, 0.88, 0.70), "sand_wet": Color(0.80, 0.70, 0.52), "seabed": Color(0.86, 0.80, 0.62), "rock": Color(0.52, 0.48, 0.44), "rock_dark": Color(0.30, 0.28, 0.27), "rock_light": Color(0.70, 0.66, 0.60),
		"grass": Color(0.46, 0.72, 0.30), "jungle": Color(0.16, 0.48, 0.22), "plant": Color(0.38, 0.62, 0.30), "plant2": Color(0.48, 0.52, 0.18),
		"coral1": Color(1.0, 0.45, 0.42), "coral2": Color(1.0, 0.72, 0.30), "coral3": Color(0.62, 0.40, 0.90), "wood": Color(0.62, 0.45, 0.28), "wood_dark": Color(0.38, 0.26, 0.16), "metal": Color(0.72, 0.58, 0.30),
		"cloth": Color(0.96, 0.93, 0.84), "cloth2": Color(0.86, 0.30, 0.24), "paint": Color(0.20, 0.58, 0.72), "glow": Color(1.0, 0.82, 0.45), "glow2": Color(0.40, 1.0, 0.92)},
	# Green-blue northern sea, grey pebbles, pines and grass, kelp forests.
	&"temperate": {"water_shallow": Color(0.36, 0.62, 0.58), "water_deep": Color(0.10, 0.34, 0.42), "water_abyss": Color(0.03, 0.14, 0.24), "foam": Color(0.94, 0.96, 0.96),
		"sky_top": Color(0.34, 0.52, 0.74), "sky_horizon": Color(0.74, 0.82, 0.86), "sun_color": Color(1.0, 0.94, 0.86), "sun_energy": 1.0, "ambient": Color(0.58, 0.64, 0.70), "ambient_energy": 0.7,
		"fog": Color(0.74, 0.80, 0.84), "fog_density": 0.004, "underwater": Color(0.08, 0.30, 0.32), "underwater_density": 0.07,
		"sand": Color(0.78, 0.72, 0.60), "sand_wet": Color(0.58, 0.54, 0.46), "seabed": Color(0.56, 0.54, 0.46), "rock": Color(0.50, 0.52, 0.52), "rock_dark": Color(0.26, 0.28, 0.30), "rock_light": Color(0.70, 0.71, 0.70),
		"grass": Color(0.44, 0.60, 0.32), "jungle": Color(0.20, 0.38, 0.24), "plant": Color(0.42, 0.46, 0.20), "plant2": Color(0.52, 0.40, 0.16),
		"coral1": Color(0.86, 0.48, 0.52), "coral2": Color(0.92, 0.78, 0.50), "coral3": Color(0.50, 0.56, 0.86), "wood": Color(0.56, 0.42, 0.30), "wood_dark": Color(0.32, 0.24, 0.18), "metal": Color(0.48, 0.50, 0.52),
		"cloth": Color(0.90, 0.88, 0.80), "cloth2": Color(0.22, 0.34, 0.58), "paint": Color(0.82, 0.24, 0.20), "glow": Color(1.0, 0.80, 0.50), "glow2": Color(0.55, 0.90, 1.0)},
	# Cold steel water, ice floes, snow, pale lichen.
	&"arctic": {"water_shallow": Color(0.48, 0.70, 0.80), "water_deep": Color(0.14, 0.34, 0.50), "water_abyss": Color(0.04, 0.12, 0.24), "foam": Color(1.0, 1.0, 1.0),
		"sky_top": Color(0.48, 0.62, 0.80), "sky_horizon": Color(0.86, 0.90, 0.94), "sun_color": Color(1.0, 0.92, 0.86), "sun_energy": 0.9, "ambient": Color(0.70, 0.76, 0.86), "ambient_energy": 0.8,
		"fog": Color(0.84, 0.88, 0.92), "fog_density": 0.006, "underwater": Color(0.10, 0.26, 0.38), "underwater_density": 0.06,
		"sand": Color(0.86, 0.88, 0.90), "sand_wet": Color(0.60, 0.64, 0.68), "seabed": Color(0.48, 0.52, 0.56), "rock": Color(0.46, 0.50, 0.56), "rock_dark": Color(0.24, 0.27, 0.32), "rock_light": Color(0.88, 0.92, 0.96),
		"grass": Color(0.62, 0.66, 0.56), "jungle": Color(0.24, 0.36, 0.32), "plant": Color(0.36, 0.42, 0.30), "plant2": Color(0.46, 0.36, 0.22),
		"coral1": Color(0.88, 0.60, 0.70), "coral2": Color(0.92, 0.90, 0.80), "coral3": Color(0.56, 0.70, 0.92), "wood": Color(0.50, 0.40, 0.32), "wood_dark": Color(0.28, 0.22, 0.18), "metal": Color(0.56, 0.60, 0.66),
		"cloth": Color(0.92, 0.92, 0.90), "cloth2": Color(0.72, 0.18, 0.20), "paint": Color(0.16, 0.30, 0.52), "glow": Color(1.0, 0.86, 0.60), "glow2": Color(0.60, 0.95, 1.0)},
	# Black sand, basalt cliffs, dark teal water, ember glow.
	&"volcanic": {"water_shallow": Color(0.26, 0.56, 0.52), "water_deep": Color(0.06, 0.28, 0.32), "water_abyss": Color(0.02, 0.10, 0.16), "foam": Color(0.92, 0.94, 0.94),
		"sky_top": Color(0.38, 0.44, 0.60), "sky_horizon": Color(0.86, 0.72, 0.62), "sun_color": Color(1.0, 0.82, 0.66), "sun_energy": 1.0, "ambient": Color(0.62, 0.56, 0.58), "ambient_energy": 0.7,
		"fog": Color(0.70, 0.64, 0.62), "fog_density": 0.005, "underwater": Color(0.05, 0.22, 0.24), "underwater_density": 0.07,
		"sand": Color(0.26, 0.24, 0.24), "sand_wet": Color(0.15, 0.14, 0.15), "seabed": Color(0.22, 0.21, 0.22), "rock": Color(0.24, 0.22, 0.22), "rock_dark": Color(0.10, 0.09, 0.10), "rock_light": Color(0.42, 0.36, 0.34),
		"grass": Color(0.40, 0.58, 0.26), "jungle": Color(0.14, 0.36, 0.20), "plant": Color(0.30, 0.50, 0.30), "plant2": Color(0.56, 0.42, 0.18),
		"coral1": Color(1.0, 0.40, 0.30), "coral2": Color(1.0, 0.64, 0.24), "coral3": Color(0.86, 0.30, 0.56), "wood": Color(0.46, 0.32, 0.22), "wood_dark": Color(0.24, 0.16, 0.12), "metal": Color(0.40, 0.36, 0.34),
		"cloth": Color(0.86, 0.80, 0.70), "cloth2": Color(0.20, 0.20, 0.22), "paint": Color(0.90, 0.46, 0.18), "glow": Color(1.0, 0.55, 0.20), "glow2": Color(1.0, 0.80, 0.40)},
	# Pink-sand atoll, very clear aqua water, rainbow reef.
	&"coral": {"water_shallow": Color(0.30, 0.84, 0.82), "water_deep": Color(0.10, 0.60, 0.74), "water_abyss": Color(0.04, 0.28, 0.52), "foam": Color(1.0, 1.0, 1.0),
		"sky_top": Color(0.30, 0.56, 0.90), "sky_horizon": Color(0.86, 0.86, 0.94), "sun_color": Color(1.0, 0.94, 0.88), "sun_energy": 1.15, "ambient": Color(0.70, 0.74, 0.84), "ambient_energy": 0.75,
		"fog": Color(0.86, 0.88, 0.96), "fog_density": 0.0015, "underwater": Color(0.08, 0.50, 0.62), "underwater_density": 0.04,
		"sand": Color(0.98, 0.86, 0.80), "sand_wet": Color(0.86, 0.68, 0.62), "seabed": Color(0.94, 0.84, 0.76), "rock": Color(0.66, 0.58, 0.56), "rock_dark": Color(0.40, 0.34, 0.34), "rock_light": Color(0.84, 0.78, 0.74),
		"grass": Color(0.52, 0.76, 0.36), "jungle": Color(0.20, 0.52, 0.30), "plant": Color(0.40, 0.70, 0.40), "plant2": Color(0.80, 0.56, 0.30),
		"coral1": Color(1.0, 0.40, 0.62), "coral2": Color(0.36, 0.86, 1.0), "coral3": Color(1.0, 0.86, 0.30), "wood": Color(0.70, 0.54, 0.38), "wood_dark": Color(0.44, 0.32, 0.22), "metal": Color(0.82, 0.70, 0.46),
		"cloth": Color(1.0, 0.96, 0.90), "cloth2": Color(0.96, 0.44, 0.56), "paint": Color(0.96, 0.96, 0.98), "glow": Color(1.0, 0.86, 0.60), "glow2": Color(0.60, 1.0, 0.90)},
	# The Abyss sea: ink water, bone-white sand, violet bioluminescence (Lepus Inanis colours).
	&"abyss": {"water_shallow": Color(0.30, 0.26, 0.52), "water_deep": Color(0.10, 0.07, 0.24), "water_abyss": Color(0.02, 0.01, 0.07), "foam": Color(0.88, 0.84, 1.0),
		"sky_top": Color(0.10, 0.08, 0.20), "sky_horizon": Color(0.42, 0.32, 0.58), "sun_color": Color(0.86, 0.78, 1.0), "sun_energy": 0.7, "ambient": Color(0.44, 0.36, 0.62), "ambient_energy": 0.85,
		"fog": Color(0.30, 0.24, 0.44), "fog_density": 0.008, "underwater": Color(0.11, 0.07, 0.26), "underwater_density": 0.08,
		"sand": Color(0.66, 0.64, 0.72), "sand_wet": Color(0.42, 0.39, 0.50), "seabed": Color(0.30, 0.26, 0.40), "rock": Color(0.18, 0.16, 0.22), "rock_dark": Color(0.06, 0.05, 0.09), "rock_light": Color(0.40, 0.36, 0.48),
		"grass": Color(0.36, 0.30, 0.52), "jungle": Color(0.20, 0.16, 0.32), "plant": Color(0.30, 0.22, 0.48), "plant2": Color(0.20, 0.36, 0.46),
		"coral1": Color(0.62, 0.38, 1.0), "coral2": Color(0.95, 0.94, 0.98), "coral3": Color(0.30, 0.80, 0.92), "wood": Color(0.30, 0.27, 0.32), "wood_dark": Color(0.14, 0.12, 0.16), "metal": Color(0.80, 0.78, 0.88),
		"cloth": Color(0.92, 0.90, 0.96), "cloth2": Color(0.10, 0.08, 0.14), "paint": Color(0.52, 0.30, 0.86), "glow": Color(0.66, 0.45, 1.0), "glow2": Color(0.62, 1.0, 0.96)},
}
