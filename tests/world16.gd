extends SceneTree
const Save:=preload("res://modules/core/save_slot.gd")
const Journey:=Save.Journey
const Land:=Journey.Island.Land
const Path16:=preload("res://tests/path16.gd")
var g:Journey
var travelled:=0.0
func walk(to:Vector2)->void:
	var path:=Path16.route(g,to)
	assert(path.size()>0,"No route "+str(g.position)+"->"+str(to))
	for p in path:
		for i in 500:
			var d:=p-g.position
			if d.length()<0.078:break
			var old:=g.position
			g.walk(d.normalized().rotated(PI/4),minf(d.length()/3.7,0.05))
			travelled+=g.position.distance_to(old)
		assert(g.position.distance_to(p)<0.08,str(g.position)+" blocked towards "+str(p))

func _initialize()->void:
	var save:=Save.new("user://frontier.json")
	for seed in ["Посвящение","Маяк","Рыба","Олень","Ива","Песок"]:
		g=Journey.new(seed,3,true)
		g.guide.configure(false)
		walk(Vector2(-38,0))
		walk(Vector2(-62,0))
		walk(Vector2(-95,0))
		assert(g.at_gate())
		assert(not g.regions.allowed("gather",g.position) and not g.regions.allowed("build",g.position))
		walk(Vector2(-127,-1))
		walk(Vector2(-161,-16))
		walk(Vector2(-161,-28.5))
		assert(not g.site.reachable(Vector2(-152,-26),g.position))
		var id:=g.nearest()
		assert(g.island.objects[id].resource=="moonstone")
		assert(g.island.erase(id))
		g.removed.append(id)
		walk(Vector2(-161,-16))
		walk(Vector2(-95,0))
		assert(g.at_gate() and not g.island.resolve_resource(id))
		assert(save.write(g)==OK)
		g=save.read_game()
		assert(g and g.at_gate() and not g.island.resolve_resource(id))
		print(seed," · round trip ",roundi(travelled)," m · ",g.island.distant.size()," resident")
		travelled=0
	g.visit=Journey.District.new(true)
	var m:=g.market
	assert(m.trade(g,"ore",true,1))
	g.visit.walk.move(Vector3(-5.1,0,0))
	assert(g.visit.at_stall(),str(g.visit.walk.position))
	assert(m.trade(g,"ingot",true,1).contains("монет"))
	g.inventory.trout=3
	assert(not m.trade(g,"trout",false,3))
	assert(m.purse==27 and m.stock.trout==3)
	g.cargo.limit=1
	assert(m.trade(g,"ingot",true,1).contains("Перегруз") and m.purse==27)
	g.apply_stats()
	# Twenty light stacks occupy every field slot without reaching the weight limit.
	var original := g.inventory.duplicate()
	for item: String in ["ash","copper","ore","wood","stone","board","handle","resin","wheat","radish",
			"berry","perch","mullet","hide","quartz","shell","feather","fang","bone","copper_ring"]:
		g.inventory[item] = 1
	g.cargo.sync(g.inventory,g.workshop.tools)
	assert(g.cargo.cells.size() == 20 and g.cargo.excess.is_empty())
	var ledger := m.encode().duplicate(true)
	var full := g.inventory.duplicate()
	assert(m.trade(g,"ingot",true,1).contains("ячеек"))
	assert(m.encode() == ledger and g.inventory == full)
	g.inventory = original
	g.cargo.sync(g.inventory,g.workshop.tools)
	assert(not m.trade(g,"ingot",true,1))
	assert(not m.trade(g,"ingot",false,1) and m.purse<27)
	g.inventory.wood=6
	assert(not m.trade(g,"wood",false,6))
	assert(g.skills.rpg.invest("bargain"))
	assert(m.price(g,"ingot",true)==11)
	assert(save.write(g)==OK)
	var r:=save.read_game()
	assert(r and not save.recovered and r.visit.at_stall() and r.market.purse==m.purse and r.market.stock==m.stock)
	r.market.advance(480)
	assert(r.market.stock.trout==1 and r.market.purse==m.purse)
	for x in range(-65,-1060,-12):
		g.island.stream_around(Vector2(x,12))
		assert(g.island.distant.size()<=81)
	print("Trade, preflight, purse, finite restock, westward paging OK")
	quit()
