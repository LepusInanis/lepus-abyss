extends RefCounted
## Client IDs and order IDs persist. Prices, geometry, text and prerequisites
## are never loaded from an imported world. A completed row is its receipt.
const Land := preload("res://modules/world/frontier.gd")
const Data := preload("res://modules/game/catalog.gd")
# Name, trade, street address, appearance, greeting
const PEOPLE := {
	"pilot":["Рен","Рыбак",Vector2(1.5,5),&"lepus","m",1,"Мне пора к сетям. Передадите Ладе письмо? Трактир к северо-западу, за лавкой."],
	"host":["Лада","Хозяйка трактира",Vector2(-10,-4),&"human","f",2,"К обеду нужен свежий окунь. Снасти можно собрать вручную. На рынке продают наживку."],
	"smith":["Керн","Кузнец",Vector2(8,-5),&"draconid","m",2,"Кузница у меня за спиной. За гаванью, у спуска с моста, есть железная жила."],
	"seller":["Майя","Торговка",Vector2(-7.8,5),&"lepus","f",3,"Здесь покупают снаряжение и продают улов. Мои запасы и деньги на выкуп ограничены."],
	"joiner":["Ивар","Столяр",Vector2(-13,-13),&"human","m",0,"Подгоните рукоять из дерева или ясеня на верстаке и принесите на проверку."],
	"warden":["Сай","Смотритель гильдии",Vector2(0,-10),&"draconid","f",1,"Горожане говорят, что в западном бору видели оленей. Слухи отмечаются отдельно от наблюдений."]
}
# Sender, receiver, name, item (empty for a sealed message), count, coins,
# minimum workmanship for a NEW batch, instructions.
const OFFERS := {
	"letter":["pilot","host","Письмо с пристани","",1,16,0,"Отнесите записку Ладе у трактира. Письмо хранится в журнале."],
	"timber":["warden","warden","Новые перила","wood",4,18,0,"Гильдия принимает древесину за пределами охраняемой рощи."],
	"vein":["smith","smith","Проба железа","ore",2,19,0,"Принесите руду к кузнице. Плавить металл не нужно."],
	"joint":["joiner","joiner","Под руку мастера","handle",1,21,65,"После принятия выточите рукоять на верстаке. Качество от 65%."],
	"catch":["host","host","Уха для гостей","perch",2,24,0,"Лада принимает свежую рыбу по одной или сразу обе."],
	"greens":["seller","seller","Первая зелень","radish",3,15,0,"Для прилавка нужны три корнеплода. Урожай можно сдавать частями."],
	"note":["host","smith","Просьба трактирщицы","",1,11,0,"Передайте кузнецу список недостающей посуды. Ищите горн восточнее площади."]
}
const AVAILABLE := 0
const ACCEPTED := 1
const DONE := 2
var met := {}
var rows := {}

static func location(id: String) -> Vector2:
	return Land.CITY+PEOPLE[id][2]

func neighbor(g: RefCounted) -> String:
	if not Land.PORT.has_point(g.position) or g.town.walk.room or g.town.walk.climbing:return ""
	var best:=2.32
	var result:=""
	for id:String in PEOPLE:
		var p:=location(id)
		var d:float=g.position.distance_to(p)
		if d>=best or not g.site.reachable(g.position,p):continue
		var blocked:=false
		for k in range(1,6):
			if g.town.blocks(g.position.lerp(p,k/6.)):
				blocked=true
				break
		if blocked:continue
		best=d
		result=id
	return result

func mark(g: RefCounted) -> void:
	for id:String in met:
		g.island.landmarks["contact/"+id]=[PEOPLE[id][0],location(id)]
	for id:String in rows:
		if rows[id].state==ACCEPTED:
			var receiver:String=OFFERS[id][1]
			g.island.landmarks["contact/"+receiver]=["◆ "+str(PEOPLE[receiver][0]),location(receiver)]

func talk(g: RefCounted, person: String) -> bool:
	if not person or neighbor(g)!=person:return false
	if not met.has(person) and person=="warden":
		g.discover("deer","rumour",Vector2(-133,15))
	met[person]=true
	mark(g)
	return true

func visible_orders(person: String) -> Array[String]:
	var out:Array[String]=[]
	for id:String in OFFERS:
		if not person:
			if rows.has(id):out.append(id)
		elif OFFERS[id][0]==person or (OFFERS[id][1]==person and state(id)==ACCEPTED):
			if state(id)==ACCEPTED:out.push_front(id)
			else:out.append(id)
	return out

func state(id: String) -> int:
	return rows.get(id,{}).get("state",AVAILABLE)

func made(item: String, quality: float, count: int) -> void:
	for id:String in rows:
		var job:Array=OFFERS[id]
		if state(id)==ACCEPTED and job[6] and job[3]==item and roundi(quality*100)>=job[6]:
			rows[id].proof=mini(job[4]-rows[id].given,rows[id].proof+count)

func act(g: RefCounted, op: String, id: String, person: String) -> String:
	if not id in OFFERS or state(id)==DONE:return "Этот заказ закрыт"
	var job:Array=OFFERS[id]
	if op=="cancel":
		if state(id)!=ACCEPTED:return "Заказ не принят"
		rows[id].state=AVAILABLE
		mark(g)
		return ""
	if not person or not person in met or neighbor(g)!=person:return "Подойдите к заказчику"
	if op=="accept" and state(id)==AVAILABLE and person==job[0]:
		if not rows.has(id):rows[id]={"state":AVAILABLE,"given":0,"proof":0}
		rows[id].state=ACCEPTED
		# A sealed letter names the recipient. It reveals no other points.
		met[job[1]]=true
		mark(g)
		return ""
	if op not in ["deliver","one"] or state(id)!=ACCEPTED or person!=job[1]:return "Проверьте место сдачи"
	var row:Dictionary=rows[id]
	var item:String=job[3]
	var n:=mini(1 if op=="one" else job[4],job[4]-row.given)
	if item:
		n=mini(n,g.inventory.get(item,0))
		if not n:return "Принесите предметы из заказа"
		if job[6]:
			n=mini(n,row.proof)
			if not n:return "Нужна работа на верстаке от %d%%"%job[6]
	if row.given+n==job[4] and g.market.purse>100000000-job[5]:return "Освободите кошелёк"
	if item:
		g.inventory[item]-=n
		if job[6]:row.proof-=n
		g.cargo.sync(g.inventory,g.workshop.tools)
	row.given+=n
	if row.given==job[4]:
		row.state=DONE
		g.market.purse+=job[5]
		g.skills.rpg.reputation("harbour",2)
		g.skills.rpg.reputation("npc/"+person,1)
		g.skills.rpg.earn("merchant",4)
		mark(g)
	return ""

func encode() -> Dictionary:
	return {"people":met.keys(),"orders":rows}

func restore(v: Variant) -> bool:
	if not v is Dictionary or not v.get("people") is Array or not v.get("orders") is Dictionary:return false
	for id:Variant in v.people:
		if not id is String or id not in PEOPLE or id in met:return false
		met[id]=true
	for id:String in v.orders:
		if id not in OFFERS:return false
		var job:Array=OFFERS[id]
		if not met.has_all([job[0],job[1]]):return false
		var row:Variant=v.orders[id]
		if not row is Dictionary:return false
		var clean:={}
		for field:String in ["state","given","proof"]:
			var n:Variant=row.get(field)
			if not n is float or not is_finite(n) or n!=floorf(n) or n<0 or n>maxi(2,job[4]):return false
			clean[field]=int(n)
		if clean.state>DONE or clean.given+clean.proof>job[4] or (not job[6] and clean.proof):return false
		if (clean.state==DONE)!=(clean.given==job[4]):return false
		rows[id]=clean
	return true
