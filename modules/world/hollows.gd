extends Node3D
## Static stonework is one opaque vertex-colour batch. No additional
## shadow maps, per-torch lights, transparency or streamed outdoor cells.
const G:=preload("res://modules/game/journey.gd")
var tool:SurfaceTool
var seed_shape:=RandomNumberGenerator.new()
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
		for key:String in d.DOORS:
			begin()
			metal=Color("f9b352") if key=="mine" else Color("81dbd4")
			arch(Vector3.ZERO,key=="mine")
			var node:=finish()
			node.position=g.island.point(d.DOORS[key])+Vector3(0,0,-.96)
			entries[key]=node
		return
	var mine:=d.active=="mine"
	seed_shape.seed=8923
	base=g.island.point(d.BASE[d.active])
	if not mine:
		metal=Color("89e6d9")
		stone=Color("3f5368")
		timber=Color("827785")
	var cells:Dictionary=d.floor_cells[d.active]
	begin()
	for id:Vector2i in cells:
		var p:=Vector3(id.x+.5,0,id.y+.5)
		var surface:=stone.lightened(seed_shape.randf_range(.04,.16))
		box(p-Vector3.UP*.09,Vector3(1,.18,1),surface)
		if mine and id.y==-1 and id.x in range(1,11):
			box(p+Vector3(.0,.02,.5),Vector3(.15,.05,1.35),timber)
			for z in [.11,.89]:
				box(p+Vector3(0,.07,z),Vector3(1,.065,.08),Color("c8aa88"))
		if not mine and (id.x==-1 or id.x==0) and id.y<0:
			box(p,Vector3(.99,.03,.99),Color("473757"))
			box(p+Vector3(.41*signf(p.x),.014,0),Vector3(.045,.02,1),metal)
		for n:Vector2i in [Vector2i.UP,Vector2i.DOWN,Vector2i.LEFT,Vector2i.RIGHT]:
			if id+n in cells:continue
			var axis:=Vector3(n.x,0,n.y)
			var center:=p+axis*.78
			var angle:=0.0 if n.y else PI/2
			var layers:=seed_shape.randi_range(3,5) if mine else 4
			for i in layers:
				var jitter:=seed_shape.randf_range(-.11,.11) if mine else 0.
				box(center+Vector3.UP*(.18+.32*i)+axis*jitter,Vector3(.995,.31,.55),stone.darkened(seed_shape.randf()*.26),angle+jitter)
			if (id.x*3+id.y*5)%7==0:
				# Seat the post inside the cap. Their two top faces used
				# to coincide at y=1.82 across the whole visible inset.
				box(center+Vector3.UP*.80,Vector3(.43,1.80,.67),timber,angle)
				box(center+Vector3.UP*1.75,Vector3(.57,.14,.78),metal,angle)
				for j in 3:
					box(center-axis*.45+Vector3.UP*(.35+j*.15),Vector3(.18,.54,.22),metal.lightened(.09*j),angle,.4*j)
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

func sync(g:G)->void:
	if chest:chest.visible=not g.depths.runs[g.depths.active].found
	for id:String in entries:
		entries[id].visible=g.position.distance_squared_to(g.depths.DOORS[id])<33*33
