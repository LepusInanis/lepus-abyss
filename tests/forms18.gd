extends SceneTree
## Check the indexed garment that actually reaches rendering. Include UV
## splits, all motion phases and both sides of the fork after skinning.
const Rig := preload("res://modules/art/studio_rig.gd")
const ACTIONS := ["idle","walk_free","run_free","rest","crouch","mine","build","chop"]
var shaped := 0
var frames := 0
var faces := 0
var samples := 0

func _initialize() -> void:
	verify.call_deferred()

func check_panel(sk: Skeleton3D, body: MeshInstance3D) -> Dictionary:
	var a := body.mesh.surface_get_arrays(0)
	var v: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
	var n: PackedVector3Array = a[Mesh.ARRAY_NORMAL]
	var w: PackedFloat32Array = a[Mesh.ARRAY_WEIGHTS]
	var b: PackedInt32Array = a[Mesh.ARRAY_BONES]
	var tags: PackedVector2Array = a[Mesh.ARRAY_TEX_UV2]
	var idx: PackedInt32Array = a[Mesh.ARRAY_INDEX]
	var scale := sk.get_bone_global_rest(sk.find_bone("hips")).origin.y
	var vertices := {}
	var split := {}
	var edges := {}
	var triangles := PackedInt32Array()
	for k in range(0,idx.size(),3):
		if Vector2i((tags[idx[k]]*16).round()) != Vector2i(8,2):
			continue
		var start := triangles.size()
		for j in 3:
			var id := idx[k+j]
			triangles.append(id)
			if vertices.has(id):
				continue
			assert(n[id].length()>.97 and v[id].is_finite())
			var total := 0.
			for influence in 4:
				var h := id*4+influence
				if w[h]>0:
					var bone := body.skin.get_bind_name(b[h])
					if bone!=&"hips":
						assert((bone.ends_with("_l") and v[id].x>0.) or (bone.ends_with("_r") and v[id].x<0.))
					total += w[h]
			assert(absf(total-1.)<.0001)
			var key := Vector3i((v[id]*10000.).round())
			if split.has(key):
				assert(n[id].dot(n[split[key]])>.995)
			else:
				split[key] = id
			vertices[id] = split[key]
		for j in 3:
			var left: int = vertices[triangles[start+j]]
			var right: int = vertices[triangles[start+(j+1)%3]]
			assert(left!=right)
			var edge := Vector2i(mini(left,right),maxi(left,right))
			edges[edge] = edges.get(edge,0)+1
		faces += 1
	assert(triangles.size()>100)
	var border := {"top":0,"left":0,"right":0}
	for edge: Vector2i in edges:
		if edges[edge]==2:
			continue
		# All exposed edges have to be inside the tunic or the boot.
		assert(edges[edge]==1)
		var p := v[edge.x]/scale
		var q := v[edge.y]/scale
		assert((p.y>1.12 and q.y>1.12) or (p.y<.465 and q.y<.465))
		border["top" if p.y>1.12 else ("left" if p.x>0 else "right")]+=1
	assert(border.top>=12 and border.left==border.right and border.left>=8)
	shaped += 1
	return {"vertices":vertices,"tris":triangles,"a":a}

func animate(r: Rig, sk: Skeleton3D, node: MeshInstance3D, check: Dictionary) -> void:
	var a: Array = check.a
	var pos: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
	var live := pos.duplicate()
	var weights: PackedFloat32Array = a[Mesh.ARRAY_WEIGHTS]
	var joints: PackedInt32Array = a[Mesh.ARRAY_BONES]
	var tris: PackedInt32Array = check.tris
	var bones: Array[Transform3D] = []
	bones.resize(node.skin.get_bind_count())
	for clip: String in ACTIONS:
		assert(r.player.has_animation(clip))
		r.player.play(clip)
		r.player.pause()
		for phase in 13:
			r.player.seek(r.player.current_animation_length*phase/12.,true)
			sk.force_update_all_bone_transforms()
			for j in bones.size():
				bones[j] = sk.get_bone_global_pose(sk.find_bone(node.skin.get_bind_name(j)))*node.skin.get_bind_pose(j)
			for id: int in check.vertices:
				var v := Vector3.ZERO
				for j in 3:
					var index := 4*id+j
					v += (bones[joints[index]]*pos[id])*weights[index]
				assert(v.is_finite())
				live[id] = v
			for id: int in check.vertices:
				assert(live[id].distance_to(live[check.vertices[id]])<.0001)
			for k in range(0,tris.size(),3):
				var p := live[tris[k]]
				var edge := live[tris[k+1]]-p
				assert(edge.cross(live[tris[k+2]]-p).length_squared()>1.e-17)
			frames += 1
			samples += check.vertices.size()

func verify() -> void:
	var holder := Node3D.new()
	root.add_child(holder)
	for race: StringName in VDRaces.IDS:
		for sex: String in ["m","f"]:
			for lod in 4:
				var look := VDRaces.default_appearance(race)
				assert(look.build==.0)
				var r := Rig.new()
				r.configure(look,{"sex":sex,"bust":.5},{},"creator")
				assert(r.build(holder,lod,"fists","idle"))
				var sk := Rig.Studio.skeleton(r.model)
				var body := r.model.find_child("Body",true,false) as MeshInstance3D
				for size: float in [.0,.5,1.]:
					r.reshape(size,1.,size)
					var result := check_panel(sk,body)
					if lod==0:
						animate(r,sk,body,result)
				r.model.free()
				await process_frame
	holder.free()
	assert(shaped==72 and frames==1872)
	print("Forms18: ",shaped," garments, ",faces," faces, ",frames," poses, ",samples," skinned vertices OK")
	quit()
