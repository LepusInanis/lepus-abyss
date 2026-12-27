extends RefCounted
## C03 has a bent, asymmetric bind pose. Keep the original skin indices and
## weight the sleeve across each joint along the axis of that actual limb.
const SEGMENTS := [21,17,13,9]

# Shared with the first loop of the hand. Half-edge vertices in Hands must
# stay on this polygon at every LOD even with maximum muscle definition.
static func wrist_radius(length:float, female:bool)->float:
	return length/.283*(.89 if female else 1.04)*.033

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
static func exposed(a: Array, skin: Skin, sk: Skeleton3D, female: bool, lod: int, cuff:bool) -> PackedVector3Array:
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
	var swell:=PackedVector3Array()
	var sides:int = SEGMENTS[lod]
	# Anatomical stations along upper arm [0,1] then forearm [1,2].
	var stations := [-.24,-.19,-.09,.06,.22,.33,.50,.63,.77,.91,1.,1.15,1.32,1.53,1.79,1.96]
	var radii := [.004,.046,.070,.074,.072,.069,.065,.061,.056,.050,.049,.055,.056,.049,.038,.033]
	for suffix:String in ["_r","_l"]:
		var shoulder := sk.get_bone_global_rest(sk.find_bone("upper_arm"+suffix)).origin
		var elbow := sk.get_bone_global_rest(sk.find_bone("lower_arm"+suffix)).origin
		var wrist := sk.get_bone_global_rest(sk.find_bone("hand"+suffix)).origin
		var upper := elbow-shoulder
		var lower := wrist-elbow
		var axis := upper.cross(lower).normalized()
		var size := upper.length()/.283*(.845 if female else 1.05)
		radii[-1]=wrist_radius(upper.length(),female)/size
		for i in stations.size():
			var t:float = stations[i]
			var f := smoothstep(.68,1.32,t)
			var centre := shoulder+upper*minf(t,1.)+lower*maxf(t-1.,0.)
			centre -= .057*(upper-lower)*(1.-smoothstep(0.,.27,absf(t-1.)))
			centre.x -= shoulder.x*(.18 if female else .165)*(1.-smoothstep(-.22,.31,t))
			var shoulder_peak:=1.-smoothstep(.010,.432,absf(t-.120))
			var peak:=1.-smoothstep(.0,.379,absf(t-.538))
			var forearm:=1.-smoothstep(.026,.49,absf(t-1.307))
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
				var biceps:=smoothstep(.02,.85,-sin(angle))
				var rise:=.020*shoulder_peak+.024*peak*(.45+.55*biceps)+.013*forearm
				if cuff:
					rise*=1.-smoothstep(.85,1.15,t)
				var mass:=radial*size*(.46 if female else 1.)*rise
				v.append(centre+radial*size*radii[i]+mass*(.0 if female else .215))
				swell.append(mass)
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
	return swell
