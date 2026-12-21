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
	for fam in FAMILIES:
		if family_filter == &"" or family_filter == fam:
			for s in _family_script(fam).SPECIES:
				out.append(s)
	return out


const FAMILIES: Array[StringName] = [&"quadruped", &"bird", &"fish"]


static func has_species(species: StringName) -> bool:
	return family_of(species) != &""


static func family_of(species: StringName) -> StringName:
	if CLQuadruped.SPECIES.has(species):
		return &"quadruped"
	if CLBird.SPECIES.has(species):
		return &"bird"
	if CLFish.SPECIES.has(species):
		return &"fish"
	return &""


static func _family_script(fam: StringName) -> Script:
	match fam:
		&"bird":
			return CLBird
		&"fish":
			return CLFish
	return CLQuadruped


static func _gen(species: StringName) -> Script:
	var fam := family_of(species)
	if fam == &"":
		push_error("CharacterLibrary: unknown species '%s'" % species)
		return null
	return _family_script(fam)


## Static facts for game logic: family, size (m, unscaled), walk / run speeds (m/s at scale 1),
## variant count, LOD ranges, states (clip names every instance of the species has).
static func species_info(species: StringName) -> Dictionary:
	var fam := family_of(species)
	match fam:
		&"quadruped":
			var d: Dictionary = CLQuadruped.SPECIES[species]
			return {"family": fam, "size": maxf(float(d.L) * 1.7, float(d.hb) * 1.6), "walk": d.walk, "run": d.run,
				"variants": (d.palettes as Array).size(), "lod_ranges": _lod_ranges(float(d.L) * 1.4), "states": [&"idle", &"walk", &"run", &"eat", &"sleep", &"alert"]}
		&"bird":
			var d: Dictionary = CLBird.SPECIES[species]
			return {"family": fam, "size": float(d.wing[0]) * 2.0 + float(d.br.x) * 2.0, "walk": d.walk, "run": d.run,
				"variants": (d.palettes as Array).size(), "lod_ranges": _lod_ranges(float(d.L) * 3.0), "states": [&"idle", &"walk", &"run", &"eat", &"sleep", &"fly", &"glide"]}
		&"fish":
			var d: Dictionary = CLFish.SPECIES[species]
			return {"family": fam, "size": d.L, "walk": d.walk, "run": d.run,
				"variants": (d.palettes as Array).size(), "lod_ranges": _lod_ranges(float(d.L) * 1.4), "states": [&"idle", &"walk", &"run", &"eat", &"flop"]}
	push_error("CharacterLibrary: unknown species '%s'" % species)
	return {}


static func _lod_ranges(size: float) -> Array:
	var k := clampf(size / 0.6, 0.45, 1.6)
	return [10.0 * k, 26.0 * k, 0.0]


static func animal_rig(species: StringName) -> CLRig:
	return _gen(species).rig(species)


static func animal_library(species: StringName) -> AnimationLibrary:
	return _gen(species).library(species)


static func animal_scale(species: StringName, variant: int) -> float:
	return _gen(species).variant_scale(species, variant)


static func animal_mesh(species: StringName, variant: int, lod: int, skinned := true) -> ArrayMesh:
	var key := "animal|%s|%d|%d|%s" % [species, variant, lod, skinned]
	if _meshes.has(key):
		_hits += 1
		return _meshes[key]
	_misses += 1
	var b: CLMeshBuilder = _gen(species).build(species, variant, lod)
	var m := b.commit(CLMaterials.body() if skinned else CLMaterials.fish_school(CLFish.length(species)), skinned)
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


## A school of `count` fish swimming in a ring of `radius` m around the node: one MultiMesh,
## one draw call, animated entirely in the vertex shader (no skeleton, no CPU per fish).
static func create_fish_school(species: StringName, count := 10, radius := 2.0, variant := 0, seed_value := 0) -> CLFishSchool:
	var s := CLFishSchool.new()
	s.name = "FishSchool"
	s.setup(species, count, radius, variant, seed_value)
	return s


## Builds the shared meshes and animation libraries of the given species (all if empty) ahead of
## time, e.g. behind a loading screen, so the first spawn does not hitch.
static func prewarm(species_list: Array = [], variants := 1) -> void:
	if species_list.is_empty():
		species_list = list_species()
	for s in species_list:
		animal_library(s)
		for v in variants:
			for lod in 3:
				animal_mesh(s, v, lod)


# ------------------------------------------------------------------ cache

static func cache_stats() -> Dictionary:
	return {"meshes": _meshes.size(), "hits": _hits, "misses": _misses}


static func clear_cache() -> void:
	_meshes.clear()
