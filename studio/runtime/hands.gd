extends RefCounted
## A single skinned surface for both hands. Geometry changes only when the
## type of grip changes. Fingertips follow the real handle, cuffs follow wrists.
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
var palm_cover:=false
var steel:=false
var leather:=Color("633728")
var shell:=Color("7e4f34")
var border:=Color("daa067")

static func remove_mittens(a: Array, skin: Skin) -> void:
	var joints: PackedInt32Array = a[Mesh.ARRAY_BONES]
	var stride: int = joints.size()/a[Mesh.ARRAY_VERTEX].size()
	var old: PackedInt32Array = a[Mesh.ARRAY_INDEX]
	var keep := PackedInt32Array()
	var replaced := {}
	for i in skin.get_bind_count():
		if skin.get_bind_name(i) in [&"hand_l",&"hand_r",&"lower_leg_l",&"lower_leg_r",&"foot_l",&"foot_r"]:
			replaced[i]=true
	for i in range(0,old.size(),3):
		var bone := joints[old[i]*stride]
		if not replaced.has(bone):
			keep.append(old[i])
			keep.append(old[i+1])
			keep.append(old[i+2])
	a[Mesh.ARRAY_INDEX] = keep

# A palm is a hollow skin with five continuations, not five overlapping
# cylinders. Each adjacent digit shares a short edge at the interdigital web.
# The opposable thumb is lofted from an opening on the radial edge.
# A twist joint per wrist interpolates the radial edge in local space.
# Never change a shared glTF skin or the skeleton of another actor.
static func bind_palms(sk:Skeleton3D,body:Skin)->Skin:
	var skin:=body.duplicate() as Skin
	for suffix:String in ["_l","_r"]:
		var id:=sk.add_bone("palm"+suffix)
		var index:=sk.find_bone("hand"+suffix)
		sk.set_bone_parent(id,index)
		sk.set_bone_rest(id,Transform3D.IDENTITY)
		skin.add_named_bind("palm"+suffix,sk.get_bone_global_rest(index).affine_inverse())
	return skin

var rims := {}
var wrist: int
var forearm: int
var sides: int
var width: float
var direction: Vector3
var radial: Vector3
var inward: Vector3
var side: float
var closed: bool
var h: Vector3
var w: Vector3

func point(p:Vector3,tint:Color,socket:=1.,arm:=0.)->int:
	var id:=points.size()
	points.append(p)
	normals.append(Vector3.ZERO)
	colors.append(tint)
	bones.append_array(PackedInt32Array([joint,wrist,forearm,0]))
	weights.append_array(PackedFloat32Array([socket,1.-socket-arm,arm,0.]))
	return id

func connect_loops(a:PackedInt32Array,b:PackedInt32Array,hole:=0)->void:
	for i in range(hole,a.size()-hole):
		var k:=(i+1)%a.size()
		indices.append_array(PackedInt32Array([a[i],b[i],b[k],b[k],a[k],a[i]]))

func seal(loop:PackedInt32Array,start:=false)->void:
	for i in range(1,loop.size()-1):
		indices.append_array(PackedInt32Array([loop[0],loop[i+int(not start)],loop[i+int(start)]]))

func curve(i:int,t:float)->float:
	var bend:float=[.59,.78,.96,1.14][i]
	return lerpf(.76,[3.39,3.50,3.4,3.12][i],t) if closed else bend*smoothstep(-.16,1.,t)

func centre(i:int,t:float,reach:float,radius:float)->Vector3:
	var offset:float=width*[.735,.218,-.29,-.772][i]
	var p:=clampf(t,0.,1.)
	if closed:
		var a:=curve(i,p)
		var knuckle:=(direction*sin(a)-inward*cos(a))
		var contact:=.0239+radius*(1.05-.23*p)
		var tip:=(direction*cos(a)+inward*sin(a))*.024*(t-1.)*size
		return h+radial*offset+knuckle*contact+(tip if t>1. else Vector3.ZERO)
	var setback:float=[.003,0.,.002,.009][i]
	var spread:=offset*(1.+p*(.15 if race=="draconid" else .08))
	var fold:=curve(i,p)*.51
	var base:=w+radial*spread+direction*(.090-setback)*size+inward*.001*i*size
	return base+(direction*cos(fold)+inward*sin(fold))*p*reach+direction*.021*maxf(t-1.,0.)*size

func finger(i:int,roots:PackedInt32Array)->void:
	var prev:=roots
	var radius:float=width*[.250,.257,.232,.207][i]
	var length:=.082 if race=="human" else .071 if race=="lepus" else .083
	var reach:float=length*size*[.93,1.,.92,.74][i]
	var ts:=[.0,.13,.31,.43,.55,.68,.79,.88,.95,1.]
	var factors:=[1.05,1.,.95,.98,.9,.86,.83,.79,.62,.15]
	if race=="draconid":
		ts.append_array([1.23,1.6,1.98])
		factors=[1.05,1.02,.99,.94,.92,.86,.82,.74,.62,.55,.42,.22,.025]
	for k in range(1,ts.size()):
		if (detail>=1 and k==4) or (detail>=2 and k in [2,6,10]) or (detail==3 and k in [1,7]):continue
		var loop:=PackedInt32Array()
		var t:float=ts[k]
		var a:=curve(i,minf(t,1.))
		var toward:=inward*cos(a)-direction*sin(a)
		var mid:=centre(i,t,reach,radius)
		var nail:=smoothstep(.94,1.98,t)
		if t>1.:
			var forward:=direction*cos(a)+inward*sin(a)
			var root:=centre(i,1.,reach,radius)
			mid=root+forward*(t-1.)*(.015 if closed else .025)*size+toward*nail*.007*size
		for j in sides:
			var angle:=TAU*(float(j)+.5)/sides
			var palm:=sin(angle)*side
			var tint:=coat
			var depth:=palm
			if race=="human":
				if palm<-.46 and t>=.79:
					tint=coat.lerp(Color("f8c9bc"),.47)
					depth=maxf(depth,-.82)
				elif palm>0.:
					tint=coat.lerp(light,palm*.21)
			elif race=="lepus":
				tint=coat.lerp(light,.32*smoothstep(.16,.98,t))
				if palm>.58 and t>.68:tint=tint.lerp(Color("b56660"),.43)
			elif t>=.95:
				tint=Color("956f54").lerp(Color("ffe8b9"),smoothstep(.9,1.62,t))
			else:
				tint=tint.darkened(.12*maxf(.0,-palm)*float(k%3==0))
			var p:Vector3=mid+(radial*cos(angle)+toward*depth)*radius*factors[k]
			if palm_cover and t<(.95 if steel else .55):
				# Dorsal padding rolls off before the distal joints. Keep the
				# shaft contact surface and spacing between fingers untouched.
				var back:=maxf(0.,-palm)
				tint=leather.lerp(shell,back)
				var seam:=k==(7 if steel else 3)
				if seam:tint=tint.lerp(border,back*.82)
				p-=toward*back*back*size*(.0011 if seam else (.0025 if steel else .0016))
			loop.append(point(p,tint))
		connect_loops(prev,loop)
		prev=loop
	seal(prev)

func thumb(loop:PackedInt32Array)->void:
	var at:=Vector3.ZERO
	for i in loop:at+=points[i]
	at/=loop.size()
	var path:=[at]
	var sizes:=[1.,.017,.0165,.015,.014,.013,.012,.011,.009,.003]
	var length:=size*(.069 if race=="lepus" else .077)
	for k in range(1,sizes.size()):
		var t:=k/9.
		if closed:
			var a:=t*2.69
			var pad:=.025+size*(.017-.004*t)
			var offset:=width*(1.07+.19*sin(a)-.54*smoothstep(1.6,2.7,a))
			var arc:=h+radial*offset-(inward*cos(a)+direction*sin(a))*pad
			path.append(at.lerp(arc,smoothstep(-.08,.39,t)))
		else:
			var reach:=.90-t*.51
			var bend:=.03+t*.47
			var aim:=(radial*sin(reach)+direction*cos(reach)+inward*bend).normalized()
			path.append(at+aim*t*length)
	if race=="draconid":
		sizes[9]=.007
		sizes.append_array([.005,.0004])
		var last:Vector3=path[-1]
		var axis:Vector3=(last-path[-2]).normalized()
		path.append(last+axis*.011*size)
		path.append(last+(axis*.02+inward*.005)*size)
	var xaxis:=(points[loop[0]]-at).normalized()
	for k in range(1,path.size()):
		if detail>=2 and k in [2,5,8]:continue
		var axis:Vector3=(path[mini(k+1,path.size()-1)]-path[k-1]).normalized()
		xaxis=xaxis.slide(axis).normalized()
		var yaxis:=axis.cross(xaxis)
		var next:=PackedInt32Array()
		for j in loop.size():
			var angle:=TAU*j/loop.size()
			var offset:=xaxis*cos(angle)+yaxis*sin(angle)
			var tint:=coat
			if race=="draconid" and k>=9:tint=Color("b18451").lerp(Color("ffdf9c"),(k-9)*.5)
			elif race=="lepus":tint=tint.lerp(light,.033*k)
			elif k in [7,8] and offset.dot(inward)<-.55:tint=tint.lerp(Color("ffcfb7"),.46)
			if palm_cover and k<=(8 if steel else 4):tint=leather.lerp(shell,maxf(0.,-offset.dot(inward)))
			next.append(point(path[k]+offset*size*sizes[k],tint))
		connect_loops(loop,next)
		loop=next
	seal(loop)

func hand(sk:Skeleton3D,sockets:Dictionary,id:String,use_grip:bool,axis:Vector3,female:bool,roll:float)->void:
	var suffix:=id.right(2)
	wrist=sockets[id]
	forearm=sockets["lower_arm"+suffix]
	side=1. if suffix=="_l" else -1.
	closed=use_grip
	joint=sockets["grip"+suffix] if closed else wrist
	w=sk.get_bone_global_rest(sk.find_bone(id)).origin
	h=sk.get_bone_global_rest(sk.find_bone("grip"+suffix)).origin
	var elbow:=sk.get_bone_global_rest(sk.find_bone("lower_arm"+suffix)).origin
	var shoulder:=sk.get_bone_global_rest(sk.find_bone("upper_arm"+suffix)).origin
	var lower:=w-elbow
	var fore:=lower.normalized()
	var upper:=elbow-shoulder
	var radius:=preload("res://studio/runtime/armature.gd").wrist_radius(upper.length(),female)
	var root_x:=upper.cross(lower).normalized()
	var root_y:=fore.cross(root_x)
	radial=axis if closed else Vector3.UP.slide(fore).normalized()
	inward=(h-w).slide(axis).normalized() if closed else fore.cross(radial)*side
	direction=radial.cross(inward)*side
	width=size*(.047 if race=="lepus" else .046 if race=="draconid" else .041)
	sides=[12,10,8,6][detail]
	var half:=sides/2
	var span:=4*(half-1)+1
	var aperture:int=[4,3,2,2][detail]
	var loops:Array[PackedInt32Array]=[]
	var radial_base:=radial.slide(fore).normalized().rotated(fore,roll)
	var start_angle:=root_x.signed_angle_to(radial_base,fore)
	var origin:=roundi(start_angle*span/TAU)
	var flat:=fore.cross(radial_base)
	var final:=h-inward*(.025+.014*size)+direction*.011*size if closed else w+direction*.09*size
	for row in 6:
		var loop:=PackedInt32Array()
		var t:float=[0.,.17,.32,.49,.67,.83][row]
		var socket:=smoothstep(.08,.73,t)
		if closed:
			t=[0.,.115,.27,.51,.73,.90][row]
			socket=[0.,0.,0.,1.,1.,1.][row]
		var a:float=lerpf(radius,width,smoothstep(.0,.69,t))
		var b:float=lerpf(radius,.014*size,smoothstep(.0,.94,t))
		for i in span*2:
			if row in [2,3] and (i<aperture or i>span*2-aperture):
				loop.append(-1)
				continue
			var theta:=PI*(i+.5)/span
			var x:=cos(theta)
			var y:=sin(theta)
			if row==0:
				# Match the last forearm polygon, including the half-edge
				# vertices and the split skin influence at the wrist.
				var ring_angle:=TAU*(origin+i/2)/span
				var delta:=TAU/span
				var r:=root_x*cos(ring_angle)+root_y*sin(ring_angle)
				if i%2:r=.5*(r+root_x*cos(ring_angle+delta)+root_y*sin(ring_angle+delta))
				rims[points.size()]=(r+fore*.083).normalized()
				loop.append(point(w-.04*lower+r*radius,leather if palm_cover else coat,0.,.765))
				continue
			var u:=radial_base.lerp(radial,socket).normalized()
			var d:=flat.lerp(inward*side,socket).normalized()
			var p:=w.lerp(final,t)+u*a*x+d*b*y
			if closed:
				if row<3:
					p=w+fore*(t-.065)*.059*size+u*radius*x+d*radius*y*(1.-.40*t)
					rims[points.size()]=(u*x+d*y+fore*.05).normalized()
				else:
					# Roll the dorsum into the knuckles around the shaft.
					# Its cross section starts normal to the forearm, and
					# turns through a quarter arc before the proximal joint.
					var angle:float=[0.,0.,0.,.01,.09,.35][row]
					var edge:float=[0.,0.,0.,.054,.044,.035][row]
					var depth:float=[0.,0.,0.,.030,.025,.018][row]
					var sweep:float=[0.,0.,0.,.001,.006,.014][row]
					var surface:=(inward*sin(angle)-direction*cos(angle))*side
					p=h-inward*edge*size+direction*sweep*size+radial*a*x+surface*depth*y*size
					var rim_offset:=(p-h).slide(radial)
					if rim_offset.length()<.024:p+=rim_offset.normalized()*(.024-rim_offset.length())
					# A local contour normal keeps the bind-pose twist from
					# leaving a false crease on the moving cuff.
					rims[points.size()]=(radial*x*(depth/a)+surface*y).normalized()
			else:
				p+=inward*.005*size*smoothstep(.28,.86,x)*sin(t*PI)
			var tint:=coat.lerp(light,maxf(0.,side*y)*.15*t)
			if race=="draconid":tint=tint.darkened(.10*float(row%2==0)*maxf(-side*y,0.))
			if palm_cover:
				var dorsal:=maxf(.0,-side*y)
				tint=leather.lerp(shell,dorsal)
				if row==1 or (row==4 and absf(x)>.72):tint=border
				if row in [1,2]:p+=(u*x+d*y)*(.0038 if steel else .0027)*size
				elif row>=3:
					var outside:Vector3=(p-h).slide(radial).normalized() if closed else (-inward)
					p+=outside*(.005 if steel else .002)*size*dorsal
			if closed and row<3:
				var id_point:=point(p,tint,0.,0.)
				bones[id_point*4]=sockets["palm"+suffix]
				var twist:=.35 if row==1 else .95
				weights[id_point*4]=twist
				weights[id_point*4+1]=1.-twist
				loop.append(id_point)
			else:
				loop.append(point(p,tint,socket,.46*(1.-socket)))
		if row>0:connect_loops(loops.back(),loop,aperture if row in [2,3,4] else 0)
		else:seal(loop,true)
		loops.append(loop)
	# Build the webbing. The two half-loops share endpoints between digits.
	var end:=PackedInt32Array()
	for k in span*2:
		var index:=k if k<span else 2*span-1-k
		var i:=mini(index/(half-1),3)
		var j:=index-i*(half-1)
		var digit_width:float=width*[.265,.252,.250,.228][i]
		var angle:=PI*j/(half-1)
		var x:float=width*[.735,.218,-.284,-.762][i]+cos(angle)*digit_width
		var y:=(.005*size+.007*size*sin(angle))*(1. if k<span else -1.)
		var mid:=final+radial*x+inward*y*side
		if closed:
			var axis_normal:=direction*sin(.76)-inward*cos(.76)
			mid=h+radial*x+axis_normal*(.024+(.011*size-side*y))
		else:mid-=direction*size*(.001+.012*pow(maxf(0.,-x/width),2))
		end.append(point(mid,leather if palm_cover else coat))
	connect_loops(loops.back(),end)
	for i in 4:
		var root:=PackedInt32Array()
		var off:=i*(half-1)
		for k in half:root.append(end[off+k])
		for k in half:root.append(end[-off-half+k])
		finger(i,root)
	var rim:=PackedInt32Array()
	for k in range(-aperture,aperture+1):rim.append(loops[1][k])
	for k in [2,3]:rim.append(loops[k][aperture])
	for k in range(aperture,-aperture-1,-1):rim.append(loops[4][k])
	for k in [3,2]:rim.append(loops[k][-aperture])
	thumb(rim)

func build(sk: Skeleton3D, skin: Skin, params: Dictionary, grip: String) -> ArrayMesh:
	detail = params.lod
	race = params.race
	coat = params.coat
	light = params.light
	steel=params.get("glove","")=="armor.gauntlets"
	palm_cover=steel or params.get("glove","")=="armor.gloves"
	if steel:
		shell=Color("78adcd") if race!="draconid" else Color("4c7592")
		border=Color("c4e7e7")
		leather=Color("392734")
	size = (1.13 if race=="draconid" else (.93 if race=="lepus" else 1.0))*(.94 if params.female else 1.0)
	var line := (sk.get_bone_global_rest(sk.find_bone("grip_l")).origin-sk.get_bone_global_rest(sk.find_bone("grip_r")).origin).normalized()
	var sockets := {}
	for i in skin.get_bind_count():
		sockets[skin.get_bind_name(i)] = i
	for i in skin.get_bind_count():
		var id := skin.get_bind_name(i)
		if id not in [&"hand_l",&"hand_r"]:
			continue
		var left := id==&"hand_l"
		var axis := line if grip=="shaft" else (Vector3.UP if left else Vector3(.13,.87,.48).normalized())
		var hold := grip in ["shaft","punch"] or grip==("left" if left else "right")
		# The rear palm rolls about 115° on a downswing. Bias the wrist
		# seam towards the middle of this arc to avoid winding up the skin.
		var roll:=1.15 if grip=="shaft" and not left else .67 if grip=="right" and not left else .0
		hand(sk,sockets,id,hold,axis,params.female,roll)
	for k in range(0,indices.size(),3):
		var a:=indices[k]
		var b:=indices[k+1]
		var c:=indices[k+2]
		var normal:=(points[c]-points[a]).cross(points[b]-points[a])
		normals[a]+=normal
		normals[b]+=normal
		normals[c]+=normal
	for k in normals.size():
		normals[k]=rims.get(k,normals[k].normalized())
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
