extends SceneTree
## Deterministic fixtures, all recipes consume the actual materials. Use the
## legacy geography for stable station/merchant coordinates across versions.
const Save := preload("res://modules/core/save_slot.gd")
const Steps := preload("res://tests/production_steps.gd")
const Parcel := preload("res://modules/game/parcel.gd")
const Jobs := preload("res://modules/game/commissions.gd")
const BUILD := {
	"base":Vector2.ZERO, "wall":Vector2(0,-1), "roof":Vector2.ZERO,
	"bench":Vector2(-1,1), "forge":Vector2(1,1), "furnace":Vector2(2,0),
	"lab":Vector2(0,2), "chest":Vector2(1,0), "press":Vector2(2.5,1)
}
var checks:=0

func copy(g: Save.Journey) -> Save.Journey:
	var h:=Save.new().decode_text(Save.serialize(g))
	assert(h)
	return h

func yard() -> Save.Journey:
	var g:=Save.Journey.new("Свет",3,true)
	g.guide.configure(false)
	g.inventory.merge({"wood":17,"stone":14,"board":2,"copper_ring":1},true)
	assert(not g.sheltered())
	for id:String in BUILD:
		if id=="press":
			for x in [1.75,2.,2.25,2.5,2.75,3.]:
				for y in [2.,2.25,2.5,2.75]:
					var spot:=Vector2(x,y)
					if spot.distance_to(BUILD.forge)>2.8 or spot.distance_to(BUILD.bench)<2.9:continue
					if not g.construct("press",spot,0):break
				if g.Yard.grade(g,"forge")==3:break
			continue
		var why:=g.construct(id,BUILD[id],0)
		assert(not why,id+" "+why)
	assert(g.sheltered() and g.site.dismantle(1,g.inventory))
	assert(g.Yard.grade(g,"bench")==1)
	assert(g.Yard.grade(g,"forge")==3)
	assert(g.make_order("socket_axe",false,false).skill>=.15)
	g.site.parts[7].box={"box:0":{"id":"berry","n":3}}
	assert(g.Yard.supplies(g,"brew_tide",true) and g.inventory.get("berry",0)==0)
	assert(g.site.parts[7].box["box:0"].n==3)
	g.site.parts[7].box["box:1"]={"id":"wheat","n":1}
	assert(not g.Yard.supplies(g,"brew_tide",false) and g.inventory.get("berry",0)==0)
	assert(not g.Yard.supplies(g,"brew_tide",true) and g.inventory.berry==1)
	assert(g.Yard.supplies(g,"brew_tide",true) and g.site.parts[7].box["box:0"].n==2)
	assert(g.site.dismantle(7,g.inventory))
	checks+=1
	return copy(g)

func brew(g: Save.Journey,key:String,flaw:bool=false,fix:bool=false)->String:
	assert(g.begin_order(key),g.craft_problem(key))
	var w:=g.workpiece
	var p:=w.profile()
	for step:String in w.steps:
		match step:
			"assay":w.form.state.grain=p[0]
			"infuse":w.form.state.zones[0]=3 if flaw else p[1]
			"strain":w.form.state.mode=p[2]
			"bottle":
				if fix:
					assert(w.can_correct() and g.step_order(.1,"correct")=="В работе")
					assert(w.bad_samples()==0 and not w.can_correct())
		g.step_order(.1,step)
	assert(not g.order and not g.jobs)
	checks+=1
	return w.output("elixir."+w.solution)

func alchemy()->void:
	var g:=yard()
	assert(g.begin_order("brew_tide"))
	assert(g.step_order(.1,"assay")=="В работе")
	var no:=g.workpiece.serial
	assert(no>0 and not g.inventory.berry and not g.inventory.wheat)
	g.cancel_order()
	g=copy(g)
	assert(g.begin_order("brew_tide") and g.workpiece.serial==no and g.workpiece.current()=="infuse")
	g.workpiece.form.state.zones[0]=3
	g.step_order(.1,"infuse")
	g.step_order(.1,"strain")
	assert(g.workpiece.bad_samples()==1)
	assert(not g.step_order(.1,"bottle") and g.inventory["elixir.tide"]==1)
	var old:int=g.elixirs.records.tide
	assert(old<90)
	# Buy the two next inputs in town. A removed station cannot be resumed.
	var home:=g.position
	g.market.purse=50
	g.position=Jobs.location("herbalist")
	g.town.align(g.position)
	assert(g.contracts.neighbor(g)=="herbalist" and g.at_market())
	for key:String in ["fat","scale"]:assert(not g.market.trade(g,key,true,1))
	assert(not g.begin_order("brew_tide"))
	g.position=home
	g.town.align(home)
	g.inventory.wheat=1
	assert(not g.Yard.supplies(g,"brew_tide",true))
	assert(brew(g,"brew_tide",true,true)=="elixir.tide.prime")
	assert(g.elixirs.records.tide==100 and g.inventory["elixir.tide"]==1)
	g.inventory.merge({"resin":3,"perch":1,"moonfish":1,"radish":1,"berry":2,"quartz":1},true)
	assert(brew(g,"brew_edge")=="elixir.edge.prime")
	assert(brew(g,"brew_river")=="elixir.edge.prime")
	assert(g.inventory["elixir.edge.prime"]==2)
	for id:String in ["hearth","moon","sap"]:
		assert(brew(g,"brew_"+id)=="elixir."+id+".prime")
	assert(g.skills.xp.alchemy>0 and g.skills.rpg.tracks.alchemist>0 and g.elixirs.records.size()==5)
	var before:=g.labor("logging","axe",12)
	assert(not g.drink_elixir("elixir.edge.prime"))
	var after:=g.labor("logging","axe",12)
	assert(after<before and g.drink_elixir("elixir.sap.prime") and g.inventory["elixir.sap.prime"]==1)
	g=copy(g)
	assert(g.elixirs.power("edge")==2 and g.elixirs.cooldown==20)
	g.advance_time(20,false)
	assert(g.drink_elixir("elixir.edge.prime") and g.inventory["elixir.edge.prime"]==1)
	assert(not g.drink_elixir("elixir.sap.prime"))
	g.advance_time(20,false)
	g.vitals.mode=1
	assert(g.drink_elixir("elixir.hearth.prime"))
	g.vitals.stamina=10
	assert(not g.drink_elixir("elixir.tide.prime") and g.vitals.stamina==50)
	g.elixirs.advance(20)
	g.vitals.health=39
	assert(not g.drink_elixir("elixir.moon.prime") and g.vitals.health==67 and g.vitals.treatment==15)
	var raw:Dictionary=JSON.parse_string(JSON.stringify(g.elixirs.encode()))
	raw.active.sap[1]=100.
	assert(not g.Alembic.new().restore(raw))
	g.elixirs.advance(90)
	assert(not g.elixirs.active and not g.drink_elixir("elixir.hearth.prime"))
	g.position=Jobs.location("herbalist")
	g.town.align(g.position)
	var funds:=g.market.purse
	assert(not g.market.trade(g,"elixir.edge.prime",false,1))
	assert(g.market.purse==funds+g.market.price(g,"elixir.edge.prime",false) and not g.inventory["elixir.edge.prime"])
	print("Alchemy · 6 recipes · tide ",old," → 100 · oil ",before," → ",after," · premium sale +",g.market.purse-funds)
	checks+=1

func forge()->void:
	var g:=Save.Journey.new("Свет",3,true)
	g.guide.configure(false)
	g.inventory.merge({"wood":8,"ore":2},true)
	for kind:String in ["bench","forge","furnace"]:g.site.add(kind,BUILD[kind],0)
	for id:String in ["batch_iron","wood_handle","wood_handle"]:
		assert(not Steps.craft(g,id))
	for rough:bool in [false,true]:
		assert(g.begin_order("socket_axe"),g.craft_problem("socket_axe"))
		var w:=g.workpiece

		for step:String in w.steps:
			if step=="move":g.step_order((w.ideal-w.heat)/(w.ideal*.46*(1+w.boost)))
			if step=="strike":
				w.form.state.mode=int(w.turned())
				var blows:Array=[4,2] if w.turned() else [3,4,4]
				if rough:blows=[0]
				for i:int in blows:assert(g.step_order(.3,"shape/"+str(i))=="В работе")
			g.step_order(.2,step)
		assert(not g.order and not g.jobs)
	g=copy(g)
	var offers:=g.market.copies(g,"axe2")
	assert(offers.size()==2)
	var prices:={}
	var lives:={}
	var addresses:={}
	for addr:String in offers:
		var p:=Parcel.packet(g,addr)
		var q:int=p.form.quality
		prices[q]=g.market.price(g,"axe2",false,addr)
		lives[q]=p.left
		addresses[q]=addr
	var high:int=prices.keys().max()
	var low:int=prices.keys().min()
	var sell:String=addresses[low]
	assert(prices[high]>prices[low] and lives[high]>lives[low] and sell)
	g.position=Jobs.location("smith")
	g.town.align(g.position)
	assert(g.contracts.neighbor(g)=="smith")
	var coins:=g.market.purse
	assert(not g.market.trade(g,"axe2",false,1,sell))
	print("Trade ",coins," → ",g.market.purse," ",prices," ",g.workshop.tools.axe)
	assert(g.market.purse==coins+prices[low] and g.workshop.tools.axe.form.quality==high)
	print("Forge · quality → bid ",prices," · quality → remaining uses ",lives," · sold one rough copy")
	checks+=1

func _initialize()->void:
	alchemy()
	forge()
	print("Foundry23 · ",checks," checks · base, supply, forge and alchemy")
	quit(0 if checks==9 else 1)
