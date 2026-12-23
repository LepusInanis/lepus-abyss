extends RefCounted
## A single skinned surface for both hands. Geometry changes only when the
## type of grip changes. Fingers and nail beds share the wrist transform.
var points := PackedVector3Array()
var normals := PackedVector3Array()
var colors := PackedColorArray()
var bones := PackedInt32Array()
var weights := PackedFloat32Array()
var indices := PackedInt32Array()
var joint: int
var detail: int
var race: String
var coat: Color
var light: Color
var size: float

static func remove_mittens(a: Array, skin: Skin) -> void:
	var joints: PackedInt32Array = a[Mesh.ARRAY_BONES]
	var stride: int = joints.size()/a[Mesh.ARRAY_VERTEX].size()
	var old: PackedInt32Array = a[Mesh.ARRAY_INDEX]
	var keep := PackedInt32Array()
	var left := -1
	var right := -1
	for i in skin.get_bind_count():
		match skin.get_bind_name(i):
			&"hand_l": left = i
			&"hand_r": right = i
	for i in range(0,old.size(),3):
		var bone := joints[old[i]*stride]
		if bone!=left and bone!=right:
			keep.append(old[i])
			keep.append(old[i+1])
			keep.append(old[i+2])
	a[Mesh.ARRAY_INDEX] = keep

# Elliptic sweeps. Parallel-transport the first axis along each digit,
# taper at the phalanges and round the joints. Clockwise triangles for Godot.
func sweep(path: Array, widths: Array, up: Vector3, tint: Color, ratio := 1.0) -> void:
	var sides: int = [9,7,5,4][detail]
	var across := up
	for i in path.size():
		var axis: Vector3 = (path[mini(path.size()-1,i+1)]-path[maxi(0,i-1)]).normalized()
		across = across.slide(axis).normalized()
		var out := axis.cross(across)
		var first := points.size()
		for k in sides:
			var a := TAU*k/sides
			var offset := across*cos(a)+out*(ratio*sin(a))
			points.append(path[i]+offset*(size*widths[i]))
			normals.append((across*cos(a)+out*(sin(a)/ratio)).normalized())
			colors.append(tint.darkened(0.09*(1.0-float(i)/(path.size()-1))))
			bones.append_array(PackedInt32Array([joint,0,0,0]))
			weights.append_array(PackedFloat32Array([1,0,0,0]))
			if i>0:
				var v := first+k
				var w := first+(k+1)%sides
				indices.append_array(PackedInt32Array([v-sides,v,w,w,w-sides,v-sides]))
		if i==0 or i==path.size()-1:
			for k in range(1,sides-1):
				indices.append(first)
				indices.append(first+k+int(i!=0))
				indices.append(first+k+int(i==0))

func digit(p: Vector3, length: float, radius: float, f: Vector3, curl: Vector3, bend: float, spread: float) -> void:
	var side := f.cross(curl).normalized()
	var joints := [p]
	var at := p
	for i in 3:
		var angle: float = bend*[0.16,0.67,1.0][i]
		at += size*length*[0.43,0.33,0.24][i]*(f*cos(angle)+curl*sin(angle)+side*spread)
		joints.append(at)
	var tip: Vector3 = (at-joints[2]).normalized()
	var nail := side.cross(tip).normalized()
	joints.append(at+tip*(size*radius*.45))
	joints.append(at+tip*(size*radius*.60))
	sweep(joints,[radius,radius*.93,radius*.86,radius*.76,radius*.61,radius*.32],side,coat)
	if detail>1:
		return
	if race=="draconid":
		sweep([at-tip*(.004*size),at+tip*(.013*size),at+(tip*.028+nail*.012)*size],
			[.008,.005,.0006],side,Color("f8d9a1"))
	elif race=="human":
		var start := at-(nail*radius*.69+tip*.003)*size
		sweep([start-tip*.007*size,start,start+tip*.006*size],[.003,.006,.004],side,coat.lerp(Color("ffdbcc"),.44),.26)
	else:
		var pad: Vector3 = joints[2].lerp(at,.52)+nail*radius*.65*size
		sweep([pad-tip*.01*size,pad,pad+tip*.009*size],[.004,.009,.004],side,Color("bb766a"),.47)

func hand(w: Vector3, h: Vector3, axis: Vector3, side: float, closed: bool) -> void:
	# Radial edge (thumb) at positive width, little finger at negative.
	var f := (h-w).normalized()
	var radial := Vector3.UP.slide(f).normalized()
	var inward := f.cross(radial)*side
	var center := w+f*.084*size
	var root := center
	if closed:
		radial = axis
		var back := (w-h).slide(axis).normalized()
		f = back.cross(radial)*side
		inward = -back
		center = h+back*.039*size
		root = center+f*.022*size-back*.005*size
	var width := .047 if race=="lepus" else (.046 if race=="draconid" else .041)
	var base := w+(w-h).normalized()*.014*size
	var knuckle := root if closed else center+f*.009*size
	sweep([base,w,w.lerp(center,.55),center,knuckle,knuckle+f*.009*size],
		[.029,.032,width*.92,width,width*.96,width*.76],radial,coat,.56 if race=="human" else .66)
	for k in 4:
		var offset := (1.5-k)*width*.52
		var reach: float = [.075,.083,.078,.062][k]
		var r: float = [.011,.0115,.0105,.009][k]
		# The knuckles form a shallow arc descending to the little finger.
		var setback: float = [.004,.001,.004,.010][k]
		var start := knuckle+size*(radial*offset-f*setback+inward*.001*k)
		if race=="lepus":
			reach *= .84
			r *= 1.17
		elif race=="draconid":
			r *= 1.12
		if closed:
			digit(start,reach,r,(f*.69+inward*.72).normalized(),(inward*.69-f*.72).normalized(),1.81+.13*k,side*(k-1.5)*.012)
		else:
			digit(start,reach,r,f,inward,.71+.175*k,side*(k-1.5)*.066)
		if detail<=1 and race!="human":
			var top := w.lerp(knuckle,.79)+size*(radial*offset-inward*.017)
			if race=="draconid":
				sweep([top-f*.022*size,top,top+(f*.011-inward*.006)*size],
					[.002,.011,.006],radial,coat.lerp(light,.38),.62)
			else:
				sweep([top,top-f*.021*size,top-(f*(.033+.004*k)+inward*.015)*size],
					[.01,.013,.0005],radial,coat.lerp(light,.57),.69)
	# Opposed thumb. Keep the pad on the opposite flank of the shaft.
	var thumb := w.lerp(center,.54)+radial*.025*size
	if closed:
		sweep([thumb,h+(.039*radial-.028*f-.018*inward)*size,h+(.041*radial-.028*f+.021*inward)*size,
			h+(.023*radial-.012*f+.035*inward)*size,h+(.011*radial+.037*inward)*size],
			[.021,.016,.014,.012,.006],radial,coat)
	else:
		digit(thumb,.074,.016,(f*.71+radial*.70).normalized(),inward,1.24,0)

func build(sk: Skeleton3D, skin: Skin, params: Dictionary, grip: String) -> ArrayMesh:
	detail = params.lod
	race = params.race
	coat = params.coat
	light = params.light
	size = (1.13 if race=="draconid" else (.93 if race=="lepus" else 1.0))*(.94 if params.female else 1.0)
	var line := (sk.get_bone_global_rest(sk.find_bone("grip_l")).origin-sk.get_bone_global_rest(sk.find_bone("grip_r")).origin).normalized()
	for i in skin.get_bind_count():
		var id := skin.get_bind_name(i)
		if id not in [&"hand_l",&"hand_r"]:
			continue
		var left := id==&"hand_l"
		joint = i
		var h := sk.get_bone_global_rest(sk.find_bone("grip_l" if left else "grip_r")).origin
		var w := sk.get_bone_global_rest(sk.find_bone(id)).origin
		var axis := line if grip=="shaft" else (Vector3.UP if left else Vector3(.13,.87,.48).normalized())
		hand(w,h,axis,1.0 if left else -1.0,grip in ["shaft","punch"] or grip==("left" if left else "right"))
	var a := []
	a.resize(Mesh.ARRAY_MAX)
	a[Mesh.ARRAY_VERTEX] = points
	a[Mesh.ARRAY_NORMAL] = normals
	a[Mesh.ARRAY_COLOR] = colors
	a[Mesh.ARRAY_BONES] = bones
	a[Mesh.ARRAY_WEIGHTS] = weights
	a[Mesh.ARRAY_INDEX] = indices
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,a)
	var mat := StandardMaterial3D.new()
	mat.vertex_color_use_as_albedo = true
	mat.vertex_color_is_srgb = true
	mat.roughness = .76
	mesh.surface_set_material(0,mat)
	return mesh
