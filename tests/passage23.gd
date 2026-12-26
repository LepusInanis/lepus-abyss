extends "res://tests/vault23.gd"
## "normal" plays with territorial animals and survival, default checks response-only. All starting money,
## tools, healing, XP and the boss trophy come through ordinary rules.
var road:=preload("res://tests/apprentice23.gd").new()

func buy(key:String,n:=1)->void:
	var why:=g.market.trade(g,key,true,n)
	road.check(not why,"buy "+key+" "+why)
	if key in g.Cargo.BAGS or key in g.Cargo.ARMOR:
		road.check(not g.cargo.dress(key,g.inventory,g.workshop.tools),"dress "+key)
		g.apply_stats()

func run()->void:
	road.g=Main.Journey.new("Парус",7,true)
	var args:=OS.get_cmdline_user_args()
	road.live="normal" in args
	if road.live and args.size()>1:
		folder=args[1]
		DirAccess.make_dir_recursive_absolute(folder)
	road.play(true)
	if road.failures:
		quit(1)
		return
	g=road.g
	print("Journey · ",g.market.purse," coins · xp ",g.skills.rpg.experience)
	road.check(not g.skills.rpg.invest("bargain"),"merchant perk before first point")
	road.check(not g.skills.rpg.invest("endurance"),"hero point before training")
	road.speak("host")
	if road.live and g.vitals.food<70:
		buy("stew")
		road.check(g.eat("stew"),"tavern lunch")
	road.act("accept","note")
	road.speak("smith")
	road.act("deliver","note")
	road.speak("seller")
	buy("bag.field")
	buy("shirt")
	buy("armor.cuirass_leather")
	road.speak("smith")
	buy("axe")
	buy("warpick")
	road.speak("herbalist")
	buy("fat")
	buy("scale")
	buy("wrap",3)
	road.speak("seller")
	buy("wood",2)
	buy("stone",2)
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
	# Fit the bench extension off the walking line without blocking the road.
	var installed:=false
	for k in 64:
		var action:=g.position+Vector2.DOWN.rotated(TAU*k/64.)*1.72
		if absf(action.y-g.position.y)<1.07:continue
		if not g.construct("lab",action,0):
			installed=true
			break
	assert(installed and g.station_ready("lab"),"Cannot fit lab at "+str(g.position))
	assert(g.begin_order("brew_edge"),g.craft_problem("brew_edge"))
	var w:=g.workpiece
	var profile:=w.profile()
	for step:String in w.steps:
		match step:
			"assay":w.form.state.grain=profile[0]
			"infuse":w.form.state.zones[0]=profile[1]
			"strain":w.form.state.mode=profile[2]
		g.step_order(.1,step)
	var dose:=w.output("elixir.edge")
	assert(not g.order and g.inventory.get(dose,0)==1)
	print("Hand built ",g.site.parts.size()," stations · made ",dose," · ",g.market.purse," coins · ",g.skills.rpg.tracks)
	base=coast.doors.mine
	road.walk(base+Vector2.RIGHT)
	print("Threshold · ",g.market.purse," coins · ",road.travel," m · ",g.cargo.worn)
	road.check(g.equip("warpick"),"hold weapon")
	if road.failures:
		quit(1)
		return
	var entry:=Main.SaveSlot.new("user://approach24.json")
	assert(entry.write(g)==OK and entry.read_game()!=null)
	app.slot=Main.SaveSlot.new("user://campaign23.json")
	root.add_child(app)
	app.set_physics_process(false)
	app.start(g)
	await nearby()
	assert(g.depths.active==id)
	base=g.depths.BASE[id]
	for action in ROUTES.mine:
		if action is int:
			if action==0:
				var before:=g.labor("logging","axe",12)
				assert(not g.techniques.invoke(g,dose) and g.labor("logging","axe",12)<before)
				print("Used ",g.techniques.last_note)
			while g.vitals.stamina<g.vitals.max_stamina*.9 and not g.encounter.pending:await tick(4)
			await skirmish(action)
		elif action is String and action=="shelter":
			for i in 60:
				if g.vitals.stamina>=g.vitals.max_stamina*.92:break
				await tick(3)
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
	if road.live:
		road.speak("host")
		buy("print.broth")
		road.check(not g.learn_print("print.broth"),"learn broth")
		var service:=g.artisans.offers(g,"host")[0]
		road.check(not g.artisans.place(g,"host",service.token),"pay for hot stew")
		if not road.failures:
			var serial:int=g.artisans.pending.host.id
			for i in ceili(service.eta*5.):road.step(.2,false)
			road.step(.2,false)
			road.check(not g.artisans.collect(g,"host",serial),"stew")
			road.check(g.eat("stew"),"meal")
			road.reload_world()
			road.check(road.g.artisans.known.has("broth") and not road.g.artisans.pending,"save")
			print("Field24 · return with actual costs ",road.travel,"m ",road.elapsed,"s + vault ",frame," · coins ",g.market.purse," · ",g.vitals.encode()," · xp ",g.skills.rpg.experience," · fails ",road.failures)
		app.free()
		await create_timer(.2).timeout
		quit(int(road.failures>0))
		return
	# Commissions and selling the ore finally earned a merchant point.
	road.check(g.skills.rpg.invest("bargain"),"spend first earned merchant point")
	print("After three bounties · ",g.skills.rpg.experience)
	# First trade point comes before a general stat. Map the far approaches
	# on foot, rather than weakening the level curve to fit the old test.
	road.check(not g.skills.rpg.available(),"stat too early")
	road.leave()
	road.route(coast.WEST)
	road.walk(coast.TURN)
	road.walk(coast.JUNCTION)
	for point in coast.streets:road.walk(point)
	for marker in ["roost","amber","tide"]:
		var split:Vector2=coast.streets[-1] if marker!="tide" else Vector2(-66,0)
		if marker=="tide":
			for i in range(3,-1,-1):road.walk(coast.streets[i])
			road.walk(split)
		road.walk(coast.doors[marker])
		if g.skills.rpg.available():break
		road.walk(split)
	if not g.skills.rpg.available():
		road.walk(coast.JUNCTION)
		road.walk(Vector2(-20,0))
	road.check(g.skills.rpg.invest("endurance"),"first earned hero point")
	road.reload_world()
	road.check(road.g.skills.rpg.rank("bargain")==1 and road.g.skills.rpg.spent.get("endurance")==1,"saved investments")
	print("After return · ",road.g.skills.rpg.tracks.merchant," trading XP · ",road.g.skills.rpg.ranks)
	print("Passage23 ",road.travel," m outside, ",frame," vault ticks · ",g.market.purse," coins, XP ",g.skills.rpg.experience," · HP ",g.vitals.health," · issues ",road.failures)
	app.free()
	# Let the mixer and deferred scene deletions drain before engine teardown.
	await create_timer(.2).timeout
	quit(int(road.failures>0))
