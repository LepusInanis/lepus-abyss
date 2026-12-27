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
	"seller":["Майя","Торговка",Vector2(1.32,1.61),&"lepus","f",3,"В складской лавке покупают снаряжение и продают улов. В мастерских свои поставки и запас монет."],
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
	"lantern":["notice","warden","Погасшие огни","",1,19,0,"Возьмите ключ у Симы для проверки ворот или у Рена для поездки на дальний пост."],
	"survey":["notice","warden","Нулевая отметка","",1,42,0,"Сверьте засечки на тракте и найдите кольцо камней в руинах. Репутация порта от 2."],
	"rigging":["joiner","joiner","Штурвал на заказ","",1,43,0,"Спросите Рена о размерах. Сделайте рукоять и брус от 60%. За оба от 85% ещё 12 монет."],
	"tonics":["herbalist","herbalist","Две смены","",1,49,0,"Узнайте рецепт у Лады. Сварите «Прилив энергии» и «Светоч». За два густых ещё 14 монет."],
	"amber_find":["notice","warden","Записки смолокура","",1,42,0,"Найдите тайник в Смоляной обители. Карту входа выдаст гильдия. Сай нужна опись сокровищ."],
	"roost_clear":["notice","warden","Воздушный коридор","",1,58,0,"Зачистите Гнездо пустельги для прохода каравана. Нужна репутация порта от 2."],
	"tide_clear":["notice","warden","Эхо под водой","",1,67,0,"Победите всех противников в Резонаторе прилива. Донесение принимает Сай."],
	"scout":["notice","warden","Разведка шахты","",1,14,0,"Войдите в Шахту отлива у моста западного тракта. Достаточно осмотреть вход изнутри."],
	"trail":["notice","warden","След на лугу","",1,12,0,"Добудьте кролика вне города. На карте отмечен луг, где видели следы. Сай принимает отчёт."],
	"dispatch":["notice","tailor","Выкройки дозора","",1,9,0,"Отнесите Симе в дом портной мерки нового дозора."],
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
# Edition zero is the original commission. Keep IDs and append variants only.
# Neither one-time sealed letters nor expedition receipts rotate with these.
const ROTATION := {
	"dispatch":[
		["notice","pilot","Вести с рейда","",1,11,0,"Отнесите Рену в рыбный дом сводку с рейда."],
		["notice","herbalist","Запись лекаря","",1,8,0,"Передайте Нею в доме травника письмо от лекаря."],
		["notice","joiner","Шаблоны для пирса","",1,10,0,"Отнесите Ивару чертежи причала. Его стол в мастерской."]],
	"trail":[
		["notice","warden","Лисий след","",1,18,0,"Добудьте лису вне города. Следы видели в отмеченной области. Вернитесь к Сай."],
		["notice","warden","Патруль дороги","",1,27,0,"Победите волка на поверхности. Найдите стаю по следам. Отчёт принимает Сай."],
		["notice","warden","Разрытый склон","",1,29,0,"Победите кабана на поверхности. Избегайте его разгона. Отчёт принимает Сай."]],
	"timber":[
		["warden","warden","Каменный порог","stone",5,17,0,"Соберите камни вне охраняемой зоны. Отнесите Сай."],
		["warden","warden","Для пристани","wood",6,23,0,"Гильдия ищет древесину для ремонта настила. Поставки можно разделить."],
		["warden","warden","Ясеневые сваи","ash",2,22,0,"Сай ищет ясень для подводных опор. Первое дерево к югу от тракта."]],
	"vein":[
		["smith","smith","Красный металл","copper_ore",1,16,0,"Керн ищет образец медной руды у западной переправы."],
		["smith","smith","Заказ кузницы","ore",3,25,0,"Для новой партии клинков принесите Керну железную руду."],
		["smith","smith","Размол шамота","stone",4,14,0,"Керн заменяет под печи. Нужен свежий камень, руда не подойдёт."]],
	"joint":[
		["joiner","joiner","Балка для лодки","board",2,22,60,"После принятия изготовьте брус на верстаке. Качество от 60%."],
		["joiner","joiner","Парные рукояти","handle",2,31,65,"Выточите на верстаке две рукояти. Качество от 65%."],
		["joiner","joiner","Брус на киль","board",1,29,81,"Ивар примет только новый брус без сучков. Нужна точная обработка от 81%."]],
	"catch":[
		["host","host","Пробная уха","perch",1,12,0,"Принесите Ладе окуня. За снастями и советом зайдите к Рену."],
		["host","host","Званый ужин","perch",3,30,0,"Поймайте окуней для гостей трактира. Можно сдавать по одному."]],
	"greens":[
		["seller","seller","Ягодная корзина","berry",2,13,0,"Соберите ягоды и отнесите Майе в складскую лавку."],
		["seller","seller","К столу","radish",2,11,0,"Майя в складской лавке принимает редис с огорода."]]}
const QUARRY := ["rabbit","fox","wolf","boar"]
const AVAILABLE := 0
const ACCEPTED := 1
const DONE := 2
var met := {}
var rows := {}
var tracking := ""
var muted:Array[String]=[]

func track(id:String,show:bool)->void:
	if state(id)!=ACCEPTED:return
	if show:
		muted.erase(id)
		tracking=id
	else:
		if id not in muted:muted.append(id)
		if tracking==id:tracking=""

var batch := 0
var supply_in := 0.0

func edition(id:String) -> int:
	if id not in ROTATION:return 0
	if id in rows:return rows[id].get("edition",0)
	var count:int=ROTATION[id].size()+1
	# Vary the order of each recurring series while retaining old-world starts.
	return (batch*(1 if id.hash()%2 or count==4 else 2))%count

func offer(id:String) -> Array:
	if id in FILES and id in rows:
		var job:Array=OFFERS[id].duplicate()
		job[5]+=premium(id)
		job[7]=instructions(id)
		return job
	var v:=edition(id)
	return OFFERS[id] if v==0 else ROTATION[id][v-1]

func interval(g:RefCounted) -> float:
	return 246.0+floorf(g.island.sample(batch,2,1991)*208.0)

func advance(g:RefCounted,delta:float) -> void:
	if delta<=0:return
	if not supply_in:supply_in=interval(g)
	supply_in-=delta
	while supply_in<=0:
		batch=(batch+1)%1000000000
		supply_in+=interval(g)
		for id:String in ROTATION:
			if id not in rows or state(id)==ACCEPTED:continue
			# Retain cancelled partial deliveries, never consume them for
			# the next issue. Payment unlocks another offer only on rotation.
			if state(id)==AVAILABLE and (rows[id].given or rows[id].proof):continue
			rows.erase(id)

# No proximity triggers. The field panel and the final button both verify
# the *current* objective. No UI coordinates or puzzle answers enter a save.
const GLYPHS:=["Волна","Лист","Звезда"]
const FAULTS:=[
	["Масло есть. Пламя высокое, дым коптит стекло. После порыва ветра горелка гаснет.","Загасить и подрезать фитиль","Пламя ровное."],
	["Масляная чаша сухая. В канале под чашей шевелится песок. Запасной кувшин цел.","Прочистить канал и долить масло","Масло подано."],
	["Стекло чистое, чаша полна. При закрытии дверцы пламя синеет и гаснет. Решётка в саже.","Очистить отверстия для воздуха","Тяга в норме."]
]

func field_near(g:RefCounted)->String:
	if g.depths.active or g.vitals.health<=0 or g.town.walk.room or g.town.walk.climbing or g.visit:return ""
	for id:String in (["survey","lantern"] if tracking=="survey" else ["lantern","survey"]):
		if state(id)!=ACCEPTED or rows[id].stage>=2:continue
		var goal:=site(g,id)
		if goal and g.position.distance_to(goal.at)<1.9 and g.loot_reachable(g.position,goal.at):return id
	return ""

func field_title(id:String)->String:
	if id=="lantern":return "Проверить огонь"
	return "Снять оттиск" if rows[id].stage else "Сверить засечки"

func field_case(g:RefCounted,id:String)->Dictionary:
	if not id or field_near(g)!=id:return {}
	var land:RefCounted=g.island.land
	var stage:int=rows[id].stage
	var job:={"id":id,"stage":stage,"title":field_title(id),"actions":[]}
	if id=="lantern":
		var fault:=mini(2,int(3*g.island.sample(9,int(rows[id].far),2490)))
		job.clue="Ключ подходит. В ящике у опоры есть ветошь, масло и ножницы. "+FAULTS[fault][0]
		for row:Array in FAULTS:job.actions.append(row[1])
		job.solution=fault
		job.receipt=FAULTS[fault][2]+" Доложите Сай."
		job.hint="Сначала проверьте цвет пламени, подачу масла и приток воздуха."
	else:
		var delta:Vector2=land.RUIN-land.GATE
		var west:=absi(roundi(delta.x))
		var north:=absi(roundi(delta.y))
		var mark:int=land.sign_index()
		if not stage:
			# Bearings are distances to the actual seeded ruin.
			job.clue="Черта означает десять шагов, точка — один. Западная грань · черт %d, точек %d. Северная · черт %d, точек %d. На сколько шагов тянуть нить?"%[floori(west*.1),west%10,floori(north*.1),north%10]
			var answer:="%d на запад, %d на север"%[west,north]
			job.solution=mark
			job.actions=["%d на восток, %d на север"%[west,north],"%d на запад, %d на север"%[west+10,north-10]]
			job.actions.insert(mark,answer)
			job.receipt="Карта обновлена · ищите кольцо"
			job.hint="Отсчёт начинается от поста. Сторона столба указывает направление."
		else:
			var first:=posmod(mark+2,3)
			var second:=posmod(mark+1,3)
			job.clue="На пластине с поста %s, затем %s. В центре кольца эти знаки тоже стоят рядом. Снимите углём оттиск следующего знака по ходу нити."%[GLYPHS[first],GLYPHS[second]]
			job.actions=GLYPHS.duplicate()
			job.solution=mark
			job.receipt="Оттиск «%s» · покажите Сай"%GLYPHS[mark]
			job.hint="Три камня образуют кольцо. Выберите знак, которого нет на пластине."
	return job

func inspect_field(g:RefCounted,id:String,stage:int,index:int)->Dictionary:
	var job:=field_case(g,id)
	if not job or job.stage!=stage or index<0 or index>=job.actions.size():return {}
	if index!=job.solution:return {"ok":false,"note":job.hint}
	rows[id].stage+=1
	if not tracking and id not in muted:tracking=id
	return {"ok":true,"note":job.receipt}

func hunt(g:RefCounted,kind:String) -> bool:
	if state("trail")!=ACCEPTED or g.depths.active or not g.encounter.mode:return false
	if kind!=QUARRY[edition("trail")] or rows.trail.get("confirmed",false):return false
	rows.trail.confirmed=true
	return true

func range_hint(g:RefCounted) -> Dictionary:
	var animals:RefCounted=g.depths.surface if g.depths.active else g.ecology
	var kind:String=QUARRY[edition("trail")]
	var near:=Vector2.INF
	var frontier:bool=rows.get("trail",{}).get("frontier",animals.expanded)
	for animal in animals.animals:
		# Guild directions come from the permanent den roster. A streamed
		# animal still counts toward the hunt, but unloading it must not
		# move the contract marker to a different region.
		if animals.territories.has(animal.id):continue
		if animal.regional and not frontier:continue
		if animal.kind!=kind or animal.instance or animal.retired or animal.variant=="unique":continue
		if animal.home.distance_squared_to(center)<near.distance_squared_to(center):
			near=animal.home
	if not near.is_finite():return {}
	# The guild points out a broad sector. Never give the UI the individual,
	# its position, death timer, home or a deterministic live position offset.
	var sector:=near.snapped(Vector2(16,16))
	return {"at":sector,"radius":25.0,"label":Land.NAMES[g.island.land.region(near)]}

func target(g:RefCounted,id:String="") -> Dictionary:
	if not id:id=tracking
	if state(id)!=ACCEPTED:return {}
	var job:=offer(id)
	var receiver:String=job[1]
	if ready(g,id):
		var verb:="Сдать" if id in GOALS or job[3] or id=="trail" else "Передать"
		return {"at":address(receiver),"radius":0.0,"label":verb+" · "+str(PEOPLE[receiver][0])}
	if id in FILES:return lead(g,id)
	if id=="trail":return range_hint(g)
	if id in GOALS:
		var key:=dungeon(id)
		# Accepting an expedition provides directions to its named entrance
		# without exploring the surrounding sector or unlocking other doors.
		var area:=id.ends_with("_boss")
		var at:Vector2=g.island.land.doors[key]
		return {"at":at.snapped(Vector2(16,16)) if area else at,"radius":21.0 if area else 0.0,
			"label":g.depths.TITLE[key],"dungeon":key}
	if job[6]:return {"at":address("joiner"),"radius":0.0,"label":"Столярная мастерская"}
	if id in ["vein","timber"]:
		return {"at":g.island.land.ore,"radius":25.0,"label":"У западной переправы"}
	return {"at":address(receiver),"radius":0.0,"label":"Принимает · "+str(PEOPLE[receiver][0])}


var center:=Land.CITY
static var addresses:={}
static func location(id: String) -> Vector2:
	return Land.CITY+offset(id)

func address(id: String) -> Vector2:
	return center+offset(id)

static func offset(id: String) -> Vector2:
	if addresses.is_empty():
		var port:=preload("res://modules/game/district.gd").new(true,true)
		for who:String in PEOPLE:
			var local:Vector2=PEOPLE[who][2]
			var at:Vector3=port.transforms[ROOMS[who]]*Vector3(local.x,0,local.y)
			addresses[who]=Vector2(at.x,at.z)
	return addresses[id]

func neighbor(g: RefCounted) -> String:
	if not g.island.land.PORT.has_point(g.position):return ""
	var walk:RefCounted=g.town.walk
	if not walk.room or walk.climbing or walk.level!=0:return ""
	if g.town.station("orders"):return "notice"
	for id:String in PEOPLE:
		if id=="notice" or ROOMS[id]!=walk.room:continue
		var p:=address(id)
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

const GOALS:={"roost_clear":"clear","tide_clear":"clear","amber_find":"found","scout":"visited","mine_clear":"clear","mine_boss":"boss","mine_seal":"boss",
	"crypt_clear":"clear","crypt_boss":"boss","crypt_seal":"boss","crypt_find":"found"}
const CATEGORIES:={"visited":"Исследование","clear":"Зачистка","boss":"Охота","found":"Поиск"}

func dungeon(id:String)->String:
	return "mine" if id=="scout" else id.get_slice("_",0)

func report(g:RefCounted,id:String)->Dictionary:
	if not id in GOALS or not "depths" in g:return {}
	var key:=dungeon(id)
	if key not in g.depths.runs or key not in g.island.land.doors:return {}
	return g.depths.report(key)

func category(id:String)->String:
	if id in PROJECTS:return "Профессия"
	if id in FILES:return "Исследование"
	if id=="trail":return "Охота"
	if not id in GOALS:return "Ремесло" if offer(id)[6] else ("Поставка" if offer(id)[3] else "Доставка")
	return "Трофей" if OFFERS[id][3] else CATEGORIES[GOALS[id]]

func available(g:RefCounted,id:String)->String:
	if id in ["survey","roost_clear"] and state(id)==AVAILABLE and g.skills.rpg.standing.get("harbour",0)<2:return "Нужна репутация порта от 2"
	if id=="tide_clear" and "tide" not in g.depths.known:return "Вход неизвестен"
	if id=="tonics" and "elixir.tide" not in Data.ITEMS:return "Нет составов"
	if id in FILES and not g.island.land.modern:return "Недоступно в прежнем мире"
	if id=="trail":
		if not g.encounter.mode:return "В этом мире охота выключена"
		if not range_hint(g):return "Нет сведений о зверях"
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
	if id in FILES:
		if rows[id].stage!=2:return false
		return id not in PROJECTS or not missing(g,id)
	if id=="trail":return rows[id].get("confirmed",false)
	if id in GOALS and not rows[id].get("confirmed",false) and not report(g,id).get(GOALS[id],false):return false
	var job:=offer(id)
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
		g.island.landmarks["contact/"+id]=[PEOPLE[id][0],address(id)]

func talk(g: RefCounted, person: String) -> bool:
	if not person or neighbor(g)!=person:return false
	if not met.has(person) and person=="warden":
		for resident in g.ecology.animals:
			if resident.kind=="deer" and not resident.retired:
				g.discover("deer","rumour",resident.home)
				break
	refresh(g)
	met[person]=true
	for id:String in FILES:
		if state(id)==ACCEPTED and rows[id].stage==0 and contact(id)==person:
			rows[id].stage=1
			if not tracking and id not in muted:tracking=id
	mark(g)
	return true

func visible_orders(person: String,g:RefCounted=null) -> Array[String]:
	var out:Array[String]=[]
	for id:String in OFFERS:
		if g and state(id)==AVAILABLE and available(g,id):continue
		if not person:
			if rows.has(id):out.append(id)
		elif offer(id)[0]==person or (offer(id)[1]==person and state(id)!=AVAILABLE) or (state(id)==ACCEPTED and id in FILES and contact(id)==person):
			if state(id)==ACCEPTED:out.push_front(id)
			else:out.append(id)
	return out

func state(id: String) -> int:
	return rows.get(id,{}).get("state",AVAILABLE)

func made(item: String, quality: float, count: int) -> void:
	if count<=0:return
	for id:String in PROJECTS:
		if state(id)!=ACCEPTED or rows[id].stage==0:continue
		var base:=item.trim_suffix(".prime")
		if base not in PROJECTS[id]:continue
		var score:=roundi(clampf(quality,0,1)*100) if id=="rigging" else (100 if item.ends_with(".prime") else 60)
		if score<60:continue
		var work:Dictionary=rows[id].samples
		work[item]=maxi(score,work.get(item,0))
		var full:=true
		for part:String in PROJECTS[id]:
			if not work.has(part) and not work.has(part+".prime"):full=false
		if full:rows[id].stage=2
	for id:String in rows:
		var job:=offer(id)
		if state(id)==ACCEPTED and job[6] and job[3]==item and roundi(quality*100)>=job[6]:
			rows[id].proof=mini(job[4]-rows[id].given,rows[id].proof+count)

func merit(g:RefCounted,payment:int)->Vector3i:
	var r:RefCounted=g.skills.rpg
	return Vector3i(2+r.rank("commission"),1+r.rank("patron"),4+(4*r.rank("sponsor") if payment>=30 else 0))

func act(g: RefCounted, op: String, id: String, person: String) -> String:
	if not id in OFFERS or state(id)==DONE:return "Этот заказ закрыт"
	var run:=report(g,id)
	if op=="far" and id=="lantern" and id not in rows:op="accept_far"
	if op in ["accept","accept_far"] and available(g,id):return available(g,id)
	if id in GOALS and op!="cancel":
		if not run or (id in rows and rows[id].cycle!=run.cycle and not rows[id].get("confirmed",false)):return "Обновите договор на доске"
		var why:=available(g,id)
		if why:return why
	var job:=offer(id)
	if op=="cancel":
		if state(id)!=ACCEPTED:return "Заказ не принят"
		rows[id].state=AVAILABLE
		if tracking==id:tracking=""
		muted.erase(id)
		rows[id].erase("confirmed")
		mark(g)
		return ""
	if not person or not person in met or neighbor(g)!=person:return "Подойдите к заказчику"
	if op in ["accept","accept_far"] and state(id)==AVAILABLE and person==job[0]:
		if not rows.has(id):
			var variant_id:=edition(id)
			rows[id]={"state":AVAILABLE,"given":0,"proof":0}
			if variant_id:rows[id].edition=variant_id
			if id in FILES:
				rows[id].stage=0
				rows[id].far=id=="lantern" and op=="accept_far"
				rows[id].samples={}
				if contact(id):met[contact(id)]=true
		tracking=id
		# Opening the mainland mid-hunt must not switch the recommended
		# region. Persist only the population generation, never an actor ID.
		if id=="trail":rows[id].frontier=g.ecology.expanded
		if run:rows[id].cycle=run.cycle
		rows[id].state=ACCEPTED
		if run and run.get(GOALS[id],false):rows[id].confirmed=true
		# A sealed letter names the recipient. It reveals no other points.
		met[job[1]]=true
		mark(g)
		return ""
	if op not in ["deliver","one"] or state(id)!=ACCEPTED or person!=job[1]:return "Проверьте место сдачи"
	if id=="trail" and not ready(g,id):return "Сначала завершите охоту"
	if run and not rows[id].get("confirmed",false) and not run.get(GOALS[id],false):return "Цель вылазки ещё не выполнена"
	if id in FILES and not ready(g,id):return instructions(id)
	var scroll:String=g.Data.Folio.REWARD.get(id,"")
	# The first completed professional project can also teach the player.
	# Reserve the page slot before consuming the turn-in. Repeats pay coins.
	if scroll and (g.Data.Folio.route(scroll) in g.artisans.known or g.inventory.get(scroll,0)):scroll=""
	if scroll and (id in PROJECTS or rows[id].given+mini(1 if op=="one" else job[4],g.inventory.get(job[3],0))>=job[4]):
		var plan:Dictionary=g.inventory.duplicate()
		if id in PROJECTS:
			for part:String in consignment(g,id):plan[part]=maxi(0,plan.get(part,0)-1)
		else:plan[job[3]]-=job[4]-rows[id].given
		plan[scroll]=1
		if g.cargo.problem(plan,g.workshop.tools):return "Освободите место для наградного свитка"
	var row:Dictionary=rows[id]
	if id in PROJECTS:
		if g.market.purse>100000000-job[5]:return "Освободите кошелёк"
		var batch_items:=consignment(g,id)
		if batch_items.size()!=PROJECTS[id].size():return "Принесите комплект"
		for part:String in batch_items:g.inventory[part]-=1
		g.cargo.sync(g.inventory,g.workshop.tools)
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
		if tracking==id:tracking=""
		muted.erase(id)
		row.erase("confirmed")
		g.market.purse+=job[5]
		if scroll:
			g.inventory[scroll]=1
			g.cargo.sync(g.inventory,g.workshop.tools)
		var award:=merit(g,job[5])
		g.skills.rpg.reputation("harbour",award.x)
		g.skills.rpg.reputation("npc/"+person,award.y)
		g.skills.rpg.earn("merchant",award.z)
		mark(g)
	return ""

func encode() -> Dictionary:
	return {"people":met.keys(),"orders":rows,"muted":muted.duplicate(),"tracking":tracking,"batch":batch,"supply_in":supply_in}

func restore(v: Variant) -> bool:
	if not v is Dictionary or not v.get("people") is Array or not v.get("orders") is Dictionary:return false
	for id:Variant in v.people:
		if not id is String or id not in PEOPLE or id in met:return false
		met[id]=true
	var issue:Variant=v.get("batch",0.0)
	var remaining:Variant=v.get("supply_in",0.0)
	if not issue is float or not is_finite(issue) or issue!=floorf(issue) or issue<0 or issue>=1000000000:return false
	if not remaining is float or not is_finite(remaining) or remaining<0 or remaining>454:return false
	batch=int(issue)
	supply_in=remaining
	for id:Variant in v.orders:
		if not id is String or id not in OFFERS:return false
		var row:Variant=v.orders[id]
		if not row is Dictionary:return false
		var clean:={}
		var index:Variant=row.get("edition",0.0)
		if not index is float or not is_finite(index) or index!=floorf(index) or index<0 or index>ROTATION.get(id,[]).size():return false
		if index:clean.edition=int(index)
		var job:Array=OFFERS[id] if not index else ROTATION[id][clean.edition-1]
		if not met.has_all([job[0],job[1]]):return false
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
		if row.has("frontier"):
			if id!="trail" or not row.frontier is bool:return false
			clean.frontier=row.frontier
		if row.has("confirmed"):
			if id not in GOALS and id!="trail":return false
			if clean.state!=ACCEPTED or not row.confirmed is bool or not row.confirmed:return false
			clean.confirmed=true
		if id in FILES:
			if not restore_file(row,clean,id):return false
			if id!="survey" and not met.has("pilot" if clean.far else FILES[id]):return false
		rows[id]=clean
	if not v.get("tracking","") is String:return false
	tracking=v.get("tracking","")
	if not v.get("muted",[]) is Array:return false
	for key:Variant in v.get("muted",[]):
		if not key is String or state(key)!=ACCEPTED or key==tracking or key in muted:return false
		muted.append(key)
	return not tracking or state(tracking)==ACCEPTED

# Active records contain only stage, chosen route and the quality of
# post-interview work. No loaded NPCs, price or coordinates in the save.
const FILES:={"lantern":"tailor","survey":"","rigging":"pilot","tonics":"host"}
const PROJECTS:={"rigging":["handle","board"],"tonics":["elixir.tide","elixir.hearth"]}

func compatible(g:RefCounted)->bool:
	for id:String in rows:
		if id in FILES and not g.island.land.modern:return false
		if id=="tonics" and "elixir.tide" not in Data.ITEMS:return false
		if id in GOALS and dungeon(id) not in g.island.land.doors:return false
		if id=="tide_clear" and "tide" not in g.depths.known:return false
	return true

func contact(id:String)->String:
	if id not in FILES or not id in rows:return ""
	return "pilot" if rows[id].far else FILES[id]

func premium(id:String)->int:
	var row:Dictionary=rows[id]
	if id=="lantern" and row.far:return 11
	if id in PROJECTS and row.stage==2:
		for part:String in PROJECTS[id]:
			var sample:=part if id=="rigging" else part+".prime"
			if row.samples.get(sample,0)<85:return 0
		return 12 if id=="rigging" else 14
	return 0

func instructions(id:String)->String:
	var stage:int=rows[id].stage
	if rows[id].state==DONE:return "Приёмка завершена. Оплата внесена в кошелёк."
	if stage==2:return "Вернитесь с отчётом к Сай." if id not in PROJECTS else "Верните оба образца заказчику. Доплата за качество уже включена в указанную сумму."
	if id=="survey":return "Сверьте отметки между башнями у поста на тракте." if not stage else "В круге ищите развалины. Вход с юга. Снимите оттиск в центре кольца."
	if not stage:
		if id=="lantern":return "Заберите ключ у Рена в рыбном дворе." if rows[id].far else "Заберите ключ у Симы в доме портной, к югу от западных ворот."
		return OFFERS[id][7]
	if id=="lantern":return "Дальний пост за мостом. Осмотрите фонарь между башнями." if rows[id].far else "Осмотрите фонарь между башнями западных ворот города."
	if id=="rigging":return "На своём верстаке сделайте рукоять и брус от 60%. За оба от 85% ещё 12 монет."
	return "В лаборатории сварите «Прилив энергии» и «Светоч». За два густых ещё 14 монет."

func site(g:RefCounted,id:String)->Dictionary:
	var geo:RefCounted=g.island.land
	if id=="survey":
		return {"at":geo.RUIN if rows[id].stage else geo.GATE,"label":"Кольцо камней" if rows[id].stage else "Пост на тракте"}
	if id=="lantern" and rows[id].stage:
		return {"at":geo.GATE if rows[id].far else geo.WEST,"label":"Пост на тракте" if rows[id].far else "Ворота Прилива"}
	return {}

func lead(g:RefCounted,id:String)->Dictionary:
	var info:=site(g,id)
	if info:
		var broad:bool=id=="survey" and rows[id].stage==1
		if broad:info.at=info.at.snapped(Vector2(15,15))
		info.radius=20. if broad else 0.
		return info
	if not rows[id].stage:
		var who:=contact(id)
		return {"at":address(who),"label":PEOPLE[who][0]+" · уточнить условия","radius":0.}
	var near:=Vector2.INF
	var kind:="bench" if id=="rigging" else "lab"
	for part:Dictionary in g.site.parts:
		if part.kind==kind and g.position.distance_to(part.at)<g.position.distance_to(near):near=part.at
	return {"at":near,"label":"Своя мастерская","radius":0.} if near.is_finite() else {}

func consignment(g:RefCounted,id:String)->Array[String]:
	var items:Array[String]=[]
	for part:String in PROJECTS[id]:
		var key:=part+".prime" if rows[id].samples.has(part+".prime") else part
		if rows[id].samples.has(key) and g.inventory.get(key,0)>0:items.append(key)
	return items

func missing(g:RefCounted,id:String)->bool:
	return consignment(g,id).size()!=PROJECTS[id].size()

func summary(g:RefCounted,id:String)->String:
	if id not in rows:return "Три этапа · одна выплата"
	var stage:int=rows[id].stage
	if state(id)==DONE:return "✓ Отмечено в реестре"
	if id in PROJECTS and stage:
		var parts:=PackedStringArray()
		for key:String in PROJECTS[id]:
			if rows[id].samples.has(key+".prime"):key+=".prime"
			var check:bool=rows[id].samples.has(key)
			var mark:="✓" if check and g.inventory.get(key,0)>0 else ("вернуть" if check else "сделать")
			parts.append(Data.ITEMS[key]+" · "+mark)
		return "   /   ".join(parts)
	return "Этап %d из 3"%[stage+1]

func restore_file(row:Dictionary,clean:Dictionary,id:String)->bool:
	var stage:Variant=row.get("stage")
	if not stage is float or stage not in [0.,1.,2.] or (clean.state==DONE and stage!=2.):return false
	if not row.get("far") is bool or (row.far and id!="lantern"):return false
	if not row.get("samples") is Dictionary:return false
	if row.samples and (stage<1 or id not in PROJECTS):return false
	clean.stage=int(stage)
	clean.far=row.far
	clean.samples={}
	for key:Variant in row.samples:
		if not key is String or key.trim_suffix(".prime") not in PROJECTS[id] or key not in Data.ITEMS:return false
		var score:Variant=row.samples[key]
		if not score is float or score!=floorf(score) or score<60 or score>100:return false
		if id=="tonics" and score!=(100. if key.ends_with(".prime") else 60.):return false
		clean.samples[key]=int(score)
	if id in PROJECTS:
		var complete:=true
		for key:String in PROJECTS[id]:
			if not clean.samples.has(key) and not clean.samples.has(key+".prime"):complete=false
		if complete!=(clean.stage==2):return false
	return true
