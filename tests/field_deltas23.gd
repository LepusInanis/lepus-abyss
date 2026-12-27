extends SceneTree
const Log25:=preload("res://tests/trace25.gd")
# Isolated differential fixtures. No save or progression evidence.
const J:=preload("res://modules/game/journey.gd")
const F:=J.Fields
const UI:=preload("res://modules/ui/logistics.gd")
var g:=J.new("Парус",7,true)
var r:=g.skills.rpg
var e:=g.ecology
var w:=g.island
var high:=Vector2.INF
var shore:=Vector2.INF
var forest:=Vector2.INF
var slope:=Vector2.INF

func locate()->void:
	var garden:=J.Garden.new()
	garden.perks={"field_terrace":1}
	for i in 2000:
		var p:=Vector2(-550+i%45,-290+floori(i/45.))
		if w.ground(p)>3 and w.biome(p)=="Горы" and w.sample(int(p.x),int(p.y),2898)<.25:high=p
		if not slope.is_finite() and garden.soil(w,g.site,p):
			garden.perks={}
			if not garden.soil(w,g.site,p):slope=p
			garden.perks={"field_terrace":1}
		if high.is_finite() and slope.is_finite():break
	for i in 2000:
		var p:=Vector2(i%45-22,floori(i/45.)-22)
		if w.biome(p)=="Лес":forest=p
		if w.ground(p)>.2 and w.ground(p)<.55 and w.sample(int(p.x),int(p.y),2899)<1./3.:
			for j in 8:
				if w.ground(p+Vector2.RIGHT.rotated(j*TAU/8)*6.)<0:shore=p
		if shore.is_finite() and forest.is_finite():break
	print("Field terrain · ",high," ",slope," ",forest," ",shore)
	assert(high.is_finite() and slope.is_finite() and forest.is_finite() and shore.is_finite())

func grow(k:String)->float:
	var bed:=J.Garden.new()
	bed.perks=r.ranks
	if k=="terrace":return float(bed.soil(w,g.site,slope))
	for q:Vector2 in [Vector2.ZERO,Vector2.ONE,Vector2.RIGHT,Vector2.RIGHT*2]:
		bed.till(q,2)
	var plot:=bed.plots[0]
	var crop:="radish"
	if k in ["storage","pollinate","mulchbed","nursery"]:plot.water=.85
	if k in ["germ","shells","switch","stubble","bundles"]:crop="wheat"
	if k in ["canes","cuttings","graft","seedbank"]:crop="berry"
	plot.traits.last="wheat" if k=="loose" else "berry"
	if k=="rotation":plot.traits.last="wheat"
	if k=="seedbank":
		bed.seeds.berry=0
		bed.seeds.wheat=6
		bed.plant(0,crop)
		return 6-bed.seeds.wheat
	bed.plant(1,"berry")
	bed.plant(2,"wheat")
	bed.plots[1].growth=1.
	bed.plots[2].growth=1. if k=="bundles" else .7
	assert(bed.plant(0,crop))
	if k in ["mulchbed","nursery","switch","loose","graft"]:return plot.growth
	if k in ["canes","hedge","shade","germ","shells"]:
		if k=="canes":plot.growth=.72
		if k=="shells":plot.water=.12
		return bed.speed(plot,0.)*100
	if k in ["channels","drain"]:
		bed.water(0)
		bed.network(0)
		return bed.plots[1 if k=="channels" else 3].water
	if k in ["hothouse","summer","furrows"]:
		bed.forecast_mode={"hothouse":3,"summer":1,"furrows":2}[k]
		bed.advance(3.,.5,w)
		return plot.growth if k=="hothouse" else plot.water
	if k=="compost":bed.water(0)
	if k in ["compost","stubble"]:plot.water=.1
	plot.growth=1.
	var bag:={}
	assert(bed.harvest(0,bag))
	match k:
		"stubble","compost":return plot.water
		"rotation":return plot.traits.vigor
		"bundles":return bag.wheat
		_:return bed.seeds[crop]

func strike(k:String)->float:
	var item:="wood"
	if k in ["bud","knots"]:item="ash"
	if k in ["grip","gravel","frost"]:item="ore"
	if k=="picktip":item="copper_ore"
	if k in ["glow","crystal"]:item="moonstone"
	if k in ["faces","point","quarry","chips","salts","panning"]:item="stone"
	var point:=shore if k in ["salts","panning"] else high
	var style:=.5 if k in ["grip","chips"] else .9
	var kind:="tree" if item in ["wood","ash"] else "rock"
	w.objects["fixture"]={"resource":item,"kind":kind,"at":point,"style":style}
	g.position=point
	g.work.clear()
	if k in ["backcut","faces","point","saw"]:g.work.fixture=15
	g.clock=.05 if k=="glow" else .42
	g.garden.forecast_mode={"rain":2,"frost":3}.get(k,1)
	if k in ["bud","picktip","glow","faces","point","backcut"]:return F.swing_bonus(g,"fixture")
	if k in ["grip","frost","waste","saw"]:return F.demand(g,"fixture")
	if k in ["rain","quarry"]:return F.recovery(g,"fixture")
	if k=="whet":
		g.workshop.tools.axe={"grade":0,"left":35}
		g.hand="axe"
		g.uses=0
		while w.sample(g.uses+1,1,153)>.15:g.uses+=1
		g.tool_use("axe")
		return g.workshop.tools.axe.left
	g.site.parts.clear()
	g.site.add("fire",point+Vector2.LEFT,0)
	g.site.parts[0].lit=true
	g.site.parts[0].fuel=1.
	var items:={"quartz":1,"resin":1}
	F.extras(g,"fixture",items)
	if k=="charcoal":return g.site.parts[0].fuel
	var resource:String={"wool":"feather","knife":"fiber","drip":"resin","resin":"resin","knots":"wood","grubs":"bait","gravel":"stone","crystal":"quartz","chips":"quartz","salts":"shell","panning":"copper_ore"}[k]
	return items.get(resource,0)

func book()->float:
	g.discover("ibex","seen",high)
	var screen:=UI.new()
	root.add_child(screen)
	screen.chart(g)
	screen.atlas_view.species="ibex"
	screen.field_notes=true
	screen.chart_key()
	var value:=0.
	for entry in screen.map_side.get_children():
		if entry is RichTextLabel and "Добыча" in entry.text:value=1.
	screen.queue_free()
	return value

func watch(k:String)->float:
	if k=="wool":return strike(k)
	g.position=shore if k=="dam" else high
	if k=="bestiary":return book()
	e.ticks=1200
	e.nightfall=true
	var book_log:=F.new()
	book_log.last_position=g.position+Vector2.DOWN*40.
	book_log.last_tick=900
	var a:=e.animals[0]
	a.kind={"bankwatch":"crane","pinion":"gale","spore":"elder","reeds":"heron","claw":"lynx","lichen":"borer"}.get(k,"rabbit")
	a.variant="white" if k=="pattern" else "common"
	a.elite=k=="shake"
	a.pos=forest if k=="shadows" else shore
	a.state="hunt" if k=="predation" else "idle"
	if k in ["bankwatch","pinion","spore","pattern","shadows"]:return F.sight(g,a)
	if k in ["lull","claw","lichen","reeds"]:
		book_log.last_tick=1198
		return book_log.awareness(a,r.ranks,e,8.)
	if k=="campnote":
		book_log.last_position=g.position+Vector2.LEFT*27.
		return float(book_log.eligible(g,a.kind))
	if k=="winterfur":
		book_log.species_ticks["ibex"]=1100
		return float(book_log.warmth(g))
	if k=="ring":return F.first(g,g.line.HABITATS.keys()[0],"study")
	if k=="lee":
		g.garden.forecast_mode=2
		return F.first(g,"rabbit","seen")
	g.clock=.02 if k=="tidebook" else .26
	g.vitals.stamina=10.
	var practice:int=g.skills.xp.explore
	var score:int=r.tracks.get("nature",0)
	if k=="signs":
		e.animals[2].pos=g.position+Vector2.LEFT
		g.regions.sightings.clear()
	book_log.study(g,a,true)
	if k=="rut":return g.vitals.stamina
	if k=="guide":return g.skills.xp.explore-practice
	if k=="signs":return g.regions.sightings.size()
	return r.tracks.get("nature",0)-score

# Expected increments at the fixture seed and stated crop conditions.
# Ratios compare growth directly to an untreated plot at equal moisture.
const INCREMENTS:={
	"bankwatch":3,"dam":4,"lee":4,"wool":1,"reeds":-1,"signs":1,
	"shadows":2,"paws":3,"claw":-1.2,"lichen":-.8,"winterfur":1,"lull":-1,
	"pinion":3,"hoof":4,"pattern":5,"predation":5,"rut":6,"bestiary":1,
	"spore":3,"shake":8,"ring":6,"tidebook":4,"campnote":1,"guide":3,
	"bud":2,"knife":1,"drip":1,"saw":-.14,"rain":-.12,"resin":1,
	"whet":1,"backcut":2,"knots":1,"grubs":1,"waste":-.12,"charcoal":12,
	"picktip":2,"gravel":1,"faces":2,"quarry":-.12,"frost":-.2,"crystal":1,
	"chips":1,"salts":1,"grip":-.16,"point":1,"glow":3,"panning":1,
	"mulchbed":.08,"pollinate":1,"nursery":.20,"stubble":.20,"compost":.20,
	"switch":.12,"loose":.16,"graft":.11,"rotation":1,"storage":2,"cuttings":2,
	"bundles":1,"seedbank":4,"furrows":3.*.015*.7,"summer":3.*.009*.2,
	"channels":.6,"drain":.6,"terrace":1
}
const RATIOS:={"shade":.65/.37,"hedge":1.1,"canes":1.2,"shells":.20/.12,"germ":.70/.37,"hothouse":1.24}

func run()->void:
	locate()
	e.perks=r.ranks
	var counts:={}
	var missing:=[]
	for id:String in F.NODES:
		var name_id:=id.trim_prefix("field_")
		var track:String=F.NODES[id].track
		var measure:Callable={"nature":watch,"gather":strike,"farmer":grow}[track]
		r.ranks.erase(id)
		var a:float=measure.call(name_id)
		r.ranks[id]=1
		var b:float=measure.call(name_id)
		r.ranks.erase(id)
		var restored:float=measure.call(name_id)
		var expected:float=a*RATIOS[name_id] if name_id in RATIOS else a+INCREMENTS[name_id]
		if not id in r.TREE or not is_equal_approx(a,restored) or is_equal_approx(a,b) or not is_equal_approx(expected,b):
			printerr("Invalid delta ",id," ",a," -> ",b," -> ",restored," expected ",expected)
			missing.append(id)
		else:
			Log25.put(id,a,b)
			counts[track]=counts.get(track,0)+1
			print(id," ",a," -> ",b)
	print("FieldDeltas23 ",counts," missing ",missing)
	await process_frame
	quit(0 if missing.is_empty() and counts=={"nature":24,"gather":24,"farmer":24} else 2)

func _initialize()->void:
	run.call_deferred()
