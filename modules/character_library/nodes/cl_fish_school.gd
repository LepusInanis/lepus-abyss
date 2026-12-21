class_name CLFishSchool
extends MultiMeshInstance3D
## Ambient fish for ponds, rivers and the sea: one MultiMesh, one draw call, no skeleton.
## Each fish follows its own wobbling orbit around this node, computed in the vertex shader
## (cl_fish_school.gdshader). Purely decorative: for a fish the player can catch, spawn a
## CLAnimal fish (CharacterLibrary.create_animal(&"trout")) instead.
##
##   var school := CharacterLibrary.create_fish_school(&"perch", 12, 2.5)
##   school.position = pond_center + Vector3(0, -0.4, 0)   # node y = mean swimming depth
##
## Uses the LOD1 mesh of the species (~200 triangles) and hides itself beyond `draw_distance`.

@export var draw_distance := 45.0

var species: StringName = &""
var radius := 2.0


func setup(p_species: StringName, count: int, p_radius: float, variant := 0, seed_value := 0) -> void:
	species = p_species
	radius = p_radius
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_custom_data = true
	mm.use_colors = true  # Compatibility multiplies vertex COLOR by the instance colour
	mm.mesh = CharacterLibrary.animal_mesh(p_species, variant, 1, false)
	mm.instance_count = maxi(count, 0)
	var rng := RandomNumberGenerator.new()
	rng.seed = hash(["cl_school", p_species, seed_value])
	var fl := CLFish.length(p_species)
	for i in mm.instance_count:
		mm.set_instance_transform(i, Transform3D.IDENTITY)
		mm.set_instance_color(i, Color(1, 1, 1, 1))
		var r := p_radius * rng.randf_range(0.45, 1.0)
		var speed := rng.randf_range(0.6, 1.2) * (1.6 / maxf(r, 0.3)) * 0.35
		if rng.randf() < 0.3:
			speed = -speed
		mm.set_instance_custom_data(i, Color(r, speed, rng.randf(), rng.randf_range(-0.25, 0.25)))
	multimesh = mm
	# orbits are computed on the GPU: give the culler the whole swimming volume
	custom_aabb = AABB(Vector3(-p_radius - fl, -0.5 - fl, -p_radius - fl), Vector3(2.0 * (p_radius + fl), 1.0 + 2.0 * fl, 2.0 * (p_radius + fl)))
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	visibility_range_end = draw_distance + CLActor.lod_camera_offset
