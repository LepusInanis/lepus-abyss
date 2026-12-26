extends RefCounted
## A volatile minute of *play* time. Opening Settings freezes the window.
## No polling the renderer or touching the filesystem on each frame. Quantiles
## are calculated only for an explicit export. Values in gaps are microseconds.
const LIMIT:=60
const MAX_EVENTS:=160
var buckets:Array[Dictionary]=[]
var events:Array[Array]=[]
var previous:=0
var where:=""
var serial:=-1
var next_context:=0
var last_memory:={}

static func stats(gaps:PackedInt32Array)->Dictionary:
	if gaps.is_empty():return {"frames":0}
	var x:=gaps.duplicate()
	x.sort()
	var n:=x.size()
	var total:=0
	var worst:=0
	var slow:=ceili(n*.01)
	var over:=[0,0,0]
	for i in n:
		var us:=x[i]
		total+=us
		if i>=n-slow:worst+=us
		if us>33000:over[0]+=1
		if us>50000:over[1]+=1
		if us>100000:over[2]+=1
	return {"frames":n,"p50_ms":x[ceili(.5*n)-1]*.001,"p95_ms":x[ceili(.95*n)-1]*.001,
		"p99_ms":x[ceili(.99*n)-1]*.001,"max_ms":x[-1]*.001,"over_33":over[0],"over_50":over[1],
		"over_100":over[2],"fps":n*1e6/maxi(1,total),"low_1pct_fps":slow*1e6/maxi(1,worst)}

func mark(tag:String,value:Variant,ms:int=-1)->void:
	if events.size()>=MAX_EVENTS:events.pop_front()
	events.append([Time.get_ticks_msec() if ms<0 else ms,tag,value])

func add(now:int,gap:int,context:Dictionary)->void:
	if context or not buckets:
		if buckets.size()>=LIMIT:buckets.pop_front()
		buckets.append({"ms":now,"scene":context,"gaps":PackedInt32Array(),"stream_max_us":0,"scene_max_us":0,"npc_max_us":0})
	if gap>0:buckets.back().gaps.append(mini(gap,2147483647))

func sample(app:Node,mem:Dictionary)->void:
	if not app.game or app.screen not in ["play","visit","fish","place","working"] or not is_instance_valid(app.scene):
		previous=0
		return
	var s:Node=app.scene
	var g:RefCounted=app.game
	var now:=Time.get_ticks_usec()
	var ms:=now/1000
	var gap:=now-previous if previous else 0
	previous=now
	var w:RefCounted=g.town.walk
	var floor_id:int=w.level
	var place:String=g.depths.active if g.depths.active else w.room
	var changed:=where!=place or serial!=floor_id
	if changed:
		mark("crossing",[where,serial,place,floor_id],ms)
		where=place
		serial=floor_id
	var context:={}
	if changed or ms>=next_context or buckets.is_empty():
		next_context=ms+1000
		var m:=int(Performance.get_monitor(Performance.RENDER_VIDEO_MEM_USED))
		var calls:=int(Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME))
		var p:Vector3=s.profile
		context={"seed_salt":g.island.salt,"region":g.island.land.region(g.position),"place":where,"floor":floor_id,
			"xy":[g.position.x,g.position.y],"camera":[p.x,p.y,p.z],"time":g.clock,"style":s.active_style(),
			"selected":app.settings.LEVELS[app.settings.selected_quality()],"applied":app.settings.LEVELS[s.detail_tier],
			"scale":app.get_viewport().scaling_3d_scale,"safe":app.settings.safe_target,"sun_shadows":s.sun.shadow_enabled,
			"chunks":s.chunks.size(),"waiting":s.pending.size(),"trees_masked":s.masked.size(),"scene_models":s.models.size(),
			"loaded":s.loaded_cells,"retired":s.retired_cells,"lod":s.tree_changes,"wild":s.wildlife.actors.size(),
			"npc":s.residents.actors.size()+s.residents.neighbours.size(),"nodes":app.get_tree().get_node_count(),
			"rss_kib":mem.get("rss_kib"),"static_bytes":OS.get_static_memory_usage(),"vram_bytes":m if m else null,
			"draw_calls":calls if calls else null,"primitives":Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME) if calls else null}
	add(ms,gap,context)
	var row:Dictionary=buckets.back()
	row.stream_max_us=maxi(row.stream_max_us,s.stream_usec)
	row.scene_max_us=maxi(row.scene_max_us,s.update_usec)
	row.npc_max_us=maxi(row.npc_max_us,s.npc_usec)
	if gap>=100000 and gap>row.get("worst",0):
		row.worst=gap
		row.worst_ms=ms

func report()->Dictionary:
	var all:=PackedInt32Array()
	var samples:=[]
	var tags:=[]
	for row:Dictionary in buckets:
		all.append_array(row.gaps)
		var brief:=row.duplicate()
		brief.erase("gaps")
		brief.merge(stats(row.gaps))
		samples.append(brief)
	for event:Array in events:
		if not buckets or event[0]>=buckets.front().ms-1000:tags.append(event.duplicate(true))
	return {"build":ProjectSettings.get_setting("application/config/version"),"format":1,
		"metric":"process intervals, menus excluded, 1% low from slowest mean. null = unavailable",
		"gpu_time_ms":null,"driver_shader_ms":null,"summary":stats(all),"timeline":samples,"events":tags}
