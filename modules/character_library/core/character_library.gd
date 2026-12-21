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


# ------------------------------------------------------------------ animals

## All species ids, optionally of one family (&"quadruped", &"bird", &"fish").
static func list_species(family_filter: StringName = &"") -> Array[StringName]:
	var out: Array[StringName] = []
	for s in CLQuadruped.SPECIES:
		if family_filter == &"" or family_filter == &"quadruped":
			out.append(s)
	return out


static func has_species(species: StringName) -> bool:
	return CLQuadruped.SPECIES.has(species)


## Static facts for game logic: family, size (m, unscaled), walk / run speeds (m/s at scale 1),
## variant count, LOD ranges, states.
static func species_info(species: StringName) -> Dictionary:
	if CLQuadruped.SPECIES.has(species):
		var d: Dictionary = CLQuadruped.SPECIES[species]
		return {"family": &"quadruped", "size": maxf(float(d.L) * 1.7, float(d.hb) * 1.6), "walk": d.walk, "run": d.run,
			"variants": (d.palettes as Array).size(), "lod_ranges": _lod_ranges(float(d.L)), "states": CLAnimal.STATES + [&"alert"]}
	push_error("CharacterLibrary: unknown species '%s'" % species)
	return {}


static func _lod_ranges(size: float) -> Array:
	var k := clampf(size / 0.5, 0.5, 1.6)
	return [10.0 * k, 26.0 * k, 0.0]


static func animal_rig(species: StringName) -> CLRig:
	return CLQuadruped.rig(species)


static func animal_library(species: StringName) -> AnimationLibrary:
	return CLQuadruped.library(species)


static func animal_scale(species: StringName, variant: int) -> float:
	return CLQuadruped.variant_scale(species, variant)


static func animal_mesh(species: StringName, variant: int, lod: int) -> ArrayMesh:
	var key := "animal|%s|%d|%d" % [species, variant, lod]
	if _meshes.has(key):
		_hits += 1
		return _meshes[key]
	_misses += 1
	var m := CLQuadruped.build(species, variant, lod).commit(CLMaterials.body())
	m.resource_name = key
	_meshes[key] = m
	return m


static func create_animal(species: StringName, variant := 0) -> CLAnimal:
	var a := CLAnimal.new()
	a.name = String(species).capitalize()
	a.species = species
	a.variant = variant
	a.rebuild()
	return a


# ------------------------------------------------------------------ cache

static func cache_stats() -> Dictionary:
	return {"meshes": _meshes.size(), "hits": _hits, "misses": _misses}


static func clear_cache() -> void:
	_meshes.clear()
