extends SceneTree
# Current registered content, not API names, cosmetics or nested item copies.
const J:=preload("res://modules/game/journey.gd")
const Town:=preload("res://modules/game/quayside.gd")
const Fauna:=preload("res://modules/art/tidelings.gd")
const Sound:=preload("res://modules/audio/soundscape.gd")

func _initialize()->void:
	var g:=J.new("Парус",7,true)
	var r:=g.skills.rpg
	var art:=0
	var kind:={}
	var per:={}
	var ranks:=0
	var known:={}
	for id:String in r.TREE:
		var row:Dictionary=r.TREE[id]
		kind[row.type]=kind.get(row.type,0)+1
		per[row.track]=per.get(row.track,0)+1
		ranks+=row.cap
		if id in g.techniques.ARTS:art+=1
	assert(art==kind.active and per.size()==13)
	for path in per:assert(per[path]==40)
	var shops:={}
	var sources:={}
	for id:String in g.workshop.recipes:
		var recipe:Array=g.workshop.recipes[id]
		shops[recipe[1]]=shops.get(recipe[1],0)+1
		known[recipe[2]]=true
	var arms:=J.Data.Arsenal
	var classified:={}
	var families:={}
	for id:String in arms.LIFE:
		var rarity:=g.Data.rarity(id)
		var family:=g.Data.Arsenal.family(id)
		families[family]=families.get(family,0)+1
		classified[rarity]=classified.get(rarity,0)+1
		var supplied:=false
		for key:String in g.market.stalls:
			if id in g.market.stalls[key].items and (g.market.goods[id][0]>0 or id in g.market.SPECIAL[key]):supplied=true
		var origin:="both" if supplied and id in known else "made" if id in known else "sold" if supplied else "find"
		sources[origin]=sources.get(origin,0)+1
	var variants:=0
	for id:String in g.contracts.ROTATION:variants+=g.contracts.ROTATION[id].size()
	print("Skills ",per," · nodes ",r.TREE.size()," · ranks ",ranks," · roles ",kind)
	print("Shop ",shops," · recipes ",g.workshop.recipes.size()," · outputs ",known.size()," · tools ",g.Data.TOOLS.size()," × ",g.Data.GRADES.size())
	print("Weapon ",arms.LIFE.size()," · rarity ",classified," · origin ",sources," · families ",families)
	print("Armour ",J.Cargo.ARMOR.size()," bags ",J.Cargo.BAGS.size()," · contracts ",g.contracts.OFFERS.size()," extra variants ",variants," · routes ",Town.ROUTES.size()," · homes ",Town.HOMES.size())
	print("Fauna F16 ",Fauna.LOOK.size()," · carriers ",g.ecology.Frontier.ROLES.size()," · depths ",g.depths.BASE.size())
	for id:String in Fauna.LOOK:
		assert(id in Sound.CALLS and g.ecology.Frontier.ROLES[id].sound in Sound.Bank.INDEX)
		assert(g.ecology.Frontier.ROLES[id].sound not in ["water","rain","fire","wind","forest","cave","town"])
		var actor:=J.Ecology.Creature.new()
		actor.kind=id
		for level in 3:
			var model:=Fauna.new()
			model.build(id,level)
			for i in 144:
				actor.speed=0 if i<32 else 2.4
				actor.state="sleep" if i<24 else "run"
				actor.winding=i in range(90,110)
				model.advance(1./30,actor)
				assert(model.pose.transform.is_finite() and model.bones.size()==3)
				for node in model.bones:assert(node.transform.is_finite())
			model.free()
	print("Locomotion 22 × 3 × 144, 3 batches per creature, no loops in ambient voice pool")
	quit()
