extends RefCounted
## Loft blade cross-sections along a spine. All measurements in socket-local
## metres. One cached triangle surface per item / silhouette resolution.
const Arsenal := preload("res://modules/game/arsenal.gd")
const WOOD := Color("75422b")
const LEATHER := Color("402733")
const BRASS := Color("e9ab53")
static var cache := {}
var surface:=SurfaceTool.new()
var rings:=8

static func nock(key:String)->float:
	return .514 if key=="barbed_bow" else .679

static func create(key: String, lod: int, mounted:=false) -> Node3D:
	var drawn:=mounted and Arsenal.family(key)=="bow"
	var tag:=key+str(mini(1,lod))+("_held" if drawn else "")
	if tag not in cache:cache[tag]=new().build(key,lod,drawn)
	var root:=Node3D.new()
	if drawn:root.set_meta("nock",nock(key))
	var shape:=MeshInstance3D.new()
	shape.mesh=cache[tag]
	root.add_child(shape)
	return root

func face(a: Vector3,b: Vector3,c: Vector3,ink: Color) -> void:
	var normal:=(c-a).cross(b-a).normalized()
	surface.set_normal(normal)
	surface.set_color(ink)
	surface.add_vertex(a)
	surface.add_vertex(b)
	surface.add_vertex(c)

func join(a: PackedVector3Array,b: PackedVector3Array,tint: Color,ridge: bool=false) -> void:
	for i in a.size():
		var j: int=(i+1)%a.size()
		var shade:=tint.lightened(.26) if ridge and i in [0,3] else tint
		face(a[i],b[i],b[j],shade)
		face(a[i],b[j],a[j],shade)

func rod(a: Vector3,b: Vector3,r: float,tint: Color,tip: float=-1.,sides: int=0) -> void:
	var axis:=(b-a).normalized()
	var ortho:=axis.cross(Vector3.FORWARD if absf(axis.z)<.95 else Vector3.UP).normalized()
	var count:=sides if sides else rings
	var start:=PackedVector3Array()
	var end:=PackedVector3Array()
	for i in count:
		var radial:=ortho.rotated(axis,(i+.5)*TAU/count)
		start.append(a+r*radial)
		end.append(b+(tip if tip>=0 else r)*radial)
	join(start,end,tint)
	for i in count:
		face(start[i-1],start[i],a,tint.darkened(.13))
		face(end[i],end[i-1],b,tint.lightened(.13))

func blade(at: float,length: float,breadth: float,bend: float,ink: Color) -> void:
	var last:=PackedVector3Array()
	for t: float in [0.,.08,.22,.52,.78,.9,1.]:
		var p:=Vector3(t*t*bend,at+length*t,0)
		var r:=breadth*(1.+.21*sin(t*PI))*(1.-.98*smoothstep(.71,1.,t))
		var row:=PackedVector3Array([p+Vector3.RIGHT*r,p+Vector3.BACK*r*.33,p-Vector3.RIGHT*r,p-Vector3.BACK*r*.33])
		if last:join(last,row,ink,true)
		last=row

func build(key: String,lod: int,drawn:=false) -> ArrayMesh:
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	rings=8 if not lod else 5
	var w: Dictionary=Arsenal.WEAPONS[key]
	var kind:=Arsenal.family(key)
	var metal: Color={"медь":Color("de874a"),"кость":Color("eedbbb"),"камень":Color("8b8896"),"железо":Color("a7aab8")}.get(w.material,Color("d4eef4"))
	var trim: Color={"tide_sabre":Color("55e4d8"),"roost_spear":Color("e37a54"),"amber_maul":Color("fcab39")}.get(key,BRASS if w.tier>=2 else LEATHER)
	if key=="nameless_sword":trim=Color("9d62e2")
	if key=="fault_warpick":trim=Color("fcab39")
	if key=="echo_shield":trim=Color("28d4c8")
	var pole:=kind in ["spear","maul","battleaxe"]
	var y: float=w.reach*(.54 if kind=="spear" else .45)
	if kind=="warpick":y=.30*w.reach
	if kind=="bow":
		var span:=nock(key)-.09
		for s: float in [-1.,1.]:
			var p:=Vector3(0,s*.09,0)
			for i in 10:
				var t: float=(i+1)*.1
				var next:=Vector3(sin(PI*t)*.109-t*t*.046,s*(.09+span*t),0)
				rod(p,next,.026-.013*t,trim if i in [0,7,9] else WOOD,.024-.013*t)
				p=next
			if not drawn:rod(p,Vector3(-.25,0,0),.005,BRASS)
			if key=="barbed_bow":rod(p,p+Vector3(.06,.069*s,0),.028,metal,.004)
	elif kind=="shield":
		for i in range(-3,4):
			var x:=i*.083
			var h:=.535-.015*i*i
			if key=="rim_shield":h=sqrt(.104-x*x)
			if key=="echo_shield":h=.425-.060*absi(i)
			var z:=.16-.011*i*i
			rod(Vector3(x,-h,z),Vector3(x,h,z),.059,WOOD if i%2 else WOOD.darkened(.2),.059,4)
			for s: float in [-1.,1.]:
				rod(Vector3(x,s*(h-.066),z),Vector3(x,s*h,z),.065,metal,.065,4)
		if key=="tower":rod(Vector3(0,-.52,.218),Vector3(0,.52,.218),.03,trim)
		else:
			var steps:=6 if key=="echo_shield" else 18
			for i in steps:
				var a:=Vector2.RIGHT.rotated(TAU*i/steps)*.248
				var b:=Vector2.RIGHT.rotated(TAU*(i+1)/steps)*.248
				rod(Vector3(a.x,a.y,.211-a.x*a.x),Vector3(b.x,b.y,.211-b.x*b.x),.018,trim,.018,5)
		rod(Vector3(0,0,.2),Vector3(0,0,.29),.14,metal,.065)
		for s: float in [-1.,1.]:rod(Vector3(0,s*.085,0),Vector3(0,s*.085,.15),.023,LEATHER)
	elif pole or kind=="warpick":
		rod(Vector3.DOWN*(.27 if pole else .1),Vector3.UP*y,.025,WOOD,.021)
		rod(Vector3.UP*(y-.112),Vector3.UP*y,.031,trim)
		if kind=="spear":
			blade(y-.025,.39,.066,.028 if key=="roost_spear" else .0,metal)
			if w.tier>1:
				for s: float in [-1.,1.]:rod(Vector3.UP*y,Vector3(s*.121,y+.092,0),.026,trim,.005)
		elif kind=="battleaxe":
			for side:float in ([-1.,1.] if key=="iron_battleaxe" else [1.]):
				var last:=PackedVector3Array()
				for k in 6:
					var f:=k*.2
					var dx:=.236*f*side
					var rz:=lerpf(.055,.007,f)
					var top:=y+.04+.066*f*f
					var base:=y-.052-.141*f*f
					var row:=PackedVector3Array([Vector3(dx,top,0),Vector3(dx,y,rz),Vector3(dx,base,0),Vector3(dx,y,-rz)])
					if last:join(last,row,metal if k!=5 else metal.lightened(.46),true)
					last=row
			rod(Vector3.UP*(y-.132),Vector3.UP*(y+.057),.048,trim)
		elif kind=="warpick":
			if key=="fault_warpick":
				for i in 3:rod(Vector3(i*.047,y,0),Vector3(i*.047+.025,y+.161-.025*i,0),.034,trim,.006)
			var point:=Vector3(.142,y-.024,0)
			rod(Vector3(-.119,y,0),point,.071,metal,.044,5)
			rod(point,Vector3(.255,y-.105,0),.045,metal,.004,5)
			rod(Vector3(-.128,y,0),Vector3(-.092,y,0),.077,trim,.077,5)
		else:
			var r: float=w.kg*.038
			rod(Vector3(-.218,y,0),Vector3(.218,y,0),r,metal,r,6)
			for s: float in [-1.,1.]:
				rod(Vector3(.125*s,y,0),Vector3(.17*s,y,0),r+.014,trim,r+.014,6)
				rod(Vector3(.217*s,y,0),Vector3(.24*s,y,0),r,metal,r*.8,6)
	else:
		var guard:=.081 if kind=="dirk" else .148
		rod(Vector3(-guard,.102,0),Vector3(guard,.102,0),.021,trim)
		if key=="nameless_sword":
			for s:float in [-1.,1.]:rod(Vector3(s*guard,.102,0),Vector3(s*.078,.213,0),.022,trim,.007)
			rod(Vector3(0,.115,.01),Vector3(0,.115,.038),.044,trim,.022)
		if kind=="sabre":
			rod(Vector3(guard,.102,0),Vector3(guard*.7,-.052,0),.014,trim)
			rod(Vector3(guard*.7,-.052,0),Vector3(0,-.098,0),.014,trim)
		blade(.111,w.reach-.998,.031 if kind=="dirk" else .053,-.144 if kind=="sabre" else 0.,metal)
	rod(Vector3.DOWN*.106,Vector3.UP*.105,.028,LEATHER)
	for i in range(-2,3):rod(Vector3.UP*(i*.044-.006),Vector3.UP*(i*.044+.006),.03,trim)
	if kind!="bow":rod(Vector3.DOWN*.105,Vector3.DOWN*.141,.041,trim,.033)
	var mat:=StandardMaterial3D.new()
	mat.vertex_color_use_as_albedo=true
	mat.cull_mode=BaseMaterial3D.CULL_DISABLED
	mat.roughness=.51
	mat.metallic=.18
	surface.set_material(mat)
	return surface.commit()
