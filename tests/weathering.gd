extends SceneTree
## Deterministic visual data and contacts only. No claim about Android GPU time.
const Expedition := preload("res://modules/world/expedition.gd")
const Strata := Expedition.Landscape.Strata

class ContactProbe extends Node:
	var events := []
	func impact(wood: bool, final: bool) -> void:
		events.append([wood,final])

func _initialize() -> void:
	run.call_deferred()

func run() -> void:
	var geology := Strata.new()
	var seen := {}
	for i in 12:
		var counts := []
		for lod in 3:
			var mesh := geology.boulder(&"highland",i,lod)
			assert(geology.boulder(&"highland",i,lod)==mesh)
			for face in 8:
				var dir := Vector3.RIGHT.rotated(Vector3.UP,TAU*face/8.0)
				var hit := Strata.strike_face(mesh,dir)
				assert(hit.is_finite() and hit.dot(dir)>0 and hit.y>.12)
			var array := mesh.surface_get_arrays(0)
			assert(mesh.get_surface_count()==1 and mesh.surface_get_material(0)==VDMaterials.get_set(&"B").lit)
			counts.append(array[Mesh.ARRAY_INDEX].size()/3)
			for normal: Vector3 in array[Mesh.ARRAY_NORMAL]:
				assert(normal.is_finite() and normal.length()>0.99)
			if lod==0:
				seen[hash(array[Mesh.ARRAY_VERTEX])] = true
		assert(counts[0]>counts[1] and counts[1]>counts[2] and counts[0]<1200)
	assert(seen.size()==12)
	var game := Expedition.Journey.new("Ступени",3,true)
	game.clock = 0.5
	game.position = Vector2(-5.8,-0.4)
	var snapshot := game.island.objects.duplicate(true)
	var scene := Expedition.new()
	scene.provider = CLFieldProvider.new()
	scene.weather_mode = 4
	root.add_child(scene)
	scene.setup(game,2)
	assert(scene.masked.has("oak") and not scene.masked.has("twig-a") and not scene.masked.has("boulder"))
	assert(scene.masked.oak.cast_shadow==GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY)
	var tree := scene.models.oak as Node3D
	var mesh := tree.get_child(0) as MeshInstance3D
	var material := mesh.get_active_material(0) as ShaderMaterial
	assert(material.shader.code.begins_with("#define FIELD_BLEND") and material.shader.code.contains("field_transmission("))
	assert(scene.sky.fog_mode==Environment.FOG_MODE_DEPTH and scene.sky.fog_depth_begin>=21.0)
	assert(scene.sky.fog_density>0.5 and scene.sky.fog_density<0.7)
	var fog := scene.sky.fog_light_color
	game.clock = 0.02
	scene.style_mode = 1
	scene.lighting()
	assert(scene.sky.fog_light_color!=fog)
	game.position = Vector2(3.0,3.0)
	scene.update_view(0,false)
	assert(not scene.masked.has("oak"))
	assert(mesh.get_active_material(0)==mesh.mesh.surface_get_material(0))
	assert(mesh.cast_shadow==GeometryInstance3D.SHADOW_CASTING_SETTING_ON)
	var probe := ContactProbe.new()
	root.add_child(probe)
	probe.add_to_group("local_soundscape")
	var rot := tree.quaternion
	scene.strike_resource("oak",true,Vector2.ONE,false)
	await create_timer(0.15).timeout
	assert(probe.events==[[true,false]])
	assert(scene.impacts.chip(true)!=scene.impacts.chip(false))
	await create_timer(0.7).timeout
	assert(tree.quaternion.is_equal_approx(rot))
	assert(snapshot==game.island.objects)
	scene.strike_resource("boulder",false,Vector2.ONE,true)
	assert(not scene.models.has("boulder"))
	await create_timer(0.08).timeout
	assert(probe.events==[[true,false],[false,true]])
	probe.free()
	scene.free()
	await process_frame
	print("Strata · 12 variations x 3 LOD, camera blend, shadow retention, depth fog, strikes and stable objects OK")
	quit()
