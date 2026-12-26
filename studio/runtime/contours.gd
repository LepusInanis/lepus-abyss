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
		if tag==8 and roundi(z[i].y*16) in [1,2]:
			continue
		if not portrait or tag not in [1,2,13,14] or maxf(v[i].distance_squared_to(v[j]),maxf(v[j].distance_squared_to(v[l]),v[l].distance_squared_to(v[i])))<.000035:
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
	# Retired garment islands must not be used as fit landmarks or morph targets.
	for i in z.size():
		if roundi(z[i].x*16)==8 and roundi(z[i].y*16) in [1,2]:
			z[i]=Vector2.ZERO
	a[Mesh.ARRAY_VERTEX] = v
	a[Mesh.ARRAY_NORMAL] = n
	a[Mesh.ARRAY_TEX_UV] = u
	a[Mesh.ARRAY_TEX_UV2] = z
	a[Mesh.ARRAY_BONES] = b
	a[Mesh.ARRAY_WEIGHTS] = w
	if tangents:
		a[Mesh.ARRAY_TANGENT] = tangents
	a[Mesh.ARRAY_INDEX] = output

# Shape axes use an additive, centred range so a saved dev.2 build of
# 0.00 stays the starting point. The same envelope fits cuirass, pack and belt.
static func figure(style:Dictionary)->Vector3:
	return Vector3(style.get("muscle",.5),style.get("waist",.5),style.get("hips",.5))

static func silhouette(p: Vector3, waist: float, build: float, female: bool, bust: float, sternum: float,
		under_plate: bool=false, shell: bool=false, figure_axes:=Vector3(.5,.5,.5), exposed:=false) -> Vector3:
	var fullness := build*(.80-.1*build)-.44
	var muscle:=figure_axes.x
	var y := p.y/waist
	var mid := 1.0-smoothstep(.02,.245,absf(y-.99))
	var hips := 1.0-smoothstep(.017,.170,absf(y-.779))
	var thigh := 1.-smoothstep(.033,.205,absf(y-.609))
	var shoulders := 1.0-smoothstep(.014,.136,absf(y-1.272))
	var shape := (.098*hips-.078*mid if female else .025*hips)
	shape += (figure_axes.y-.5)*.24*mid+(figure_axes.z-.5)*.23*(hips+.47*thigh)
	var width := lerpf(-.017,.084,muscle) if female else lerpf(.026,.18,muscle)
	var breadth := width*shoulders
	var x := absf(p.x/waist)
	var z := p.z/waist
	var ribcage := 1.-smoothstep(.025,.176,absf(y-1.19))
	var bulk := (.038 if female else .115)*muscle
	shape+=bulk*(.78*thigh+ribcage)
	var rear:=smoothstep(.025,.099,-z)
	if p.z>0.0:
		var front := smoothstep(.016,.09,z)
		if female:
			if shell:
				p.z += waist*shell_curve(y,z,sternum,bust)
			else:
				# A broad lower curve and soft upper slope. The bridge of
				# opaque fabric flattens at the sternum as the cup fills.
				var centre := y-sternum+.016+.013*bust
				var ribs := 1.0-smoothstep(.0,.112+.027*bust if centre<0 else .178,absf(centre))
				var apex := .070+.01*bust
				var lateral := lerpf(.59+.067*bust,1.,smoothstep(.0,apex,x))*(1.-smoothstep(apex,.187,x))
				var volume := lerpf(.046,.13,bust)
				p.z += waist*volume*ribs*lateral*front*(.30 if under_plate else 1.0)
				shape += (.066+.091*bust)*ribs*front
		else:
			var dy:=y-sternum-.017
			var arch:=smoothstep(-.072,-.021,dy)*(1.-smoothstep(.012,.139,dy))
			var pecs:=lerpf(.36,1.,smoothstep(.0,.042,x))*(1.-smoothstep(.097,.205,x))
			p.z+=waist*front*(.012+.036*muscle)*arch*(pecs if exposed else .88)
			# Separate linea alba, costal margin and the paired muscle wall
			# with a smooth falloff. Never stamp those folds on metal or leather.
			if exposed and y<1.17:
				var abdomen:=smoothstep(.94,.997,y)*(1.-smoothstep(1.116,1.164,y))
				var cross_sections:=.60-.40*cos((y-.982+.038*x)*TAU/.054)
				var rectus:=smoothstep(.0,.030,x)*(1.-smoothstep(.044,.090,x))
				var oblique:=1.-smoothstep(.0,.044,absf(x-.107-.16*(y-1.05)))
				p.z+=waist*front*abdomen*(.002+.016*muscle)*(rectus*cross_sections+.47*oblique)
		p.z+=waist*.012*thigh*muscle*front
	elif exposed:
		var blades:=smoothstep(.016,.083,x)*(1.-smoothstep(.109,.201,x))
		p.z-=waist*rear*ribcage*(.008+.017*muscle)*blades
	# Seat, hip and thigh share a single deformation envelope. Split at
	# the two legs below the fork only, never balloon the centre seam.
	p.z -= waist*(.033 if female else .014)*hips*rear*(.31+.69*smoothstep(.0,.073,x))
	if under_plate and y>1.0 and y<1.33:
		var covered := smoothstep(1.0,1.09,y)*(1.0-smoothstep(1.25,1.33,y))
		p.x *= 1-.105*covered
		p.z *= 1-.14*covered
	p.x *= 1+shape+breadth+fullness*(.29*mid+.129*hips+.085*shoulders+.115*thigh)
	p.z *= 1+fullness*(.24*mid+.15*hips+.115*shoulders+.129*thigh)+.13*(figure_axes.y-.5)*mid+.18*(figure_axes.z-.5)*hips+.75*bulk*thigh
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
