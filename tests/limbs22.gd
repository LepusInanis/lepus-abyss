extends SceneTree
## Both hands must be connected, orientable surfaces all the way to the
## fingertips. Check the rendered skin and the signed travel of each stance.
const Rig:=preload("res://modules/art/studio_rig.gd")
const Studio:=Rig.Studio
var count:=0
var frames:=0
var peak:=Vector3.ZERO
var lock:=0.

func _initialize()->void:
	run.call_deferred()

func hands(mesh:Mesh)->void:
	var arrays:=mesh.surface_get_arrays(0)
	var points:PackedVector3Array=arrays[Mesh.ARRAY_VERTEX]
	var normals:PackedVector3Array=arrays[Mesh.ARRAY_NORMAL]
	var weights:PackedFloat32Array=arrays[Mesh.ARRAY_WEIGHTS]
	var ids:PackedInt32Array=arrays[Mesh.ARRAY_INDEX]
	var used:={}
	var edges:={}
	for k in range(0,ids.size(),3):
		for i in 3:
			var a:=ids[k+i]
			var b:=ids[k+(i+1)%3]
			assert(a!=b and a>=0 and a<points.size())
			var edge:=Vector2i(a,b)
			assert(not edges.has(edge))
			edges[edge]=true
			used[a]=true
	for edge:Vector2i in edges:assert(edges.has(Vector2i(edge.y,edge.x)))
	# Each closed genus zero component contributes two.
	assert(used.size()-edges.size()/2+ids.size()/3==4)
	assert(used.size()==points.size())
	for i in points.size():
		var total:=0.
		for j in 4:total+=weights[i*4+j]
		assert(points[i].is_finite() and normals[i].length()>.95 and absf(total-1.)<.001)
	count+=1

func toe_seams(r:Rig)->void:
	var body:=r.model.find_child("Body",true,false) as MeshInstance3D
	var data:=body.mesh.surface_get_arrays(0)
	var v:PackedVector3Array=data[Mesh.ARRAY_VERTEX]
	var ids:PackedInt32Array=data[Mesh.ARRAY_INDEX]
	var sk:=Studio.skeleton(r.model)
	var h:=sk.get_bone_global_rest(sk.find_bone("hips")).origin.y
	var weld:={}
	var edges:={}
	for k in range(0,ids.size(),3):
		for i in 3:
			var a:=ids[k+i]
			var b:=ids[k+(i+1)%3]
			if v[a].y>.105*h or v[b].y>.105*h or minf(v[a].z,v[b].z)<.133*h:continue
			for id:int in [a,b]:
				var p:=Vector3i((v[id]*100000.).round())
				if not weld.has(p):weld[p]=id
			var x:int=weld[Vector3i((v[a]*100000.).round())]
			var y:int=weld[Vector3i((v[b]*100000.).round())]
			assert(x!=y)
			var edge:=Vector2i(x,y)
			assert(not edges.has(edge))
			edges[edge]=true
	assert(edges.size()>100)
	for edge:Vector2i in edges:
		assert(edges.has(Vector2i(edge.y,edge.x)))

func gait(r:Rig,run:bool)->void:
	var sk:=Studio.skeleton(r.model)
	var length:=Studio.Motion.stride(r.player.get_meta("figure"),run)
	var contact:=.345 if run else .515
	var name:="run_free" if run else "walk_free"
	assert(Studio.play(r.model,name))
	for leg in 2:
		var bone:=sk.find_bone("foot_l" if leg==0 else "foot_r")
		var rest:=sk.get_bone_global_rest(bone)
		var plant:=rest.origin*Vector3(1,0,1)
		for k in range(-48,49):
			var phase:=k/96.
			r.player.seek(fposmod(phase+leg*.5,1.)*r.player.current_animation_length,true)
			sk.force_update_all_bone_transforms()
			var local:=sk.get_bone_global_pose(bone)*rest.affine_inverse()
			var p:=local*plant
			var toe:=local*(plant+Vector3.BACK*.235)
			peak.y=maxf(peak.y,-minf(p.y,toe.y))
			if absf(phase)<contact*.5:
				var residual:=p-plant+Vector3.BACK*phase*length
				peak.x=maxf(peak.x,absf(residual.x))
				peak.z=maxf(peak.z,absf(residual.z))
				lock=maxf(lock,absf(p.y))
			frames+=1

func run()->void:
	var holder:=Node3D.new()
	root.add_child(holder)
	for species:StringName in VDRaces.IDS:
		for sex:String in ["f","m"]:
			for lod in 4:
				var r:=Rig.new()
				r.configure(VDRaces.default_appearance(species),{"sex":sex,"layers":true},{},"world")
				assert(r.build(holder,lod,"fists","idle"))
				r.player.callback_mode_process=AnimationMixer.ANIMATION_CALLBACK_MODE_PROCESS_MANUAL
				toe_seams(r)
				for item:String in ["fists","axe","hammer","shield"]:
					Studio.pose_hands(r.model,item,"idle")
					hands(r.model.find_child("Hands",true,false).mesh)
				if lod==0:
					for sprint:bool in [false,true]:gait(r,sprint)
				r.model.free()
				await process_frame
	assert(count==96 and frames==2328)
	assert(lock<.002 and peak.y<.002 and peak.z<.0006 and peak.x<.0001)
	print("Limbs22 ",count," pairs · ",frames," gait samples · stance lateral / floor penetration / longitudinal ",peak,", vertical lock ",lock)
	holder.free()
	quit()
