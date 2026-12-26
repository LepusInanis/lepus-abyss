extends RefCounted
## Quayside silhouettes at the same scale as the occupied C02 buildings.
## Clay roofs, keystones, wooden shutters and a visible brass padlock.
const Quay:=preload("res://modules/game/quayside.gd")
const Facets:=preload("res://modules/art/facets.gd")
const PAINT:=["b87552","d0906d","e1b987","a87f57","9fa19d","d7b794","b8876a"]
const ROOF:=["48758b","8a4944","486565","494972","816251","664f71"]
const DARK:=Color("553833")
const BRASS:=Color("e5ab4f")
const WALL:=Color("cdba96")
const STONE:=Color("74677b")
const LIT:=Color("ecc583")

static func quad(m:Facets,a:Vector3,b:Vector3,c:Vector3,d:Vector3,color:Color)->void:
	m.face(a,b,c,color)
	m.face(c,d,a,color)

static func place(port:Node3D,lots:Array[Rect2],material:Material)->void:
	for i in lots.size():
		var extent:=lots[i].size*.5
		var point:=lots[i].get_center()
		var depot:=i in Quay.DEPOTS
		var high:=i in [0,2,5,8,11]
		var w:=extent.x
		var d:=extent.y
		var top:=6.03 if high else (4.4 if depot else 3.64)
		var ridge:=top+1.6+i%3*.24
		var paint:=Color(PAINT[i%PAINT.size()])
		var tile:=Color(ROOF[i%ROOF.size()])
		var m:=Facets.new()
		m.box(Vector3(0,top*.5,0),Vector3(w*2,top,d*2),paint)
		m.box(Vector3(0,.23,0),Vector3(w*2+.18,.46,d*2+.14),STONE)
		for side:int in [-1,1]:
			for edge:int in [-1,1]:
				m.box(Vector3(side*w,top*.5,edge*d),Vector3(.19,top,.19),DARK)
			for height:float in [.58,top-.24,3.2 if high else top-.53]:
				m.box(Vector3(0,height,d*side),Vector3(w*2,.15,.13),DARK)
				m.box(Vector3(w*side,height,0),Vector3(.13,.15,d*2),DARK)
			for k in 2 if high else 1:
				var p:=Vector3(side*w*.7,1.82+k*2.35,d+.085)
				m.box(p,Vector3(.94,1.32,.19),DARK)
				m.box(p+Vector3.BACK*.06,Vector3(.78,1.11,.16),LIT if (k+i)%2 else STONE)
				m.box(p+Vector3.BACK*.16,Vector3(.075,1.21,.06),DARK)
				m.box(p+Vector3.BACK*.15,Vector3(.91,.077,.07),DARK)
				m.box(p+Vector3.DOWN*.67,Vector3(1.09,.12,.43),WALL)
				if depot:continue
				m.box(Vector3(side*(w+.025),p.y,.22),Vector3(.15,1.31,1.7),DARK)
				for z:float in [-.14,.58]:
					m.box(Vector3(side*(w+.1),p.y,z),Vector3(.1,1.1,.64),LIT)
			var crown:=Vector3(0,ridge,side*d)
			m.face(crown,Vector3(w*side,top,side*d),Vector3(-w*side,top,side*d),WALL)
			var start:=Vector3(0,ridge,0)
			var end:=Vector3(side*(w+.39),top-.16,0)
			var reach:=Vector3(0,0,(d+.4)*side)
			for n in 6:
				var a:=start.lerp(end,n/6.)
				var b:=start.lerp(end,(n+1)/6.)
				quad(m,a-reach,b-reach,b+reach,a+reach,tile.lightened(.025*(n%2)))
			m.box(end+Vector3.DOWN*.08,Vector3(.18,.22,2*d+.83),DARK)
		m.box(Vector3(0,ridge,0),Vector3(.28,.2,d*2+.94),tile.lightened(.18))
		var door:=2.04 if depot else 1.39
		var hinge:=Vector3(0,1.37,d+.11)
		m.box(hinge,Vector3(door,2.65,.21),DARK)
		for n in 6:
			m.box(hinge+Vector3((n-2.5)*door*.145,0,.12),Vector3(door*.139,2.4,.09),paint.darkened(.44))
		m.box(hinge+Vector3.BACK*.18,Vector3(door+.14,.19,.09),STONE.darkened(.34))
		m.taper(hinge+Vector3.BACK*.29,hinge+Vector3.BACK*.29+Vector3.UP*.23,Vector2(.115,.082),Vector2(.106,.06),BRASS)
		m.box(hinge+Vector3.BACK*.31,Vector3(.37,.32,.13),BRASS)
		m.box(hinge+Vector3.BACK*.39,Vector3(.067,.12,.05),DARK)
		if not depot:
			m.box(Vector3(1.25,top+.87,-1.16),Vector3(.69,2.3,.74),STONE)
			m.box(Vector3(1.25,top+2.,-1.16),Vector3(.83,.19,.91),WALL)
		else:
			m.box(Vector3(0,2.95,d+.23),Vector3(door+.75,.26,.88),DARK)
		var node:=MeshInstance3D.new()
		node.mesh=m.mesh()
		node.material_override=material
		node.position=Vector3(point.x,0,point.y)
		if point.y>0:node.rotation.y=PI
		port.add_child(node)
