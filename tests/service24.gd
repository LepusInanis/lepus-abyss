extends SceneTree
# Controlled transaction and migration tests. Merchant access always uses
# the town, room, line and distance checks. For an unseeded run see route24.
const Save:=preload("res://modules/core/save_slot.gd")
const J:=Save.Journey
const Steps:=preload("res://tests/production_steps.gd")
const Card:=preload("res://modules/game/appraisal.gd")
const Street:=preload("res://tests/apprentice23.gd")
var g:=J.new("Свет",3,true)
var slot:=Save.new("user://service-24.json")

func meet(who:String)->void:
	var room:String=g.contracts.ROOMS[who]
	var offset:Vector2=Street.APPROACH[who]
	var point:Vector3=g.town.transforms[room]*Vector3(offset.x,0,offset.y)
	g.position=g.contracts.center+Vector2(point.x,point.z)
	g.town.align(g.position)
	assert(g.contracts.neighbor(g)==who and g.at_market(),who)

func reload_game()->void:
	var text:=Save.serialize(g)
	var copy:=slot.decode_text(text)
	assert(copy,"restore")
	g=copy

func buy(key:String,person:String)->void:
	meet(person)
	assert(g.missing_print(g.Data.Folio.route(key)))
	assert(g.market.trade(g,key,true,1)=="",key)
	assert(g.inventory[key]==1)
	if key=="print.saber":
		assert(g.learn_print(key) and g.inventory[key]==1)
		g.skills.award("craft",12,"smith")
	assert(g.learn_print(key)=="",key)
	assert(not g.inventory[key] and not g.missing_print(g.Data.Folio.route(key)))

func know()->void:
	var rpg:=g.skills.rpg
	var xp:=rpg.experience
	assert(g.missing_print("armor.aegis") and not g.begin_order("nameless_sword"))
	assert(not g.missing_print("axe0") and not g.missing_print("stew"))
	for pair:Array in [["print.broth","host"],["print.focus","herbalist"],["print.beam","joiner"]]:
		buy(pair[0],pair[1])
	assert(rpg.experience==xp)
	# Another physical copy at the next shipment. Duplicate is resalable, not XP.
	for i in 4:
		if g.market.stalls.host.items["print.broth"]:break
		g.market.advance(490)
	meet("host")
	var money:=g.market.purse
	assert(not g.market.trade(g,"print.broth",true,1))
	assert(g.learn_print("print.broth") and g.inventory["print.broth"]==1)
	assert(not g.market.trade(g,"print.broth",false,1))
	assert(g.market.purse<money and rpg.experience==xp)
	buy("print.saber","smith")
	g.position=Vector2.ZERO
	g.town.align(g.position)
	for i in 4:
		var part:String=["fire","lab","bench","forge"][i]
		for k in 64:
			var spot:=Vector2.DOWN.rotated(TAU*(i/4.+k/64.))*1.8
			if not g.site.problem(g.island,g.position,part,spot,0):
				g.site.add(part,spot,0)
				break
		assert(g.site.parts.size()==i+1,part)
	g.site.parts[0].lit=true
	g.site.parts[0].fuel=80
	g.inventory.merge({"perch":1,"radish":1,"wheat":1,"ash":1,"scale":1,"resin":1,"berry":2,"handle":1,"fine_iron":1},true)
	for key:String in ["broth","focus","press_board","guild_sabre"]:
		var why:=Steps.craft(g,key)
		assert(not why,key+why)
	assert(g.inventory.sabre and g.inventory.board>=2 and g.inventory.broth and g.elixirs.records.focus)
	assert(not g.techniques.invoke(g,"broth"))
	var id:="elixir.focus.prime" if g.inventory.get("elixir.focus.prime",0) else "elixir.focus"
	assert(not g.techniques.invoke(g,id))
	g.vitals.exertion=5
	g.vitals.stamina=20
	g.advance_time(1,false)
	assert(g.artisans.fed==89 and g.vitals.exertion<4)
	reload_game()
	assert(g.artisans.known.size()==4 and g.inventory.sabre and g.elixirs.power("focus") and g.artisans.fed==89)
	print("Knowledge24 · four trades, four productions, refused duplicate, sale loss, persistent meal and concentration OK")

func service()->void:
	var owner:="smith"
	for master:String in g.artisans.HOUSES:
		meet(master)
		for row:Dictionary in g.artisans.offers(g,master,true):
			var p:=g.artisans.packet(g,row.id,row.quality)
			assert(Card.details(g,p,false) and Card.heading(p),row.id)
			if row.id in g.market.goods:
				var entry:Array=g.market.goods[row.id]
				var max_bid:int=(maxi(entry[2]+1,floori(entry[1]*.8))-1)*row.n
				assert(row.fee>max_bid,row.id)
	meet(owner)
	var craft:=g.artisans
	var quote:Dictionary=craft.offers(g,owner)[0]
	var before:=g.market.purse
	# A costed quote is stale after a supply change even if the new price matches.
	g.market.advance(490)
	assert(craft.place(g,owner,quote.token) and not craft.pending and g.market.purse==before)
	quote=craft.offers(g,owner)[0]
	var own:Dictionary=craft.offers(g,owner,true)[0]
	assert(own.issue and own.fee<quote.fee)
	assert(craft.place(g,owner,own.token) and before==g.market.purse)
	g.market.purse=0
	assert(craft.place(g,owner,quote.token) and not craft.pending)
	g.market.purse=before
	assert(not craft.place(g,owner,quote.token),quote.issue)
	assert(craft.place(g,owner,quote.token) and g.market.purse==before-quote.fee)
	var number:int=craft.serial
	assert(craft.collect(g,owner,number))
	assert(craft.listing(g)[0].status=="Принят")
	g.advance_time(3,false)
	assert(craft.listing(g)[0].status=="В работе")
	reload_game()
	g.market.advance(700)
	g.artisans.advance(g,700)
	assert(g.artisans.listing(g)[0].ready)
	reload_game()
	meet("host")
	assert(g.artisans.collect(g,owner,number))
	meet(owner)
	var limit:=g.cargo.limit
	g.cargo.limit=1
	assert(g.artisans.collect(g,owner,number) and owner in g.artisans.pending)
	g.cargo.limit=limit
	assert(not g.artisans.collect(g,owner,number))
	assert(g.workshop.tools.pick.form.quality==quote.quality)
	var repairs:=g.artisans.mending(g,owner)
	assert(repairs.size()==1)
	before=g.market.purse
	assert(not g.artisans.mend(g,owner,repairs[0].token))
	assert(g.artisans.mend(g,owner,repairs[0].token) and g.market.purse==before-repairs[0].fee)
	assert(g.workshop.tools.pick.left==repairs[0].cap)
	var count:=g.workshop.counter
	reload_game()
	assert(g.artisans.collect(g,owner,number) and g.workshop.counter==count)
	meet("host")
	g.inventory.radish=1
	g.inventory.wheat=1
	var job:Dictionary=g.artisans.offers(g,"host",true)[0]
	before=g.market.purse
	assert(not g.artisans.place(g,"host",job.token))
	assert(not g.inventory.radish and not g.inventory.wheat and g.market.purse==before-job.fee)
	reload_game()
	g.artisans.advance(g,job.eta)
	assert(not g.artisans.collect(g,"host",g.artisans.serial))
	assert(g.inventory.stew==2)
	reload_game()
	assert(g.artisans.collected.size()==2)
	var bad:Dictionary=JSON.parse_string(Save.serialize(g))
	bad.artisans.orders=bad.artisans.claimed
	assert(not slot.decode_text(JSON.stringify(bad)))
	print("Service24 · paid once, save x5, rotation, capacity, claim once, both material policies, 6 counters OK")

func field_reward()->void:
	# A rotating ore requisition yields exactly one manuscript. A second
	# press on turn-in cannot mint another document or a second wage.
	meet("smith")
	var c:=g.contracts
	assert(c.talk(g,"smith") and not c.act(g,"accept","vein","smith"))
	var job:=c.offer("vein")
	g.inventory[job[3]]=job[4]
	assert(not c.act(g,"deliver","vein","smith"))
	var money:=g.market.purse
	assert(g.inventory["print.pick"]==1 and c.act(g,"deliver","vein","smith") and g.market.purse==money)
	reload_game()
	assert(not g.learn_print("print.pick") and g.artisans.known.temper_pick)
	reload_game()
	assert(g.artisans.known.temper_pick and not g.inventory["print.pick"])
	print("Manuscript24 · smith's requisition, single reward and persistent study OK")

func queue_limit()->void:
	for master:String in ["smith","herbalist","host"]:
		meet(master)
		var quote:Dictionary=g.artisans.offers(g,master)[0]
		assert(not g.artisans.place(g,master,quote.token),master+quote.issue)
		var next:Dictionary=g.artisans.offers(g,master)[0]
		assert(next.issue and g.artisans.place(g,master,next.token))
	reload_game()
	meet("pilot")
	var full:Dictionary=g.artisans.offers(g,"pilot")[0]
	assert(full.issue=="Уже размещено три заказа" and g.artisans.place(g,"pilot",full.token))
	g.artisans.advance(g,60)
	meet("host")
	assert(not g.artisans.collect(g,"host",g.artisans.pending.host.id))
	var out:Dictionary=g.artisans.offers(g,"host")[0]
	assert(out.issue.begins_with("Нет сырья у мастера"))
	reload_game()
	assert(g.artisans.pending.size()==2)
	print("Queue24 · independent services, three reservations, no duplicate pickup or stock reroll OK")

func _initialize()->void:
	var old:Dictionary=JSON.parse_string(Save.serialize(g))
	old.erase("artisans")
	old.version=15
	for row:Dictionary in [old.market]+old.market.routes.values():
		if row.has("goods"):
			for key:String in J.Data.Folio.GOODS:row.goods.erase(key)
	var inherited:=slot.decode_text(JSON.stringify(old))
	assert(inherited and inherited.artisans.known.size()==4 and inherited.missing_print("broth"))
	g.guide.configure(false)
	g.encounter.mode=1
	for key:String in g.Data.Folio.SHEETS:
		var paper:String=g.Data.Folio.SHEETS[key][0]
		assert(key in g.workshop.recipes and g.missing_print(key) and not g.begin_order(key))
		assert(g.ITEMS[paper]=="Свиток · "+g.Data.Folio.SHEETS[key][1])
		assert(paper in g.ITEMS and g.Data.Folio.route(paper)==key and g.Data.rarity(paper)==g.Data.Folio.SHEETS[key][4])
	g.market.purse=280
	know()
	service()
	field_reward()
	queue_limit()
	quit()
