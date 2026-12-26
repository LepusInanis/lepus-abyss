extends RefCounted
## Ring loft in C03 bind space. Each station is a longitudinal landmark,
## half-width, ventral and dorsal depth (fractions of the waist height).
## Extra near rings shape the costal arch, collarbone and lower pectoral fold.
## The two UV seam columns share weights and area-weighted normals.
const RINGS := [
	[.932,.154,.106,.114,3],[.954,.160,.114,.118,2],
	[.970,.159,.117,.117,3],[.986,.156,.121,.114,0],
	[1.00,.154,.123,.114,1],[1.016,.154,.124,.116,0],
	[1.032,.155,.122,.119,2],[1.046,.157,.124,.121,0],
	[1.062,.160,.125,.123,3],[1.078,.165,.124,.125,1],
	[1.092,.171,.122,.126,2],[1.106,.177,.125,.128,0],
	[1.121,.184,.128,.130,1],[1.134,.190,.126,.132,2],
	[1.145,.195,.127,.134,0],[1.159,.200,.129,.135,1],
	[1.181,.204,.132,.137,3],[1.203,.206,.133,.137,0],
	[1.225,.207,.132,.135,2],[1.246,.209,.131,.132,1],
	[1.266,.215,.126,.128,0],[1.284,.221,.121,.125,3],
	[1.298,.224,.117,.121,1],[1.312,.219,.111,.117,2],
	[1.325,.206,.105,.112,0],[1.338,.181,.099,.106,3],
	[1.351,.145,.093,.099,1],[1.367,.102,.084,.088,2],
	[1.382,.070,.064,.071,3],[1.388,.043,.041,.045,1]
]

static func cut(a:Array, sk:Skeleton3D, lod:int, race:String, female:bool, bare:bool) -> void:
	var v:PackedVector3Array=a[Mesh.ARRAY_VERTEX]
	var n:PackedVector3Array=a[Mesh.ARRAY_NORMAL]
	var uv:PackedVector2Array=a[Mesh.ARRAY_TEX_UV]
	var zones:PackedVector2Array=a[Mesh.ARRAY_TEX_UV2]
	var indices:PackedInt32Array=a[Mesh.ARRAY_INDEX]
	var waist:=lerpf(sk.get_bone_global_rest(sk.find_bone("hips")).origin.y,
		sk.get_bone_global_rest(sk.find_bone("chest")).origin.y,.4)
	var neck:=sk.get_bone_global_rest(sk.find_bone("neck")).origin.y
	var old:=v.size()
	var columns:int=[40,28,20,12][lod]
	var drake:=race=="draconid"
	var hare:=race=="lepus"
	for row:Array in RINGS:
		if row[4]<lod:continue
		var t:float=row[0]
		var y:=lerpf(waist,neck,(t-1.)/.366)
		var upper:=smoothstep(1.05,1.30,t)
		var cap:=1.-smoothstep(1.31,1.39,t)
		for j in columns+1:
			var a0:=TAU*(float(j)/columns-.5)
			var side:=sin(a0)
			var front:=cos(a0)
			var lateral:=absf(side)
			var radius:float=row[1]
			var depth:float=row[2] if front>0. else row[3]
			if female:
				radius*=1.-(.073+.030*upper)*cap
				depth*=1.-.075*cap
			if drake:
				radius*=1.+.037*upper
				depth*=1.+.077*upper
			elif hare:
				radius*=1.+.032*(1.-upper)
				depth*=1.+.031
			# Flatten the rib cage across the sternum. Round into the flanks.
			var x:=radius*side
			var z:=front*depth*(1.+(.085 if female else .17)*lateral*lateral*cap)
			var py:=y
			if female and bare:
				# Drop a single continuous front edge between the shoulder straps.
				# UV.v stores the unbent station so that hems never skip triangles.
				var neckline:=(1.-smoothstep(.0,.107,absf(t-1.284)))
				var peak:=.052*smoothstep(.0,.48,lateral)
				var side_dip:=.056*smoothstep(.48,.98,lateral)
				py+=waist*neckline*(peak-side_dip-.031)*(.88+.12*front)
			if not female:
				# The arch rises towards the deltoid, away from the sternum.
				py+=waist*.023*lateral*lateral*(1.-smoothstep(.0,.09,absf(t-1.14)))
			var i:=v.size()
			v.append(Vector3(x*waist,py,z*waist))
			n.append(Vector3(side,0.,front))
			uv.append(Vector2(.06+.88*j/columns,7.045+1.91*(t-.932))/8.)
			zones.append(Vector2(8,1)/16.)
			if j and i>old+columns:
				var k:=i-columns-1
				indices.append_array(PackedInt32Array([k-1,i-1,k,k,i-1,i]))
	a[Mesh.ARRAY_VERTEX]=v
	a[Mesh.ARRAY_NORMAL]=n
	a[Mesh.ARRAY_TEX_UV]=uv
	a[Mesh.ARRAY_TEX_UV2]=zones
	a[Mesh.ARRAY_INDEX]=indices
	for channel:int in [Mesh.ARRAY_BONES,Mesh.ARRAY_WEIGHTS,Mesh.ARRAY_TANGENT]:
		if a[channel]!=null:
			var stride:int=a[channel].size()/old
			a[channel].resize(v.size()*stride)
	if a[Mesh.ARRAY_TANGENT]!=null:
		var tangents:PackedFloat32Array=a[Mesh.ARRAY_TANGENT]
		for i in range(old,v.size()):
			var tangent:=Vector3.UP.cross(n[i])
			tangents[i*4]=tangent.x
			tangents[i*4+2]=tangent.z
			tangents[i*4+3]=1.
		a[Mesh.ARRAY_TANGENT]=tangents
