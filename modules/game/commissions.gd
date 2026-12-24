extends RefCounted
## Client IDs and order IDs persist. Prices, geometry, text and prerequisites
## are never loaded from an imported world. A completed row is its receipt.
const Land := preload("res://modules/world/frontier.gd")
const Data := preload("res://modules/game/catalog.gd")
# C02 local metres, never world positions. Site and floor gate both drawing and trade.
const ROOMS := {"pilot":"fishery","host":"tavern","smith":"forge","seller":"warehouse",
	"joiner":"workshop","warden":"guild","tailor":"cottage","herbalist":"townhouse","notice":"guild"}
const PEOPLE := {
	"pilot":["Рен","Рыбак",Vector2(-1.32,1.15),&"lepus","m",1,"Подберу снасть для первого улова. Отнесёте письмо Ладе? Трактир на северо-западе."],
	"host":["Лада","Хозяйка трактира",Vector2(-1.32,1.89),&"human","f",2,"К обеду нужен свежий окунь. Готовая еда в продаже. Отдыхайте в тепле через меню героя."],
	"smith":["Керн","Кузнец",Vector2(1.53,1.87),&"draconid","m",2,"Слева от входа наковальня, за ней горн. Продаю первые инструменты и металл."],
	"seller":["Майя","Торговка",Vector2(1.32,1.61),&"lepus","f",3,"В складской лавке покупают снаряжение и продают улов. Запасы и касса общие для всего порта."],
	"joiner":["Ивар","Столяр",Vector2(-1.11,-.34),&"human","m",0,"Подгоните рукоять из дерева или ясеня на верстаке и принесите на проверку."],
	"warden":["Сай","Смотритель гильдии",Vector2(1.65,-1.16),&"draconid","f",1,"На доске у левой стены выбирайте работу. Сдавайте отчёты мне. За каждый контракт платим один раз за вылазку."],
	"tailor":["Сима","Портная",Vector2(.42,1.24),&"lepus","f",2,"Примерьте дорожный костюм. Поясная сумка пригодится даже без рюкзака."],
	"herbalist":["Ней","Травник",Vector2(.34,-.72),&"human","m",3,"Выменяю коренья, ягоды и смолу. Для рыбака есть наживка."],
	"notice":["Доска","Контракты гильдии",Vector2(-3.72,-.22),&"","",0,"Выберите несколько дел. Первое письмо можно отдать Сай справа от стойки. Членство и снаряжение не нужны."]
}
# Sender, receiver, name, item (empty for a sealed message), count, coins,
# minimum workmanship for a NEW batch, instructions.
const OFFERS := {
	"registry":["notice","warden","Первая доставка","",1,16,0,"Передайте ведомость Сай справа от стойки. На выручку можно купить костюм или топор."],
	"scout":["notice","warden","Разведка шахты","",1,14,0,"Войдите в Шахту отлива у моста западного тракта. Достаточно осмотреть вход изнутри."],
	"mine_clear":["notice","warden","Тихие штольни","",1,26,0,"Зачистите Шахту отлива у западного моста. Нужна победа над всем отрядом."],
	"mine_boss":["notice","warden","Бурильщик","",1,22,0,"Победите Бурильщика в Шахте отлива на западном тракте."],
	"mine_seal":["notice","warden","Печать штолен","seal_mine",1,28,0,"Победите Бурильщика и принесите его печать. При сдаче Сай заберёт её."],
	"crypt_find":["notice","warden","Тайник солеваров","",1,20,0,"Откройте сундук в Соляном склепе дальше по западному тракту."],
	"crypt_clear":["notice","warden","Безмолвие","",1,34,0,"Победите весь отряд Соляного склепа на дальнем западе."],
	"crypt_boss":["notice","warden","Смотритель","",1,30,0,"Победите Смотрителя в Соляном склепе на дальнем западе."],
	"crypt_seal":["notice","warden","Соляная печать","seal_crypt",1,36,0,"Победите Смотрителя и принесите его печать. При сдаче Сай заберёт её."],
	"letter":["pilot","host","Письмо с пристани","",1,16,0,"Отнесите записку Ладе в трактире. Письмо хранится в журнале."],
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

static var addresses:={}
static func location(id: String) -> Vector2:
	if addresses.is_empty():
		var port:=preload("res://modules/game/district.gd").new(true,true)
		for who:String in PEOPLE:
			var local:Vector2=PEOPLE[who][2]
			var at:Vector3=port.transforms[ROOMS[who]]*Vector3(local.x,0,local.y)
			addresses[who]=Land.CITY+Vector2(at.x,at.z)
	return addresses[id]

func neighbor(g: RefCounted) -> String:
	if not Land.PORT.has_point(g.position):return ""
	var walk:RefCounted=g.town.walk
	if not walk.room or walk.climbing or walk.level!=0:return ""
	if g.town.station("orders"):return "notice"
	for id:String in PEOPLE:
		if id=="notice" or ROOMS[id]!=walk.room:continue
		var p:=location(id)
		var radius:float={"smith":1.42,"joiner":1.04}.get(id,1.8)
		if g.position.distance_to(p)>radius:continue
		# A sight line is narrower than a character. Applying walking clearance
		# here blocked conversation around the corner of the guild desk.
		var start:Vector3=walk.current.inv*walk.position
		var end:Vector2=PEOPLE[id][2]
		for solid:Dictionary in g.town.views[walk.room].solids:
			if solid.floor!=0:continue
			var rect:Rect2=solid.bounds
			var box:=AABB(Vector3(rect.position.x,-1.,rect.position.y),Vector3(rect.size.x,2.,rect.size.y))
			if box.intersects_segment(start,Vector3(end.x,0,end.y))!=null:return ""
		return id
	return ""

const GOALS:={"scout":"visited","mine_clear":"clear","mine_boss":"boss","mine_seal":"boss",
	"crypt_clear":"clear","crypt_boss":"boss","crypt_seal":"boss","crypt_find":"found"}
const CATEGORIES:={"visited":"Исследование","clear":"Зачистка","boss":"Охота","found":"Поиск"}

func report(g:RefCounted,id:String)->Dictionary:
	if not id in GOALS or not "depths" in g:return {}
	return g.depths.report("crypt" if id.begins_with("crypt") else "mine")

func category(id:String)->String:
	if not id in GOALS:return "Город · поставка" if OFFERS[id][3] else "Доставка"
	return "Трофей" if OFFERS[id][3] else CATEGORIES[GOALS[id]]

func available(g:RefCounted,id:String)->String:
	if id in GOALS:
		if not report(g,id):return "Вход пока закрыт"
		if g.encounter.mode==0 and id!="scout":return "В этом мире охота выключена"
	return ""

# Only accepted, achieved objectives cross the boundary. A receipt is not
# the trophy: inventory is still checked and consumed by the same transaction.
func confirm_run(g:RefCounted)->void:
	# An unfinished order follows the current expedition even if the player
	# skipped a visit to the guild. Preserve already earned, unpaid receipts.
	refresh(g)
	for id:String in GOALS:
		if state(id)!=ACCEPTED:continue
		var r:=report(g,id)
		if r and rows[id].cycle==r.cycle and r.get(GOALS[id],false):
			rows[id].confirmed=true

func ready(g:RefCounted,id:String)->bool:
	if state(id)!=ACCEPTED:return false
	if id in GOALS and not rows[id].get("confirmed",false) and not report(g,id).get(GOALS[id],false):return false
	var job:Array=OFFERS[id]
	var left:int=job[4]-rows[id].given
	return not job[3] or (g.inventory.get(job[3],0)>=left and (not job[6] or rows[id].proof>=left))

# A new dungeon cycle opens new payouts. A paid row is immutable until then.
# Never reset on a mere timer expiration, unloading, or a conversation.
func refresh(g:RefCounted)->void:
	for id:String in GOALS:
		if id not in rows:continue
		var run:=report(g,id)
		if run and run.cycle>rows[id].cycle:
			if state(id)==ACCEPTED and rows[id].get("confirmed",false):continue
			rows[id].cycle=run.cycle
			if state(id)==DONE:
				rows[id].state=AVAILABLE
				rows[id].given=0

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
	refresh(g)
	met[person]=true
	mark(g)
	return true

func visible_orders(person: String) -> Array[String]:
	var out:Array[String]=[]
	for id:String in OFFERS:
		if not person:
			if rows.has(id):out.append(id)
		elif OFFERS[id][0]==person or (OFFERS[id][1]==person and state(id)!=AVAILABLE):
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
	var run:=report(g,id)
	if id in GOALS and op!="cancel":
		if not run or (id in rows and rows[id].cycle!=run.cycle and not rows[id].get("confirmed",false)):return "Обновите договор на доске"
		var why:=available(g,id)
		if why:return why
	var job:Array=OFFERS[id]
	if op=="cancel":
		if state(id)!=ACCEPTED:return "Заказ не принят"
		rows[id].state=AVAILABLE
		rows[id].erase("confirmed")
		mark(g)
		return ""
	if not person or not person in met or neighbor(g)!=person:return "Подойдите к заказчику"
	if op=="accept" and state(id)==AVAILABLE and person==job[0]:
		if not rows.has(id):rows[id]={"state":AVAILABLE,"given":0,"proof":0}
		if run:rows[id].cycle=run.cycle
		rows[id].state=ACCEPTED
		if run and run.get(GOALS[id],false):rows[id].confirmed=true
		# A sealed letter names the recipient. It reveals no other points.
		met[job[1]]=true
		mark(g)
		return ""
	if op not in ["deliver","one"] or state(id)!=ACCEPTED or person!=job[1]:return "Проверьте место сдачи"
	if run and not rows[id].get("confirmed",false) and not run.get(GOALS[id],false):return "Цель вылазки ещё не выполнена"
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
		row.erase("confirmed")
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
		if id in GOALS:
			var cycle:Variant=row.get("cycle")
			if not cycle is float or not is_finite(cycle) or cycle!=floorf(cycle) or cycle<1 or cycle>2147483647:return false
			clean.cycle=int(cycle)
			if row.has("confirmed"):
				if clean.state!=ACCEPTED or not row.confirmed is bool or not row.confirmed:return false
				clean.confirmed=true
		rows[id]=clean
	return true
