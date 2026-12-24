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
			if roundi(zones[i].x*16)!=11:
				continue
			var at := i*stride
			if joints[at]!=upper and joints[at]!=lower and joints[at+1]!=upper:
				continue
			# The two contrasting trim bands originally had rigid weighting.
			# Keep them just outside the cloth through the same deformation.
			if roundi(zones[i].y*16)!=1:
				vertices[i] += (vertices[i]-shoulder).slide(a.normalized())*.040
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
	arrays[Mesh.ARRAY_VERTEX] = vertices
	arrays[Mesh.ARRAY_BONES] = joints
	arrays[Mesh.ARRAY_WEIGHTS] = weights

# Exposed arms must not inherit rolled cuffs or the two rigid cylinders of
# a bracer. Sweep a connected surface down the bent C03 bind pose. Skin each
# ring across adjacent joints. The grip mesh keeps its original wrist socket.
static func exposed(a: Array, skin: Skin, sk: Skeleton3D, female: bool, lod: int) -> void:
	var v: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
	var normals: PackedVector3Array = a[Mesh.ARRAY_NORMAL]
	var uv: PackedVector2Array = a[Mesh.ARRAY_TEX_UV]
	var zone: PackedVector2Array = a[Mesh.ARRAY_TEX_UV2]
	var bones: PackedInt32Array = a[Mesh.ARRAY_BONES]
	var weights: PackedFloat32Array = a[Mesh.ARRAY_WEIGHTS]
	var ids: PackedInt32Array = a[Mesh.ARRAY_INDEX]
	var keep := PackedInt32Array()
	var bind := {}
	for i in skin.get_bind_count():
		bind[skin.get_bind_name(i)]=i
	for k in range(0,ids.size(),3):
		var j := ids[k]
		if roundi(zone[j].x*16)==11 or bones[4*j] in [bind.lower_arm_l,bind.lower_arm_r]:
			continue
		for corner in 3:keep.append(ids[k+corner])
	var sides:int = [16,12,8,6][lod]
	# Anatomical stations along upper arm [0,1] then forearm [1,2].
	var stations := [-.23,-.18,-.07,.08,.27,.50,.68,.87,1.,1.15,1.32,1.53,1.79,1.96,2.07]
	var radii := [.004,.046,.068,.074,.068,.062,.058,.05,.049,.055,.056,.049,.038,.033,.025]
	for suffix:String in ["_r","_l"]:
		var shoulder := sk.get_bone_global_rest(sk.find_bone("upper_arm"+suffix)).origin
		var elbow := sk.get_bone_global_rest(sk.find_bone("lower_arm"+suffix)).origin
		var wrist := sk.get_bone_global_rest(sk.find_bone("hand"+suffix)).origin
		var upper := elbow-shoulder
		var lower := wrist-elbow
		var axis := upper.cross(lower).normalized()
		var size := upper.length()/.283*(.89 if female else 1.04)
		for i in stations.size():
			var t:float = stations[i]
			var f := smoothstep(.68,1.32,t)
			var centre := shoulder+upper*minf(t,1.)+lower*maxf(t-1.,0.)
			centre -= .057*(upper-lower)*(1.-smoothstep(0.,.27,absf(t-1.)))
			centre.x -= shoulder.x*(.27 if female else .21)*(1.-smoothstep(-.20,.25,t))
			var tangent := upper.normalized().lerp(lower.normalized(),f).normalized()
			var hand := .47*smoothstep(1.84,2.08,t)
			var chest := .64*(1.-smoothstep(-.15,.36,t))
			var from := maxi(i-1,0)
			var to := mini(i+1,stations.size()-1)
			var slope:float = size*(radii[to]-radii[from])/(upper.length()*(stations[to]-stations[from]))
			for j in sides+1:
				var angle := TAU*j/sides
				var radial := axis*cos(angle)+tangent.cross(axis)*sin(angle)
				var index := v.size()
				v.append(centre+radial*size*radii[i])
				normals.append((radial-tangent*slope).normalized())
				zone.append(Vector2(11,7)/16.)
				uv.append(Vector2(.05+.9*j/sides,.085+.39*t)/8.)
				bones.append_array(PackedInt32Array([bind["upper_arm"+suffix],bind["lower_arm"+suffix],bind.chest,bind["hand"+suffix]]))
				weights.append_array(PackedFloat32Array([1.-f-chest,f-hand,chest,hand]))
				if i>0 and j>0:
					var prev := index-sides-1
					keep.append_array(PackedInt32Array([prev-1,index-1,index,index,prev,prev-1]))
	var old:int = a[Mesh.ARRAY_VERTEX].size()
	if a[Mesh.ARRAY_TANGENT]!=null:
		var tangents:PackedFloat32Array=a[Mesh.ARRAY_TANGENT]
		tangents.resize(4*v.size())
		for j in range(old,v.size()):
			var cross := normals[j].cross(Vector3.UP)
			if cross.length_squared()<.0001:cross=normals[j].cross(Vector3.RIGHT)
			cross=cross.normalized()
			for k in 3:tangents[4*j+k]=cross[k]
			tangents[4*j+3]=1.
		a[Mesh.ARRAY_TANGENT]=tangents
	a[Mesh.ARRAY_INDEX]=keep
	a[Mesh.ARRAY_VERTEX]=v
	a[Mesh.ARRAY_NORMAL]=normals
	a[Mesh.ARRAY_TEX_UV]=uv
	a[Mesh.ARRAY_TEX_UV2]=zone
	a[Mesh.ARRAY_BONES]=bones
	a[Mesh.ARRAY_WEIGHTS]=weights
