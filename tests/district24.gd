extends "res://tests/interiors23b.gd"
## Matched render lab, never used for progression claims. Transfers between
## cases are deliberate. Capture the slow entry separately from settled frames.
var sample_count:=36
var round_id:=0
func collect(label:String)->void:
	var rows:=[]
	var scene:=app.scene
	var first:=Time.get_ticks_usec()
	for i in sample_count+5:
		var t:=Time.get_ticks_usec()
		var camera:=Vector3(-36,44,12)
		if i>=sample_count/2:
			camera.x+=3*(i-sample_count/2)
		scene.views[0]=camera
		scene.views[1]=camera
		g.advance_time(.05,false)
		var sim:=Time.get_ticks_usec()
		scene.update_view(.05,false)
		var world:=Time.get_ticks_usec()
		app.refresh_hud()
		var ui:=Time.get_ticks_usec()
		await process_frame
		await RenderingServer.frame_post_draw
		var draw:=Time.get_ticks_usec()
		var geometry:=metric()
		var cast:=scene.residents.actors.size()+scene.residents.neighbours.size()
		rows.append([draw-t,sim-t,world-sim,ui-world,geometry[0],geometry[1],scene.chunks.size(),cast,scene.stream_usec])
	print("POINT ",JSON.stringify([label,round_id,rows,rss(),Performance.get_monitor(Performance.RENDER_VIDEO_MEM_USED),Time.get_ticks_usec()-first]))
func run()->void:
	var args:=OS.get_cmdline_user_args()
	if args:sample_count=int(args[0])
	VDQuality.simulate_mobile=true
	app.slot=Main.SaveSlot.new("user://district24.json")
	g=Main.Journey.new("Парус",7,true)
	root.add_child(app)
	app.set_physics_process(false)
	app.settings.activate(3)
	app.settings.style_mode=2
	app.settings.weather=1
	g.guide.configure(false)
	g.vitals.mode=0
	assert(g.origin.begin(g,"haven"))
	g.clock=.49
	app.start(g)
	for i in 8:await frame()
	var c:=g.island.land
	var points:={"square":c.CITY+Vector2(-4,1),"market":c.CITY+Vector2(12,1),"homes":c.CITY+Vector2(-10,22),"docks":c.CITY+Vector2(3,27),"west":c.WEST,"bridge":c.TURN,"gate":c.GATE,"forest":c.doors.crypt+Vector2(-7,1)}
	for cycle in (int(args[1]) if args.size()>1 else 1):
		round_id=cycle
		for place:String in Places:
			for floor_index in g.town.views[place].floors.size():
				var plan:Dictionary=g.town.walk.plans[place]
				g.clock=.49
				position_at(place,Vector2(0,plan.depth*.5+1.3))
				await frame(0)
				position_at(place,Places[place] if floor_index==0 else Vector2(plan.stairs.x,plan.stairs.back-.78),floor_index)
				assert(g.town.walk.room==place and g.town.walk.level==floor_index)
				await collect(place+str(floor_index+1))
		for p:String in points:
			g.clock=.03 if p in ["bridge","gate","forest"] else .49
			g.position=points[p]
			g.town.align(g.position)
			g.island.stream_around(g.position)
			await collect(p)
	print("District24 OK ",sample_count)
	app.free()
	quit()
