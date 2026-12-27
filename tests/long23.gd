extends "res://tests/soak17.gd"
## Connected client stress benchmark, with controlled transfers between
## hot spots, no combat grants. World seconds by default, add "wall"
## to keep a wall clock. For comparable results use an isolated profile.
var extended:=false
var graph_visits:=0
var seconds:=0.
var loops:=0
var accepted:=0
var trades:=0
var first_paid:=false
var seen:={}
var failed:=""
var frame_times:Array[float]=[]
var peak_rss:=0
var peak_actors:=0
var peak_npcs:=0
var peak_resources:=0
var cpu_ms:=0
var ticks:=0
var trips:Array[String]=[]

func report()->void:
	sample()
	if FileAccess.file_exists("/proc/self/status"):
		var status:=FileAccess.get_file_as_string("/proc/self/status")
		if not status:
			var file:=FileAccess.open("/proc/self/status",FileAccess.READ)
			for i in 55:
				var entry:=file.get_line()
				if entry.begins_with("VmHWM:"):peak_rss=maxi(peak_rss,entry.to_int())
		else:
			for entry:String in status.split("\n"):
				if entry.begins_with("VmHWM:"):peak_rss=maxi(peak_rss,entry.to_int())
	var times:=frame_times.duplicate()
	times.sort()
	print("PLAY23 ",JSON.stringify({"world":seconds,"graphs":graph_visits,"loops":loops,"dialogs":visits,"sales":trades,"accepted":accepted,
		"paid":first_paid,"depths":seen,"saves":saves,"panels":panels,"max_wildlife":peak_actors,"max_people":peak_npcs,
		"max_resources":peak_resources,"peak_kib":peak_rss,"frames":times.size(),"frame_ms50":times[times.size()>>1] if times else 0,
		"frame_ms95":times[floori(.95*(times.size()-1))] if times else 0,"frame_ms_max":times.back() if times else 0,
		"mean_update_ms":cpu_ms*.001/maxi(1,ticks),"error":failed}))
	frame_times.clear()

func transfer(p:Vector2)->void:
	var g:=app.game
	g.position=p
	g.town.align(p)
	g.island.stream_around(p)
	if not g.island.clear_at(p,g.RADIUS):failed="occupied "+str(p)

func visitor(house:String,local:Vector2)->void:
	var g:=app.game
	var p:Vector3=g.town.transforms[house]*Vector3(local.x,0,local.y)
	transfer(g.town.center+Vector2(p.x,p.z))
	app.scene.update_view(0,false)
	app.refresh_hud()
	if not g.contracts.neighbor(g):failed="missing "+house
	else:
		visits+=1
		app.command("nearby")
		if app.screen!="orders":failed="missing dialogue "+house

func at_phase(phase:int)->void:
	var g:=app.game
	var coast:=g.island.land
	match phase:
		0:
			if extended and loops>0:
				app.settings.activate((loops+3)%4)
				app.show_world(g)
				app.resume()
			transfer(g.town.center+Vector2(-30,0))
		1:
			visitor("guild",Vector2(-2.54,0))
			var id:="registry" if not first_paid else "dispatch"
			if g.contracts.state(id)==0:
				app.command("contract/view/"+id)
				app.command("contract/accept/"+id)
				accepted+=int(g.contracts.state(id)==1)
			app.resume()
		2:
			visitor("guild",Vector2(.84,-.25))
			if not first_paid:
				app.command("contract/view/registry")
				app.command("contract/deliver/registry")
				first_paid=g.contracts.state("registry")==2
				if not first_paid:failed="no pay"
			app.resume()
		3:
			visitor("warehouse",Vector2(0,1.94))
			app.command("counter")
			if app.screen!="shop":failed="no market"
			if not g.market.trade(g,"wood",true,1):
				trades+=1
				if not g.market.trade(g,"wood",false,1):trades+=1
			app.resume()
		4,7:
			app.command("pack" if phase==4 else "break/open")
			if app.screen=="play":failed="panel"
			panels+=1
			if extended and phase==7:
				app.command("hero/tracks")
				var paths:=g.skills.rpg.SOURCES.keys()
				for n in 2:
					app.command("tree_for/"+str(paths[(loops*2+n)%paths.size()]))
					if not is_instance_valid(app.ui.graph) or app.ui.graph.ids.size()!=40:failed="graph"
					graph_visits+=1
			app.resume()
			if extended and phase==4:
				app.book("craft","fiber")
				panels+=1
				app.resume()
			if phase==4:transfer(coast.streets[0])
		5:transfer(coast.streets[2])
		6:transfer(coast.streets[-1])
		8:
			var key:=trips[loops%trips.size()]
			var p:Vector2=coast.doors[key]
			transfer(p)
			if not g.depths.interact_now(g,key):
				if "doors" in g.depths:
					failed="portal "+key
					return
				# Only for the old two-door test harness.
				g.depths.attach(g,key,g.depths.BASE[key])
			seen[key]=1+seen.get(key,0)
			app.start(g)
		9:
			if not g.depths.active:
				failed="lost instance"
				return
			g.position=g.depths.BASE[g.depths.active]
			if not g.depths.interact_now(g,"exit"):
				failed="exit"
				return
			app.start(g)
			if app.slot.write(g)!=OK:
				failed="save"
				return
			var check:=app.slot.read_game()
			if not check or app.slot.recovered or not check.position.is_equal_approx(g.position):failed="read"
			else:saves+=1
			loops+=1
			transfer(coast.CITY+Vector2(13,0))

func target(phase:int,elapsed:float)->Vector2:
	var g:=app.game
	var c:=g.island.land
	var out:=int(elapsed/5.)%2==0
	match phase:
		0:return c.CITY+Vector2(-5 if out else -30,0)
		4:return c.streets[1 if out else 0]
		5:return c.streets[3 if out else 2]
		6,7:return c.spurs[1] if out else c.streets[-1]
		8:
			if g.depths.active:return g.depths.BASE[g.depths.active]+Vector2(1.3 if out else -1.3,0)
		9:return c.CITY+Vector2(5 if out else 13,0)
	return g.position

func run()->void:
	var args:=OS.get_cmdline_user_args()
	var duration:=float(args[0]) if args else 1800.
	extended="candidate" in args
	var wall:bool="wall" in args
	VDQuality.simulate_mobile=true
	app.slot=Main.SaveSlot.new("user://long23.json")
	root.add_child(app)
	app.set_physics_process(false)
	app.settings.activate(3 if "ultra" in args else 1)
	app.settings.style_mode=2
	app.settings.cap=30
	if "profile25" in args:app.apply_settings()
	var g:=Main.Journey.new("Парус",7 if extended else 6,true)
	g.guide.configure(false)
	g.vitals.mode=0
	g.encounter.mode=1
	if not g.origin.begin(g,"haven"):
		quit(2)
		return
	for door:String in g.island.land.doors:
		if door in g.depths.runs:trips.append(door)
	app.start(g)
	var width:=minf(12.,duration/10.)
	var previous:=-1
	var deadline:=0.
	var last:=Time.get_ticks_usec()
	start=Time.get_ticks_msec()
	print("LONG23 ",args," ",trips," ",ProjectSettings.get_setting("application/config/version"))
	while (Time.get_ticks_msec()-start<duration*1000. if wall else seconds+.0001<duration) and not failed:
		await process_frame
		var now:=Time.get_ticks_usec()
		var dt_ms:=(now-last)*.001
		last=now
		if extended and wall:Engine.max_fps=15
		frame_times.append(dt_ms)
		var phase:=floori((seconds+.0001)/width)%10
		if phase!=previous:
			at_phase(phase)
			if failed:break
			previous=phase
		var target_at:=target(phase,fposmod(seconds,width))
		var from:=g.position
		var frame:=clampf(dt_ms*.001,.001,1. if "lab" in args else .1) if wall else minf(1.,duration-seconds)
		var left:=frame
		while left>.00001:
			var slice:=minf(.2,left)
			for i in ceili(slice/.05):
				var diff:=target_at-g.position
				if diff.length()<.05:break
				g.walk(diff.normalized().rotated(PI/4),minf(minf(slice,.05),diff.length()/3.7))
			g.advance_time(slice,target_at!=from)
			left-=slice
		seconds+=frame
		travelled+=g.position.distance_to(from)
		app.scene.update_view(minf(.1,frame),from!=g.position)
		if app.screen=="play":app.refresh_hud()
		ticks+=1
		cpu_ms+=Time.get_ticks_usec()-now
		peak_cells=maxi(peak_cells,g.island.distant.size())
		peak_resources=maxi(peak_resources,g.island.objects.size())
		peak_actors=maxi(peak_actors,app.scene.wildlife.actors.size())
		peak_npcs=maxi(peak_npcs,app.scene.residents.actors.size()+app.scene.residents.neighbours.size())
		if seconds>=deadline:
			report()
			deadline=seconds+60.
	report()
	print("LONG_END world=",seconds," wall=",(Time.get_ticks_msec()-start)*.001," issues=",failed)
	app.free()
	await create_timer(.2).timeout
	quit(0 if not failed and (wall or saves>0) else 2)
