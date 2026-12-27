extends "res://tests/promenade23.gd"
# The oracle tracks entire instances (including OFF-screen origins) and tests
# actual projected vertices against near. No new cells requested by this test.
var boxes:={}
var samples:={}
var misses:=0
var clipped:=0
var lines:FileAccess
var first:=true
var previous:={}
func shape(node:Node3D)->AABB:
	var key:=node.get_instance_id()
	if boxes.has(key):return boxes[key]
	var list:=node.find_children("*","MeshInstance3D",true,false)
	if node is MeshInstance3D:list.append(node)
	var box:=AABB()
	var probes:=PackedVector3Array()
	for child:MeshInstance3D in list:
		if not child.mesh:continue
		var b:=child.global_transform*child.get_aabb()
		box=box.merge(b) if box.has_volume() else b
		for i in child.mesh.get_surface_count():
			var points:PackedVector3Array=child.mesh.surface_get_arrays(i)[Mesh.ARRAY_VERTEX]
			var stride:=maxi(1,points.size()/320)
			var xf:=child.global_transform
			for j in range(0,points.size(),stride):probes.append(xf*points[j])
	boxes[key]=box
	samples[key]=probes
	return box

func track(id:String,node:Node3D,lod:int,inside:bool)->void:
	var s:=app.scene
	var eye:=s.camera
	var b:=shape(node)
	var cell:=g.island.chunk_at(Vector2(b.get_center().x,b.get_center().z))
	var frame:=root.get_visible_rect().size
	var span:=.5*eye.size*Vector2(frame.x/frame.y,1.)
	var m:=eye.to_local(b.get_center())
	var ext:=eye.basis
	var half:=b.size*.5
	var screen:=absf(m.x)-ext.x.abs().dot(half)<span.x and absf(m.y)-ext.y.abs().dot(half)<span.y
	var visible:=node.is_visible_in_tree()
	var why:="outside" if not screen else ("inside" if inside else ("draw" if visible else "missing"))
	if why=="missing":misses+=1
	var near:=0
	if screen and visible and -m.z-ext.z.abs().dot(half)<eye.near:
		var inv:=eye.global_transform.affine_inverse()
		for q:Vector3 in samples[node.get_instance_id()]:
			var p:=inv*q
			if absf(p.x)<span.x and absf(p.y)<span.y and -p.z<=eye.near:near+=1
		if near:
			clipped+=1
			why="near"
	if why!="outside" or previous.get(id,"outside")!=why:
		lines.store_csv_line(PackedStringArray([g.island.salt,frames,id,b.get_center(),b.size,g.position,eye.position,s.profile,cell,cell in s.pending,cell in s.chunks,lod,screen,visible,why,near,s.stream_usec]))
	previous[id]=why

func run()->void:
	var args:=OS.get_cmdline_user_args()
	lines=FileAccess.open(args[0]+".csv",FileAccess.WRITE)
	lines.store_line("seed,frame,id,centre,size,hero,camera,pose,cell,pending,ready,lod,intersects,visible,reason,vertices,stream_us")
	VDQuality.simulate_mobile=true
	if args.size()>1:
		directory=args[1]
		DirAccess.make_dir_recursive_absolute(directory)
	root.add_child(app)
	app.set_physics_process(false)
	app.settings.activate(3)
	app.settings.weather=1
	app.settings.style_mode=2
	for key in ["Парус","Весло","Рубеж"]:
		app.slot=Main.SaveSlot.new("user://rim25.json")
		g=Main.Journey.new(key,7,true)
		g.guide.configure(false)
		g.vitals.mode=0
		g.encounter.mode=0
		assert(g.origin.begin(g,"haven"))
		coast=g.island.land
		g.clock=.689
		app.settings.views[0]=Vector3(-42,26,16)
		app.start(g)
		var s:=app.scene
		for route in [0,1]:
			var start:Vector2=coast.CITY+Vector2(-5,.2) if not route else coast.doors.crypt
			var axis:=Vector2.RIGHT if not route else Vector2(-1,-.28).normalized()
			g.position=start
			g.island.stream_around(start)
			s.update_view(0.,false)
			for iteration in (1 if directory else (10 if key=="Парус" else 2)):
				for i in 64:
					var v:=float(i)/64
					var old:=g.position
					if i<46 or i>=54:
						var intent:=axis if i<28 else -axis
						for n in (1 if iteration%2 else 2):
							g.walk(intent.rotated(PI/4),.05)
					s.views[0]=Vector3(-145+360*v,26.+24.*sin(PI*v)*float(iteration%2),16.-8.*pow(sin(TAU*v),6)*float(iteration%2))
					s.update_view(.1,g.position!=old)
					if s.port:
						for id:String in s.port.kits:
							track("port/"+id,s.port.kits[id].outside,int(s.port.close_home!=id),s.port.active==id)
					for id in s.models:
						var n:=s.models[id]
						if n.has_meta("tree_render"):track(id,n,n.get_meta("tree_render")[3],false)
					if iteration==0 and key=="Парус" and directory:
						app.refresh_hud()
						await record()
					else:
						frames+=1
						await process_frame
				if iteration==0:print("ROUND ",key," ",start," ",g.position," missed ",misses," clipped ",clipped)
		if directory:break
		await process_frame
	lines.close()
	print("RIM frames ",frames," missed ",misses," near ",clipped," meshes ",boxes.size())
	app.free()
	quit()
