class_name CLMaterials
extends RefCounted
## Shared materials: every character, animal and tool uses ONE body material (vertex colours,
## glow in vertex alpha), so an actor costs one draw call per LOD mesh plus one per held tool.

const SHADER_DIR := "res://modules/character_library/shaders/"

static var _body: ShaderMaterial
static var _school := {}


static func body() -> ShaderMaterial:
	if _body == null:
		_body = ShaderMaterial.new()
		_body.shader = load(SHADER_DIR + "cl_body.gdshader")
		_body.resource_name = "cl_body"
	return _body


## A tinted copy (selection highlight, ghosts). Cached per colour.
static var _tinted := {}
static func tinted(col: Color) -> ShaderMaterial:
	var key := col.to_html()
	if not _tinted.has(key):
		var m := body().duplicate() as ShaderMaterial
		m.set_shader_parameter(&"tint", col)
		_tinted[key] = m
	return _tinted[key]


static func fish_school(body_length: float) -> ShaderMaterial:
	var key := snappedf(body_length, 0.01)
	if not _school.has(key):
		var m := ShaderMaterial.new()
		m.shader = load(SHADER_DIR + "cl_fish_school.gdshader")
		m.set_shader_parameter(&"body_length", body_length)
		m.set_shader_parameter(&"wave_amount", body_length * 0.3)
		_school[key] = m
	return _school[key]
