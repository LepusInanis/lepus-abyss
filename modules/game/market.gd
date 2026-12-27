extends RefCounted
## Port supply, in world seconds. A different ledger per counter. Columns: initial quantity, ask, bid.
const Data:=preload("res://modules/game/catalog.gd")
# Gear sold for salvage is dismantled. A zero baseline is demand only,
# unless explicitly supplied as a specialty. There is no passive rare loot.
const EXTRAS:={"axe":[3,8,0],"pick":[3,8,0],"rod":[3,8,0],"bag.pouch":[4,6,2],
	"bag.satchel":[3,10,4],"bag.creel":[3,9,3],"armor.hood":[3,9,3],"armor.bracers":[2,12,4],
	"supper":[4,7,2],"meat":[3,5,2],"club":[2,12,0],"dagger":[2,16,0],"fiber":[6,4,1]}
const SPECIALISTS := {
	"barbed_bow":[1,16,5],
	"rim_shield":[1,49,13],
	"oak_battleaxe":[1,22,6],
	"iron_battleaxe":[1,47,14],
	"iron_maul":[1,48,15],
	"nameless_sword":[0,272,81],
	"fault_warpick":[0,346,110],
	"echo_shield":[0,342,112],
	"armor.angler":[2,17,4],
	"armor.scout":[1,29,8],
	"armor.apron":[1,41,12],
	"armor.gloves":[1,32,8],
	"armor.laces":[2,16,4],
	"armor.strap":[1,18,4],
	"armor.sash":[1,33,8],
	"armor.mantle":[0,146,40],
	"armor.aegis":[0,299,96],
	"fine_iron":[1,29,10],
}
const ARRIVALS := {
	"elixir.tide":[3,13,6],
	"elixir.tide.prime":[0,19,9],
	"elixir.hearth":[2,17,9],
	"elixir.hearth.prime":[0,25,13],
	"elixir.edge":[2,24,12],
	"elixir.edge.prime":[0,36,18],
	"elixir.sap":[1,26,13],
	"elixir.sap.prime":[0,39,19],
	"elixir.moon":[0,47,27],
	"elixir.moon.prime":[0,70,40],
	"steel":[0,31,16],
	"heartwood":[1,15,7],
	"fat":[2,8,4],
	"scale":[2,6,3],
	"copper_sword":[1,24,8],
	"steel_sword":[0,127,42],
	"copper_spear":[1,24,8],
	"steel_spear":[0,127,42],
	"stone_maul":[1,24,8],
	"steel_maul":[0,162,54],
	"copper_warpick":[1,24,8],
	"warpick":[1,51,17],
	"steel_warpick":[0,127,42],
	"bone_dirk":[1,24,8],
	"dirk":[1,51,17],
	"steel_dirk":[0,127,42],
	"copper_sabre":[1,24,8],
	"sabre":[1,51,17],
	"steel_sabre":[0,127,42],
	"longbow":[0,127,42],
	"tower":[0,127,42],
	"tide_sabre":[0,180,60],
	"roost_spear":[0,180,60],
	"amber_maul":[0,180,60],
	"armor.gambeson":[1,21,7],
	"armor.mail":[1,61,20],
	"armor.scale":[0,136,45],
	"armor.cap":[1,21,7],
	"armor.helm":[1,61,20],
	"armor.gauntlets":[0,136,45],
	"armor.sandals":[1,21,7],
	"armor.sabatons":[1,61,20],
	"battleaxe":[1,53,18],
	"maul":[1,53,18],
	"armor.greaves_iron":[1,53,18],
	"armor.pauldrons_leather":[1,53,18],
	"axe1":[1,24,9],
	"axe2":[0,69,26],
	"pick1":[1,24,9],
	"pick2":[0,69,26],
	"rod1":[1,24,9],
	"rod2":[0,69,26],
}
const STORES:={
	"smith":["rim_shield","iron_battleaxe","iron_maul","nameless_sword","armor.aegis","fault_warpick","echo_shield","fine_iron","steel","copper_sword","steel_sword","copper_spear","steel_spear","steel_maul","copper_warpick","warpick","steel_warpick","dirk","steel_dirk","copper_sabre","sabre","steel_sabre","tower","tide_sabre","roost_spear","amber_maul","armor.mail","armor.scale","armor.helm","armor.gauntlets","armor.sabatons","battleaxe","maul","armor.greaves_iron","armor.pauldrons_leather","axe1","axe2","pick1","pick2","axe","pick","sword","shield","spear","club","dagger","ore","ingot","copper_ore","copper","armor.bracers","print.saber","print.reed","print.pick","print.oath","print.shell"],
	"pilot":["rod1","rod2","rod","bait","spinner","bag.creel","perch","mullet","trout","moonfish","print.line"],
	"tailor":["armor.angler","armor.scout","armor.apron","armor.gloves","armor.laces","armor.strap","armor.sash","armor.mantle","armor.gambeson","armor.cap","armor.sandals","shirt","boots","bag.pouch","bag.satchel","bag.field","armor.cuirass_leather","armor.hood","armor.cloak","hide","white_hide","print.pack","print.cloak"],
	"joiner":["barbed_bow","oak_battleaxe","heartwood","stone_maul","bone_dirk","longbow","bow","wood","ash","handle","board","fiber","print.beam","print.rule"],
	"herbalist":["elixir.tide","elixir.tide.prime","elixir.hearth","elixir.hearth.prime","elixir.edge","elixir.edge.prime","elixir.sap","elixir.sap.prime","elixir.moon","elixir.moon.prime","fat","scale","wrap","bait","berry","resin","wheat","radish","quartz","print.focus"],
	"host":["stew","flask","supper","meat","perch","radish","wheat","berry","print.broth"],
	"seller":["shirt","boots","bag.field","armor.cuirass_leather","perch","trout","mullet","moonfish","flask","stew","stone","ore","ingot","copper","wood","wheat","resin","quartz","moonstone","heart_shard"]}
const SUPPLY:={"sword":[1,42,0],"shield":[1,23,0],"spear":[1,31,0],"bow":[1,28,0],
	"wrap":[5,5,1],"flask":[3,6,2],"armor.cloak":[1,19,7]}
# One specialty is unloaded per ship in addition to ordinary provisions.
const SPECIAL:={"smith":["spear","shield","armor.bracers","steel_sword","steel_warpick","steel_maul","steel_spear","tower","armor.gauntlets","steel_dirk","axe2","pick2"], "pilot":["spinner","bag.creel","rod2"],
	"tailor":["armor.mantle","armor.cloak","bag.satchel","armor.hood","hide"], "joiner":["bow","ash","longbow"],
	"herbalist":["resin","radish","berry","wheat"], "host":["supper","meat"],
	"seller":["copper","quartz","resin"], "square":["board","spinner","ash","copper"]}
const NEW_STOCK := {"shirt":[4,8,3],"boots":[3,8,3],"bag.field":[3,12,5],
	"armor.cuirass_leather":[2,27,12],"bait":[18,1,0],"spinner":[3,10,3],"stew":[6,4,1]}
const GOODS := {"ingot":[4,14,7],"ore":[8,5,2],"copper_ore":[8,5,2],"copper":[5,12,6],
	"ash":[5,6,3],"wood":[12,3,1],"stone":[10,3,1],"board":[4,7,3],"handle":[4,6,3],
	"perch":[0,9,3],"mullet":[0,12,4],"trout":[0,16,6],"moonfish":[0,35,14],
	"hide":[0,9,5],"white_hide":[0,56,32],"heart_shard":[0,41,22],"moonstone":[0,39,21],
	"resin":[0,7,4],"quartz":[0,12,6],"wheat":[0,7,4],"radish":[0,6,3],"berry":[0,5,2]}
const DAY := 480.0
var goods:=GOODS.merged(NEW_STOCK).merged(EXTRAS).merged(SUPPLY).merged(ARRIVALS).merged(SPECIALISTS).merged(Data.Folio.GOODS)
var purse:=0
var budget:=180
var stock:={}
var until:=DAY
var credit:=12

var stalls:={}
var elapsed:=0.0
var due:=INF
var origin:=""

func _init()->void:
	setup("")

func interval(id:String,turn:int)->float:
	return 256.0+float((origin+"|"+id+"|"+str(turn)).hash()%208)

func setup(seed_key:String)->void:
	origin=seed_key
	due=INF
	for key:String in goods:stock[key]=goods[key][0]
	for id:String in SPECIAL:
		var inventory:Dictionary={}
		if id=="square":inventory=stock
		else:
			for item:String in STORES[id]:inventory[item]=goods[item][0]
		var when:=interval(id,0)
		stalls[id]={"items":inventory,"funds":180,"arrival":when,"turn":0}
		due=minf(due,when)

var perks:Dictionary={}
func order_extra(key:String,turn:int)->int:
	match key:
		"handle","board":return 3 if perks.has("hold") else 0
		"bait":return 6 if perks.has("ferryman") else 0
		"flask","wrap":return 2 if perks.has("glassworks") else 0
		"elixir.tide.prime":return int(perks.has("prime_licence") and turn%3==0)
		"elixir.moon":return int(perks.has("hospital") and turn%2==0)
		"stew":return 3 if perks.has("larder") else 0
		"ingot","copper":return 2 if perks.has("convoy") else 0
	return 0

func advance(dt:float)->void:
	if dt<=0:return
	until-=dt
	if until<=0:
		until+=(1+floori(-until/DAY))*DAY
		credit=12
	elapsed+=dt
	if elapsed<due:return
	due=INF
	for id:String in stalls:
		var shop:Dictionary=stalls[id]
		while shop.arrival<=elapsed:
			shop.turn+=1
			shop.arrival+=interval(id,shop.turn)
			var offers:Array=SPECIAL[id]
			var feature:String=offers[((origin+id).hash()+shop.turn)%offers.size()]
			for key:String in shop.items:
				var target:int=goods[key][0]
				if key.begins_with("print."):
					# Merchant copies are seasonal. A guild/cipher manuscript
					# may be sold to its specialist but is never reprinted.
					if key in ["print.cloak","print.reed"]:target=int(shop.turn%3==1)
					elif target:target=int((shop.turn+key.hash())%3!=0)
				if key in offers:target=maxi(1,target+1) if feature==key else 0
				if key=="rod2" and feature==key and perks.has("broker"):target+=1
				target+=order_extra(key,shop.turn)
				var available:int=shop.items[key]
				var batch:=2 if available>target or id=="square" else 1+(id+key+str(shop.turn)).hash()%4
				shop.items[key]=int(move_toward(available,target,batch))
			var minimum:=235 if perks.has("letter_credit") else 180
			if id=="square":budget=maxi(budget,minimum)
			else:shop.funds=maxi(shop.funds,minimum)
		due=minf(due,shop.arrival)

func counter(g:RefCounted)->String:
	var id:String=g.contracts.neighbor(g)
	return id if id in STORES else "square"

func funds(id:String)->int:
	return budget if id=="square" else stalls[id].funds

const Parcel := preload("res://modules/game/parcel.gd")
const Cargo := Parcel.Cargo
const Crafting := preload("res://modules/game/crafting.gd")

# A tool recipe is an offer key only. Inventory receives the base type
# and a serialised grade, never an "axe2" material.
static func base(key: String) -> String:
	return key.left(-1) if key.left(-1) in Data.TOOLS else key

static func sample(key: String) -> Dictionary:
	var item:=base(key)
	var p:={"id":item,"n":1}
	if item in Data.TOOLS:
		p.grade=key.right(1).to_int()
		p.left=Data.GRADES[p.grade].uses
	elif Cargo.limit_of(item):p.left=Cargo.limit_of(item)
	return p

static func copies(g: RefCounted, key: String) -> Array[String]:
	var result: Array[String]=[]
	var p:=sample(key)
	for addr: String in g.cargo.cells:
		if g.cargo.cells[addr][0]!=p.id:continue
		if "grade" in p and Parcel.packet(g,addr).grade!=p.grade:continue
		result.append(addr)
	return result

func price(g:RefCounted,key:String,buy:bool,addr:String="")->int:
	var row:Array=goods[key]
	var r: RefCounted = g.skills.rpg
	var bid := int(row[2])
	var ask := floori(row[1]*0.8) if r.rank("bargain") else int(row[1])
	if key in ["supper","meat"] and g.clock<.5:ask-=r.rank("spice_route")
	if key in ["shirt","boots","armor.hood"]:ask-=r.rank("port_cloth")
	if key in ["axe","pick","rod"]:ask-=r.rank("tool_agent")
	if key in ["axe1","axe2","pick1","pick2","rod1","rod2"] and r.standing.get("harbour",0)>=10:ask-=3*r.rank("guild_bond")
	if key in ["bow","longbow"]:ask-=3*r.rank("fletcher")
	if key in ["steel","heartwood"]:bid+=3*r.rank("horse_trade")
	if key in ["quartz","resin"]:bid+=r.rank("quartz_trade")
	if key in ["mullet","perch","trout","moonfish"]: bid += int(r.rank("fresh"))
	if key in ["ingot","copper"]: ask -= 2*int(r.rank("foundry"))
	if key in ["ore","copper_ore"]: ask -= int(r.rank("ore_trade"))
	if key in ["wheat","radish","berry"]: bid += int(r.rank("harvest_fair"))
	if key in ["hide","white_hide"]: bid += 2*int(r.rank("furrier"))
	if key in ["moonstone","heart_shard","moonfish"]: bid += 3*int(r.rank("auction"))
	if not buy and Cargo.stack(base(key))==1:
		var list:=copies(g,key)
		if addr and addr not in list:return 0
		if not list:return 0
		var p:=Parcel.packet(g,addr if addr else list[0])
		if "left" in p:
			var cap:=Crafting.capacity(p) if "grade" in p else Cargo.limit_of(p.id)
			var quality: int=p.get("temper",p.get("form",{}).get("quality",50))
			var fair:=bid if bid else floori(row[1]*.38)
			bid=maxi(1,roundi(fair*(.2+.8*p.left/cap)*(.67+.0066*quality)))
			if cap>0 and p.left*4<=cap:bid+=2*r.rank("scrap_trade")
			if quality>=90:bid+=8*r.rank("antique")
			if p.left==cap and not "grade" in p:bid+=4*r.rank("surveyor")
	if key.begins_with("bag."):ask-=r.rank("bales")
	if key in ["armor.mail","armor.scale","armor.greaves_iron"]:ask-=4*r.rank("wholesale")
	if key.begins_with("elixir."):
		ask-=2*r.rank("stickers")
		if key.ends_with(".prime"):bid+=3*r.rank("apothecary")
	if key in ["handle","board"]:ask-=r.rank("carter")
	if key=="wrap":ask-=r.rank("firstaid")
	if bid and key.begins_with("steel_"):bid+=6*r.rank("ironprice")
	if bid and key in ["tide_sabre","amber_maul","roost_spear"]:bid+=12*r.rank("relics")
	var ceiling := maxi(row[2]+1,floori(row[1]*0.8))
	var minimum:=maxi(1,int(row[2])+1)
	ask=maxi(ask,minimum)
	bid=mini(bid,mini(ceiling,ask)-1)
	return ask if buy else bid

func shelves(g:RefCounted)->Array:
	var shop:String=g.contracts.neighbor(g)
	if shop in STORES:return STORES[shop]
	return NEW_STOCK.keys()+GOODS.keys()

func trade(g:RefCounted,key:String,buy:bool,n:int,addr:String="")->String:
	if not g.at_market():return "Подойдите к торговцу"
	if key not in shelves(g) or n<1 or n>99:return "Уточните количество"
	var item:=base(key)
	if buy and item in Data.Arsenal.LIFE and not g.encounter.mode:return "Охота отключена"
	var single:=Cargo.stack(item)==1
	if single and n!=1:return "Снаряжение · по одной вещи"
	var id:=counter(g)
	var items:Dictionary=stalls[id].items
	var cash:=funds(id)
	g.cargo.sync(g.inventory,g.workshop.tools)
	var total:=price(g,key,buy,addr)*n
	var signum:=1 if buy else -1
	if buy and cash>100000000-total:return "Касса заполнена"
	if not buy and (purse>100000000-total or items[key]>10000000-n):return "Нет места в кошельке или на складе"
	if buy:
		if n>items[key]:return "Недостаточно товара"
		if total>purse:return "Не хватает монет"
		if single:
			var p:=sample(key)
			var txn:=Parcel.new(g)
			if "grade" in p:
				txn.reserved+=1
				if txn.reserved>1000000000:return "Исчерпан запас номеров"
				p.serial=txn.reserved
			var why:=txn.receive(p)
			if not why:why=txn.commit(g,true)
			if why:return why
			if "grade" in p:g.offer_slot(item)
		else:
			var why:String=g.room(key,n)
			if why:return why
	else:
		if total<=0:return "Выберите свободный экземпляр в сумке"
		if total>cash:return "У торговца не хватает монет"
		if single:
			if not addr:addr=copies(g,key)[0]
			var txn:=Parcel.new(g)
			if not txn.remove(addr,Parcel.packet(g,addr)):return "Предмет недоступен"
			var why:=txn.commit(g,false)
			if why:return why
		elif n>g.inventory.get(key,0):return "Нет такого количества в сумках"
	if not single:g.inventory[key]=g.inventory.get(key,0)+signum*n
	g.cargo.sync(g.inventory,g.workshop.tools)
	# Smiths salvage gear. A sale never converts a worn rare item into
	# pristine stock, and cannot bypass a specialty's shipment.
	if buy or not single:items[key]-=signum*n
	purse-=signum*total
	if id=="square":budget+=signum*total
	else:stalls[id].funds+=signum*total
	if key in Data.Folio.GOODS:return ""
	var xp:=experience(g,n,total)
	credit-=xp
	g.skills.rpg.earn("merchant",xp)
	return ""

func encode()->Dictionary:
	var routes:Dictionary={}
	for id:String in stalls:
		var shop:Dictionary=stalls[id]
		var record:={"in":shop.arrival-elapsed,"turn":shop.turn}
		if id!="square":
			record.goods=shop.items
			record.cash=shop.funds
		routes[id]=record
	return {"coins":purse,"budget":budget,"goods":stock,"left":until,"xp":credit,"routes":routes}

func valid(v:Variant, cap:int)->bool:
	return v is float and is_finite(v) and v>=0 and v<=cap and v==floorf(v)

func restore(row:Variant,legacy:bool=false,required:bool=false,current:bool=false,modern:bool=false,folios:bool=false)->bool:
	if not row is Dictionary or not row.get("goods") is Dictionary:return false
	if not valid(row.get("coins"),100000000) or not valid(row.get("budget"),100000000) or not valid(row.get("xp"),12):return false
	if not row.get("left") is float or not is_finite(row.left) or row.left<=0 or row.left>DAY:return false
	for key:String in goods:
		if not folios and key in Data.Folio.GOODS and key not in row.goods:continue
		if not modern and key in SPECIALISTS and key not in row.goods:continue
		if not current and key in ARRIVALS and key not in row.goods:continue
		if not required and (key in EXTRAS or key in SUPPLY or (legacy and key in NEW_STOCK)) and key not in row.goods:continue
		if not valid(row.goods.get(key),10000000):return false
		stock[key]=int(row.goods[key])
	purse=int(row.coins)
	budget=int(row.budget)
	until=row.left
	credit=int(row.xp)
	elapsed=0.0
	due=INF
	if not row.has("routes") and not required:
		# The old stock remains owned by the square. Do not copy its goods
		# (which can include player sales) into seven fresh inventories.
		for id:String in stalls:
			var shop:Dictionary=stalls[id]
			shop.turn=0
			shop.arrival=until if id=="square" else interval(id,0)
			due=minf(due,shop.arrival)
		return true
	if not row.get("routes") is Dictionary or row.routes.size()!=stalls.size():return false
	for id:String in stalls:
		var record:Variant=row.routes.get(id)
		if not record is Dictionary or not valid(record.get("turn"),100000000):return false
		var remaining:Variant=record.get("in")
		if not remaining is float or not is_finite(remaining) or remaining<=0 or remaining>DAY:return false
		var shop:Dictionary=stalls[id]
		shop.arrival=remaining
		shop.turn=int(record.turn)
		due=minf(due,remaining)
		if id=="square":continue
		if not valid(record.get("cash"),100000000) or not record.get("goods") is Dictionary:return false
		if folios and record.goods.size()!=shop.items.size():return false
		for old: String in record.goods:
			if old not in shop.items:return false
		shop.funds=int(record.cash)
		for item:String in shop.items:
			if not folios and item in Data.Folio.GOODS and item not in record.goods:continue
			if not modern and item in SPECIALISTS and item not in record.goods:continue
			if not current and item in ARRIVALS and item not in record.goods:continue
			if not valid(record.goods.get(item),10000000):return false
			shop.items[item]=int(record.goods[item])
	return true

func experience(g:RefCounted,n:int,total:int)->int:
	return mini(credit,mini(n,total)+g.skills.rpg.rank("account"))
