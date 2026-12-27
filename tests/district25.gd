extends "res://tests/interiors23b.gd"
# One Main instance. First and repeat passes follow identical camera paths.
# Report the entry and settling samples *as well as* the steady rotation.
const PREP:=6
var n:=32
var cycle:=0
var report:FileAccess
var only:PackedStringArray
var points:Dictionary
var doorway:=0
var measure_cpu:=false

# Linux corroboration only. Include raster workers under llvmpipe. A worker
# ending between samples loses its last slice, so this is not GPU timing.
func cpu_clock()->Dictionary:
	var values:={}
	for tid in DirAccess.get_directories_at("/proc/self/task"):
		var f:=FileAccess.open("/proc/self/task/"+tid+"/schedstat",FileAccess.READ)
		if f:values[tid]=f.get_line().get_slice(" ",0).to_int()
	return values

func cpu_delta(previous:Dictionary)->int:
	var current:=cpu_clock()
	if not current or not previous:return -1
	var total:=0
	for tid:String in current:
		if tid in previous:total+=maxi(0,current[tid]-previous[tid])
	return roundi(total*.001)


func sample(id:String,location:Callable,pose:=Vector3(-36,44,12))->void:
	if only and not id in only:return
	var s:=app.scene
	var totals:=0
	for k in n+PREP:
		var previous:=cpu_clock() if measure_cpu else {}
		var start:=Time.get_ticks_usec()
		var look:=pose
		if k>=PREP+n/2:look.x+=3*(k-PREP-n/2)
		s.views.fill(look)
		if k==0:location.call()
		if id!="talents":g.advance_time(.05,false)
		var sim:=Time.get_ticks_usec()
		if app.screen=="play":s.update_view(.05 if k else 0.,false)
		var world:=Time.get_ticks_usec()
		if app.screen=="play":app.refresh_hud()
		var ui:=Time.get_ticks_usec()
		await process_frame
		await RenderingServer.frame_post_draw
		var draw:=Time.get_ticks_usec()
		var ran:=cpu_delta(previous) if measure_cpu else -1
		var geo:=metric()
		var residents:=s.residents.actors.size()+s.residents.neighbours.size()
		var record:=PackedStringArray([
			id,cycle,k-PREP,draw-start,sim-start,world-sim,ui-world,
			s.stream_usec if id!="talents" else 0,s.npc_usec if id!="talents" else 0,
			geo[0],geo[1],geo[2],s.chunks.size(),residents,get_node_count(),rss(),
			OS.get_static_memory_usage(),Performance.get_monitor(Performance.RENDER_VIDEO_MEM_USED),
			Performance.get_monitor(Performance.RENDER_TEXTURE_MEM_USED),
			Performance.get_monitor(Performance.RENDER_BUFFER_MEM_USED),
			doorway if not k else 0,s.covered_quay,s.pending.size(),s.active_style()])
		if measure_cpu:record.append(str(ran))
		report.store_csv_line(record)
		totals+=draw-start
	report.flush()
	print("BENCH ",cycle," ",id," ",totals)
	if id=="talents":
		assert(app.ui.page=="talents")
		app.command("resume")
		assert(app.screen=="play")

func move_to(p:Vector2)->void:
	g.position=p
	g.town.align(p)
	g.island.stream_around(p)

func street(id:String)->void:
	g.clock=.03 if id in ["bridge","gate","forest"] else .49
	move_to(points[id])

func book()->void:
	app.command("break/open")
	app.command("hero/talents")

func enter(id:String,level:int)->void:
	var plan:Dictionary=g.town.walk.plans[id]
	position_at(id,Places[id] if level==0 else Vector2(plan.stairs.x,plan.stairs.back-.78),level)
	assert(g.town.walk.room==id and g.town.walk.level==level)

func run()->void:
	var args:=OS.get_cmdline_user_args()
	measure_cpu="cpu" in args
	report=FileAccess.open(args[0],FileAccess.WRITE)
	report.store_line("place,pass,sample,frame_us,sim_us,scene_us,hud_us,stream_us,npc_us,calls,triangles,objects,chunks,npcs,nodes,rss_kib,heap_bytes,gpu_bytes,texture_bytes,buffer_bytes,doorway_us,quay,pending,style"+(",cpu_us" if measure_cpu else ""))
	if args.size()>1:n=int(args[1])
	if args.size()>2 and not args[2] in ["legacy","cpu"]:only=args[2].split(",",false)
	# In a fresh test directory set the profile before Main._ready. The
	# diagnostic legacy path deliberately reproduces district24's scaling.
	var legacy:="legacy" in args
	VDQuality.simulate_mobile=true
	if not legacy:app.settings.activate(3)
	app.slot=Main.SaveSlot.new("user://district25.json")
	root.add_child(app)
	app.set_physics_process(false)
	app.settings.activate(3)
	app.settings.weather=1
	app.settings.style_mode=2
	app.settings.views.fill(Vector3(-36,44,12))
	assert(is_equal_approx(root.scaling_3d_scale,.76 if legacy else 1.), "Use a fresh data directory")
	assert(root.msaa_3d==Viewport.MSAA_DISABLED)
	var begin:=Time.get_ticks_usec()
	g=Main.Journey.new("Парус",7,true)
	g.guide.configure(false)
	g.vitals.mode=0
	g.encounter.mode=0
	assert(g.origin.begin(g,"haven"))
	g.clock=.49
	app.start(g)
	await process_frame
	await RenderingServer.frame_post_draw
	var drawn:=Time.get_ticks_usec()
	print("START25 ",drawn-begin," quality ",app.scene.detail_tier,
		" budget ",app.scene.preset," res ",root.size," readback ",root.get_texture().get_image().get_size(),
		" scale ",root.scaling_3d_scale," RSS ",rss()," ticks ",drawn)
	var c:=g.island.land
	points={"square":c.CITY+Vector2(-4,1),"market":c.CITY+Vector2(12,1),"homes":c.CITY+Vector2(-10,22),"docks":c.CITY+Vector2(3,27),"west":c.WEST,"bridge":c.TURN,"gate":c.GATE,"forest":c.doors.crypt+Vector2(-7,1)}
	for lap in 2:
		cycle=lap
		for place:String in Places:
			for level in g.town.views[place].floors.size():
				var label:=place+str(level+1)
				if only and not label in only:continue
				var plan:Dictionary=g.town.walk.plans[place]
				g.clock=.49
				var transition:=Time.get_ticks_usec()
				position_at(place,Vector2(0,plan.depth*.5+1.3))
				await frame(0)
				doorway=Time.get_ticks_usec()-transition
				await sample(label,enter.bind(place,level))
				doorway=0
		for p:String in points:
			await sample(p,street.bind(p))
		street("square")
		await frame(0)
		await sample("talents",book)
	report.close()
	app.free()
	await process_frame
	await process_frame
	print("DISTRICT25 OK ",n)
	quit()
