class_name VLMaterials
extends RefCounted
## Shared material cache. Every generated mesh uses these instances, so a whole biome
## renders with a handful of materials (good batching, low memory, cheap global updates
## such as wind, wetness or snow cover).

const SHADER_DIR := "res://modules/visual_library/shaders/"

static var _shaders: Dictionary = {}
static var _cache: Dictionary = {}
static var _noise: Texture2D = null
static var _wind_dir := Vector3(1.0, 0.0, 0.3)
static var _wind_strength := 1.0
static var _wetness := 0.0
static var _snow := 0.0
static var _water_high := true


static func shader(file_name: String) -> Shader:
	if not _shaders.has(file_name):
		_shaders[file_name] = load(SHADER_DIR + file_name)
	return _shaders[file_name]


## Shared RGBA tiling noise texture (R: soft fbm, G: fine fbm, B: cellular distance, A: value noise).
## Generated once at runtime - nothing to import, no third-party textures.
static func noise_texture() -> Texture2D:
	if _noise != null:
		return _noise
	var size := 256
	var layers: Array[Image] = []
	var cfg := [
		[FastNoiseLite.TYPE_SIMPLEX_SMOOTH, 0.012, 4, 0],
		[FastNoiseLite.TYPE_SIMPLEX_SMOOTH, 0.045, 3, 0],
		[FastNoiseLite.TYPE_CELLULAR, 0.03, 1, 1],
		[FastNoiseLite.TYPE_VALUE, 0.08, 2, 0],
	]
	for i in cfg.size():
		var n := FastNoiseLite.new()
		n.seed = 7331 + i * 101
		n.noise_type = cfg[i][0]
		n.frequency = cfg[i][1]
		n.fractal_octaves = cfg[i][2]
		if cfg[i][3] == 1:
			n.cellular_return_type = FastNoiseLite.RETURN_DISTANCE
			n.cellular_distance_function = FastNoiseLite.DISTANCE_EUCLIDEAN
			n.fractal_type = FastNoiseLite.FRACTAL_NONE
		var img := n.get_seamless_image(size, size, false, false, 0.1, true)
		img.convert(Image.FORMAT_L8)
		layers.append(img)
	var out := Image.create(size, size, false, Image.FORMAT_RGBA8)
	var data := PackedByteArray()
	data.resize(size * size * 4)
	var r := layers[0].get_data()
	var g := layers[1].get_data()
	var b := layers[2].get_data()
	var a := layers[3].get_data()
	for i in size * size:
		data[i * 4] = r[i]
		data[i * 4 + 1] = g[i]
		data[i * 4 + 2] = b[i]
		data[i * 4 + 3] = a[i]
	out.set_data(size, size, false, Image.FORMAT_RGBA8, data)
	out.generate_mipmaps()
	_noise = ImageTexture.create_from_image(out)
	return _noise


## Returns the shared material for a surface key ("prop", "metal", "foliage", "leaf", "grass",
## "glow", "water", "fire", "terrain") tuned for the palette's biome.
static func get_material(key: StringName, palette: VLPalette = null) -> Material:
	if palette == null:
		palette = VLPalette.preset(&"meadow")
	var ck := "%s|%s" % [key, palette.biome_id]
	if _cache.has(ck):
		return _cache[ck]
	var m := ShaderMaterial.new()
	var noise := noise_texture()
	match key:
		&"prop":
			m.shader = shader("vl_prop.gdshader")
			m.set_shader_parameter(&"cover_color", palette.cover_color)
			m.set_shader_parameter(&"cover_amount", palette.cover_amount)
		&"metal":
			m.shader = shader("vl_prop.gdshader")
			m.set_shader_parameter(&"metallic", 0.65)
			m.set_shader_parameter(&"roughness", 0.42)
			m.set_shader_parameter(&"specular", 0.6)
			m.set_shader_parameter(&"detail_strength", 0.08)
			m.set_shader_parameter(&"cover_amount", 0.0)
		&"foliage", &"leaf":
			m.shader = shader("vl_foliage.gdshader" if key == &"foliage" else "vl_leaf.gdshader")
			var snowy := palette.cover_amount >= 0.7 and palette.cover_color.v > 0.9
			m.set_shader_parameter(&"cover_color", palette.cover_color)
			m.set_shader_parameter(&"cover_amount", 0.45 if snowy else 0.0)
			if key == &"leaf":
				m.set_shader_parameter(&"flutter_strength", 0.05)
			if palette.biome_id == &"abyss":
				m.set_shader_parameter(&"emission_strength", 0.12)
		&"grass":
			m.shader = shader("vl_grass.gdshader")
			m.set_shader_parameter(&"cover_color", palette.cover_color)
			var snowy_g := palette.cover_amount >= 0.7 and palette.cover_color.v > 0.9
			m.set_shader_parameter(&"cover_amount", 0.6 if snowy_g else 0.0)
		&"glass":
			m.shader = shader("vl_prop.gdshader")
			m.set_shader_parameter(&"roughness", 0.08)
			m.set_shader_parameter(&"specular", 0.9)
			m.set_shader_parameter(&"metallic", 0.3)
			m.set_shader_parameter(&"detail_strength", 0.0)
			m.set_shader_parameter(&"cover_amount", 0.0)
			m.set_shader_parameter(&"variation", 0.0)
		&"glow":
			m.shader = shader("vl_glow.gdshader")
		&"fire":
			m.shader = shader("vl_fire.gdshader")
			if palette.biome_id == &"abyss":
				set_fire_colors(m, true)
		&"water":
			m.shader = shader("vl_water.gdshader" if _water_high else "vl_water_simple.gdshader")
			m.set_shader_parameter(&"shallow_color", palette.water_shallow)
			m.set_shader_parameter(&"deep_color", palette.water_deep)
		&"terrain":
			m.shader = shader("vl_terrain.gdshader")
			apply_palette_to_terrain(m, palette)
		_:
			push_warning("VLMaterials: unknown material key '%s', using prop" % key)
			m.shader = shader("vl_prop.gdshader")
	m.set_shader_parameter(&"noise_tex", noise)
	m.resource_name = "vl_" + ck.replace("|", "_")
	_cache[ck] = m
	_apply_globals(key, m)
	return m


## All material keys used by the builder surfaces of one palette.
static func materials_for(palette: VLPalette) -> Dictionary:
	var d := {}
	for k in [&"prop", &"metal", &"glass", &"foliage", &"leaf", &"grass", &"glow", &"fire", &"water", &"terrain"]:
		d[k] = get_material(k, palette)
	return d


static func apply_palette_to_terrain(m: ShaderMaterial, p: VLPalette) -> void:
	m.set_shader_parameter(&"grass_a", p.c(&"grass_root").lerp(p.c(&"grass_tip"), 0.3))
	m.set_shader_parameter(&"grass_b", p.c(&"grass_root").lerp(p.c(&"grass_tip"), 0.58))
	m.set_shader_parameter(&"soil_a", p.c(&"soil"))
	m.set_shader_parameter(&"soil_b", p.c(&"soil_dark"))
	m.set_shader_parameter(&"sand_a", p.c(&"sand"))
	m.set_shader_parameter(&"sand_b", p.c(&"sand").darkened(0.12))
	m.set_shader_parameter(&"stone_a", p.c(&"rock"))
	m.set_shader_parameter(&"stone_b", p.c(&"rock_dark"))
	m.set_shader_parameter(&"snow_a", p.c(&"snow"))
	m.set_shader_parameter(&"snow_b", p.c(&"snow").darkened(0.12).lerp(Color(0.6, 0.7, 0.9), 0.2))
	var ab := VLPalette.preset(&"abyss")
	m.set_shader_parameter(&"abyss_a", ab.c(&"soil"))
	m.set_shader_parameter(&"abyss_b", ab.c(&"soil_dark"))
	m.set_shader_parameter(&"abyss_glow", VLPalette.LEPUS_VIOLET_GLOW)


## Standalone terrain material showing a single surface type (0 grass, 1 soil, 2 sand, 3 stone, 4 snow).
static func surface_material(layer: int, palette: VLPalette = null) -> ShaderMaterial:
	if palette == null:
		palette = VLPalette.preset(&"meadow")
	var ck := "surface%d|%s" % [layer, palette.biome_id]
	if _cache.has(ck):
		return _cache[ck]
	var m := get_material(&"terrain", palette).duplicate() as ShaderMaterial
	m.set_shader_parameter(&"force_layer", layer)
	_cache[ck] = m
	return m


static func set_fire_colors(m: ShaderMaterial, abyss: bool) -> void:
	if abyss:
		m.set_shader_parameter(&"core_color", Color(0.95, 0.9, 1.0))
		m.set_shader_parameter(&"mid_color", Color(0.70, 0.45, 1.0))
		m.set_shader_parameter(&"edge_color", Color(0.30, 0.10, 0.60))
	else:
		m.set_shader_parameter(&"core_color", Color(1.0, 0.92, 0.55))
		m.set_shader_parameter(&"mid_color", Color(1.0, 0.52, 0.14))
		m.set_shader_parameter(&"edge_color", Color(0.85, 0.16, 0.05))


# --------------------------------------------------------------------------- global state

## Wind for every foliage/leaf/grass material. strength 1.0 = default breeze, 0 = calm, 3 = storm.
static func set_wind(direction: Vector3, strength: float) -> void:
	_wind_dir = direction.normalized() if direction.length() > 0.001 else Vector3.RIGHT
	_wind_strength = maxf(strength, 0.0)
	for ck in _cache:
		var key := StringName(String(ck).get_slice("|", 0))
		_apply_globals(key, _cache[ck])


## 0..1 rain wetness: darkens and glosses props and terrain, adds ripples to water.
static func set_wetness(value: float) -> void:
	_wetness = clampf(value, 0.0, 1.0)
	for ck in _cache:
		var key := StringName(String(ck).get_slice("|", 0))
		_apply_globals(key, _cache[ck])


## 0..1 accumulated snow: covers terrain, props, foliage tops and grass.
static func set_snow(value: float) -> void:
	_snow = clampf(value, 0.0, 1.0)
	for ck in _cache:
		var key := StringName(String(ck).get_slice("|", 0))
		_apply_globals(key, _cache[ck])


static func get_wind_strength() -> float:
	return _wind_strength


## Grass interaction / fade helpers (cheap uniform writes on the shared grass materials).
static func set_grass_interactor(world_pos: Vector3, radius: float) -> void:
	for ck in _cache:
		if String(ck).begins_with("grass|"):
			(_cache[ck] as ShaderMaterial).set_shader_parameter(&"interactor", Vector4(world_pos.x, world_pos.y, world_pos.z, radius))


static func set_grass_fade(center: Vector3, start: float, end: float) -> void:
	for ck in _cache:
		if String(ck).begins_with("grass|"):
			var m := _cache[ck] as ShaderMaterial
			m.set_shader_parameter(&"fade_center", center)
			m.set_shader_parameter(&"fade_start", start)
			m.set_shader_parameter(&"fade_end", end)


## Switches water materials between the transparent depth-based shader and the opaque one.
static func set_water_high_quality(enabled: bool) -> void:
	_water_high = enabled
	for ck in _cache:
		if String(ck).begins_with("water|"):
			var m := _cache[ck] as ShaderMaterial
			m.shader = shader("vl_water.gdshader" if enabled else "vl_water_simple.gdshader")


static func _apply_globals(key: StringName, m: ShaderMaterial) -> void:
	var biome := m.resource_name.get_slice("_", 2) if m.resource_name.count("_") >= 2 else ""
	match key:
		&"foliage", &"leaf":
			m.set_shader_parameter(&"wind_dir", _wind_dir)
			m.set_shader_parameter(&"wind_strength", 0.12 * _wind_strength)
			m.set_shader_parameter(&"wind_speed", 1.2 + 0.4 * minf(_wind_strength, 3.0))
			var base_cover := 0.45 if _is_snow_biome(biome) else 0.0
			m.set_shader_parameter(&"cover_amount", maxf(base_cover, _snow * 0.55))
			if _snow > 0.0:
				m.set_shader_parameter(&"cover_color", Color(0.95, 0.97, 1.0))
		&"grass":
			m.set_shader_parameter(&"wind_dir", _wind_dir)
			m.set_shader_parameter(&"wind_strength", 0.10 * _wind_strength)
			m.set_shader_parameter(&"wind_speed", 1.4 + 0.5 * minf(_wind_strength, 3.0))
			var base_g := 0.6 if _is_snow_biome(biome) else 0.0
			m.set_shader_parameter(&"cover_amount", maxf(base_g, _snow * 0.8))
			if _snow > 0.0:
				m.set_shader_parameter(&"cover_color", Color(0.95, 0.97, 1.0))
		&"prop":
			m.set_shader_parameter(&"wetness", _wetness)
			var p := VLPalette.preset(StringName(biome)) if VLPalette.list_presets().has(biome) else null
			if p != null:
				m.set_shader_parameter(&"cover_amount", p.cover_amount * (1.0 - _snow))
				m.set_shader_parameter(&"cover_color", p.cover_color)
				m.set_shader_parameter(&"snow_amount", clampf(maxf(p.snow_amount, _snow * 0.9), 0.0, 1.0))
		&"metal", &"glass":
			m.set_shader_parameter(&"wetness", _wetness)
		&"terrain":
			m.set_shader_parameter(&"wetness", _wetness)
			m.set_shader_parameter(&"snow_cover", _snow)
		&"water":
			m.set_shader_parameter(&"rain_ripples", _wetness)
		_:
			if String(key).begins_with("surface"):
				m.set_shader_parameter(&"wetness", _wetness)
				m.set_shader_parameter(&"snow_cover", _snow)


static func _is_snow_biome(biome: String) -> bool:
	return biome == "tundra"


## Drops every cached material (e.g. after changing a palette preset at runtime).
static func clear_cache() -> void:
	_cache.clear()
