extends SceneTree
## Verify the fitted C03 garment, not the UI projection. Bounds are in metres
## at authored scale, before height is applied to the root.
const Rig := preload("res://modules/art/studio_rig.gd")
var shapes := 0
var samples := 0

func _initialize() -> void:
	run.call_deferred()

func positions(r: Rig, path: String) -> PackedVector3Array:
	var node := r.model.find_child(path,true,false) as MeshInstance3D
	return node.mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]

func marker_pairs(sk: Skeleton3D, node: MeshInstance3D) -> Array:
	var arrays := node.mesh.surface_get_arrays(0)
	var vertices: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
	var joints: PackedInt32Array = arrays[Mesh.ARRAY_BONES]
	var weights: PackedFloat32Array = arrays[Mesh.ARRAY_WEIGHTS]
	var stride := joints.size()/vertices.size()
	var garment := node.name=="Body"
	var tags: PackedVector2Array = arrays[Mesh.ARRAY_TEX_UV2] if garment else PackedVector2Array()
	var chest := sk.get_bone_global_rest(sk.find_bone("chest")).origin
	var out := []
	for side: int in [-1,1]:
		var best := -10.0
		var id := -1
		for i in vertices.size():
			var v := vertices[i]
			# Imported meshes also retain unreferenced hand/tool vertices.
			if garment and (roundi(tags[i].x*16)!=8 or roundi(tags[i].y*16)!=1):
				continue
			if not garment and node.skin.get_bind_name(joints[i*stride])!=&"chest":
				continue
			if v.x*side<.03 or v.x*side>.111 or absf(v.y-chest.y)>.071:
				continue
			if v.z>best:
				best = v.z
				id = i
		assert(best>.07)
		var points := []
		for k in stride:
			var idx := id*stride+k
			if weights[idx]<=0.0001:
				continue
			var bone := sk.find_bone(node.skin.get_bind_name(joints[idx]))
			points.append([bone,node.skin.get_bind_pose(joints[idx])*vertices[id],weights[idx]])
		out.append(points)
	return out

func get_markers(sk: Skeleton3D, groups: Array) -> PackedVector3Array:
	var output := PackedVector3Array()
	for group: Array in groups:
		var v := Vector3.ZERO
		for p: Array in group:
			v += sk.get_bone_global_pose(p[0])*p[1]*p[2]
		output.append(v)
	return output

func animated_fit(r: Rig) -> void:
	var sk := Rig.Studio.skeleton(r.model)
	var both := marker_pairs(sk,r.model.find_child("Body",true,false))
	both.append_array(marker_pairs(sk,r.model.find_child("Worn",true,false)))
	var chest := sk.find_bone("chest")
	for clip: String in ["idle","walk_free","run_free","pickup","chop","dodge_left","slash_1h"]:
		r.player.play(clip)
		r.player.pause()
		for phase in 17:
			r.player.seek(r.player.current_animation_length*phase/16.0,true)
			sk.force_update_all_bone_transforms()
			var p := get_markers(sk,both)
			var frame := sk.get_bone_global_pose(chest).affine_inverse()
			for side in 2:
				var under := frame*p[side]
				var over := frame*p[side+2]
				assert(under.is_finite() and over.is_finite())
				assert(over.z>under.z,"underlayer beyond plate at "+clip+" "+str(phase))
			samples += 1

func run() -> void:
	var holder := Node3D.new()
	root.add_child(holder)
	for race: StringName in VDRaces.IDS:
		var look := VDRaces.default_appearance(race)
		assert(look.build==0.)
		for lod in 4:
			for kit: String in ["","armor.cuirass_leather","armor.cuirass_iron"]:
				var worn := {"back":"bag.field"}
				if kit:
					worn.chest = kit
				var r := Rig.new()
				r.configure(look,{"sex":"f","tail":1.0,"bust":.0},worn,"creator")
				assert(r.build(holder,lod,"fists","idle"))
				var previous := positions(r,"Body")
				var first := previous
				var gear := positions(r,"Worn") if kit else PackedVector3Array()
				for amount: float in [.5,1.]:
					r.reshape(.0,1.0,amount)
					var current := positions(r,"Body")
					var delta := 0.
					for i in previous.size():
						if current[i]!=previous[i]:
							assert(current[i].is_finite())
							assert(current[i].z>0 and absf(current[i].x)<.26)
							delta = maxf(delta,current[i].z-previous[i].z)
					assert(delta>.005)
					if kit:
						assert(gear!=positions(r,"Worn"))
						gear = positions(r,"Worn")
					previous = current
					shapes += 1
				if kit and lod==0:
					animated_fit(r)
					r.reshape(1.,1.,1.)
					animated_fit(r)
				r.reshape(.0,1.,.0)
				assert(positions(r,"Body")==first)
				r.model.free()
				await process_frame
	holder.free()
	print("Body17: ",shapes," bust changes across races, kits and LOD; ",samples," animated layer samples OK")
	quit()
