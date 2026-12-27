extends SceneTree
## Geometric regression for dev.4. Probe edges of the actual animated armour
## and body against the held tool. Intentional hand contact is excluded.
const Rig := preload("res://modules/art/studio_rig.gd")
const Studio := Rig.Studio
const EXAMPLES := [
	[&"lepus","m","axe","chop"],[&"lepus","f","rod","fish_cast"],
	[&"human","m","pick","mine"],[&"human","f","sword","slash_1h"],
	[&"lepus","m","spade","dig"],[&"lepus","f","hoe","hoe"],
	[&"human","m","club","chop_1h"],[&"draconid","f","battleaxe","swing_2h"],
	[&"draconid","m","maul","smash_2h"],[&"draconid","f","hammer","build"]
]
var failures := 0
var sampled := 0

func _initialize() -> void:
	run.call_deferred()

func check_edges(node: MeshInstance3D, sk: Skeleton3D, tool: MeshInstance3D, target: TriangleMesh) -> String:
	var a := node.mesh.surface_get_arrays(0)
	var points: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
	var indices: PackedInt32Array = a[Mesh.ARRAY_INDEX]
	var bones: PackedInt32Array = a[Mesh.ARRAY_BONES]
	var weights: PackedFloat32Array = a[Mesh.ARRAY_WEIGHTS]
	assert(not indices.is_empty() and indices.size()%3==0)
	var stride := weights.size()/points.size()
	var local := tool.global_transform.affine_inverse()*sk.global_transform
	var matrices: Array[Transform3D] = []
	for j in node.skin.get_bind_count():
		var index := sk.find_bone(node.skin.get_bind_name(j))
		assert(index>=0)
		matrices.append(local*sk.get_bone_global_pose(index)*node.skin.get_bind_pose(j))
	for i in points.size():
		var p := Vector3.ZERO
		for b in stride:
			var j := i*stride+b
			if weights[j]>0.0001:
				p += matrices[bones[j]]*points[i]*weights[j]
		points[i] = p
	var box := tool.mesh.get_aabb()
	for i in range(0,indices.size(),3):
		for edge in 3:
			var start := points[indices[i+edge]]
			var end := points[indices[i+(edge+1)%3]]
			if box.intersects_segment(start,end)!=null and target.intersect_segment(start,end):
				return String(node.name)+"/"+String(node.skin.get_bind_name(bones[indices[i]*stride]))
	return ""

func run() -> void:
	var holder := Node3D.new()
	root.add_child(holder)
	for entry in EXAMPLES:
		for size in 2:
			var race: StringName = entry[0]
			var shape := VDRaces.default_appearance(race)
			shape.height = VDRaces.RACES[race].height[size]
			shape.build = VDRaces.RACES[race].build[size]
			var slots := {"back":["bag.field","bag.frame"][size],"belt_l":"bag.pouch",
				"extra":"bag.satchel","profession":"bag.creel","cloak":"armor.cloak",
				"head":"armor.hood","shoulders":"armor.pauldrons_leather","feet":"boots",
				"arms":"armor.bracers","legs":"armor.greaves_iron",
				"chest":["armor.cuirass_leather","armor.cuirass_iron"][size]}
			var rig := Rig.new()
			rig.configure(shape,{"sex":entry[1],"tail":[.75,1.26][size]},slots,"creator")
			assert(rig.build(holder,0,entry[2],entry[3]))
			var sk := Studio.skeleton(rig.model)
			var held := rig.mount.get_child(0) as Node3D
			var tool := rig.mount.find_children("*","MeshInstance3D",true,false)[0] as MeshInstance3D
			var target := TriangleMesh.new()
			assert(target.create_from_faces(tool.mesh.get_faces()))
			rig.player.pause()
			for phase in [.20,.25,.40,.50,.70,.90]:
				rig.player.seek(rig.player.current_animation_length*phase,true)
				sk.force_update_all_bone_transforms()
				await process_frame
				var point := sk.to_global(sk.get_bone_global_pose(sk.find_bone("grip_r")).origin)
				assert(held.global_position.distance_to(point)<.001)
				if entry[2] in Studio.SHAFT:
					var guide := sk.to_global(sk.get_bone_global_pose(sk.find_bone("grip_l")).origin)
					var axis := held.global_basis.y.normalized()
					assert(axis.dot(guide-point)>0 and axis.cross(guide-point).length()<.001)
				for part in ["Body","Worn"]:
					var node := rig.model.find_child(part,true,false) as MeshInstance3D
					var hit := check_edges(node,sk,tool,target)
					if not hit.is_empty():
						print(entry," size ",size," phase ",phase," hit ",hit)
						failures += 1
				sampled += 1
			rig.model.free()
	holder.free()
	print("C03 · ",sampled," grip poses, ",failures," edge penetrations")
	quit(1 if failures else 0)
