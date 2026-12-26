extends "res://tests/promenade23.gd"
# Four continuous paths. Same input batches, seed and clock on the two builds.
# Only the beginning of each shot is staged. Walking respects game collisions.
const Paths:=preload("res://tests/path16.gd")
var track:=""
var counts:={}
var absent:=0
var turns:=0
func inspect_frame()->void:
	var s:=app.scene
	var present:={}
	for id:String in s.models:
		var obj:Node3D=s.models[id]
		if not obj.has_meta("tree_render"):continue
		var m:=obj.get_child(0) as MeshInstance3D
		var mid:=m.to_global(m.get_aabb().get_center())
		if s.camera.is_position_in_frustum(mid):
			present[id]=true
			counts[id]=1+counts.get(id,0)
			if not m.is_visible_in_tree():absent+=1
	turns=maxi(turns,present.size())
func run()->void:
	var args:=OS.get_cmdline_user_args()
	track=args[0]
	if args.size()>1 and args[1]!="-" and DisplayServer.get_name()!="headless":
		directory=args[1]
		DirAccess.make_dir_recursive_absolute(directory)
	VDQuality.simulate_mobile=true
	app.slot=Main.SaveSlot.new("user://lens24.json")
	g=Main.Journey.new("Парус",7,true)
	coast=g.island.land
	g.guide.configure(false)
	g.vitals.mode=0
	g.encounter.mode=0
	assert(g.origin.begin(g,"haven"))
	g.clock=.49 if track in ["day","gate","house"] else .06
	var path:=PackedVector2Array()
	match track:
		"gate","port":
			var point:Vector2=coast.WEST if track=="port" else coast.GATE
			g.position=point-Vector2(12,0)
			path.append(point+Vector2(7,0))
			path.append(point-Vector2(6,0))
		"house":
			var t:Transform3D=g.town.transforms.guild
			for offset:Vector3 in [Vector3(0,0,9),Vector3(0,0,1.4),Vector3(0,0,10)]:
				var p:=t*offset
				path.append(coast.CITY+Vector2(p.x,p.z))
			g.position=path[0]
		_:
			g.position=coast.doors.crypt
			g.island.stream_around(g.position)
			for i in 12:
				var q:=g.position+Vector2(-20,i-6)
				if g.island.clear_at(q,.64):
					path=Paths.route(g,q)
					if path:break
			assert(path)
	g.town.align(g.position)
	g.island.stream_around(g.position)
	root.add_child(app)
	app.set_physics_process(false)
	app.settings.activate(3)
	app.settings.weather=1
	app.settings.style_mode=2
	app.settings.views[0]=Vector3(-42,37,13.4)
	app.start(g)
	for i in 8:
		app.scene.update_view(.1,false)
		await process_frame
	var initial:=g.position
	var metres:=0.
	var j:=0
	for i in 146:
		var u:=float(i)/145.
		var old:=g.position
		var v:=Vector3(-42+360*u,37+10*sin(TAU*u),11.+4.8*cos(TAU*u))
		if track=="house":v=Vector3(-73,50,12.5)
		app.scene.views[0]=v
		for n in 2:
			if j==path.size() or i in range(34,54):break
			var to:=path[j]-g.position
			if to.length()<.05:
				j+=1
				continue
			g.walk(to.normalized().rotated(PI/4),minf(.046,to.length()/3.7))
		metres+=old.distance_to(g.position)
		g.advance_time(.1,g.position!=old)
		app.scene.update_view(.1,g.position!=old)
		app.refresh_hud()
		inspect_frame()
		await record()
		if i%30==0:print("LENS ",i," ",g.position," ",app.scene.profile," ",app.scene.chunks.size())
	print("TAKE ",track," · ",frames," · ",initial," to ",g.position," · ",metres," m · seen ",counts.size()," peak ",turns," hidden ",absent," loaded ",app.scene.loaded_cells," changes ",app.scene.tree_changes)
	app.free()
	quit(0 if metres>10 and not absent else 2)
