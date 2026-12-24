extends RefCounted
## Port supply, in world seconds. A different ledger per counter. Columns: initial quantity, ask, bid.
const Data:=preload("res://modules/game/catalog.gd")
# No buyback of instanced tools. Products with zero baseline are demand only,
# unless explicitly supplied as a specialty. There is no passive rare loot.
const EXTRAS:={"axe":[3,8,0],"pick":[3,8,0],"rod":[3,8,0],"bag.pouch":[4,6,2],
	"bag.satchel":[3,10,4],"bag.creel":[3,9,3],"armor.hood":[3,9,3],"armor.bracers":[2,12,4],
	"supper":[4,7,2],"meat":[3,5,2],"club":[2,12,0],"dagger":[2,16,0],"fiber":[6,4,1]}
const STORES:={
	"smith":["axe","pick","sword","shield","spear","club","dagger","ore","ingot","copper_ore","copper","armor.bracers"],
	"pilot":["rod","bait","spinner","bag.creel","perch","mullet","trout","moonfish"],
	"tailor":["shirt","boots","bag.pouch","bag.satchel","bag.field","armor.cuirass_leather","armor.hood","armor.cloak","hide","white_hide"],
	"joiner":["bow","wood","ash","handle","board","fiber"],
	"herbalist":["wrap","bait","berry","resin","wheat","radish","quartz"],
	"host":["stew","flask","supper","meat","perch","radish","wheat","berry"],
	"seller":["shirt","boots","bag.field","armor.cuirass_leather","perch","trout","mullet","moonfish","flask","stew","stone","ore","ingot","copper","wood","wheat","resin","quartz","moonstone","heart_shard"]}
const SUPPLY:={"sword":[1,42,0],"shield":[1,23,0],"spear":[1,31,0],"bow":[1,28,0],
	"wrap":[5,5,1],"flask":[3,6,2],"armor.cloak":[1,19,7]}
# One specialty is unloaded per ship in addition to ordinary provisions.
const SPECIAL:={"smith":["spear","shield","armor.bracers"], "pilot":["spinner","bag.creel"],
	"tailor":["armor.cloak","bag.satchel","armor.hood"], "joiner":["bow","ash"],
	"herbalist":["resin","radish","berry"], "host":["supper","meat"],
	"seller":["copper","quartz","resin"], "square":["board","spinner","ash","copper"]}
const NEW_STOCK := {"shirt":[4,8,3],"boots":[3,8,3],"bag.field":[3,12,5],
	"armor.cuirass_leather":[2,27,12],"bait":[18,1,0],"spinner":[3,10,3],"stew":[6,4,1]}
const GOODS := {"ingot":[4,14,7],"ore":[8,5,2],"copper_ore":[8,5,2],"copper":[5,12,6],
	"ash":[5,6,3],"wood":[12,3,1],"stone":[10,3,1],"board":[4,7,3],"handle":[4,6,3],
	"perch":[0,9,5],"mullet":[0,12,7],"trout":[0,16,9],"moonfish":[0,35,20],
	"hide":[0,9,5],"white_hide":[0,56,32],"heart_shard":[0,41,22],"moonstone":[0,39,21],
	"resin":[0,7,4],"quartz":[0,12,6],"wheat":[0,7,4],"radish":[0,6,3],"berry":[0,5,2]}
const DAY := 480.0
var goods:=GOODS.merged(NEW_STOCK).merged(EXTRAS).merged(SUPPLY)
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
				if key in offers:target=maxi(1,target+1) if feature==key else 0
				var available:int=shop.items[key]
				var batch:=2 if available>target or id=="square" else 1+(id+key+str(shop.turn)).hash()%4
				shop.items[key]=int(move_toward(available,target,batch))
			if id=="square":budget=maxi(budget,180)
			else:shop.funds=maxi(shop.funds,180)
		due=minf(due,shop.arrival)

func counter(g:RefCounted)->String:
	var id:String=g.contracts.neighbor(g)
	return id if id in STORES else "square"

func funds(id:String)->int:
	return budget if id=="square" else stalls[id].funds

func price(g:RefCounted,key:String,buy:bool)->int:
	var row:Array=goods[key]
	var r: RefCounted = g.skills.rpg
	var bid := int(row[2])
	var ask := floori(row[1]*0.8) if r.rank("bargain") else int(row[1])
	if key in ["mullet","perch","trout","moonfish"]: bid += int(r.rank("fresh"))
	if key in ["ingot","copper"]: ask -= 2*int(r.rank("foundry"))
	if key in ["ore","copper_ore"]: ask -= int(r.rank("ore_trade"))
	if key in ["wheat","radish","berry"]: bid += int(r.rank("harvest_fair"))
	if key in ["hide","white_hide"]: bid += 2*int(r.rank("furrier"))
	if key in ["moonstone","heart_shard","moonfish"]: bid += 3*int(r.rank("auction"))
	# Always keep the spread positive even across free talent refunds.
	# Conservative min ask for each product also bounds bids with no perks.
	var ceiling := maxi(row[2]+1,floori(row[1]*0.8))
	bid = mini(bid,ceiling-1)
	return maxi(bid+1,ask) if buy else bid

func shelves(g:RefCounted)->Array:
	var shop:String=g.contracts.neighbor(g)
	if shop in STORES:return STORES[shop]
	return NEW_STOCK.keys()+GOODS.keys()

func trade(g:RefCounted,key:String,buy:bool,n:int)->String:
	if not g.at_market():return "Подойдите к торговцу"
	if key not in shelves(g) or n<1 or n>99:return "Уточните количество"
	var id:=counter(g)
	var items:Dictionary=stalls[id].items
	var cash:=funds(id)
	var total:=price(g,key,buy)*n
	var signum:=1 if buy else -1
	var tool:=key in Data.TOOLS
	if tool and (not buy or n!=1 or key in g.workshop.tools):return "Только первый инструмент · по одной штуке"
	if buy and cash>100000000-total:return "Касса заполнена"
	if not buy and (purse>100000000-total or items[key]>10000000-n):return "Нет места в кошельке или на складе"
	if buy:
		if n>items[key]:return "Недостаточно товара"
		if total>purse:return "Не хватает монет"
		var why:=""
		if tool:
			var planned:Dictionary=g.workshop.tools.duplicate()
			planned[key]={"grade":0,"left":Data.GRADES[0].uses}
			why=g.cargo.problem(g.inventory,planned)
		else:why=g.room(key,n)
		if why:return why
	else:
		if n>g.inventory.get(key,0)-int(key in g.cargo.worn.values()):return "Нет такого количества в сумках"
		if total<=0:return "Нет спроса на этот товар"
		if total>cash:return "У торговца не хватает монет"
	if tool:
		g.workshop.tools[key]={"grade":0,"left":Data.GRADES[0].uses}
		g.offer_slot(key)
	else:g.inventory[key]=g.inventory.get(key,0)+signum*n
	g.cargo.sync(g.inventory,g.workshop.tools)
	items[key]-=signum*n
	purse-=signum*total
	if id=="square":budget+=signum*total
	else:stalls[id].funds+=signum*total
	var xp:=mini(credit,mini(n,total)+g.skills.rpg.rank("account"))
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

func restore(row:Variant,legacy:bool=false,required:bool=false)->bool:
	if not row is Dictionary or not row.get("goods") is Dictionary:return false
	if not valid(row.get("coins"),100000000) or not valid(row.get("budget"),100000000) or not valid(row.get("xp"),12):return false
	if not row.get("left") is float or not is_finite(row.left) or row.left<=0 or row.left>DAY:return false
	for key:String in goods:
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
		if record.goods.size()!=shop.items.size():return false
		shop.funds=int(record.cash)
		for item:String in shop.items:
			if not valid(record.goods.get(item),10000000):return false
			shop.items[item]=int(record.goods[item])
	return true
