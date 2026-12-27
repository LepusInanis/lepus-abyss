extends Node3D

const Depth:=preload("res://modules/world/view_depth.gd")
const Island := preload("res://modules/world/island.gd")
const NAMES := ["Авто", "Ясно", "Дождь", "Снег", "Туман"]

# Weather supplies two scalar inputs. Only Journey advances the clock.
class FieldSky extends VDAtmosphere:
	var overcast := 0.0
	var fog_amount := 0.0
	var time_of_day := 0.5
	const advance_time := false

var atmosphere := FieldSky.new()
var weather := VLWeather.new()
var choice := 0
var texture_strength := 0.0

func setup(hero: Node3D, quality: int, detail: int = -1) -> void:
	# Configure before attaching. The Game Core owns the window and atlas.
	atmosphere.setup(quality)
	var tier := detail if detail>=0 else quality
	texture_strength = [0.0,0.13,0.22,0.30][tier]
	if detail>quality:
		var art := VDQuality.get_preset(detail)
		for key: String in ["lod","rim","water","detail"]:
			atmosphere.preset[key] = art[key]
	atmosphere.preset.water = [0.0,0.55,0.85,1.0][tier]
	# Keep fog distances relative to the focus plane. Exponential fog was applied
	# across empty space even at the character's feet.
	atmosphere.env.fog_mode = Environment.FOG_MODE_DEPTH
	atmosphere.env.fog_depth_curve = 1.65
	add_child(atmosphere)
	VLMaterials.set_wetness(0.0)
	VLMaterials.set_snow(0.0)
	weather.atmosphere = atmosphere
	weather.follow = hero
	weather.area = 13
	weather.height = 10
	weather.intensity = 0.72
	add_child(weather)

func sync(island: Island, pos: Vector2, clock: float, abyss: float, dusk: float) -> void:
	var next: VLWeather.Kind = VLWeather.Kind.CLEAR
	match island.forecast(pos,clock,choice):
		2: next = VLWeather.Kind.RAIN
		3: next = VLWeather.Kind.SNOW
		4: next = VLWeather.Kind.FOG
	if weather.kind != next:
		weather.kind = next
	atmosphere.time_of_day = clock
	atmosphere.apply(&"B",abyss,dusk)
	atmosphere.sun.light_energy *= 1.0-0.45*atmosphere.overcast
	var mist := clampf(atmosphere.fog_amount/0.612,0,1)
	var env := atmosphere.env
	env.fog_depth_begin = Depth.EXTRA + lerpf(23.5,21.7,mist)
	env.fog_depth_end = Depth.EXTRA + lerpf(38.0,30.5,mist)
	env.fog_density = clampf(env.fog_density*12.0 + mist*0.59,0,0.66)
	var haze := Color("83a6b5").lerp(Color("9285b0"),abyss)
	env.fog_light_color = env.fog_light_color.lerp(haze,0.58*mist*(1.0-dusk))
	env.fog_light_energy = lerpf(0.87,0.64,dusk)
	VDMaterials.configure_look(&"B",atmosphere.light,abyss,dusk,atmosphere.preset)
	VDMaterials.get_set(&"B").terrain.set_shader_parameter(&"detail_strength",texture_strength)
