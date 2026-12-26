extends RefCounted
## Peaceful game from the haven start. Commands call the production
## controller and the same transactions as the buttons. No item, money,
## position, phase, reputation or world-clock grants.
const Save:=preload("res://modules/core/save_slot.gd")
const Journey:=Save.Journey
const Paths:=preload("res://tests/path16.gd")
const Work:=preload("res://tests/production_steps.gd")
const APPROACH:={"smith":Vector2(.62,1.96),"herbalist":Vector2(0,.26),"tailor":Vector2(0,1.75),"pilot":Vector2(0,1.65),"host":Vector2(0,2.3),"seller":Vector2(0,1.94),
	"joiner":Vector2(-.46,.12),"warden":Vector2(.84,-.25),"notice":Vector2(-2.54,0)}
var slot:=Save.new("user://cases23.json")
var g:=Journey.new("Парус",6,true)
var travel:=0.
var customer:=""
var failures:=0
var live:=false
var elapsed:=0.
var next_sky:=0.
func step(dt:float,moving:bool)->void:
	if live and elapsed>=next_sky:
		g.update_temperature(0)
		next_sky=elapsed+1.
	g.advance_time(dt,moving)
	if live:
		elapsed+=dt
		g.encounter.advance(dt,g.ecology,g.site,g.position,g.vitals,g.inventory)
		if g.vitals.health<=0 and not failures:check(false,"death "+g.vitals.cause)

func check(ok:bool,reason:String)->void:
	if not ok:
		printerr("Cases23 · ",reason," at ",g.position)
		failures+=1

func walk(to:Vector2)->void:
	if failures:return
	for i in 2000:
		if g.position.distance_to(to)<.048:return
		if failures:return
		if live and g.vitals.water<74:g.drink()
		var previous:=g.position
		var dt:=0.
		for j in 4:
			var diff:=to-g.position
			if diff.length()<.04:break
			var step:=minf(.05,diff.length()/3.7)
			g.walk(diff.normalized().rotated(PI/4),step)
			dt+=step
		step(dt,true)
		travel+=g.position.distance_to(previous)
		if g.position.distance_to(previous)<.0001:break
	check(false,"blocked to "+str(to))

func route(to:Vector2)->void:
	if failures:return
	for point in Paths.route(g,to):walk(point)
	walk(to)

func station(house:String,at:Vector2)->Vector2:
	var point:Vector3=g.town.transforms[house]*Vector3(at.x,0,at.y)
	return g.town.center+Vector2(point.x,point.z)

func stoop(house:String,offset:float)->Vector2:
	return station(house,Vector2(0,g.town.walk.plans[house].depth*.5+offset))

func leave()->void:
	var house:=g.town.walk.room
	if not house:return
	if house=="guild":walk(station("guild",Vector2.ZERO))
	walk(stoop(house,-.68))
	walk(stoop(house,2.25))

func speak(who:String)->void:
	if failures:return
	var house:String=g.contracts.ROOMS[who]
	if g.town.walk.room!=house:
		leave()
		route(stoop(house,2.25))
		walk(stoop(house,-.68))
	if house=="guild":walk(station("guild",Vector2.ZERO))
	walk(station(house,APPROACH[who]))
	check(g.contracts.talk(g,who),"talk "+who)
	customer=who

func act(op:String,id:String)->void:
	if failures:return
	var message:=g.contracts.act(g,op,id,customer)
	check(not message,op+" "+id+" · "+message)

func reload_world()->void:
	if failures:return
	var copy:=slot.decode_text(slot.serialize(g))
	check(copy!=null,"save rejected")
	if copy:
		check(copy.contracts.rows==g.contracts.rows and copy.contracts.batch==g.contracts.batch and is_equal_approx(copy.contracts.supply_in,g.contracts.supply_in) and copy.contracts.tracking==g.contracts.tracking,"contract state changed")
		g=copy

func bench()->void:
	if failures:return
	var fitted:=false
	if live:
		for i in 60:
			if g.vitals.stamina>80:break
			step(.2,false)
	var reasons:={}

	for k in 64:
		var at:=g.position+Vector2.DOWN.rotated(TAU*k/64.)*1.72
		if absf(at.y)<1.15:continue
		var why:=g.construct("bench",at,0)
		reasons[why]=1
		if not why:
			fitted=true
			break
	check(fitted,"flat site "+str(reasons)+" "+str(g.vitals.encode())+" "+str(g.inventory))
	if failures:return
	check(not Work.craft(g,"wood_handle"),"handle")
	check(not g.contracts.ready(g,"rigging"),"two parts needed")
	reload_world()
	check(not Work.craft(g,"board"),"board")
	print("Workshop ",g.contracts.rows.rigging)
	check(g.contracts.ready(g,"rigging"),"workmanship")

func play(defend:=false)->void:
	g.guide.configure(false)
	g.vitals.mode=1 if live else 0
	g.encounter.mode=2 if live else (1 if defend else 0)
	check(g.origin.begin(g,"haven"),"start")
	check(not g.market.purse and not g.cargo.cells,"empty start")
	speak("notice")
	var posted:=g.contracts.visible_orders("notice",g)
	for key:String in (["survey","tide_clear"] if defend else ["trail","survey","tide_clear","mine_clear"]):check(not key in posted,"ineligible "+key)
	act("accept","registry")
	speak("warden")
	act("deliver","registry")
	speak("notice")
	act("accept","survey")
	act("far","lantern")
	speak("joiner")
	act("accept","rigging")
	speak("pilot")
	act("accept","letter")
	speak("host")
	act("deliver","letter")
	speak("seller")
	check(not g.market.trade(g,"wood",true,4),"buy wood")
	check(not g.market.trade(g,"stone",true,1),"buy stone")
	leave()
	var coast:=g.island.land
	route(coast.WEST)
	reload_world()
	walk(coast.TURN)
	walk(coast.JUNCTION)
	for i in 3:walk(coast.streets[i])
	inspect_now()
	inspect_now()
	check(g.contracts.ready(g,"lantern"),"inspection")
	check(g.contracts.target(g,"survey").get("radius",0.)==20.,"search envelope")
	for i in range(3,5):walk(coast.streets[i])
	walk(coast.spurs[1])
	walk(coast.RUIN)
	inspect_now()
	check(g.contracts.ready(g,"survey"),"ring")
	walk(coast.spurs[1])
	for i in range(4,-1,-1):
		walk(coast.streets[i])
		if i==3:bench()
	walk(coast.JUNCTION)
	walk(coast.TURN)
	walk(coast.WEST)
	if not failures:
		var old:=g.contracts.offer("dispatch")
		var edition:=g.contracts.batch
		# Let the next hidden shipment happen at its own saved deadline.
		for i in 470:
			if g.contracts.batch!=edition:break
			step(1.,false)
		check(g.contracts.offer("dispatch")!=old,"hidden rotation")
		reload_world()
		if live:print("Field24 arrival ",elapsed," · ",g.vitals.encode()," · ",g.skills.rpg.experience)
		for key:String in ["rigging","survey","lantern"]:check(g.contracts.ready(g,key),"lost objective "+key)
		var bad:Dictionary=JSON.parse_string(slot.serialize(g))
		bad.contracts.orders.rigging.samples.erase("board")
		check(slot.decode_text(JSON.stringify(bad))==null,"invalid completion accepted")
		var before:=g.market.purse
		speak("warden")
		act("deliver","survey")
		act("deliver","lantern")
		speak("joiner")
		act("deliver","rigging")
		reload_world()
		var earned:=g.market.purse-before
		check(earned==72+g.contracts.offer("rigging")[5],"payout")
		check(not g.contracts.act(g,"deliver","rigging","joiner").is_empty(),"duplicate")
		print("Cases23 · ",roundi(travel)," m · ",earned," coins in 3 payouts · rotations ",g.contracts.batch)

const Terrain:=preload("res://modules/world/landscape.gd")

func inspect_now()->void:
	var id:=g.contracts.field_near(g)
	var job:=g.contracts.field_case(g,id)
	var terrain:=Terrain.new(g.island,Terrain.Kit.new())
	var zone:=Node3D.new()
	terrain.landmarks(zone,g.island.chunk_at(g.contracts.site(g,id).at))
	check(zone.get_child_count()>0,"field landmark")
	terrain.update_glass(g.contracts)
	if id=="lantern":
		var dim:MeshInstance3D=terrain.posts[g.contracts.rows[id].far].get_ref()
		check(dim.material_override.albedo_color==Color("4b5864"),"unresolved glass")
	if id=="survey" and not job.stage:
		var v:Vector2=g.island.land.RUIN-g.island.land.GATE
		check(job.actions[job.solution]=="%d на запад, %d на север"%[-int(v.x),-int(v.y)],"survey measures")
	check(not g.contracts.inspect_field(g,id,job.stage+1,job.solution),"stale field step")
	check(not g.contracts.inspect_field(g,id,job.stage,(job.solution+1)%3).ok,"wrong diagnosis")
	check(g.contracts.inspect_field(g,id,job.stage,job.solution).ok,"survey operation")
	check(not g.contracts.inspect_field(g,id,job.stage,job.solution),"inspection replay")
	terrain.update_glass(g.contracts)
	if id=="lantern":
		var lit:MeshInstance3D=terrain.posts[g.contracts.rows[id].far].get_ref()
		check(lit.material_override.albedo_color==Color("ffe07b"),"fixed glass")
	zone.free()
	terrain.update_glass(g.contracts)
