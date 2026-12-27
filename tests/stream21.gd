extends SceneTree
## Cold start, continuous pinch, orbit, return, felling and reloading the
## same keyed ash. Run with --headless or a Compatibility viewport.
const Field:=preload("res://modules/world/expedition.gd")
const Save:=preload("res://modules/core/save_slot.gd")
var g:=Field.Journey.new("Серп",5,true)
var scene:=Field.new()
var longest:=0
var casts:=0
var steps:=0

func _initialize() -> void:
	run.call_deferred()

func sample(point:Vector2,turn:float,zoom:float) -> void:
	var jump:=scene.anchor.distance_squared_to(point)>36
	g.position=point
	g.island.stream_around(point)
	g.ecology.advance(.2,g.clock,g.position,g.site)
	scene.views[0]=Vector3(turn,40.,zoom)
	var loaded:=scene.loaded_cells
	var changed:=scene.tree_changes
	scene.update_view(0.,true)
	assert(jump or scene.loaded_cells-loaded<=1)
	assert(scene.tree_changes-changed<=2)
	assert(scene.chunks.size()<=49 and g.island.distant.size()<=81)
	assert(scene.wildlife.actors.size()<=scene.wildlife.CAPS[scene.wildlife.level])
	for id:String in scene.models:
		var obj:Node3D=scene.models[id]
		if not obj.has_meta("tree_render"):continue
		if scene.camera.is_position_in_frustum(obj.position+Vector3.UP*1.8):
			assert(obj.visible)
		var mesh:=obj.get_child(0) as MeshInstance3D
		assert(mesh.mesh.get_surface_count()==2)
		for i in 2:assert(mesh.mesh.surface_get_array_index_len(i)>12)
		if scene.masked.has(id):
			assert(scene.masked[id].mesh==mesh.mesh)
			assert(scene.masked[id].cast_shadow==GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY)
			assert(mesh.get_surface_override_material(1))
			casts+=1
		else:assert(mesh.cast_shadow==GeometryInstance3D.SHADOW_CASTING_SETTING_ON)
	if not jump:longest=maxi(longest,scene.stream_usec)
	steps+=1
	await process_frame

func run()->void:
	VDQuality.simulate_mobile=true
	g.guide.configure(false)
	g.workshop.tools.axe={"grade":0,"left":40}
	g.position=Vector2(-65,0)
	g.island.stream_around(g.position)
	root.add_child(scene)
	scene.provider=CLFieldProvider.new()
	scene.weather_mode=1
	scene.setup(g,2,3)
	print("STREAM21 boot_us=",scene.stream_usec," cells=",scene.chunks.size()," MiB=",OS.get_static_memory_usage()/1048576.)
	var homes:=[]
	for pass_id in 3:
		g.clock=.46 if pass_id==0 else .04
		scene.style_mode=pass_id%2
		for i in 29:
			var x:float=-62.-(14-absi(14-i))*1.5
			await sample(Vector2(x,0),float((i*77)%360),6.5+float(i%6)*1.5)
		for j in 6:await sample(Vector2(-77.65,3.),0.,9.)
		var id:=g.nearest()
		assert(id and g.island.objects[id].get("resource")=="ash",id)
		var ash:Node3D=scene.models[id]
		assert(ash.get_meta("tree_render")[1]==&"ash" and ash.get_meta("tree_render")[3]==0)
		homes.append(id)
		print("STREAM21 loop=",pass_id," swaps=",scene.tree_changes," arrivals=",scene.loaded_cells," retired=",scene.retired_cells," queue_max=",scene.peak_queue," max_step_us=",longest," masks=",casts," MiB=",OS.get_static_memory_usage()/1048576.)
	assert(homes[0]==homes[1] and homes[1]==homes[2])
	assert(casts>0 and scene.tree_changes>0)
	assert(g.equip("axe"))
	var target:String=homes[0]
	for strike in 12:
		g.advance_time(.9,false)
		g.gather()
		if not g.island.objects.has(target):break
	assert(g.island.depleted.has(target))
	scene.remove_model(target)
	await sample(Vector2.ZERO,25.,10.)
	await sample(Vector2(-77.65,3.),0.,9.)
	assert(not scene.models.has(target) and not scene.masked.has(target))
	var saved:=Save.new().decode_text(Save.serialize(g))
	assert(saved and saved.island.depleted.has(target))
	saved.island.stream_around(saved.position)
	assert(not saved.island.objects.has(target))
	print("STREAM21 OK ",steps," steps · ash ",target," · ",scene.canopy.size()," shared fade materials")
	scene.free()
	quit()
