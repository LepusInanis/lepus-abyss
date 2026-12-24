extends RefCounted
## Per-save stall in the tide square. Columns: initial quantity, ask, bid.
const NEW_STOCK := {"shirt":[4,8,3],"boots":[3,8,3],"bag.field":[3,12,5],
	"armor.cuirass_leather":[2,27,12],"bait":[18,1,0],"spinner":[3,10,3],"stew":[6,4,1]}
const GOODS := {"ingot":[4,14,7],"ore":[8,5,2],"copper_ore":[8,5,2],"copper":[5,12,6],
	"ash":[5,6,3],"wood":[12,3,1],"stone":[10,3,1],"board":[4,7,3],"handle":[4,6,3],
	"perch":[0,9,5],"mullet":[0,12,7],"trout":[0,16,9],"moonfish":[0,35,20],
	"hide":[0,9,5],"white_hide":[0,56,32],"heart_shard":[0,41,22],"moonstone":[0,39,21],
	"resin":[0,7,4],"quartz":[0,12,6],"wheat":[0,7,4],"radish":[0,6,3],"berry":[0,5,2]}
const DAY := 480.0
var goods:=GOODS.merged(NEW_STOCK)
var purse:=0
var budget:=180
var stock:={}
var until:=DAY
var credit:=12

func _init()->void:
	for key:String in goods:stock[key]=goods[key][0]

func advance(dt:float)->void:
	until-=dt
	if until<=0:
		var days:=1+floori(-until/DAY)
		until+=days*DAY
		credit=12
		budget=maxi(budget,180)
		for key:String in goods:
			stock[key]=int(move_toward(stock[key],goods[key][0],days*2))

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

func trade(g:RefCounted,key:String,buy:bool,n:int)->String:
	if not g.at_market():return "Подойдите к торговцу"
	if key not in goods or n<1 or n>99:return "Уточните количество"
	var total:=price(g,key,buy)*n
	var signum:=1 if buy else -1
	if buy:
		if n>stock[key]:return "Недостаточно товара"
		if total>purse:return "Не хватает монет"
		var why:String=g.room(key,n)
		if why:return why
	else:
		if n>g.inventory.get(key,0)-int(key in g.cargo.worn.values()):return "Нет такого количества в сумках"
		if total<=0:return "Нет спроса на этот товар"
		if total>budget:return "У торговца не хватает монет"
	g.inventory[key]=g.inventory.get(key,0)+signum*n
	g.cargo.sync(g.inventory,g.workshop.tools)
	stock[key]-=signum*n
	purse-=signum*total
	budget+=signum*total
	var xp:=mini(credit,mini(n,total)+g.skills.rpg.rank("account"))
	credit-=xp
	g.skills.rpg.earn("merchant",xp)
	return ""

func encode()->Dictionary:
	return {"coins":purse,"budget":budget,"goods":stock,"left":until,"xp":credit}

func valid(v:Variant, cap:int)->bool:
	return v is float and is_finite(v) and v>=0 and v<=cap and v==floorf(v)

func restore(row:Variant,legacy:bool=false)->bool:
	if not row is Dictionary or not row.get("goods") is Dictionary:return false
	if not valid(row.get("coins"),100000000) or not valid(row.get("budget"),100000000) or not valid(row.get("xp"),12):return false
	if not row.get("left") is float or not is_finite(row.left) or row.left<=0 or row.left>DAY:return false
	for key:String in goods:
		if legacy and key in NEW_STOCK and key not in row.goods:continue
		if not valid(row.goods.get(key),10000000):return false
		stock[key]=int(row.goods[key])
	purse=int(row.coins)
	budget=int(row.budget)
	until=row.left
	credit=int(row.xp)
	return true
