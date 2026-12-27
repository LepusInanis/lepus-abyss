extends "res://tests/depths21.gd"
## Focused receipt tests. Fixtures place the player at the correct room,
## station and encounter. They supply raw ingredients or a maul, but never
## contracts, discovery flags, progress, reputation, loot, money or receipts.
## clear_room() from depths21 uses actual strikes under temporary protection.
const TALK:={"notice":Vector2(-2.54,0),"warden":Vector2(.84,-.25),
	"herbalist":Vector2(.34,-.5),"host":Vector2(0,2.3)}
var complete:=0
var writes:=0
var rejections:=0

func locate(p:Vector2)->void:
	g.position=p
	g.island.stream_around(p)
	g.town.align(p)

func consult(who:String)->void:
	var house:String=g.contracts.ROOMS[who]
	var q:Vector2=TALK[who]
	var p:Vector3=g.town.transforms[house]*Vector3(q.x,0,q.y)
	locate(g.town.center+Vector2(p.x,p.z))
	assert(g.town.walk.room==house and g.contracts.talk(g,who),who)

func persist(id:String)->void:
	var before:=g.contracts.rows.duplicate(true)
	var tracked:=g.contracts.tracking
	var balance:=g.market.purse
	var standing:=g.skills.rpg.standing.duplicate()
	var previous:=g
	reload()
	assert(previous!=g and g.contracts.rows==before and g.contracts.tracking==tracked,id+" row or tracking")
	assert(g.market.purse==balance and g.skills.rpg.standing==standing,id+" purse or standing")
	writes+=1

func deny(id:String,who:String)->void:
	var before:=g.market.purse
	var standing:=g.skills.rpg.standing.duplicate()
	var inventory:=g.inventory.duplicate()
	var orders:=g.contracts.rows.duplicate(true)
	assert(g.contracts.neighbor(g)==who and g.contracts.act(g,"deliver",id,who)!="",id+" should be refused")
	assert(g.market.purse==before and g.skills.rpg.standing==standing,id+" duplicate rewards")
	assert(g.inventory==inventory and g.contracts.rows==orders,id+" failed transfer side effect")
	rejections+=1

func pay(id:String,amount:int,who:String)->void:
	consult(who)
	assert(g.contracts.ready(g,id) and g.contracts.offer(id)[5]==amount,id+" price")
	var balance:=g.market.purse
	var rep:int=g.skills.rpg.standing.get("harbour",0)
	var personal:int=g.skills.rpg.standing.get("npc/"+who,0)
	assert(not g.contracts.act(g,"deliver",id,who),id+" deliver")
	assert(g.market.purse==balance+amount and g.contracts.state(id)==2,id+" receipt")
	assert(g.skills.rpg.standing.harbour==rep+2 and g.skills.rpg.standing["npc/"+who]==personal+1,id+" reputation")
	deny(id,who)
	persist(id)
	assert(g.market.purse==balance+amount and g.contracts.state(id)==2,id+" after reload")
	deny(id,who)
	consult(who)
	if id=="amber_find":
		# The paid cycle 1 receipt clears only at the next refresh. Cycle 2
		# is now available, and accepting it must not reuse the old cache.
		assert(g.contracts.state(id)==0 and g.contracts.rows[id].cycle==2)
		deny(id,who)
		consult("notice")
		assert(not g.contracts.act(g,"accept",id,"notice"))
		consult(who)
		assert(not g.contracts.ready(g,id))
		deny(id,who)
	else:
		assert(g.contracts.state(id)==2,id+" reopened early")
	assert(g.market.purse==balance+amount,id+" refresh")
	if id=="tonics":
		assert(g.contracts.rows.tonics.samples.size()==2)
		for sample:String in g.contracts.rows.tonics.samples:
			assert(g.inventory.get(sample,0)==0,sample+" not consumed")
	print("PAID ",id," +",amount," to ",g.market.purse," · duplicate refused before and after reload")
	complete+=1

func mix(recipe:String,prime:bool)->String:
	assert(g.begin_order("brew_"+recipe),recipe)
	var w:=g.workpiece
	var profile:=w.profile()
	for step:String in w.steps:
		match step:
			"assay":w.form.state.grain=profile[0]
			"infuse":w.form.state.zones[0]=profile[1] if prime else 3
			"strain":w.form.state.mode=profile[2]
		var result:=g.step_order(.1,step)
		assert(result==("" if step=="bottle" else "В работе"),recipe+" "+result)
	var product:="elixir."+recipe+(".prime" if prime else "")
	assert(not g.order and g.inventory.get(product,0)==1,product)
	return product

func tonics(prime:bool)->void:
	g=G.new("Свет",6,true)
	g.guide.configure(false)
	g.encounter.mode=0
	g.vitals.mode=0
	g.inventory.merge({"wood":2,"stone":2,"berry":1,"wheat":1,"radish":1,"resin":1},true)
	var home:=g.position
	assert(not g.construct("lab",home+Vector2(0,2),0),"lab")
	consult("herbalist")
	assert(not g.contracts.act(g,"accept","tonics","herbalist"))
	assert(g.contracts.target(g).at==g.contracts.address("host"))
	deny("tonics","herbalist")
	consult("host")
	assert(g.contracts.rows.tonics.stage==1 and g.contracts.target(g).at==home+Vector2(0,2))
	locate(home)
	var first:=mix("tide",prime)
	assert(not g.contracts.ready(g,"tonics"))
	persist("tonics")
	consult("herbalist")
	deny("tonics","herbalist")
	assert(g.inventory.get(first,0)==1)
	locate(home)
	var second:=mix("hearth",prime)
	assert(g.contracts.ready(g,"tonics") and g.contracts.rows.tonics.stage==2)
	assert(g.contracts.rows.tonics.samples.has_all([first,second]))
	persist("tonics")
	pay("tonics",63 if prime else 49,"herbalist")

func expedition(id:String,amount:int)->void:
	g=G.new("Сентябрь",6)
	g.guide.configure(false)
	g.encounter.mode=2
	g.vitals.mode=1
	var key:=g.contracts.dungeon(id)
	var spot:Vector2=g.depths.doors[key]+Vector2(.5,0)
	consult("notice")
	if key in ["roost","tide"]:
		assert(id not in g.contracts.visible_orders("notice",g))
		assert(g.contracts.act(g,"accept",id,"notice") and g.contracts.state(id)==0)
		if key=="roost":
			assert(not g.contracts.act(g,"accept","registry","notice"))
			consult("warden")
			assert(not g.contracts.act(g,"deliver","registry","warden"))
			assert(g.skills.rpg.standing.harbour==2 and g.market.purse==16)
		else:
			locate(spot)
			g.advance_time(.05,false)
			assert(key in g.depths.known and not g.depths.report(key).visited)
		consult("notice")
	assert(id in g.contracts.visible_orders("notice",g))
	assert(not g.contracts.act(g,"accept",id,"notice"))
	assert(g.contracts.target(g).dungeon==key and not g.contracts.ready(g,id))
	consult("warden")
	deny(id,"warden")
	locate(spot)
	assert(g.depths.interact_now(g,key))
	var base:=g.position
	persist(id)
	assert(g.depths.active==key and not g.contracts.ready(g,id))
	if key=="amber":
		locate(base+g.depths.CACHE[key])
		assert(not g.depths.interact_now(g,"cache"))
		# This job is about discovery, not clearing a room. Wait out the
		# nearby sentry's pass and work the latch on the blind side.
		locate(base)
		for n in 72:g.advance_time(.05,false)
		locate(base+g.depths.CACHE[key]+Vector2.LEFT*1.4)
		for n in 27:g.advance_time(.05,false)
		assert(g.depths.interact_now(g,"cache") and g.depths.report(key).found)
		assert(not g.depths.report(key).clear and not g.depths.interact_now(g,"cache"))
	else:
		g.inventory.maul=1
		assert(g.equip("maul"))
		clear_room(key,spot,false)
		assert(g.depths.report(key).clear and g.inventory.get("seal_"+key)==1)
	assert(g.contracts.ready(g,id))
	locate(base)
	assert(g.depths.interact_now(g,"exit") and g.position==spot)
	assert(g.contracts.rows[id].confirmed)
	persist(id)
	if key=="amber":
		# Confirmed unpaid work survives a new instance, including save/load.
		g.depths.advance(g.depths.DAY+1,g.position)
		assert(g.depths.report(key).cycle==2 and not g.depths.report(key).found)
		persist(id)
	pay(id,amount,"warden")

func _initialize()->void:
	slot=Save.new("user://receipts23.json")
	tonics(false)
	tonics(true)
	expedition("amber_find",42)
	expedition("roost_clear",58)
	expedition("tide_clear",67)
	print("Receipts23 · ",complete,"/5 cases · ",writes," explicit save checks · ",rejections," rejected transfers")
	quit(int(complete!=5 or writes!=16 or rejections!=19))
