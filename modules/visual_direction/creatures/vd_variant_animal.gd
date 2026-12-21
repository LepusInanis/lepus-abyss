class_name VDVariantAnimal
extends CLAnimal
## A character-library animal shown as a VDCreatureVariants variant (recolour + extra features
## in one mesh per LOD). Same states and API as CLAnimal: play_state(), set_locomotion(),
## auto_locomotion. The game moves it; there is no AI here.

@export var variant_id: StringName = &"deer.common"


func rebuild() -> void:
	var d := VDCreatureVariants.get_def(variant_id)
	if d.is_empty():
		push_warning("VDCreature: unknown variant %s" % variant_id)
		return
	var key := "vd|" + String(variant_id)
	if key == _built_key:
		return
	_built_key = key
	species = d.species
	variant = int(d.base)
	info = CharacterLibrary.species_info(species)
	family = info.family
	var meshes := []
	for lod in 3:
		meshes.append(VDCreatureVariants.mesh(variant_id, lod))
	var size: float = float(info.size) * 1.35   # room for the bigger antlers
	var bounds := AABB(Vector3(-size * 0.6, -0.1, -size * 0.8), Vector3(size * 1.2, size * 1.3 + 0.3, size * 1.6))
	setup_actor(CharacterLibrary.animal_rig(species), meshes, CharacterLibrary.animal_library(species), info.lod_ranges, 1, bounds)
	for mi in lod_meshes:
		mi.custom_aabb = bounds   # one AABB for all LODs: no gap at a LOD boundary
	scale = Vector3.ONE * float(d.scale)
	state = &""
	play_state(&"idle", 0.0)


func rarity() -> int:
	return int(VDCreatureVariants.get_def(variant_id).get("rarity", 0))
