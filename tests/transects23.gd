extends SceneTree
## Fixed transects, endpoints moved only to dry land. Density uses no
## creature coordinates to choose the four paths. The species film is a
## separate controlled test. This test counts real loaded Wildlife nodes.
const Save:=preload("res://modules/core/save_slot.gd")
const J:=Save.Journey
const Wildlife:=preload("res://modules/world/wildlife.gd")
const Path:=preload("res://tests/path16.gd")
const F:=J.Ecology.Frontier
const BELTS:={
	"road":[Vector2(-64,0),Vector2(-116,0)],
	"lake":[Vector2(-78,25),Vector2(-128,25)],
	"wood":[Vector2(-134,68),Vector2(-202,68)],
	"high":[Vector2(-86,-150),Vector2(-149,-150)]}
var routes:=BELTS
var skips:={}
var slots:=0
var valid:=0
var totals:={}
var count:={}
var errors:=0
var lens:=Camera3D.new()
var near_peak:=0
var far_peak:=0

func skip(reason:String)->void:
	skips[reason]=1+skips.get(reason,0)

func audit(g:J)->void:
	var w:=g.island
	var places:=F.dens(w)
	var base:int=F.TERRITORIES.size()+F.TRAILS.size()+F.HAVENS.size()
	var occupied:Array[Vector2]=[]
	var expected:Array[Vector2]=[]
	for a in g.ecology.animals:
		if not a.regional:continue
		if a.kind in Wildlife.Tidelings.LOOK:expected.append(a.home)
		else:occupied.append(a.home)
	var kept:=0
	for k in places.size():
		var anchor:Vector2=places[k][1]
		var id:=base+k
		for i in 36:
			var p:=anchor+Vector2.RIGHT.rotated(w.sample(id,i,812)*TAU)*(.45+.16*i)
			if w.land.protected(p):
				skip("protected")
				continue
			if w.land.obstruction(p,.45):
				skip("wall")
				continue
			if w.ground(p)<.34:
				skip("shore")
				continue
			if w.land.region(p)!=w.land.region(anchor):
				skip("boundary")
				continue
			if w.land.road(p)<2.6:
				skip("road")
				continue
			var why:=""
			for row:Array in w.land.deposits(w,w.chunk_at(p)):
				if p.distance_squared_to(row[0])<1.3:why="resource"
			for q:Vector2 in occupied:
				if not why and p.distance_squared_to(q)<2.25:why="occupied"
			if why:
				skip(why)
				continue
			occupied.append(p)
			if not p in expected:errors+=1
			kept+=1
			break
	slots+=places.size()
	valid+=kept
	if kept!=expected.size():errors+=1

func dry(g:J,p:Vector2)->Vector2:
	for i in 12000:
		var q:Vector2=(p+Vector2.RIGHT.rotated(i*2.39996)*sqrt(i)*.45).snapped(Vector2(.5,.5))
		if g.island.clear_at(q,.61) and not g.site.blocked(q,.61):return q
	return Vector2.INF

func run_belt(g:J,name_id:String,day:float,wild:Wildlife)->void:
	g.clock=day
	var from:=dry(g,routes[name_id][0])
	var to:=dry(g,routes[name_id][1])
	g.position=from
	g.town.align(from)
	g.island.stream_around(from)
	var targets:=Path.route(g,to)
	if not targets and name_id in ["east","west","north","south"]:
		targets=Path.route(g,to,80,true)
		if targets and targets[-1].distance_to(to)>38.:targets.clear()
	# On seed 7 a nearly 30 m wide mountain lake cuts the search strip
	# in both generators. Plan via the northern bank, then walk both legs.
	if not targets and name_id=="high":
		var bank:=dry(g,Vector2(-112,-172))
		var first_leg:=Path.route(g,bank)
		g.position=bank
		var second_leg:=Path.route(g,to)
		g.position=from
		if first_leg and second_leg:targets=first_leg+second_leg
	if not targets:
		print("NO_ROUTE ",g.island.key," ",name_id)
		errors+=1
		return
	var observed:={}
	var resources:={}
	var projected:={}
	var first_frame:=-1.
	var species:={}
	var length:=0.
	var due:=0.
	var threats:=0
	var first:=-1.
	var elapsed:=0.
	var max_alive:=0
	var hidden:=0
	var local:=0
	for target:Vector2 in targets:
		for i in 760:
			if g.position.distance_to(target)<.05:break
			var previous:=g.position
			var dt:=minf(.05,g.position.distance_to(target)/3.7)
			g.walk(g.position.direction_to(target).rotated(PI/4),dt)
			g.advance_time(dt,true)
			length+=g.position.distance_to(previous)
			elapsed+=dt
			if g.position.distance_to(previous)<.00001:break
			if length<due:continue
			due=length+1.4
			wild.sync(g.ecology,g.position,.2)
			var focus:=g.island.point(g.position)+Vector3.UP*.55
			lens.position=focus+Vector3(12,14,12)
			lens.look_at(focus)
			lens.force_update_transform()
			max_alive=maxi(max_alive,wild.actors.size())
			near_peak=maxi(near_peak,g.ecology.near_count)
			far_peak=maxi(far_peak,g.ecology.far_count)
			if max_alive>Wildlife.CAPS[wild.level]:errors+=1
			for a in g.ecology.animals:
				if a.pos.distance_to(g.position)>10. or a.retired or a.absent:continue
				local+=1
				if not wild.actors.has(a.id) or not wild.actors[a.id].is_visible_in_tree():
					hidden+=1
					continue
				var actor:Node3D=wild.actors[a.id]
				if lens.is_position_in_frustum(actor.global_position+Vector3.UP*.38):
					projected[a.home]=true
					if first_frame<0:first_frame=elapsed
				if a.home in observed:continue
				if first<0:first=elapsed
				observed[a.home]=true
				if g.ecology.hostile(a,a.pos+Vector2.RIGHT,2):threats+=1
				species[a.kind]=1+species.get(a.kind,0)
				if g.ecology.hostile(a,a.pos,0):errors+=1
			for id:String in g.island.nearby(g.position,10.):
				if g.island.objects[id].at.distance_to(g.position)<=10.:resources[id]=true
		if g.position.distance_to(target)>.15:
			print("BLOCKED ",g.island.key," ",name_id," ",g.position," to ",target)
			errors+=1
			return
	if g.island.version>=7 and name_id in ["east","west","north","south"] and (not projected or length<90.):errors+=1
	var key:="%d-%s"%[g.island.version,"day" if day==.42 else "night"]
	var sum:Array=totals.get(key,[0.,0,0,0,0,0,0,0])
	sum[0]+=length
	sum[1]+=observed.size()
	sum[2]+=threats
	sum[3]+=resources.size()
	sum[4]+=hidden
	sum[5]+=local
	sum[6]=maxi(max_alive,sum[6])
	sum[7]+=projected.size()
	totals[key]=sum
	for code:String in species:
		var tag:=key+"-"+code
		count[tag]=count.get(tag,0)+species[code]
	print("WALK ",g.island.key," ",key," ",name_id," ",snappedf(length,.1),"m first=",snappedf(first,.01)," lens=",projected.size()," first_frame=",snappedf(first_frame,.01)," ",species)

func _initialize()->void:
	run.call_deferred()

func run()->void:
	var screen:=SubViewport.new()
	screen.size=Vector2i(640,360)
	root.add_child(screen)
	screen.add_child(lens)
	lens.projection=Camera3D.PROJECTION_ORTHOGONAL
	lens.far=68.
	lens.size=10.5
	for phrase:String in ["0","7","Полдень"]:
		for version in [5,6,7]:
			for day:float in [.42,.855]:
				var g:=J.new(phrase,version,true)
				g.guide.configure(false)
				g.vitals.mode=0
				g.encounter.mode=2
				g.ecology.open_frontier()
				if version==6 and day==.42:audit(g)
				var wild:=Wildlife.new()
				root.add_child(wild)
				for key:String in BELTS:
					run_belt(g,key,day,wild)
					await process_frame
				wild.free()
	screen.free()
	print("PEAK AI ",near_peak,"/",far_peak)
	for key:String in totals:
		if totals[key][7]<=0 or totals[key][7]>totals[key][1]:errors+=1
	print("TRANSECTS ",totals)
	print("SPECIES ",count)
	print("CANDIDATES ",valid,"/",slots," ",skips," errors ",errors)
	quit(0 if not errors else 2)
