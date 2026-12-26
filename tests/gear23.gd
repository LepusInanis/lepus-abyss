extends SceneTree
## Fixture materials, training and adjacency. All rolls, work, transfers,
## credit, serials, conservation, wear, repair and reload checks are real.
const Save:=preload("res://modules/core/save_slot.gd")
const Steps:=preload("res://tests/production_steps.gd")
const Card:=preload("res://modules/game/appraisal.gd")
const Journey:=Save.Journey
const Parcel:=Journey.Parcel

class Customer extends "res://modules/game/commissions.gd":
	func neighbor(_g:RefCounted)->String:return "smith"

func restore(g: Journey) -> Journey:
	var copy:=Save.new().decode_text(Save.serialize(g))
	assert(copy)
	assert(g.cargo.pieces==copy.cargo.pieces)
	assert(g.market.encode()==copy.market.encode())
	return copy

func find(g: Journey,key: String,ordinal:int=0) -> String:
	g.cargo.sync(g.inventory,g.workshop.tools)
	for addr:String in g.cargo.cells:
		var row:Array=g.cargo.cells[addr]
		if row[0]==key and (not ordinal or g.Cargo.ordinal(row)==ordinal):return addr
	return ""

func gear() -> Journey:
	var g:=Journey.new("Свет",3,true)
	g.encounter.mode=2
	g.guide.configure(false)
	g.site.add("chest",Vector2.RIGHT,0)
	g.site.add("forge",Vector2(-1,1),0)
	g.skills.award("craft",640,"smith")
	return g

func craft(g: Journey,key: String) -> void:
	if g.missing_print(key):
		# Exercise the gate and consume a real manuscript in this gear fixture.
		assert(not g.begin_order(key))
		var scroll:String=g.Data.Folio.SHEETS[key][0]
		g.inventory[scroll]=1
		assert(g.learn_print(scroll)=="" and g.inventory[scroll]==0)
	var r:Array=g.workshop.recipes[key]
	if r[1]=="bench" and not g.station_ready("bench"):g.site.add("bench",Vector2(-1,-1),0)
	for material:String in r[0]:
		g.inventory[material]=g.inventory.get(material,0)+r[0][material]
	g.vitals.stamina=g.vitals.max_stamina
	var why:=Steps.craft(g,key)
	assert(not why,key+" · "+why)
	assert((r[2] in g.workshop.tools if r.size()==5 else g.inventory.get(r[2],0)>0),key)

func copies() -> void:
	var g:=gear()
	craft(g,"sword")
	assert(g.equip("sword"))
	var first:int=g.encounter.temper.sword
	for i in 12:g.encounter.wear(g.inventory)
	var left:=g.encounter.remaining("sword")
	craft(g,"sword")
	var second:=find(g,"sword",1)
	assert(second and g.cargo.choose(g,g.cargo.cells[second]))
	g.encounter.wear(g.inventory)
	var worn:=g.encounter.remaining("sword")
	assert(worn>left)
	g=restore(g)
	var old:=find(g,"sword",1)
	assert(Parcel.packet(g,old).left==left)
	assert(not Parcel.new(g).exchange(g,"chest/0",old,"box:0",1))
	assert(g.encounter.remaining("sword")==worn and g.hand=="sword")
	g=restore(g)
	assert(not Parcel.new(g).exchange(g,"chest/0","box:0","bag.field:10",1))
	assert(g.site.parts[0].box.is_empty())
	var p:=Parcel.packet(g,"bag.field:10")
	assert(p.temper==first and p.left==left)
	assert(not Parcel.new(g).discard(g,"bag.field:10",1))
	g=restore(g)
	assert(not g.pickup_near("1") and g.pickup_near("1"))
	assert(g.inventory.sword==2 and g.encounter.remaining("sword")==worn)
	var row:Array=g.cargo.cells[find(g,"sword",1)]
	assert(g.cargo.mend(g,row))
	g.inventory.ingot=1
	assert(not g.cargo.mend(g,row))
	assert(g.encounter.remaining("sword")==worn and g.inventory.ingot==0)
	assert(Parcel.packet(g,find(g,"sword",1)).left==g.Data.Arsenal.LIFE.sword)
	var malformed:Dictionary=JSON.parse_string(Save.serialize(g))
	malformed.cargo.pieces["sword@2"]={"left":8}
	assert(not Save.new().decode_text(JSON.stringify(malformed)))
	for i in worn:g.encounter.wear(g.inventory)
	assert(g.inventory.sword==1 and g.encounter.remaining("sword")==60 and g.encounter.temper.sword==first)
	g=restore(g)
	assert(not g.cargo.pieces)
	print("Two distinct crafted swords · before ",left,", ",worn," · after promotion ",g.encounter.remaining("sword"))

func sales()->void:
	var g:=gear()
	g.contracts=Customer.new()
	var m:=g.market
	m.purse=1500
	for key:String in ["axe","axe1","pick","pick1","copper_sword","sword","copper_spear","spear","armor.helm"]:
		var qty:int=m.stalls.smith.items[key]
		var balance:int=m.funds("smith")+m.purse
		assert(not m.trade(g,key,true,1),key)
		assert(qty-m.stalls.smith.items[key]==1)
		assert(m.funds("smith")+m.purse==balance)
		assert(m.copies(g,key).size()==1)
	for key:String in ["axe2","pick2","steel_sword","steel_spear"]:
		for tick in 50:
			if m.stalls.smith.items[key]:break
			m.advance(220.)
		assert(m.stalls.smith.items[key]==1,key)
		assert(not m.trade(g,key,true,1),key)
		assert(m.trade(g,key,true,1))
		assert(not m.stalls.smith.items[key])
	assert(g.equip("steel_spear"))
	var full:=m.price(g,"steel_spear",false)
	for i in 43:g.encounter.wear(g.inventory)
	var bid:=m.price(g,"steel_spear",false)
	assert(full>bid)
	var coins:=m.purse
	assert(not m.trade(g,"steel_spear",false,1))
	assert(m.purse==coins+bid and g.hand=="fists" and not g.inventory.steel_spear and not m.stalls.smith.items.steel_spear)
	assert(g.workshop.tools.axe.spares.size()==2)
	assert(not m.trade(g,"axe1",false,1))
	assert(g.workshop.tools.axe.spares[0].grade==2)
	g=restore(g)
	assert(g.market.purse==coins+bid+9 and not g.encounter.durability.has("steel_spear"))
	print("Shop · grade I–III × four families · fresh spear bid ",full," · worn ",bid)

func archive()->void:
	var g:=gear()
	g.inventory.sword=2
	g.encounter.durability.sword=17
	var legacy:Dictionary=JSON.parse_string(Save.serialize(g))
	legacy.cargo.erase("pieces")
	for row:Array in legacy.cargo.cells.values():
		if row[0]=="sword":row.resize(2)
	legacy.version=13
	# v13 had neither separate artisan knowledge nor physical print offers.
	legacy.erase("artisans")
	for key:String in g.market.ARRIVALS.keys()+g.Data.Folio.GOODS.keys():
		legacy.market.goods.erase(key)
		for route:Dictionary in legacy.market.routes.values():
			if "goods" in route:route.goods.erase(key)
	g=Save.new().decode_text(JSON.stringify(legacy))
	assert(g and g.encounter.remaining("sword")==17)
	assert(Parcel.packet(g,find(g,"sword",1)).left==60)
	g=restore(g)
	assert(g.inventory.sword==2 and not g.cargo.pieces)
	print("Legacy v13 · first worn / second new, old market schedules")

func _initialize()->void:
	copies()
	sales()
	archive()
	var total:=0
	var families:={}
	for key:String in Journey.Data.Arsenal.LIFE:
		var g:=gear()
		var family:=g.Data.Arsenal.family(key)
		if family not in families:families[family]=[]
		if key in g.Data.Arsenal.RELICS:
			assert(key not in g.workshop.recipes and g.Data.rarity(key)==(4 if key in g.Data.Arsenal.HEIRLOOMS else 3))
			g.encounter.loot.drop(g.position,{key:1},"cache")
			assert(not g.pickup_near("1") and g.pickup_near("1"))
		else:
			craft(g,key)
			total+=1
			families[family].append(g.Data.Arsenal.WEAPONS[key].tier)
		assert(g.equip(key))
		g.encounter.wear(g.inventory)
		var item:=Parcel.packet(g,find(g,key))
		assert(item.left<g.Cargo.limit_of(key) and Card.details(g,item))
	for key:String in ["axe","pick"]:
		var g:=gear()
		for grade in 3:
			craft(g,key+str(grade))
			assert(g.workshop.grade(key)==grade)
			g.workshop.wear(key)
		assert(g.workshop.tools[key].spares.size()==2)
	var g:=gear()
	craft(g,"armor.scale")
	assert(not g.cargo.dress("armor.scale",g.inventory,g.workshop.tools))
	g.update_temperature(0)
	var armor:=g.vitals.plating
	for i in 8:g.vitals.hurt(1,g.vitals.CAUSES[7])
	g.update_temperature(0)
	assert(g.vitals.plating.x<armor.x)
	g=restore(g)
	assert(not g.cargo.dress("armor.scale",g.inventory,g.workshop.tools))
	var item:=Parcel.packet(g,find(g,"armor.scale"))
	assert(item.left<=g.Cargo.limit_of(item.id)-8 and "temper" in item and Card.rank_of(item)==2)
	g.inventory.berry=2
	g.vitals.food=72
	g.encounter.guard=.4
	assert(Card.consume(g,"berry") and g.inventory.berry==2)
	g.encounter.guard=0
	assert(not Card.consume(g,"berry") and g.inventory.berry==1 and g.vitals.food>72)
	g.encounter.loot.drop(g.position,{"moonstone":5,"elixir.tide":1,"elixir.tide.prime":2})
	assert(not g.pickup_near("1","moonstone",2) and g.stock("1").moonstone==3)
	assert(not g.pickup_near("1") and g.inventory.moonstone==5)
	g=restore(g)
	assert(g.inventory["elixir.tide"]==1 and g.inventory["elixir.tide.prime"]==2)
	if g.has_method("drink_elixir"):
		g.vitals.stamina=45
		assert(not Card.consume(g,"elixir.tide") and g.vitals.stamina>45)
		assert(Card.consume(g,"elixir.tide.prime") and g.inventory["elixir.tide.prime"]==2)
	print("Gear23 OK · crafted ",total," weapon designs ",families," · wear, repair, loot, caches, quality, transfer, restrictions")
	quit()
