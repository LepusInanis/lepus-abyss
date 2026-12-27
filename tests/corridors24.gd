extends SceneTree
## A13. Fixed survey independent of fauna. No teleportation, grants, or
## creature placement on the six walks. Sample the live simulation, not
## visibility in the renderer. Combat and hunger are separate scenarios.
const Slot:=preload("res://modules/core/save_slot.gd")
const J:=Slot.Journey
const E:=J.Ecology
const SEEDS:=["0","7","Полдень"]
const R:=10.
var errors:=0
var peak:=0
var fresh:=INF
var walking:=0.
var distances:={}
var species:={}
var trees:=0
var stone:=0
var ore:=0
var cities:={}
var nights:={}
var phases:={}
var habitats:={}
var heading:=Vector4.ZERO
var rollovers:=0
var max_error:=0.
var value_path:=""

func check(ok:bool,what:String)->bool:
	if not ok:
		push_error(what)
		errors+=1
	return ok

# JSON decimal conversion can change the fractional simulation remainder.
# Compare every key and every entry, retaining the largest numeric difference.
func same(a:Variant,b:Variant,field:String)->bool:
	if a==b:return true
	if (a is float or a is int) and (b is float or b is int):
		var difference:=absf(float(a)-float(b))
		if difference>max_error:
			max_error=difference
			value_path=field
		if difference<=.000001:return true
	elif a is Dictionary and b is Dictionary and a.size()==b.size() and b.has_all(a.keys()):
		for k in a:
			if not same(a[k],b[k],field+"/"+str(k)):return false
		return true
	elif a is Array and b is Array and a.size()==b.size():
		for i in a.size():
			if not same(a[i],b[i],field+"/"+str(i)):return false
		return true
	print("A13 mismatch ",field," ",str(a).left(90)," / ",str(b).left(90))
	return false

func sample(g:J,stats:Dictionary,dt:float)->void:
	var e:=g.ecology
	var biome:=g.island.biome(g.position)
	var old:=e.range_center
	e.advance(dt,g.clock,g.position,g.site)
	if not e.expanded:return
	if old!=e.range_center:
		check(e.territories.size()==50 and e.animals.size()==e.range_start+50,"range pool")
		for id:int in e.territories:
			var a:=e.animals[id]
			if a.retired:continue
			if stats.tiles.get(id)==e.territories[id]:continue
			stats.tiles[id]=e.territories[id]
			var d:=g.position.distance_to(a.home)
			if old!=E.RangeSites.UNSET:
				fresh=minf(fresh,d)
				check(d>22.,"new territory beside observer")
			check(not g.island.land.protected(a.home),"protected harbour")
			if a.elite:stats.elites[a.home]=true
	var close:=0
	for a in e.animals:
		if a.retired or a.absent or a.pos.distance_squared_to(g.position)>R*R:continue
		close+=1
		if not stats.seen.has(a.home):
			stats.seen[a.home]=a.kind
			species[a.kind]=1+species.get(a.kind,0)
			habitats[biome]=1+habitats.get(biome,0)
		if a.elite or a.variant in ["albino","unique"]:stats.rare[a.home]=true
		if e.hostile(a,g.position,2):stats.threats[a.home]=true
		if e.hostile(a,g.position,1):stats.alarmed[a.home]=true
		check(not e.hostile(a,g.position,0),"peaceful mode")
	peak=maxi(peak,close)
	for id:String in g.island.nearby(g.position,R):
		var item:Dictionary=g.island.objects[id]
		if id in stats.resources or not item.has("resource") or g.position.distance_to(item.at)>R:continue
		stats.resources[id]=true
		if g.island.land.region(item.at) not in [4,5]:continue
		match item.resource:
			"wood","ash":trees+=1
			"stone":stone+=1
			"ore","copper_ore","moonstone":ore+=1
	phases[biome]=true

func leg(g:J,point:Vector2,stats:Dictionary)->bool:
	var dt:=0.
	for i in 1800:
		var step:=point-g.position
		if step.length()<.045:
			if dt>0:sample(g,stats,dt)
			return true
		var prev:=g.position
		var slice:=minf(.05,step.length()/3.7)
		g.walk(step.normalized().rotated(PI/4),slice)
		var metres:=g.position.distance_to(prev)
		if metres<.00001:break
		stats.m+=metres
		var delta:=g.position-prev
		heading+=Vector4(maxf(delta.x,0),maxf(-delta.x,0),maxf(delta.y,0),maxf(-delta.y,0))
		var biome:=g.island.biome(g.position)
		distances[biome]=distances.get(biome,0.)+metres
		dt+=slice
		if dt>=.19999:
			sample(g,stats,dt)
			dt=0.
	return check(false,"blocked "+str([g.island.key,g.position,point]))

func corridor(phrase:String,dark:bool)->void:
	var g:=J.new(phrase,7,true)
	var c:=g.island.land
	cities[c.CITY]=true
	g.guide.configure(false)
	if not check(g.origin.begin(g,"haven"),"haven"):return
	# Hold the same exposure throughout each walk, including both branches.
	g.clock=.865 if dark else .445
	g.encounter.mode=2
	g.ecology.aggression=2
	var stats:={"m":0.,"seen":{},"threats":{},"alarmed":{},"rare":{},"elites":{},"tiles":{},"resources":{}}
	var path:Array[Vector2]=[c.CITY+Vector2(-13,0),c.WEST,c.TURN,c.JUNCTION]
	path.append_array(c.streets)
	path.append_array([c.doors.roost,c.doors.crypt,c.doors.amber,c.doors.crypt])
	for p in path:
		if not leg(g,p,stats):return
		if p==c.WEST:
			check(g.position.x> -50 and g.ecology.expanded,"west coordinate gate")
		if p==c.doors.roost:
			var restored:=Slot.new().decode_text(Slot.serialize(g))
			if not check(restored!=null,"save at mountain"):return
			check(same(g.ecology.encode(),restored.ecology.encode(),"wildlife"),"population after return")
			g=restored
			g.ecology.aggression=g.encounter.mode
			rollovers+=1
	check(g.ecology.nightfall==dark and not stats.seen.is_empty() and not stats.threats.is_empty(),"day/night sightings")
	walking+=stats.m
	var label:="night" if dark else "day"
	nights[label]=nights.get(label,0)+stats.seen.size()
	print("A13 ",phrase," ",label," port ",c.CITY," distance ",snappedf(stats.m,.1)," m within 10m ",stats.seen.size()," hostile ",stats.threats.size()," alarm ",stats.alarmed.size()," rare seen ",stats.rare.size()," elite territories ",stats.elites.size()," deposits ",stats.resources.size())

# Independent turnover fixture. Isolate real combat resolution against a
# resident of a reusable slot, then load a distant sector, save and return.
# Freeze animal locomotion during the hit check. No loot is injected.
func casualty()->void:
	var g:=J.new("Полдень",7,true)
	g.guide.configure(false)
	g.encounter.mode=1
	var e:=g.ecology
	var c:=g.encounter
	var home:=Vector2(-572,-287)
	g.island.stream_around(home)
	e.advance(0.,.42,home,g.site)
	var source:E.Creature
	for a in e.animals:
		if a.retired or a.kind!="marmot" or a.id<e.range_start:continue
		for i in 12:
			var probe:=a.home+Vector2.RIGHT.rotated(i*TAU/12)*.76
			if not g.island.clear_at(probe,.5):continue
			if c.select(e,g.site,probe,probe.direction_to(a.home),1.16)!=a.id:continue
			source=a
			g.position=probe
			break
		if source:break
	if not check(source!=null,"no eligible den"):return
	var id:=source.id
	var here:=g.position
	g.island.stream_around(here)
	g.town.align(here)
	e.advance(0.,.42,here,g.site)
	if not check(e.animals[id]==source,"marmot moved during setup"):return
	for i in 5:
		if not check(not c.strike(e,g.site,here,g.vitals,here.direction_to(source.home),true),"strike failed"):return
		c.advance(1.7,e,g.site,here,g.vitals,g.inventory)
		if source.absent>0:break
	if not check(source.absent>0 and c.loot.serial==1 and c.loot.can_cut("1"),"missing carcass"):return
	var stamp:=c.loot.encode()
	var edge:Vector2=g.island.land.doors.roost
	g.position=edge
	g.town.align(edge)
	g.island.stream_around(edge)
	e.advance(.2,.42,edge,g.site)
	check(e.animals[id]!=source and not e.recoveries.is_empty(),"sector eviction")
	var copy:=Slot.new().decode_text(Slot.serialize(g))
	if not check(copy!=null,"save while unloaded"):return
	copy.position=here
	copy.town.align(here)
	copy.island.stream_around(here)
	copy.ecology.advance(.2,.42,here,copy.site)
	var absent:=copy.ecology.animals[id]
	check(absent.home==source.home and absent.absent>143.,"lost cooldown")
	check(same(copy.encounter.loot.encode(),stamp,"loot"),"changed loot")
	var why:=copy.encounter.strike(copy.ecology,copy.site,here,copy.vitals,here.direction_to(source.home))
	check(why!="" and copy.encounter.loot.serial==1,"repeat kill while absent")
	print("A13 reload · ",source.kind," #",id," · ",absent.absent," s · carcasses ",copy.encounter.loot.sources.size())

func _initialize()->void:
	for phrase:String in SEEDS:
		for dark:bool in [false,true]:corridor(phrase,dark)
	casualty()
	check(cities.size()==3 and rollovers==6,"coverage")
	check(phases.has_all(["Луг","Лес","Горы"]),"biomes")
	check(peak<=8 and fresh>22. and fresh<INF,"local density")
	check(stone>ore and ore>0 and trees>0,"uplands")
	print("A13 ",snappedf(walking,.1)," m ",distances," reloaded ",rollovers," observed ",nights," peak ",peak," new territory min ",snappedf(fresh,.1)," m")
	print("A13 headings E/W/S/N ",heading," first contacts ",habitats)
	print("A13 max restored difference %.18f in "%max_error,value_path)
	print("A13 species ",species," mountain wood/stone/ore ",[trees,stone,ore]," errors ",errors)
	quit(2 if errors else 0)
