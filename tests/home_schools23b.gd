extends SceneTree
const Log25:=preload("res://tests/trace25.gd")
# Isolated delta tests. Never count fixture ranks, stock or placement as progression.
const J:=preload("res://modules/game/journey.gd")
const Schools:=preload("res://modules/game/home_schools.gd")
const Yard:=J.Yard
var g:=J.new("Парус",7,true)
var r:=g.skills.rpg
var v:=g.vitals
var m:=g.market
var seen:={}
var errors:=0

func diff(id:String,fn:Callable,delta:=0.)->void:
	assert(Schools.NODES.has(id))
	r.ranks.erase(id)
	var before:=float(fn.call())
	r.ranks[id]=1
	var after:=float(fn.call())
	r.ranks.erase(id)
	if is_equal_approx(before,after) or (delta and not is_equal_approx(after-before,delta)):
		printerr("No effect ",id," ",before," -> ",after," expected ",delta)
		errors+=1
	else:
		seen[id]=true
		Log25.put(id,before,after)

func compare_sales()->void:
	diff("commission",func():return g.contracts.merit(g,10).x,1)
	diff("patron",func():return g.contracts.merit(g,10).y,1)
	diff("sponsor",func():return g.contracts.merit(g,30).z,4)
	r.reputation("npc/smith",3)
	r.reputation("npc/joiner",3)
	diff("forge_contract",func():return Yard.repair_fee(g,"forge",1,15),-1)
	diff("joiner_contract",func():return Yard.repair_fee(g,"bench",1,15),-1)
	g.clock=.27
	r.ranks.bargain=1
	r.reputation("harbour",12)
	for pair:Array in [["spice_route","supper"],["port_cloth","shirt"],["tool_agent","axe"],["guild_bond","axe2"],["fletcher","longbow"],["horse_trade","steel"],["quartz_trade","quartz"]]:
		diff(pair[0],func():return m.price(g,pair[1],not pair[0] in ["horse_trade","quartz_trade"]))
	for pair:Array in [["hold","board"],["ferryman","bait"],["glassworks","flask"],["prime_licence","elixir.tide.prime"],["hospital","elixir.moon"],["larder","stew"],["convoy","ingot"]]:
		diff(pair[0],func():return m.order_extra(pair[1],6))
	diff("broker",func():
		var test:=preload("res://modules/game/market.gd").new()
		test.setup("Север")
		test.perks=r.ranks
		var amount:=0
		for i in 50:
			test.advance(400.)
			amount+=test.stalls.pilot.items.rod2
		return amount)
	diff("letter_credit",func():
		m.stalls.smith.funds=10
		m.advance(500.)
		return m.stalls.smith.funds,55)
	g.inventory.sword=1
	g.cargo.sync(g.inventory,g.workshop.tools)
	g.encounter.durability.sword=1
	diff("scrap_trade",func():return m.price(g,"sword",false),2)
	g.encounter.durability.sword=J.Cargo.limit_of("sword")
	diff("surveyor",func():return m.price(g,"sword",false),4)
	g.encounter.temper.sword=96
	diff("antique",func():return m.price(g,"sword",false),8)
	for id:String in r.TREE:
		if r.TREE[id].track=="merchant":r.ranks[id]=1
	for key:String in m.goods:assert(m.price(g,key,true)>m.price(g,key,false),key)
	r.ranks.clear()

func dressing(key:String)->float:
	g.inventory.wrap=1
	v.stamina=10
	v.health=34
	v.fatigue=35
	v.treatment=0
	assert(not g.bandage())
	return v.get(key)

func wind(key:String)->float:
	g.clock=.1
	v.health=12
	v.stamina=20
	v.fatigue=23
	r.ranks.wind=1
	r.cooldown=0
	assert(g.second_wind())
	return r.cooldown if key=="cooldown" else v.fatigue

func walk(frost:bool,wet:bool,field:String)->float:
	g.cargo.worn={"cloak":"armor.cloak","feet":"boots","back":"bag.field"}
	v.stamina=70
	v.mode=1
	v.food=90
	v.temperature=-12 if frost else 22
	v.soaking=wet
	v.warm=false
	v.protected=false
	v.heat=0
	v.wet=0
	g.meals=2
	g.apply_stats()
	v.outfit(g.cargo.worn,22)
	v.advance(1.,true)
	return v.get(field)

func traveler()->void:
	g.guide.configure(false)
	g.apply_stats()
	g.position=Vector2.ZERO
	diff("field_medic",func():return dressing("health"),4)
	diff("trail_wrap",func():return dressing("fatigue"),-5)
	g.depths.active="mine"
	diff("below",func():return dressing("stamina"),12)
	g.depths.active=""
	diff("second_watch",func():return wind("cooldown"),-12)
	diff("deep_draw",func():return wind("fatigue"),-6)
	g.encounter.mode=2
	for key:String in ["poultice","cross_step","brace_again"]:
		r.cooldown=0
		g.encounter.cooldown=2
		g.encounter.guard_wait=.2
		v.treatment=0
		v.health=20
		v.stamina=35
		g.inventory.berry=1
		var prior:float=v.health if key=="poultice" else (g.encounter.cooldown if key=="cross_step" else g.encounter.guard_wait)
		assert(g.techniques.reason(g,key))
		r.ranks[key]=1
		assert(not g.techniques.invoke(g,key))
		assert(g.techniques.reason(g,key) and r.cooldown>0)
		if key=="poultice":assert(v.health==36 and not g.inventory.berry)
		elif key=="cross_step":assert(v.stamina==23 and not g.encounter.cooldown)
		else:assert(v.stamina==27 and not g.encounter.guard_wait)
		Log25.put(key,prior,v.health if key=="poultice" else (g.encounter.cooldown if key=="cross_step" else g.encounter.guard_wait),"ОЗ" if key=="poultice" else "Ожидание, с")
		seen[key]=true
	diff("damp_cloak",func():return walk(false,true,"wet"))
	diff("provisions",func():return walk(false,false,"food"))
	diff("dry_trail",func():return walk(false,false,"stamina"))
	diff("cold_stride",func():return walk(true,false,"stamina"))
	diff("pack_lace",func():return walk(false,false,"load_factor"))
	diff("canteen",func():
		v.heat=.65
		g.flask_effects()
		return v.heat,-.18)
	diff("salt_tab",func():
		v.heat=.45
		v.stamina=12
		g.flask_effects()
		return v.stamina,10)
	diff("dry_hearth",func():
		v.warm=true
		v.wet=.7
		Yard.rest(g,false)
		return v.wet,-.4)
	diff("rain_rest",func():
		v.protected=true
		v.fatigue=38
		Yard.rest(g,false)
		return v.fatigue,-10)

func outdoors()->void:
	g.cargo.worn={"head":"armor.helm","chest":"armor.mail"}
	g.position=Vector2.ZERO
	g.clock=.5
	diff("sun_hat",func():
		g.update_temperature(1)
		return v.temperature)
	g.clock=0
	diff("quilt",func():
		g.update_temperature(3)
		return v.temperature,3)
	# Search by ground rather than depending on a particular generated coast.
	var wet:=false
	var hill:=Vector2.INF
	for x in range(-250,250,3):
		for z in range(-250,250,3):
			var p:=Vector2(x,z)
			var h:=g.island.ground(p)
			if not wet and h>.05 and g.island.ground(p+Vector2.RIGHT*2.6)<0:
				g.position=p
				diff("cold_spring",func():
					v.heat=.35
					assert(g.drink())
					return v.heat,-.1)
				wet=true
			if hill==Vector2.INF and h>3 and g.island.clear_at(p,.8) and g.island.clear_at(p+Vector2(.2,0),.8):hill=p
			if wet and hill!=Vector2.INF:break
		if wet and hill!=Vector2.INF:break
	assert(wet and hill!=Vector2.INF)
	diff("pass",func():
		g.position=hill
		g.walk(Vector2.RIGHT.rotated(PI/4),.05)
		return hill.distance_to(g.position))

func yard()->void:
	g.position=Vector2.ZERO
	for key:String in ["base","bench","roof","post","forge","furnace","fire","chest","lab"]:g.site.add(key,Vector2.ZERO,0)
	var fire:Dictionary=g.site.parts[6]
	fire.lit=true
	fire.fuel=100
	g.site.add("press",Vector2(3.4,0),0)
	diff("watermill",func():return Yard.grade(g,"bench"),2)
	g.site.parts[-1].at=Vector2(1.7,1.3)
	for key:String in ["ladder","measure","reach_arm"]:diff(key,func():return g.build_range())
	diff("kiln",func():return g.build_cost("forge").stone,-1)
	diff("stone_sink",func():return g.build_cost("lab").wood,-1)
	diff("shelter_cot",func():return g.rest_duration(true),-1)
	diff("vise_base",func():return g.station_allowance("bench",true),3)
	diff("guild_shop",func():return g.station_allowance("forge",false),4)
	diff("roofline",func():return g.make_order("board",false,false).precision,8)
	diff("skylight",func():return g.make_order("brew_edge",false,false).skill,.06)
	diff("camp_doctor",func():return dressing("treatment"),-8)
	for pair:Array in [["smokehood","fire"],["stockyard","bench"],["airshaft","forge"],["double_flue","furnace"]]:
		diff(pair[0],func():return Yard.labor(g,pair[1],"heat"))
	diff("sleeping_bag",func():
		v.health=40
		Yard.rest(g,true)
		return v.health,12)
	diff("eaves",func():
		v.fatigue=22
		v.wet=0
		Yard.rest(g,false)
		return v.fatigue,-9)
	g.clock=.02
	for key:String in ["flue","bank_fire"]:
		diff(key,func():
			fire.fuel=50
			g.advance_time(.8,false)
			return fire.fuel)
	for key:String in ["watch_fire","hearthstone"]:
		diff(key,func():
			v.exertion=0
			v.warm=true
			v.stamina=12
			g.advance_time(.5,false)
			return v.stamina)
	g.site.add("wall",Vector2.RIGHT,0)
	g.site.add("fence",Vector2.LEFT,0)
	for pair:Array in [["paving","floor"],["railway","fence"],["stiles","window"],["hinge","door"],["corner","base"]]:
		diff(pair[0],func():return g.effort_at(pair[1],Vector2.ZERO))

func _initialize()->void:
	g.apply_stats()
	compare_sales()
	traveler()
	outdoors()
	yard()
	print("HomeSchools23b · deltas ",seen.size()," failures ",errors)
	assert(not errors and seen.size()==Schools.NODES.size())
	quit()
