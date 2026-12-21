class_name OLMaterials
extends RefCounted
## The library's whole material set: six shared ShaderMaterials for assets (one per surface kind)
## plus one ocean material used by OLOcean. Colours live in the vertex data, so any number of
## islands, reefs, ships and fish share these seven material states.

const SURFACES: Array[StringName] = [&"solid", &"glass", &"foliage", &"creature", &"cloth", &"glow"]
const SHADER_DIR := "res://modules/ocean_library/shaders/"

static var _mats := {}
static var _ocean: ShaderMaterial
static var water_level := 0.0


static func get_material(surface: StringName) -> ShaderMaterial:
	if not _mats.has(surface):
		var m := ShaderMaterial.new()
		var s := surface if surface in SURFACES else &"solid"
		m.shader = load(SHADER_DIR + "ol_" + String(s) + ".gdshader")
		m.resource_name = "ol_" + String(s)
		if s == &"glow":
			m.render_priority = 2
		_mats[surface] = m
		_apply_sea_to(m, OLPalette.preset(&"tropical"))
	return _mats[surface]


## The shared ocean surface material (OLOcean configures waves, depth map and colours on it).
static func ocean_material() -> ShaderMaterial:
	if _ocean == null:
		_ocean = ShaderMaterial.new()
		_ocean.shader = load(SHADER_DIR + "ol_ocean.gdshader")
		_ocean.resource_name = "ol_ocean"
		_ocean.render_priority = 1
	return _ocean


## Underwater absorption colour, caustics and water level for every surface (one call per sea).
static func set_sea(pal: OLPalette, level := 0.0) -> void:
	water_level = level
	for s in SURFACES:
		_apply_sea_to(get_material(s), pal)
	var o := ocean_material()
	o.set_shader_parameter(&"water_level", level)
	o.set_shader_parameter(&"uw_color", pal.underwater)


static func _apply_sea_to(m: ShaderMaterial, pal: OLPalette) -> void:
	m.set_shader_parameter(&"water_level", water_level)
	m.set_shader_parameter(&"uw_color", pal.underwater)
	m.set_shader_parameter(&"uw_absorb", pal.underwater_density)


## Quality hook: no caustics / sway / wiggle on LOW, full on HIGH+.
static func apply_quality(level: int) -> void:
	for s in SURFACES:
		var m := get_material(s)
		m.set_shader_parameter(&"caustics", [0.0, 0.45, 0.6, 0.7][level])
		match s:
			&"foliage":
				m.set_shader_parameter(&"sway", 0.0 if level == 0 else 0.12)
			&"creature":
				m.set_shader_parameter(&"wiggle", 0.04 if level == 0 else 0.08)
				m.set_shader_parameter(&"pulse", 0.06 if level == 0 else 0.14)
				m.set_shader_parameter(&"flap", 0.12 if level == 0 else 0.22)
			&"cloth":
				m.set_shader_parameter(&"flutter", 0.0 if level == 0 else 0.06)
	var o := ocean_material()
	o.set_shader_parameter(&"detail", [0.0, 0.6, 1.0, 1.0][level])
	o.set_shader_parameter(&"wave_count", [2, 3, 4, 4][level])


static func count() -> int:
	return _mats.size() + (1 if _ocean != null else 0)
