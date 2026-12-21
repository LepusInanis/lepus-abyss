class_name CharacterLibrary
extends RefCounted
## Public entry point of the Lepus: Abyss character library.
##
##   var hero := CharacterLibrary.create_character(CLAppearance.from_seed(3))
##   var fox := CharacterLibrary.create_animal(&"fox", 2)
##   var school := CharacterLibrary.create_fish_school(&"perch", 12, 3.0)
##
## Meshes, skins and animation libraries are generated once and shared by all instances.

const VERSION := "0.1.0"
const MODULE_DIR := "res://modules/character_library/"

static var _meshes := {}
static var _hits := 0
static var _misses := 0


# ------------------------------------------------------------------ characters

static func create_character(app: Variant = null) -> CLCharacter:
	var c := CLCharacter.new()
	c.name = "Character"
	if app is int:
		c.appearance = CLAppearance.from_seed(app)
	elif app is StringName or app is String:
		c.appearance = CLAppearance.preset(StringName(app))
	elif app is CLAppearance:
		c.appearance = app
	else:
		c.appearance = CLAppearance.preset(&"traveler")
	c.rebuild()
	return c


static func humanoid_mesh(app: CLAppearance, lod: int) -> ArrayMesh:
	var key := "humanoid|%s|%d" % [app.cache_key(), lod]
	if _meshes.has(key):
		_hits += 1
		return _meshes[key]
	_misses += 1
	var m := CLHumanoid.build(app, lod).commit(CLMaterials.body())
	m.resource_name = key
	_meshes[key] = m
	return m


static func character_actions() -> PackedStringArray:
	var out := PackedStringArray()
	for k in CLHumanoidAnims.CLIPS:
		out.append(String(k))
	return out


static func tool_mesh(tool: StringName, tier := 1, lod := 0) -> ArrayMesh:
	return CLTools.get_mesh(tool, tier, lod)


# ------------------------------------------------------------------ cache

static func cache_stats() -> Dictionary:
	return {"meshes": _meshes.size(), "hits": _hits, "misses": _misses}


static func clear_cache() -> void:
	_meshes.clear()
