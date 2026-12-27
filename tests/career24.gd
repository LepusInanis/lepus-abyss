extends "res://tests/hour23.gd"
## Mixed path. Finish the expedition and two field investigations on foot
## before switching to regular fishing and trade. No XP or currency setup.
const Expedition:=preload("res://tests/apprentice23.gd")
var route:=Expedition.new()
var deliveries:=0
var trip_charges:=0
func register()->void:
	g=Journey.new("Парус",6,true)
	origin=g.town.center
	route.live=true
	route.g=g
	route.play(true)
	assert(not route.failures)
	g=route.g
	route.speak("seller")
	for item:String in ["bag.field","shirt"]:
		assert(not g.market.trade(g,item,true,1))
		assert(not g.cargo.dress(item,g.inventory,g.workshop.tools))
	g.apply_stats()
	route.speak("host")
	var hero:Variant=g
	var funds:=g.market.purse
	if "artisans" in hero:
		assert(not g.market.trade(g,"print.broth",true,1))
		assert(not hero.learn_print("print.broth"))
		var service:Dictionary=hero.artisans.offers(g,"host")[0]
		assert(not hero.artisans.place(g,"host",service.token))
		for i in ceili(5.*service.eta)+1:route.step(.2,false)
		assert(not hero.artisans.collect(g,"host",hero.artisans.serial))
	else:
		assert(not g.market.trade(g,"stew",true,1))
	assert(g.eat("stew"))
	trip_charges=funds-g.market.purse
	route.speak("notice")
	route.act("accept","dispatch")
	route.speak(g.contracts.offer("dispatch")[1])
	route.act("deliver","dispatch")
	route.leave()
	route.route(origin+Vector2(17,9))
	assert(not route.failures)
	# Count field time and a separate allowance reading board and receipts.
	ticks=roundi(route.elapsed*HZ)
	world=ticks
	walking=route.travel
	assert(ticks<MARKS[0])
	earned()
	income=g.market.purse-16
	print("Career24 · first expedition ",route.elapsed," s · tavern ",trip_charges," · cash ",g.market.purse," · ",g.skills.rpg.tracks)
	menu(54.)
func counter()->void:
	super.counter()
	if stop():return
	if g.contracts.state("dispatch")==0 and g.vitals.fatigue<78 and ticks<duration-120*HZ:
		var old:=route.elapsed
		var prev:=g.market.purse
		route.speak("notice")
		route.act("accept","dispatch")
		route.speak(g.contracts.offer("dispatch")[1])
		route.act("deliver","dispatch")
		route.leave()
		route.route(origin+Vector2(17,9))
		assert(not route.failures and g.market.purse>prev)
		var frames:=roundi((route.elapsed-old)*HZ)
		world+=frames
		income+=g.market.purse-prev
		deliveries+=1
		for i in frames:tick()
		menu(12.)
	if not stop() and g.vitals.fatigue>70:
		for i in 50:play(false)
		g.vitals.recover(false)
	if g.inventory.get("stew",0) and g.vitals.food<55:assert(g.eat("stew"))
func mark()->void:
	super.mark()
	var hero:Variant=g
	print("Career24 ",ticks/(60*HZ)," min · dispatch ",1+deliveries," · field ",route.travel," · ",g.cargo.worn," · knowledge ",hero.artisans.known if "artisans" in hero else "n/a")
