extends SceneTree
const Save := preload("res://modules/core/save_slot.gd")

func _initialize() -> void:
	var g := Save.Journey.new("Резец",3,true)
	g.guide.configure(false)
	g.encounter.mode = 1
	g.vitals.mode = 1
	var r := g.skills.rpg
	assert(r.valid_graph(r.TREE))
	for path: String in r.SOURCES:
		r.earn(path,r.threshold(16,path))
		var points := r.available(path)
		var n := 0
		for id: String in r.TREE:
			if r.TREE[id].track==path:
				assert(r.invest(id),id)
				n+=1
		assert(n==16 and r.available(path)==points-16)
	g.apply_stats()
	assert(g.build_cost("base").stone==2 and g.build_cost("wall").wood==1)
	assert(g.make_order("sword",false,false).precision>30)
	assert(g.make_order("ingot",false,false).skill>=0.08)
	g.inventory.stew=1
	g.vitals.fatigue=50
	g.vitals.stamina=30
	assert(g.eat("stew") and g.vitals.fatigue==38 and g.vitals.stamina==60 and g.meals==4)
	g.vitals.stamina=10
	assert(g.second_wind() and g.vitals.stamina==71 and r.cooldown==60)
	var rates := {}
	for product: String in g.market.GOODS:
		rates[product]=g.market.price(g,product,true)
		assert(g.market.price(g,product,false)<rates[product],product)
	var copy := Save.new().decode_text(Save.serialize(g))
	assert(copy and copy.skills.rpg.ranks==r.ranks and copy.skills.rpg.spent.is_empty())
	r.ranks.clear()
	for item: String in rates:
		assert(g.market.price(g,item,false)<rates[item],item)
	assert(r.available("engineer")==16 and g.build_cost("wall").wood==2)
	var raw: Dictionary = JSON.parse_string(Save.serialize(copy))
	raw.skills.rpg.talents.erase("line")
	assert(not Save.new().decode_text(JSON.stringify(raw)))
	print("Talents20 OK · 13 paths × 16 reachable, independent budgets, multi-path save, forged, cook, builder, adventurer, market")
	quit()
