class_name CLProvider
extends RefCounted
## Adapter between the character library and the game's visual-provider contract
## (game branch, docs/ARCHITECTURE.md):
##
##     create_visual(kind: String, style: float) -> Node3D
##
## Kinds drawn here:
##   "traveler"                 -> CLHeroRoot holding an animated CLCharacter, 1.7 m tall
##   "animal:<species>"         -> CLAnimal, e.g. "animal:fox" (style picks the colour variant)
##   "fish_school:<species>"    -> CLFishSchool (style picks count / seed)
## Every other kind goes to `fallback` (e.g. VLFieldProvider or the game's FieldKit); null if none.
##
## Contract: every call returns a NEW parentless node; the game owns its position / rotation /
## scale (the character's own height and variant size live on a child); no collisions; no global
## settings. Meshes, skins and animations are shared by all instances.
##
##   var p := CLProvider.new()
##   p.fallback = VLFieldProvider.new()
##   expedition.provider = p
##
## If the game checks `provider is VLFieldProvider`, use CLFieldProvider (cl_field_provider.gd)
## instead: the same thing as a subclass of VLFieldProvider.

## Contract height of the hero (game docs/ARCHITECTURE.md).
const HERO_HEIGHT := 1.7

var fallback: Object = null
## Appearance of the hero: null = preset "traveler"; an int seed, a preset name or a CLAppearance.
var hero_appearance: Variant = null
## The game bobs and rolls the hero root itself while walking; true cancels that on the model so
## only the library's own gait is visible (see CLHeroRoot).
var cancel_host_motion := true
## The game draws its own fishing line from the hero: keep the library's line off by default.
var draw_fishing_line := false


static func handles(kind: String) -> bool:
	return kind == "traveler" or kind.begins_with("animal:") or kind.begins_with("fish_school:")


func create_visual(kind: String, style: float) -> Node3D:
	var made := make(kind, style, hero_appearance, cancel_host_motion, draw_fishing_line)
	if made != null or handles(kind):
		return made
	if fallback and fallback.has_method("create_visual"):
		return fallback.call("create_visual", kind, style)
	return null


## Builds one visual for a library kind (null for unknown kinds / species).
static func make(kind: String, style: float, appearance: Variant = null, cancel_motion := true, line := false) -> Node3D:
	var bucket := mini(int(clampf(style, 0.0, 1.0) * 8.0), 7)
	if kind == "traveler":
		var hero := CLHeroRoot.new()
		hero.setup(CharacterLibrary.create_character(appearance), HERO_HEIGHT, cancel_motion)
		hero.character.draw_fishing_line = line
		return hero
	if kind.begins_with("animal:"):
		var sp := StringName(kind.substr(7))
		if not CharacterLibrary.has_species(sp):
			push_warning("CLProvider: unknown species '%s'" % sp)
			return null
		var a := CharacterLibrary.create_animal(sp, bucket)
		var root := Node3D.new()
		root.name = a.name
		root.add_child(a)
		a.auto_locomotion = true
		return root
	if kind.begins_with("fish_school:"):
		var sp := StringName(kind.substr(12))
		if CharacterLibrary.family_of(sp) != &"fish":
			return null
		return CharacterLibrary.create_fish_school(sp, 6 + bucket, 1.5 + bucket * 0.2, 0, bucket)
	return null
