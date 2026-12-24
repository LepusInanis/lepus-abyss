extends RefCounted
## Studio submeshes share an atlas. Refine only curved portrait patches on
## the close LOD, after hair removal and before fitting. Preserve split UVs.
static func refine(a: Array, portrait: bool) -> void:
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
		# Leave the authored indices for all other parts unchanged.
		if tag==8 and roundi(z[i].y*16)==2:
			continue
		var garment := tag==8 and roundi(z[i].y*16)==1
		if not garment and (not portrait or tag not in [1,2,13,14] or maxf(v[i].distance_squared_to(v[j]),maxf(v[j].distance_squared_to(v[l]),v[l].distance_squared_to(v[i])))<.000035):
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
				v.append((v[start]+v[end])*.5+delta.limit_length(.005 if garment else .0032))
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

# Build zero is the narrow dev.6 reference, with a gentler mass gain towards
# the wide end. The same profile is applied to clothing and strapped items.
static func silhouette(p: Vector3, waist: float, build: float, female: bool, bust: float, sternum: float, under_plate: bool=false, shell: bool=false) -> Vector3:
	var fullness := build*(.82-.1*build)-.5
	var y := p.y/waist
	var mid := 1.0-smoothstep(.02,.32,absf(y-.96))
	var hips := 1.0-smoothstep(.04,.21,absf(y-.80))
	var shoulders := 1.0-smoothstep(.01,.15,absf(y-1.28))
	var shape := (.089 if female else -.02)*(hips-mid)
	var breadth := (.028 if not female else -.045)*shoulders
	if p.z>0.0:
		var x := absf(p.x/waist)
		var front := smoothstep(.02,.086,p.z/waist)
		if female:
			# The fitted cloth follows the rib cage. Layered armour has a
			# continuous convex front and a straight lower lip. Move its
			# horizontal lames together so the coarse shell stays behind them.
			var dy := y-sternum
			if shell:
				p.z += waist*shell_curve(y,p.z/waist,sternum,bust)
			else:
				# A fitted front, rounded into both side panels. The
				# central fabric bridges the two sides without a deep cleft.
				# Round each fitted side separately. Keep a shallow cloth bridge
				# with zero slope at the centre, and ease into each armhole.
				var centre := dy+.012+.013*bust
				var ribs := 1.0-smoothstep(0.,.151 if centre<0 else .198,absf(centre))
				var apex := .091+.008*bust
				var bridge := lerpf(.59,.70,bust)
				var lateral := lerpf(bridge,1.,smoothstep(0.,apex,x))*(1.-smoothstep(apex,.205,x))
				var volume := lerpf(.034,.107,bust)
				p.z += waist*volume*ribs*lateral*front*(.34 if under_plate else 1.0)
				shape += (.054+.068*bust)*ribs*front
		else:
			var ribs := 1.0-smoothstep(.014,.15,absf(y-1.193))
			var profile := 1.0-smoothstep(.025,.13,absf(x-.077))
			p.z += waist*.014*ribs*profile*smoothstep(.035,.095,p.z/waist)
	if under_plate and y>1.0 and y<1.33:
		var covered := smoothstep(1.0,1.09,y)*(1.0-smoothstep(1.25,1.33,y))
		p.x *= 1-.08*covered
		p.z *= 1-.11*covered
	p.x *= 1+shape+breadth+fullness*(.34*mid+.12*hips+.11*shoulders)
	p.z *= 1+fullness*(.22*mid+.16*hips+.12*shoulders)
	if p.z<0:
		p.z -= (.013 if female else .006)*hips*smoothstep(.015,.11,-p.z)
	return p

# Raise the breastplate as a broad, convex shell. Keep the back, collar
# and lower rim in place. Bend the surface normals with the plate so that
# the highlight follows its curvature at both ends of the slider.
static func shell_curve(y: float, z: float, sternum: float, bust: float) -> float:
	var offset := y-sternum
	var dome := smoothstep(-.171,-.009,offset)
	var base := smoothstep(.97,1.074,y)
	var crest := 1.-smoothstep(.015,.178,offset)
	return lerpf(.025,.114,bust)*smoothstep(.02,.138,z)*crest*(.52*dome+.48*base)

static func shell_normal(p: Vector3, n: Vector3, waist: float, sternum: float, bust: float) -> Vector3:
	var y := p.y/waist
	var z := p.z/waist
	if z<.02 or y<.97 or y>sternum+.178:
		return n
	var dy := (shell_curve(y+.01,z,sternum,bust)-shell_curve(y-.01,z,sternum,bust))/.02
	var dz := (shell_curve(y,z+.01,sternum,bust)-shell_curve(y,z-.01,sternum,bust))/.02
	# Inverse transpose for (x,y,z) -> (x,y,z+curve(y,z)).
	n.z /= 1.+dz
	n.y -= n.z*dy
	return n.normalized()

# The fitted tunic uses side panels instead of a rigid V harness. Hide
# all buried belts under armour. The studs are separate unweighted islands
# that would otherwise float away from the leather during a spine bend.
static func tuck_straps(a: Array, hide_harness: bool) -> void:
	var tags: PackedVector2Array = a[Mesh.ARRAY_TEX_UV2]
	var pos: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
	var uv: PackedVector2Array = a[Mesh.ARRAY_TEX_UV]
	var indices: PackedInt32Array = a[Mesh.ARRAY_INDEX]
	var keep := PackedInt32Array()
	for i in range(0,indices.size(),3):
		var k := indices[i]
		if roundi(tags[k].x*16)==10:
			var cell := Vector2i((uv[k]*8).floor())
			var tile := cell.x+8*(7-cell.y)
			if (tile==9 and hide_harness) or (tile==6 and absf(pos[k].x)>.055):
				continue
		keep.append(indices[i])
		keep.append(indices[i+1])
		keep.append(indices[i+2])
	a[Mesh.ARRAY_INDEX] = keep

# Rebind the continuous trouser fork instead of pulling a pair of separate
# sleeves into the pelvis. Weld by position only for averaging. Atlas seams
# keep their split UVs and vertices. Run once, never on a slider drag.
static func tailor(a: Array,skin: Skin,sk: Skeleton3D) -> Dictionary:
	var v: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
	var z: PackedVector2Array = a[Mesh.ARRAY_TEX_UV2]
	var b: PackedInt32Array = a[Mesh.ARRAY_BONES]
	var w: PackedFloat32Array = a[Mesh.ARRAY_WEIGHTS]
	var ids: PackedInt32Array = a[Mesh.ARRAY_INDEX]
	var bind := {}
	var height := {}
	for i in skin.get_bind_count():
		var name := skin.get_bind_name(i)
		bind[name] = i
		height[name] = sk.get_bone_global_rest(sk.find_bone(name)).origin.y
	var legs: float = height.hips
	var stride := b.size()/v.size()
	var faces := PackedInt32Array()
	var weld := {}
	var seam := {}
	for k in range(0,ids.size(),3):
		var tag := z[ids[k]]
		var fabric := roundi(tag.y*16)
		if roundi(tag.x*16)!=8 or fabric not in [1,2]:
			continue
		for corner in 3:
			var i := ids[k+corner]
			faces.append(i)
			if weld.has(i):
				continue
			var p := v[i]
			var key := Vector3i((p*10000).round())
			if not seam.has(key):
				seam[key] = i
			weld[i] = seam[key]
			var y := p.y/legs
			var x := absf(p.x)/legs
			var h := i*stride
			for j in stride:
				b[h+j] = 0
				w[h+j] = 0
			if fabric==1:
				var spine := smoothstep(height.hips+.075*legs,height.spine,p.y)
				var chest := smoothstep(height.spine,height.chest,p.y)
				b[h] = bind.hips
				b[h+1] = bind.spine
				b[h+2] = bind.chest
				w[h] = 1.0-spine
				w[h+1] = spine-chest
				w[h+2] = chest
				continue
			# No opposite leg influence on an inseam. The centre of
			# the gusset stays on the pelvis, the flank follows the hip.
			var flank := smoothstep(.0,.145,x)
			var thigh := 1.0-smoothstep(.731+.098*flank,.88+.191*flank,y)
			thigh *= smoothstep(.0,.061,x+maxf(.0,.83-y))
			var shin := 1.0-smoothstep(height.lower_leg_l-.077*legs,height.lower_leg_l+.073*legs,p.y)
			b[h] = bind.hips
			b[h+1] = bind.upper_leg_l if p.x>0.0 else bind.upper_leg_r
			b[h+2] = bind.lower_leg_l if p.x>0.0 else bind.lower_leg_r
			w[h] = 1.0-thigh
			w[h+1] = thigh-shin
			w[h+2] = shin
	a[Mesh.ARRAY_VERTEX] = v
	a[Mesh.ARRAY_BONES] = b
	a[Mesh.ARRAY_WEIGHTS] = w
	return {"faces":faces,"weld":weld}

# Area-weighted normals across both branches and their split UVs.
static func stitch_normals(a: Array, cloth: Dictionary) -> void:
	var n: PackedVector3Array = a[Mesh.ARRAY_NORMAL]
	var v: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
	var f: PackedInt32Array = cloth.faces
	var weld: Dictionary = cloth.weld
	for i: int in weld:
		n[i] = Vector3.ZERO
	for k in range(0,f.size(),3):
		var p := v[f[k]]
		var normal := (v[f[k+2]]-p).cross(v[f[k+1]]-p)
		for j in 3:
			n[weld[f[k+j]]] += normal
	for i: int in weld:
		n[i] = n[weld[i]].normalized()
	a[Mesh.ARRAY_NORMAL] = n
