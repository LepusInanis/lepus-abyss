extends SceneTree
# Unaccelerated world rules, compressed wall time. Uses the same Journey,
# player movement, harvest, recipes, funds and sale as the main client.
const Walk := preload("res://tests/apprentice23.gd")
const OIL := "elixir.edge.prime"
const TONIC := "elixir.tide.prime"
var road:=Walk.new()

func brew(key:String,mistake:bool)->void:
	var g:=road.g
	assert(g.begin_order(key),g.craft_problem(key))
	var w:=g.workpiece
	var target:=w.profile()
	for step:String in w.steps:
		match step:
			"assay":w.form.state.grain=target[0]
			"infuse":w.form.state.zones[0]=1+target[1]%3 if mistake else target[1]
			"strain":w.form.state.mode=target[2]
			"bottle":
				if mistake:
					assert(w.bad_samples()==1 and w.can_correct())
					assert(g.step_order(.6,"correct")=="В работе")
		g.step_order(.6,step)
	assert(not g.order and not g.jobs and g.elixirs.records[w.solution]==100)

func crop(kind:String)->void:
	var g:=road.g
	assert(not g.farm("sow",kind))
	for t in range(310):
		var i:=g.garden.index(g.position)
		assert(i>=0)
		if g.plot_action()=="harvest":
			assert(not g.farm("harvest",kind))
			print(kind," · ",t," game seconds, yield ",g.inventory[kind])
			return
		if g.garden.plots[i].water<.5:assert(not g.farm("water",kind))
		g.advance_time(1.,false)
	assert(false,"growth")

func town(extra:bool)->void:
	var g:=road.g
	g.guide.configure(false)
	g.vitals.mode=0
	g.encounter.mode=0
	assert(g.origin.begin(g,"haven"))
	assert(not g.market.purse and not g.workshop.tools and not g.cargo.cells)
	road.speak("notice")
	if extra:road.act("accept","lantern")
	road.act("accept","registry")
	road.act("accept","dispatch")
	road.speak("warden")
	road.act("deliver","registry")
	road.speak("tailor")
	road.act("deliver","dispatch")
	if not extra:
		assert(not g.market.trade(g,"bag.pouch",true,1))
		assert(not g.cargo.dress("bag.pouch",g.inventory,g.workshop.tools))
	if extra:
		road.leave()
		road.route(g.island.land.WEST)
		if road.has_method("inspect_now"):road.call("inspect_now")
		road.speak("warden")
		road.act("deliver","lantern")
	road.speak("pilot")
	road.act("accept","letter")
	road.speak("host")
	road.act("deliver","letter")
	road.act("accept","note")
	road.speak("smith")
	road.act("deliver","note")
	assert(not road.failures)

func journey_out()->Vector2:
	var g:=road.g
	road.leave()
	var coast:=g.island.land
	road.route(coast.WEST)
	road.walk(coast.TURN)
	road.walk(Vector2(-64,coast.CITY.y))
	var yard:=Vector2(-68,-140)
	road.route(yard)
	assert(not road.failures)
	return yard

func travel_back()->void:
	var coast:=road.g.island.land
	road.walk(Vector2(-64,coast.CITY.y))
	road.walk(coast.TURN)
	road.walk(coast.WEST)

func garden()->void:
	town(false)
	var g:=road.g
	road.speak("herbalist")
	for id in ["fat","scale"]:assert(not g.market.trade(g,id,true,2))
	road.speak("seller")
	assert(not g.market.trade(g,"wood",true,3))
	assert(not g.market.trade(g,"stone",true,2))
	print("After purchases · ",g.market.purse," coins · ",g.inventory)
	var yard:=journey_out()
	assert(not g.construct("lab",yard+Vector2(-1,1),0))
	assert(not Walk.Work.craft(g,"hoe0") and g.equip("hoe"))
	brew("brew_edge",true)
	brew("brew_edge",false)
	var plot:=Vector2.INF
	for delta in [Vector2.ZERO,Vector2.UP,Vector2.RIGHT,Vector2.DOWN,Vector2.LEFT,Vector2.ONE]:
		if g.garden.soil(g.island,g.site,yard+delta):
			plot=yard+delta
			break
	assert(plot.is_finite())
	road.walk(plot)
	var without:=g.labor("farm","hoe",4.)
	assert(not g.drink_elixir(OIL))
	assert(g.drink_elixir(OIL) and g.inventory[OIL]==1)
	road.reload_world()
	g=road.g
	assert(not road.failures and g.elixirs.cooldown==20)
	var before:=g.vitals.stamina
	assert(not g.farm("till",""))
	var with_oil:=before-g.vitals.stamina
	assert(with_oil<without and with_oil>0.)
	print("Tilling · ",without," → ",with_oil)
	crop("berry")
	crop("wheat")
	road.walk(yard)
	assert(g.elixirs.power("edge")==0 and g.position.distance_to(yard)<.05)
	brew("brew_tide",false)
	before=g.vitals.stamina
	assert(not g.drink_elixir(TONIC))
	assert(g.vitals.stamina>before and not g.inventory[TONIC])
	print("Tonic · ",before," → ",g.vitals.stamina," · practice ",g.skills.xp.alchemy," XP · path ",g.skills.rpg.tracks.alchemist)
	assert(g.skills.xp.alchemy>0 and g.skills.rpg.tracks.alchemist>0)
	travel_back()
	road.speak("herbalist")
	var bid:=g.market.price(g,OIL,false)
	var coins:=g.market.purse
	assert(not g.market.trade(g,OIL,false,1))
	road.reload_world()
	g=road.g
	assert(not road.failures and g.market.purse==coins+bid and not g.inventory[OIL])
	assert(g.elixirs.records.edge==100 and g.elixirs.records.tide==100)
	print("TwoDoses23b · ",roundi(road.travel)," m · sold +",bid," · purse ",g.market.purse)

func axes()->void:
	road=Walk.new()
	town(true)
	var g:=road.g
	assert(not g.market.trade(g,"ore",true,2))
	road.speak("seller")
	assert(not g.market.trade(g,"wood",true,11))
	assert(not g.market.trade(g,"stone",true,9))
	var yard:=journey_out()
	for part:String in ["bench","forge","furnace"]:
		var shift:Vector2={"bench":Vector2(-1,1),"forge":Vector2(1,1),"furnace":Vector2(0,-1)}[part]
		assert(not g.construct(part,yard+shift,0))
	assert(g.begin_order("flux_iron"))
	var melt:=g.workpiece
	for step:String in melt.steps:
		if step=="wash":melt.form.state.slag=7
		if step=="pour":g.step_order((melt.ideal-melt.heat)/(melt.ideal*.46*(1+melt.boost)))
		g.step_order(.2,step)
	assert(g.inventory.fine_iron==2)
	for rough:bool in [false,true]:
		assert(not Walk.Work.craft(g,"wood_handle"))
		assert(g.begin_order("fine_axe"))
		var w:=g.workpiece
		for step:String in w.steps:
			w.assisted=true
			if step=="move":g.step_order(3.)
			if step=="strike":
				w.form.state.mode=int(w.turned())
				var blows:Array=[4,2] if w.turned() else [3,4,4]
				if rough:blows=[0]
				for i:int in blows:assert(g.step_order(.3,"shape/"+str(i))=="В работе")
				if not rough and not w.turned():
					var number:=w.serial
					g.cancel_order()
					road.reload_world()
					g=road.g
					assert(not road.failures and g.begin_order("fine_axe"))
					w=g.workpiece
					assert(w.serial==number and w.current()=="strike")
			if step=="join":w.form.state.joint=int(rough)
			g.step_order(.2,step)
		assert(not g.order and not g.jobs)
	road.reload_world()
	g=road.g
	print("Two axes · ",g.workshop.tools.axe," · ",g.cargo.cells)
	travel_back()
	road.speak("smith")
	var prices:={}
	var lives:={}
	var addresses:={}
	for addr:String in g.market.copies(g,"axe2"):
		var p:=preload("res://modules/game/parcel.gd").packet(g,addr)
		var q:int=p.form.quality
		prices[q]=g.market.price(g,"axe2",false,addr)
		lives[q]=p.left
		addresses[q]=addr
	assert(not road.failures and prices.size()==2)
	var high:int=prices.keys().max()
	var low:int=prices.keys().min()
	var coins:=g.market.purse
	assert(prices[high]>prices[low] and lives[high]>lives[low])
	assert(not g.market.trade(g,"axe2",false,1,addresses[low]))
	road.reload_world()
	g=road.g
	assert(not road.failures and g.market.purse==coins+prices[low] and g.workshop.tools.axe.form.quality==high)
	print("TwoAxes23b · ",roundi(road.travel)," m · quality → bid ",prices," · uses ",lives," · sold one rough copy")

func _initialize()->void:
	garden()
	axes()
	quit()
