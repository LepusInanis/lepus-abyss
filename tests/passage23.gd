extends "res://tests/vault23.gd"
## Play a single world with response-only wildlife. All starting money,
## tools, healing, XP and the boss trophy come through ordinary rules.
var road:=preload("res://tests/apprentice23.gd").new()

func buy(key:String,n:=1)->void:
	var why:=g.market.trade(g,key,true,n)
	road.check(not why,"buy "+key+" "+why)
	if key in g.Cargo.BAGS or key in g.Cargo.ARMOR:
		road.check(not g.cargo.dress(key,g.inventory,g.workshop.tools),"dress "+key)
		g.apply_stats()

func run()->void:
	road.play(true)
	if road.failures:
		quit(1)
		return
	g=road.g
	print("Journey · ",g.market.purse," coins · xp ",g.skills.rpg.experience)
	road.check(not g.skills.rpg.invest("bargain"),"merchant perk before first point")
	road.check(g.skills.rpg.invest("endurance"),"first earned hero point")
	road.speak("seller")
	buy("bag.field")
	buy("shirt")
	buy("armor.cuirass_leather")
	road.speak("smith")
	buy("axe")
	buy("warpick")
	road.speak("herbalist")
	buy("elixir.tide")
	buy("wrap",4)
	road.speak("notice")
	for job in ["mine_clear","mine_boss","mine_seal"]:road.act("accept",job)
	if road.failures:
		quit(1)
		return
	road.leave()
	var coast:=g.island.land
	road.route(coast.WEST)
	road.walk(coast.TURN)
	road.walk(coast.JUNCTION)
	road.walk(coast.streets[0])
	base=coast.doors.mine
	road.walk(base+Vector2.RIGHT)
	print("Threshold · ",g.market.purse," coins · ",road.travel," m · ",g.cargo.worn)
	road.check(g.equip("warpick"),"hold weapon")
	if road.failures:
		quit(1)
		return
	app.slot=Main.SaveSlot.new("user://campaign23.json")
	root.add_child(app)
	app.set_physics_process(false)
	app.start(g)
	await nearby()
	assert(g.depths.active==id)
	base=g.depths.BASE[id]
	for action in ROUTES.mine:
		if action is int:
			if action==3 and g.vitals.stamina<70:g.drink_elixir("elixir.tide")
			while g.vitals.stamina<g.vitals.max_stamina*.9 and not g.encounter.pending:await tick(4)
			await skirmish(action)
		elif action is String:
			await nearby()
			await collect()
		else:await travel(Vector2(action[0],action[1]))
	assert(g.depths.report(id).clear and g.inventory.get("seal_mine")==1)
	await nearby()
	assert(not g.depths.active and app.slot.read_game().depths.report(id).clear)
	road.walk(coast.streets[0])
	road.walk(coast.JUNCTION)
	road.walk(coast.TURN)
	road.walk(coast.WEST)
	road.speak("warden")
	for job in ["mine_clear","mine_boss","mine_seal"]:road.act("deliver",job)
	road.speak("seller")
	var receipt:=g.market.purse
	road.check(not g.market.trade(g,"ore",false,g.inventory.get("ore",0)),"sell ores")
	road.check(g.market.purse>receipt,"payment")
	# Commissions and selling the ore finally earned a merchant point.
	road.check(g.skills.rpg.invest("bargain"),"spend first earned merchant point")
	road.reload_world()
	road.check(road.g.skills.rpg.rank("bargain")==1 and road.g.skills.rpg.spent.get("endurance")==1,"saved investments")
	print("After return · ",road.g.skills.rpg.tracks.merchant," trading XP · ",road.g.skills.rpg.ranks)
	print("Passage23 ",road.travel," m outside, ",frame," vault ticks · ",g.market.purse," coins, XP ",g.skills.rpg.experience," · HP ",g.vitals.health," · issues ",road.failures)
	app.free()
	# Let the mixer and deferred scene deletions drain before engine teardown.
	await create_timer(.2).timeout
	quit(int(road.failures>0))
