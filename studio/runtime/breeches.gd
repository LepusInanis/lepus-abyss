extends RefCounted
## Tailor the riding breeches to the C03 rest skeleton. Each half-panel
## continues from the waist into a complete leg. Duplicate the seam for UVs,
## then weld its normals and weights in Contours.tailor. No extra draw call.
var vertices: PackedVector3Array
var normals: PackedVector3Array
var uv: PackedVector2Array
var tags: PackedVector2Array
var indices: PackedInt32Array
var height: float
var width: float
var depth: float
var segments: int
var outer: int
var side: int
var last_row: int

func cut(arrays: Array, sk: Skeleton3D, lod: int) -> void:
	vertices = arrays[Mesh.ARRAY_VERTEX]
	normals = arrays[Mesh.ARRAY_NORMAL]
	uv = arrays[Mesh.ARRAY_TEX_UV]
	tags = arrays[Mesh.ARRAY_TEX_UV2]
	indices = arrays[Mesh.ARRAY_INDEX]
	var original := vertices.size()
	height = sk.get_bone_global_rest(sk.find_bone("hips")).origin.y
	var knee := sk.get_bone_global_rest(sk.find_bone("lower_leg_l")).origin / height
	width = absf(knee.x)
	depth = 3.60 * absf(knee.z)
	var belt := 1.0 + .28*(sk.get_bone_global_rest(sk.find_bone("chest")).origin.y/height-1.)
	segments = [24,16,12,8][lod]
	outer = segments*3/4
	for sign_x: int in [-1,1]:
		side = sign_x
		last_row = -1
		# The first ring tucks under the hem even on decimated far LODs.
		pelvis(belt+.034, .935, .72)
		pelvis(belt, 1.135, .94)
		if lod<2:
			pelvis(1.043, 1.25, 1.0)
		pelvis(.989, 1.41, 1.065)
		pelvis(.925, 1.485, 1.055, true)
		thigh([5,3,2,2][lod])
		if lod<2:
			leg(.68, .89, .683, .728)
		leg(.616, .936, .612, .681)
		if lod==0:
			leg(.595, .953, .557, .628, .009)
			leg(.58, .966, .568, .643, .009)
		leg(.55, 1., .53, .586)
		if lod<2:
			leg(.511, 1., .54, .57)
		leg(.44, 1., .43, .48)
	arrays[Mesh.ARRAY_VERTEX] = vertices
	arrays[Mesh.ARRAY_NORMAL] = normals
	arrays[Mesh.ARRAY_TEX_UV] = uv
	arrays[Mesh.ARRAY_TEX_UV2] = tags
	arrays[Mesh.ARRAY_INDEX] = indices
	# Contours.tailor binds the new fabric in the same pass as the tunic.
	for channel: int in [Mesh.ARRAY_BONES,Mesh.ARRAY_WEIGHTS,Mesh.ARRAY_TANGENT]:
		if arrays[channel]!=null:
			var stride: int = arrays[channel].size()/original
			arrays[channel].resize(vertices.size()*stride)
	if arrays[Mesh.ARRAY_TANGENT]!=null:
		var t: PackedFloat32Array = arrays[Mesh.ARRAY_TANGENT]
		for i in range(original,vertices.size()):
			t[4*i] = 1.
			t[4*i+3] = 1.
		arrays[Mesh.ARRAY_TANGENT] = t

func point(p: Vector3, i: int) -> void:
	vertices.append(p*height)
	normals.append(Vector3.UP)
	uv.append(Vector2(.06+.88*i/segments,7.07+(p.y-.42)*1.1)/8.)
	tags.append(Vector2(8,2)/16.)

func join(start: int, spans: int) -> void:
	if last_row>=0:
		for i in spans:
			var top := last_row+i
			var low := start+i
			var a := top+1 if side>0 else low
			var b := low if side>0 else top+1
			indices.append(top)
			indices.append(a)
			indices.append(b)
			indices.append(a)
			indices.append(low+1)
			indices.append(b)
	last_row = start

func pelvis(y: float, across: float, deep: float, fork: bool=false) -> void:
	var start := vertices.size()
	var offset := -.011 * smoothstep(.0,.16,1.08-y)
	for i in outer+1:
		var a := PI*i/outer
		var x := 0. if i==outer else width*across*sin(a)
		var z:=depth*deep*cos(a)
		var rear:=smoothstep(.04,.11,-z)*(1.-smoothstep(.91,1.035,y))
		z-=.023*rear*smoothstep(.00,.09,x)
		point(Vector3(side*x,y,offset+z),i)
	# Extend the last open arc down and around the inseam. The two
	# mirrored arcs share this saddle all the way from back to front.
	if fork:
		for i in range(outer+1,segments+1):
			var a := PI*(i-outer)/(segments-outer)
			point(Vector3(0,y-.091*sin(a),offset-depth*deep*cos(a)),i)
	join(start,outer)

func oval(i: int, y: float, centre: float, across: float, deep: float, fold: float=0.) -> Vector3:
	var theta := TAU*(i%segments)/segments-PI*.25
	var forward := .274*depth*smoothstep(.0,.32,.89-y)
	return Vector3(side*width*(centre+across*sin(theta)), y+fold*sin(theta+.48),forward+depth*deep*cos(theta))

func thigh(rows: int) -> void:
	var fork := last_row
	for k in range(1,rows+1):
		var start := vertices.size()
		var f := float(k)/rows
		for i in segments+1:
			var origin := vertices[fork+i]/height
			var target := oval(i,.765,.813,.705,.846,.022)
			var p := origin.lerp(target,f)
			# A broad, gently curved yoke over the forks of both legs.
			p.x += side*width*.034*sin(PI*f)*smoothstep(.05,.19,absf(p.x))
			# Ease from the flat central fork into the quadriceps and hamstring.
			var rise:=smoothstep(.0,.065,absf(p.x))*sin(PI*f)
			p.z+=.011*signf(p.z)*rise
			point(p,i)
		join(start,segments)

func leg(y: float, centre: float, across: float, deep: float, fold: float=0.) -> void:
	var start := vertices.size()
	for i in segments+1:
		point(oval(i,y,centre,across,deep,fold),i)
	join(start,segments)
