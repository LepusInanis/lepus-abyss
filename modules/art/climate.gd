extends Node3D

const Island := preload("res://modules/world/island.gd")
const NAMES := ["Авто", "Ясно", "Дождь", "Снег", "Туман"]
var atmosphere := VLAtmosphere.new()
var weather := VLWeather.new()
var choice := 0

func setup(hero: Node3D, distance: float, clock: float) -> void:
	# Journey owns the only clock. Weather never advances simulation time.
	atmosphere.advance_time = false
	atmosphere.time_of_day = clock
	atmosphere.camera_distance = distance
	atmosphere.shadow_distance = 42.0
	add_child(atmosphere)
	atmosphere.set_process(false)
	VLMaterials.set_wetness(0.0)
	VLMaterials.set_snow(0.0)
	weather.atmosphere = atmosphere
	weather.follow = hero
	weather.area = 13
	weather.height = 10
	weather.intensity = 0.72
	add_child(weather)

func sync(island: Island, pos: Vector2, clock: float) -> void:
	var biome := island.biome(pos)
	var palette: StringName = {"Лес":&"forest","Горы":&"tundra","Побережье":&"beach"}.get(biome,&"meadow")
	if palette != atmosphere.biome:
		atmosphere.biome = palette
	var next: VLWeather.Kind = VLWeather.Kind.CLEAR
	match choice:
		0:
			var roll := island.sample(int(clock * 8),0,234)
			if roll < 0.27:
				next = VLWeather.Kind.SNOW if biome == "Горы" else VLWeather.Kind.RAIN
			elif roll < 0.39:
				next = VLWeather.Kind.FOG
		2: next = VLWeather.Kind.RAIN
		3: next = VLWeather.Kind.SNOW
		4: next = VLWeather.Kind.FOG
	if weather.kind != next:
		weather.kind = next
	atmosphere.time_of_day = clock
	# Retain the shadow budget of the mobile presets.
	if VLQuality.level <= VLQuality.Level.MEDIUM:
		atmosphere.sun.directional_shadow_mode = DirectionalLight3D.SHADOW_ORTHOGONAL
