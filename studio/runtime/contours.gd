extends RefCounted
## Studio submeshes share an atlas. Refine only curved portrait patches on
## the close LOD, after hair removal and before fitting. Preserve split UVs.
static func portrait(a: Array) -> void:
	var v: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
	var n: PackedVector3Array = a[Mesh.ARRAY_NORMAL]
	var u: PackedVector2Array = a[Mesh.ARRAY_TEX_UV]
	var z: PackedVector2Array = a[Mesh.ARRAY_TEX_UV2]
	var b: PackedInt32Array = a[Mesh.ARRAY_BONES]
	var w: PackedFloat32Array = a[Mesh.ARRAY_WEIGHTS]
	var tangents: PackedFloat32Array = a[Mesh.ARRAY_TANGENT] if a[Mesh.ARRAY_TANGENT]!=null else PackedFloat32Array()
	var ids: PackedInt32Array = a[Mesh.ARRAY_INDEX]
	var stride := b.size()/v.size()
	var output := PackedInt32Array()
	var edges := {}
	for k in range(0,ids.size(),3):
		var i := ids[k]
		var j := ids[k+1]
		var l := ids[k+2]
		var tag := roundi(z[i].x*16)
		if tag not in [1,2,13,14] or maxf(v[i].distance_squared_to(v[j]),maxf(v[j].distance_squared_to(v[l]),v[l].distance_squared_to(v[i])))<.000035:
			output.append(i)
			output.append(j)
			output.append(l)
			continue
		var mid := PackedInt32Array()
		var start := i
		for end: int in [j,l,i]:
			var key := Vector2i(mini(start,end),maxi(start,end))
			if not edges.has(key):
				edges[key] = v.size()
				var d := v[end]-v[start]
				var delta := (n[end]*n[end].dot(d)-n[start]*n[start].dot(d))*.125
				# Cap curvature near sharp muzzle and eyelid seams.
				v.append((v[start]+v[end])*.5+delta.limit_length(.0032))
				n.append((n[start]+n[end]).normalized())
				u.append((u[start]+u[end])*.5)
				z.append(z[start])
				for m in stride:
					b.append(b[start*stride+m])
					w.append(w[start*stride+m])
				if tangents:
					for m in 4:
						tangents.append(tangents[start*4+m])
			mid.append(edges[key])
			start = end
		output.append_array(PackedInt32Array([i,mid[0],mid[2],j,mid[1],mid[0],l,mid[2],mid[1],mid[0],mid[1],mid[2]]))
	a[Mesh.ARRAY_VERTEX] = v
	a[Mesh.ARRAY_NORMAL] = n
	a[Mesh.ARRAY_TEX_UV] = u
	a[Mesh.ARRAY_TEX_UV2] = z
	a[Mesh.ARRAY_BONES] = b
	a[Mesh.ARRAY_WEIGHTS] = w
	if tangents:
		a[Mesh.ARRAY_TANGENT] = tangents
	a[Mesh.ARRAY_INDEX] = output

# One smooth profile for the belt, tunic, fitted armour and bags. Fullness
# changes the waist most, tapering across the ribs, seat and upper thigh.
static func silhouette(p: Vector3, waist: float, fullness: float, female: bool) -> Vector3:
	var y := p.y/waist
	var mid := 1.0-smoothstep(.02,.32,absf(y-.96))
	var hips := 1.0-smoothstep(.04,.21,absf(y-.80))
	var shoulders := 1.0-smoothstep(.01,.15,absf(y-1.28))
	var shape := (.046 if female else -.02)*(hips-mid)
	var breadth := (.028 if not female else -.019)*shoulders
	p.x *= 1+shape+breadth+fullness*(.34*mid+.12*hips+.11*shoulders)
	p.z *= 1+fullness*(.22*mid+.16*hips+.12*shoulders)
	if p.z<0:
		p.z -= (.019 if female else .013)*hips*smoothstep(.015,.11,-p.z)
	return p
