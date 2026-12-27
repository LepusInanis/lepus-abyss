extends RefCounted
## Cut closed pieces from the rest landmarks rather than pulling the back
## of a hood over the face. Keep the rig's original skin, atlas and batch.
var surface:=SurfaceTool.new()
var binds:={}
var bone:int
var previous:=PackedVector3Array()
var cuts:=16
var joint:Vector3
var drake:=false
var hare:=false
var cloth:=24
var welt:=9

func patch(a:Vector3,b:Vector3,c:Vector3,paint:int)->void:
	var normal:=(c-a).cross(b-a).normalized()
	if normal.length_squared()<.2:return
	var axis:=Vector3.RIGHT.slide(normal)
	if axis.length_squared()<.001:axis=Vector3.UP.slide(normal)
	surface.set_normal(normal)
	surface.set_tangent(Plane(axis.normalized(),1))
	surface.set_bones(PackedInt32Array([bone,0,0,0]))
	surface.set_weights(PackedFloat32Array([1.,0.,0.,0.]))
	for p:Vector3 in [a,b,c]:
		# Stay away from the border of an atlas cell even at distant mips.
		surface.set_uv((Vector2(paint%8,7-paint/8)+Vector2(.5,.5)+Vector2(p.x*.68+p.z*.42,(p.y-joint.y)*.86))/8.)
		surface.add_vertex(p)

func ring(y:float,rx:float,rz:float,shade:int,forward:=.0,ear:=.0,back:=.0,ridge:=.0)->void:
	var edge:=PackedVector3Array()
	for i in cuts:
		var s:=sin(TAU*i/cuts)
		var c:=cos(TAU*i/cuts)
		var peak:=pow(maxf(c,0),6.)
		edge.append(joint+Vector3(rx*s,y+peak*ridge-ear*pow(absf(s),6)-back*maxf(0,-c),rz*c+forward))
	if previous:
		for i in cuts:
			patch(previous[i-1],previous[i],edge[i-1],shade)
			patch(edge[i-1],previous[i],edge[i],shade)
	previous=edge

func crown(sk:Skeleton3D,id:String)->void:
	bone=binds[&"head"]
	joint=sk.get_bone_global_rest(sk.find_bone("head")).origin
	var helm:=id=="armor.helm"
	var broad:=id=="armor.angler"
	var hood:=id=="armor.hood"
	var height:=.286 if hare else (.282 if drake else .278)
	var rx:=.156 if hare else (.137 if drake else .136)
	var z:=.0 if not drake else .015
	if helm:
		cloth=31 if drake else 30
		welt=29
	elif broad:
		cloth=10
		welt=8
	elif not hood:
		cloth=4
		welt=12
	# Open crown for ears and horn roots. A full padded cap for humans.
	if not hare and not drake:
		ring(height+.044,0,0,cloth,z)
		ring(height+.033,.079,.086,cloth,z)
		ring(height+.014,.119,.122,cloth,z)
	else:
		ring(height-.006,rx*.74,.132,welt,z,.022)
		ring(height+.006,rx*.81,.14,welt,z,.019)
	ring(height-.019,rx*.94,.155,cloth,z,.029)
	ring(height-.044,rx,.173,cloth,z,.035,.012)
	if broad:
		ring(height-.052,rx+.055,.244,cloth,z,.048,.045,.009)
		ring(height-.066,rx+.055,.246,welt,z,.048,.045,.008)
	elif helm:
		ring(height-.053,rx+.006,.181,welt,z,.045,.024)
		ring(height-.074,rx+.005,.182,cloth,z,.077,.055,-.015)
	elif hood:
		ring(height-.062,rx+.03,.184,cloth,z,.091,.069)
		ring(height-.087,rx+.044,.17,cloth,z,.128,.145,.009)
	ring(height-.076,rx-.01,.157,welt,z,.034,.024)
	ring(height-.100,rx-.045,.119,cloth,z,.032)

func gaiter(sk:Skeleton3D,side:String,id:String)->void:
	var key:="lower_leg"+side
	bone=binds[key]
	previous.clear()
	joint=sk.get_bone_global_rest(sk.find_bone(key)).origin
	var h:=joint.y
	var w:=(1.15 if drake else 1.07 if hare else 1.)
	var scout:=id=="armor.scout"
	var metal:=31 if drake else 30
	var shade:=6 if scout else metal
	var line:=10 if scout else 9
	var z:=-.045 if drake else -.025
	# Width includes the displaced boot cuff at maximum build. Back of
	# the knee is cut below the hinge. The peak covers the front tendon.
	ring(-h*.03,.073*w,.068,line,.0,.013,.028,.056)
	ring(-h*.04,.087*w,.082,line,.0,.013,.028,.057)
	ring(-h*.09,.088*w,.085,shade,.0,.014,.028,.039)
	ring(-h*.13,.09*w,.086,line,-.003,.014,.022,.024)
	ring(-h*.18,.092*w,.089,shade,-.008)
	ring(-h*.32,.094*w,.099,shade,-.016)
	ring(-h*.36,.092*w,.099,line,-.019)
	ring(-h*.49,.089*w,.097,shade,z)
	ring(-h*.57,.077*w,.089,shade,z,.0,.005,-.031)
	ring(-h*.61,.076*w,.084,line,z,.0,.005,-.026)
	ring(-h*.62,.066*w,.07,shade,z)

func fit(part:MeshInstance3D,sk:Skeleton3D,race:String,id:String,lod:int)->void:
	drake=race=="draconid"
	hare=race=="lepus"
	cuts=[24,16,12,8][mini(3,lod)]
	for j in part.skin.get_bind_count():
		binds[part.skin.get_bind_name(j)]=j
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	if part.name=="Hood":crown(sk,id)
	else:
		for side:String in ["_l","_r"]:gaiter(sk,side,id)
	surface.index()
	surface.set_material(part.mesh.surface_get_material(0))
	part.mesh=surface.commit()
