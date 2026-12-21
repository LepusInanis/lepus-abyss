class_name ULMaterials
extends RefCounted
## The library's whole material set: six shared ShaderMaterials, one per surface kind. Every
## asset of every biome uses these (colours live in the vertex data), so a cave of any size has at
## most six material states to sort and batch.

const SURFACES: Array[StringName] = [&"solid", &"glass", &"foliage", &"water", &"lava", &"rift"]
const SHADER_DIR := "res://modules/underground_library/shaders/"
const SHADERS := {&"solid": "ul_solid", &"glass": "ul_glass", &"foliage": "ul_foliage", &"water": "ul_water", &"lava": "ul_lava", &"rift": "ul_rift"}

static var _mats := {}


static func get_material(surface: StringName) -> ShaderMaterial:
	if not _mats.has(surface):
		var m := ShaderMaterial.new()
		m.shader = load(SHADER_DIR + String(SHADERS.get(surface, "ul_solid")) + ".gdshader")
		m.resource_name = "ul_" + String(surface)
		if surface == &"water":
			m.render_priority = 1
		_mats[surface] = m
	return _mats[surface]


## Quality hook: cheaper shading on LOW (no pulsing, no vegetation sway).
static func apply_quality(level: int) -> void:
	for s in SURFACES:
		var m := get_material(s)
		match s:
			&"solid", &"glass", &"foliage":
				m.set_shader_parameter(&"pulse", 0.0 if level == 0 else (0.22 if s == &"solid" else 0.32))
		if s == &"foliage":
			m.set_shader_parameter(&"sway", 0.0 if level == 0 else 0.035)
		if s == &"water":
			m.set_shader_parameter(&"ripple", 0.2 if level == 0 else 0.35)


static func count() -> int:
	return _mats.size()
