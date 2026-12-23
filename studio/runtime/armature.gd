extends RefCounted
## C03 has a bent, asymmetric bind pose. Keep the original skin indices and
## weight the sleeve across each joint along the axis of that actual limb.
static func bind_skin(arrays: Array, skin: Skin, sk: Skeleton3D) -> void:
	var joints: PackedInt32Array = arrays[Mesh.ARRAY_BONES]
	var weights: PackedFloat32Array = arrays[Mesh.ARRAY_WEIGHTS]
	var vertices: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
	var zones: PackedVector2Array = arrays[Mesh.ARRAY_TEX_UV2]
	var stride := joints.size()/vertices.size()
	var ids := {}
	for i in skin.get_bind_count():
		ids[skin.get_bind_name(i)] = i
	for suffix: String in ["_r","_l"]:
		var upper: int = ids["upper_arm"+suffix]
		var lower: int = ids["lower_arm"+suffix]
		var shoulder := sk.get_bone_global_rest(sk.find_bone("upper_arm"+suffix)).origin
		var elbow := sk.get_bone_global_rest(sk.find_bone("lower_arm"+suffix)).origin
		var wrist := sk.get_bone_global_rest(sk.find_bone("hand"+suffix)).origin
		var a := elbow-shoulder
		var b := wrist-elbow
		var normal := (a.normalized()+b.normalized()).normalized()
		for i in vertices.size():
			if roundi(zones[i].x*16)!=11 or roundi(zones[i].y*16)!=1:
				continue
			var at := i*stride
			if joints[at]!=upper and joints[at]!=lower and joints[at+1]!=upper:
				continue
			var delta := vertices[i]-elbow
			var forearm := smoothstep(-.26,.26,delta.dot(normal)/b.length())
			var torso := .56*(1.0-smoothstep(-.10,.37,(vertices[i]-shoulder).dot(a)/a.length_squared()))
			for j in stride:
				weights[at+j] = 0
			joints[at] = upper
			joints[at+1] = lower
			joints[at+2] = ids.chest
			weights[at] = (1.0-torso)*(1.0-forearm)
			weights[at+1] = (1.0-torso)*forearm
			weights[at+2] = torso
	arrays[Mesh.ARRAY_BONES] = joints
	arrays[Mesh.ARRAY_WEIGHTS] = weights
