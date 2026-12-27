extends SceneTree
## Stress unload/reload independently of walking and automatic saves.
const Field := preload("res://modules/world/expedition.gd")

func _initialize() -> void:
	run.call_deferred()

func run() -> void:
	VDQuality.simulate_mobile = true
	var g := Field.Journey.new("Посвящение",3,true)
	g.guide.configure(false)
	g.site.add("fire",Vector2.ZERO,0)
	g.site.parts[0].lit = true
	g.site.parts[0].fuel = 999
	g.site.add("door",Vector2(1,0),0)
	g.garden.till(Vector2(2,0),0)
	var scene := Field.new()
	scene.provider = CLFieldProvider.new()
	root.add_child(scene)
	VDQuality.overrides.sun_shadow = false
	scene.setup(g,2)
	assert(not scene.sun.shadow_enabled)
	VDQuality.overrides.erase("sun_shadow")
	scene.set_quality(2)
	assert(scene.sun.shadow_enabled)
	var fire := scene.structures.get_child(0)
	var door := scene.structures.get_child(1)
	var lamp := scene.local_lights[0]
	var plot := scene.crops.get_child(0) as MeshInstance3D
	var soil := plot.mesh
	var start := scene.chunks.keys()
	var changed := false
	for x: int in [0,-4,-8,-4,0,4,8,4]:
		g.position = Vector2(x,0)
		g.island.stream_around(g.position)
		g.advance_time(.2,true)
		scene.update_view(.2,true)
		await process_frame
		changed = changed or scene.chunks.keys() != start
		assert(scene.structures.get_child(0) == fire and scene.local_lights == [lamp])
		assert(scene.crops.get_child(0) == plot and plot.mesh == soil)
	assert(changed)
	assert(g.site.toggle(1,g.position) and g.garden.plant(0,"radish"))
	scene.update_view(0,false)
	await process_frame
	assert(not is_instance_valid(door))
	assert(scene.crops.get_child(0) == plot and plot.mesh != soil)
	assert(scene.structures.get_child(0) == fire and scene.local_lights == [lamp])
	var fauna := scene.wildlife.fauna
	var asset_id := 0
	for i in 6:
		var actor := fauna.create({"species":"deer","clip":"walk"},0,"test",i)
		var scene_id := fauna.scenes[actor.scene_file_path].get_instance_id()
		if i == 0:
			asset_id = scene_id
		assert(asset_id == scene_id)
		actor.free()
	var previous: Array[WeakRef] = []
	for node in scene.chunks.values():
		previous.append(weakref(node))
	var mesh: Mesh
	for p: Vector2 in [Vector2(-65,0),Vector2(-161,-26),Vector2(-65,0)]:
		g.position = p
		g.island.stream_around(p)
		g.advance_time(.2,true)
		scene.update_view(.2,true)
		await process_frame
		assert(scene.local_lights.is_empty() and scene.visible_parts.is_empty() and scene.visible_plots.is_empty())
		assert(g.island.distant.size()<=81 and scene.wildlife.fauna.scenes.size()<=fauna.LIMIT)
		if p.x == -65:
			var marker: ArrayMesh = scene.kit.cache["deposit_ore"]
			assert(not mesh or marker == mesh)
			mesh = marker
	for old in previous:
		assert(old.get_ref() == null)
	assert(not is_instance_valid(fire) and not is_instance_valid(lamp) and not is_instance_valid(plot))
	g.position = Vector2.ZERO
	g.island.stream_around(g.position)
	scene.update_view(0,false)
	assert(scene.local_lights.size()==1 and scene.visible_parts.size()==2 and scene.visible_plots.size()==1)
	scene.queue_free()
	await process_frame
	var fallback := Field.new()
	fallback.provider = CLProvider.new()
	root.add_child(fallback)
	fallback.setup(g,0)
	assert(fallback.local_lights.size()==1 and not fallback.local_lights[0].visible)
	fallback.free()
	VDQuality.simulate_mobile = false
	print("Stream17 · stable lights, plants, cached scenes and ore, released chunks, mobile light/shadow caps OK")
	quit()
