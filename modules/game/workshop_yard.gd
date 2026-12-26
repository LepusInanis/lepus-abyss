extends RefCounted
## All actions check physical access again at commit time. No trade from
## outdoors through walls, no production on leased or public furniture.
const DENIED := "Чужая станция · постройте свою за городом"
const PRESS_RANGE := 2.8
const Parcel := preload("res://modules/game/parcel.gd")
const Crafting := preload("res://modules/game/crafting.gd")

static func borrowed(g: RefCounted, kind: String) -> bool:
	if kind=="hand":return false
	if g.visit:return g.visit.station(kind)
	return g.town.station(kind) or g.regions.at_station(kind,g.position)

static func roof(g: RefCounted, p: Vector2) -> bool:
	if g.visit or g.depths.active or g.town.walk.room:return false
	var i: int = g.site.closest(p,["roof"],1.45)
	if i<0:return false
	var d: Vector2=(g.site.parts[i].at-p).abs()
	return maxf(d.x,d.y)<=1.05

static func grade(g: RefCounted, station: String) -> int:
	if station=="hand" or not g.station_ready(station):return 0
	var i: int = g.site.closest(g.position,[station])
	if i<0:return 0
	var p: Vector2 = g.site.parts[i].at
	var j: int = g.site.closest(p,["press"],PRESS_RANGE+1.2*g.skills.rpg.rank("watermill"))
	return int(roof(g,p))+2*int(j>=0 and g.site.reachable(p,g.site.parts[j].at,j))

static func conditions(g: RefCounted, station: String) -> String:
	return ["Открытое место","Под крышей · навык +5%","Пресс · навык +10%","Крыша и пресс · навык +15%"][grade(g,station)]

static func repair_fee(g:RefCounted,station:String,grade_value:int,loss:int)->int:
	var r:RefCounted=g.skills.rpg
	var known:bool=r.standing.get("npc/"+("joiner" if station=="bench" else "smith"),0)>=3
	var off:int=r.rank("joiner_contract" if station=="bench" else "forge_contract") if known else 0
	return 2+grade_value+ceili(loss/20.0)-off

static func repair_offer(g: RefCounted, station: String) -> Dictionary:
	if station not in ["forge","furnace","bench"] or not borrowed(g,station) or g.visit:return {}
	for key: String in g.workshop.tools:
		var tool: Dictionary=g.workshop.tools[key]
		var loss := Crafting.capacity(tool)-int(tool.left)
		if loss>0:
			return {"id":key,"fee":repair_fee(g,station,tool.grade,loss)}
	return {}

static func repair(g: RefCounted, station: String, key: String) -> String:
	var offer := repair_offer(g,station)
	if offer.get("id","")!=key or key.is_empty():return "Выберите инструмент у мастера"
	if g.market.purse<offer.fee:return "Не хватает монет"
	var merchant := "joiner" if station=="bench" else "smith"
	if g.market.stalls[merchant].funds>100000000-offer.fee:return "Касса заполнена"
	g.market.purse-=offer.fee
	g.market.stalls[merchant].funds+=offer.fee
	var tool: Dictionary=g.workshop.tools[key]
	tool.left=Crafting.capacity(tool)
	return ""

static func supplies(g: RefCounted, key: String, commit: bool) -> String:
	if key not in g.workshop.recipes or key in g.jobs or g.order:return "Не нужна поставка"
	if g.missing_print(key):return "Сначала изучите свиток"
	var r: Array=g.workshop.recipes[key]
	if r[1]=="hand" or not g.station_ready(r[1]):return "Сначала подойдите к своей станции"
	var chest: int=g.site.closest(g.position,["chest"])
	if chest<0:return "Рядом нет склада"
	var slot := Parcel.chest(g,"chest/"+str(chest))
	if not slot:return "Нет доступа к складу"
	var stock: Dictionary=slot.box.duplicate(true)
	var plan: Dictionary=g.inventory.duplicate()
	var count := 0
	for item: String in r[0]:
		var need: int = r[0][item]-plan.get(item,0)
		if need<=0:continue
		for addr: String in stock.keys():
			var p: Dictionary=stock[addr]
			if p.id!=item or p.size()!=2:continue
			var n:=mini(need,p.n)
			p.n-=n
			if not p.n:stock.erase(addr)
			plan[item]=plan.get(item,0)+n
			count+=n
			need-=n
			if not need:break
		if need:return "Не хватает на складе · "+g.ITEMS[item]
	if not count:return "Материалы уже в сумке"
	var reason: String=g.cargo.problem(plan,g.workshop.tools)
	if reason:return reason
	if commit:
		slot.box=stock
		g.inventory=plan
		g.cargo.sync(g.inventory,g.workshop.tools)
	return ""

static func labor(g:RefCounted,station:String,gesture:String)->float:
	var perks:Dictionary=g.skills.rpg.ranks
	var factor:=1.
	if "stockyard" in perks and g.site.closest(g.position,["chest"])>=0:factor*=.88
	if station=="fire" and "smokehood" in perks and grade(g,station)%2:factor*=.8
	if station=="furnace" and "double_flue" in perks and g.site.closest(g.position,["forge"])>=0:factor*=.8
	if station in ["forge","furnace"] and gesture in ["pump","bellows","blow","heat","reheat"] and "airshaft" in perks and grade(g,station)%2:factor*=.5
	return factor

static func rest(g:RefCounted,sleeping:bool)->void:
	var v:RefCounted=g.vitals
	var r:RefCounted=g.skills.rpg
	if not sleeping and v.wet>.01 and v.protected:v.fatigue=maxf(0,v.fatigue-10*r.rank("rain_rest"))
	if roof(g,g.position):
		if sleeping:v.health=minf(v.max_health,v.health+12*r.rank("sleeping_bag"))
		elif v.wet<=.01:v.fatigue=maxf(0,v.fatigue-9*r.rank("eaves"))
	if v.warm and r.rank("dry_hearth"):
		v.wet=maxf(0,v.wet-.4)
		v.chill=maxf(0,v.chill-.2)
