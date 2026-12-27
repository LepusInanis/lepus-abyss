extends Node3D
## Static stonework is one opaque vertex-colour batch. No additional
## shadow maps, per-torch lights, transparency or streamed outdoor cells.
const G:=preload("res://modules/game/journey.gd")
var tool:SurfaceTool
var seed_shape:=RandomNumberGenerator.new()
var machine:MeshInstance3D
const METAL:={"amber":"ffb850","tide":"66ffee","roost":"fff0a7","mine":"f9b352","crypt":"81dbd4"}
const STONE:={"amber":"64373e","tide":"1e465b","roost":"926858"}
var chest:MeshInstance3D
var metal:=Color("d19b52")
var stone:=Color("544853")
var timber:=Color("795342")
var base:=Vector3.ZERO
var entries:={}

func box(p:Vector3,size:Vector3,paint:Color,turn:float=0,slope:float=0)->void:
	var t:=Transform3D(Basis(Vector3.UP,turn)*Basis(Vector3.BACK,slope),p+base)
	var s:=size*.5
	for k in 3:
		for signum in [-1,1]:
			var a:=Vector3.ZERO
			var b:=Vector3.ZERO
			var c:=Vector3.ZERO
			a[k]=signum*s[k]
			b[(k+1)%3]=s[(k+1)%3]*signum
			c[(k+2)%3]=s[(k+2)%3]
			var normal:=t.basis*a.normalized()
			for vertex:Vector3 in [a-b-c,a+b+c,a+b-c,a-b-c,a-b+c,a+b+c]:
				tool.set_normal(normal)
				tool.set_color(paint)
				tool.add_vertex(t*vertex)

func begin()->void:
	tool=SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
func finish()->MeshInstance3D:
	tool.index()
	var m:=StandardMaterial3D.new()
	m.vertex_color_use_as_albedo=true
	m.vertex_color_is_srgb=true
	m.roughness=.94
	var node:=MeshInstance3D.new()
	node.mesh=tool.commit()
	node.material_override=m
	add_child(node)
	tool=null
	return node

func arch(p:Vector3,mine:bool)->void:
	var rock:=timber if mine else stone
	for side in [-1,1]:
		var root:=p+Vector3(side*1.16,0,0)
		box(root+Vector3.UP*1.24,Vector3(.36,2.68,.54),rock)
		for i in [0,1,5]:
			box(root+Vector3.UP*(.12+i*.44),Vector3(.52,.23,.68),metal.darkened(.3) if i else stone)
		for i in 5:
			box(root+Vector3(side*(.36+i*.25),.6-i*.14,-.5),Vector3(.98,2.-i*.25,1.5),stone.lightened(.028*i),i*.18,side*-.23)
		box(root+Vector3(0,1.72,.39),Vector3(.21,.47,.21),metal,.77)
		box(root+Vector3(0,1.72,.4),Vector3(.09,.57,.23),Color("ffeace"),.77)
	box(p+Vector3.UP*2.58,Vector3(3.12,.36,.65),rock)
	box(p+Vector3.UP*2.61,Vector3(.48,.48,.79),metal,0,.78)
	for i in 3:
		box(p+Vector3(0,.03*i,.1-.31*i),Vector3(2.12,.07,.31),stone.lightened(.14*i))

func setup(g:G)->void:
	var d:=g.depths
	if not d.active:
		for key:String in d.doors:
			begin()
			metal=Color(METAL[key])
			stone=Color(STONE.get(key,"544853"))
			arch(Vector3.ZERO,key=="mine")
			var node:=finish()
			node.position=g.island.point(d.doors[key])+Vector3(0,0,-.96)
			entries[key]=node
		return
	var mine:=d.active=="mine"
	seed_shape.seed=8923
	base=g.island.point(d.BASE[d.active])
	if not mine:
		metal=Color("89e6d9")
		stone=Color("3f5368")
		timber=Color("827785")
	stone=Color(STONE.get(d.active,stone.to_html(false)))
	metal=Color(METAL[d.active])
	var cells:Dictionary=d.floor_cells[d.active]
	begin()
	for id:Vector2i in cells:
		var p:=Vector3(id.x+.5,0,id.y+.5)
		var surface:=stone.lightened(seed_shape.randf_range(.04,.16))
		if cells[id] is int:
			var step:=absi(cells[id])
			p.y=minf(step*.24,.96)
			if step<=4:
				for half in 2:
					var depth:=p.y-.12*(1-half)+.18
					var place:=Vector3(p.x+signi(cells[id])*(half-.5)*.5,depth*.5-.18,p.z)
					box(place,Vector3(.5,depth,1),surface.lightened(.04*half))
			else:
				box(p-Vector3.UP*.57,Vector3(1,1.14,1),surface)
				if step in [5,10]:box(p+Vector3.UP*.012,Vector3(.075,.019,.96),metal)
		else:
			box(p-Vector3.UP*.09,Vector3(1,.18,1),surface)
		if mine and id.y==-1 and id.x in range(1,11):
			box(p+Vector3(.0,.02,.5),Vector3(.15,.05,1.35),timber)
			for z in [.11,.89]:
				box(p+Vector3(0,.07,z),Vector3(1,.065,.08),Color("c8aa88"))
		if d.active=="crypt" and (id.x==-1 or id.x==0) and id.y<0:
			box(p,Vector3(.99,.03,.99),Color("473757"))
			box(p+Vector3(.41*signf(p.x),.014,0),Vector3(.045,.02,1),metal)
		for n:Vector2i in [Vector2i.UP,Vector2i.DOWN,Vector2i.LEFT,Vector2i.RIGHT]:
			if id+n in cells:continue
			var axis:=Vector3(n.x,0,n.y)
			var center:=p+axis*.78
			var angle:=0.0 if n.y else PI/2
			var layers:=seed_shape.randi_range(3,5) if mine else 4
			if d.active=="roost":
				# Lower parapets keep the far side of the wind bridges visible.
				layers=1
				box(center+Vector3.UP*.38,Vector3(.992,.09,.43),metal,angle)
				if (id.x+id.y)%4==0:
					box(center+Vector3.UP*.86,Vector3(.097,1.81,.12),timber,angle)
					for flap in 4:
						box(center+Vector3(0,1.66-.18*flap,0),Vector3(.73-.11*flap,.17,.16),Color("ad4251") if flap!=1 else metal,angle)
			elif d.active=="amber":
				layers=2
				for rib in 3:
					box(center+axis*.13+Vector3.UP*(.33+.27*rib),Vector3(.95,.32,.38),timber.darkened(.13*rib),angle,.44 if rib%2 else -.44)
				if (id.x+id.y)%3==0:
					for nodule in 3:
						box(center+Vector3.UP*(.96+.12*nodule),Vector3(.33,.51,.28),metal.darkened(.14*nodule),angle+.83*nodule,nodule*.41)
			elif d.active=="tide":
				layers=2
				box(center-axis*.227+Vector3.UP*.52,Vector3(.991,.079,.18),metal,angle)
				for channel in 2:
					box(center+Vector3.UP*(.82+.24*channel),Vector3(.998,.19,.19),Color("a15e48"),angle)
				box(p+axis*.373+Vector3.UP*.017,Vector3(.61,.022,.12),Color("358eae"),angle)
			elif d.active=="crypt" and (id.x+id.y)%3==0:
				box(center-axis*.304+Vector3.UP*.73,Vector3(.62,.85,.11),Color("302843"),angle)
				box(center-axis*.38+Vector3.UP*.83,Vector3(.32,.32,.092),metal,angle,.78)
			for i in layers:
				var jitter:=seed_shape.randf_range(-.11,.11) if mine else 0.
				box(center+Vector3.UP*(.18+.32*i)+axis*jitter,Vector3(.995,.31,.55),stone.darkened(seed_shape.randf()*.26),angle+jitter)
			if (id.x*3+id.y*5)%7==0 and d.active!="roost":
				# Seat the post inside the cap. Their two top faces used
				# to coincide at y=1.82 across the whole visible inset.
				box(center+Vector3.UP*.80,Vector3(.43,1.80,.67),timber,angle)
				box(center+Vector3.UP*1.75,Vector3(.57,.14,.78),metal,angle)
				for j in 3:
					box(center-axis*.45+Vector3.UP*(.35+j*.15),Vector3(.18,.54,.22),metal.lightened(.09*j),angle,.4*j)
	if d.active in d.galleries:reliquary(g)
	# Frame the exit behind the spawn cell rather than obstructing it.
	arch(Vector3(0,0,2.77),mine)
	finish()
	begin()
	var at:=g.island.point(d.CACHE[d.active]+d.BASE[d.active])-base
	box(at+Vector3.UP*.32,Vector3(.96,.64,.58),timber)
	for x in [-.34,.34]:
		box(at+Vector3(x,.33,0),Vector3(.105,.68,.64),metal)
	box(at+Vector3(0,.34,.32),Vector3(.16,.22,.12),metal)
	chest=finish()
	if d.modern:
		var device:Vector3=g.island.point(d.BASE[d.active]+d.MACHINES[d.active][0])-base
		begin()
		box(device+Vector3.UP*.18,Vector3(.88,.36,.78),stone)
		box(device+Vector3.UP*.385,Vector3(.94,.068,.84),metal)
		if d.active in ["mine","tide"]:
			for j in 8:
				var a:=TAU*j/8
				box(device+Vector3(.42*cos(a),1+.42*sin(a),0),Vector3(.116,.38,.16),metal,0,a)
			for j in 3:box(device+Vector3.UP,Vector3(.86,.071,.09),timber,0,j*PI/3.)
		elif d.active=="roost":
			for j in 2:box(device+Vector3.UP*.9,Vector3(.086,1.12,.11),timber,0,.53-j*1.06)
			box(device+Vector3.UP*.8,Vector3(.62,.23,.22),Color("d45359"))
		else:
			for j in 5:
				var loc:=device+Vector3(cos(j*1.257),0,sin(j*1.257))*.28
				box(loc+Vector3.UP*.659,Vector3(.19,.62,.19),Color("ffe2aa"),j*.42,.23)
				box(loc+Vector3.UP,Vector3(.097,.24,.14),metal,j*.5,.57)
		machine=finish()

func sync(g:G)->void:
	if machine:machine.visible=not g.depths.runs[g.depths.active].get("machine",false)
	if chest:chest.visible=not g.depths.runs[g.depths.active].found
	for id:String in entries:
		entries[id].visible=g.position.distance_squared_to(g.depths.doors[id])<33*33

# One silhouette per puzzle. Keep their static geometry in the masonry batch.
func reliquary(g:G)->void:
	var d:=g.depths
	var gallery:=d.galleries[d.active]
	var axis:=Vector3(gallery.side,0,0)
	var mouth:=Vector3(gallery.mouth.x,0,gallery.mouth.y)
	for signum:float in [-1.,1.]:
		var sill:=mouth+Vector3.BACK*signum*.92
		box(sill+Vector3.UP*.43,Vector3(.32,.86,.27),stone)
		box(sill+Vector3.UP*.94,Vector3(.36,.14,.34),metal)
		for slat in 4:
			box(sill+axis*(slat+.5)+Vector3.UP*(.33+.24*slat),Vector3(1,.17,.12),timber,0,.235*gallery.side)
			box(sill+axis*(slat+.5)+Vector3.UP*(.44+.24*slat),Vector3(.7,.05,.06),metal,0,.235*gallery.side)
	for idx in 3:
		var p:=g.island.point(gallery.origin+gallery.points[idx])-base
		box(p+Vector3.UP*.14,Vector3(.79,.28,.78),stone.darkened(.17))
		box(p+Vector3.UP*.31,Vector3(.83,.065,.824),metal)
		if idx==0:
			box(p+Vector3.UP*.78,Vector3(.41,.86,.73),timber)
			for side in [-.215,.215]:
				for rune in 4:
					box(p+Vector3(side,.64+.13*rune,0),Vector3(.026,.048,.42-.055*rune),metal)
			continue
		match d.active:
			"mine":
				for i in 4:
					var v:=p+Vector3(.21*cos(i*1.57),.48+.051*i,.21*sin(i*1.57))
					box(v,Vector3(.4,.42,.3),stone.lightened(.07*i),i*.58,.64)
				box(p+Vector3.UP*.85,Vector3(.76,.11,.08) if idx==1 else Vector3(.18,.85,.18),metal,.3,.28)
			"crypt":
				var tint:=Color("eac273") if idx==1 else Color("94e6ff")
				for bell in 4:
					var w:=.53-.079*bell
					box(p+Vector3.UP*(.51+.12*bell),Vector3(w,.11,w),tint,0)
				box(p+Vector3.UP*.41,Vector3(.13,.14,.13),metal)
				for ray in (10 if idx==1 else 6):
					var a:=ray*PI/5+PI*.5
					box(p+Vector3(cos(a)*.214,1.22+sin(a)*.214,0),Vector3(.21,.08,.08),tint,0,a)
			"amber":
				for i in 6:
					var a:=i*TAU/6.
					var v:=p+Vector3(.27*cos(a),.58,.27*sin(a))
					box(v,Vector3(.32,.42,.09),timber,-a+PI*.5)
				if idx==1:
					for j in 3:
						box(p+Vector3.UP*(.69+.14*j),Vector3(.51-.09*j,.21,.49-.1*j),metal,j*.44,.2)
			"roost":
				box(p+Vector3.UP,Vector3(.12,1.7,.12),timber)
				if idx==1:
					for j in 6:
						box(p+Vector3(.22,.6+.18*j,0),Vector3(.81-.09*j,.174,.071),Color("cc5658") if j!=2 else metal,.2*sin(j))
				else:
					box(p-axis*.26+Vector3.UP*1.6,Vector3(.87,.094,.1),metal)
					for j in [-1,1]:
						box(p-axis*.55+Vector3.UP*(1.6+.12*j),Vector3(.42,.093,.1),metal,0,gallery.side*j*.63)
			"tide":
				box(p+Vector3.UP*.69,Vector3(.33,.73,.32),timber)
				if idx==1:
					box(p+Vector3.UP*1.07,Vector3(.58,.14,.59),metal)
				else:
					for i in 8:
						var a:=i*TAU/8.
						box(p+Vector3(.36*cos(a),1.08+.36*sin(a),0),Vector3(.10,.30,.15),metal,0,a)
