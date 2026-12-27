extends RefCounted
## Keys name production routes, not saleable outputs. Learning a route does
## not unlock other ways to obtain the same item. Old saves keep old routes.
const SHEETS := {
# recipe: [physical item, title, source hint, minimum craft or alchemy practice, knowledge rarity, purpose]
	"broth":["print.broth","Семь вёсел","Лада · трактир",0,1,"В покое до +3 энергии/с на 90 с. Повтор обновляет эффект."],
	"focus":["print.focus","Сосновый шаг","Ней · дом травника",0,2,"Настой ускоряет окончание утомления после усилия на 15% или 25% при густой пробе."],
	"guild_sabre":["print.saber","Линия киля","Керн · кузница",6,2,"Чистое железо смягчает потерю качества при ковке."],
	"press_board":["print.beam","Брус в распор","Ивар · столярная",0,1,"Строгайте влево, мимо сучков. Ошибка стоит одного бруса."],
	"cork_spinner":["print.line","Шлейф пера","Рен · рыбный дом",0,1,"Парная оснастка со смолой. Медные кольца не нужны."],
	"bag_trek":["print.pack","Стяжка по спине","Сима · дом портной",6,1,"Вязка сухожилием экономит один брус и четыре шнура."],
	"bench_rule":["print.rule","Лекало шпангоута","Ивар · «Штурвал на заказ» или тайник шахты",10,2,"У пресса на верстаке даёт +7 к допуску. Носите в сумке."],
	"temper_pick":["print.pick","Клин скалолаза","Заказ сырья у Керна или тайник обители",12,2,"Кирка III из чистого железа с лёгкой рукоятью. Надёжность зависит от работы."],
	"armor.mantle":["print.cloak","Северный ворс","Сима · дом портной или тайник гнезда",10,2,"Крой для белой шкуры. Защита в холода."],
	"steel_sabre":["print.reed","Подвижная кромка","Керн · редкая поставка в кузницу",18,2,"Лёгкая стальная сабля с длинной кромкой."],
	"nameless_sword":["print.oath","Клятва без имени","Глубинный тайник склепа",36,3,"Чистая сталь. Контрудар обходит часть защиты противника."],
	"armor.aegis":["print.shell","Броня прилива","Глубинный тайник прилива",36,3,"Стальной панцирь для отражения дробящих атак."]
}
const INHERITED:=["armor.mantle","steel_sabre","nameless_sword","armor.aegis"]
const REWARD:={"rigging":"print.rule","vein":"print.pick"}
const CACHES:={"mine":"print.rule","amber":"print.pick","roost":"print.cloak","crypt":"print.oath","tide":"print.shell"}
const GOODS:={
	"print.broth":[1,8,2],"print.focus":[1,28,8],"print.saber":[1,32,8],"print.beam":[1,14,4],
	"print.line":[1,17,5],"print.pack":[1,20,6],"print.cloak":[0,38,10],"print.reed":[0,54,15],
	"print.shell":[0,130,38],"print.oath":[0,130,38],"print.rule":[0,42,12],"print.pick":[0,40,11]}
const ROUTES:={
	"broth":[{"perch":1,"radish":1,"wheat":1},"fire","broth",1],
	"focus":[{"resin":1,"berry":2,"scale":1},"lab","elixir.focus",1],
	"guild_sabre":[{"fine_iron":1,"handle":1},"forge","sabre",1],
	"press_board":[{"ash":1},"bench","board",3],
	"cork_spinner":[{"resin":1,"feather":2,"fiber":1},"bench","spinner",2],
	"bag_trek":[{"board":2,"hide":1,"sinew":2},"bench","bag.frame",1],
	"bench_rule":[{"board":1,"copper_ring":1,"resin":1},"bench","rule",1],
	"temper_pick":[{"fine_iron":1,"handle":1},"forge","pick",1,2]
}

static func route(id:String)->String:
	for key:String in SHEETS:
		if id==SHEETS[key][0]:return key
	return ""

static func requirement(g:RefCounted,key:String)->String:
	var track:="alchemy" if key=="focus" else "craft"
	var need:int=SHEETS[key][3]
	var have:int=g.skills.xp.get(track,0)
	return "" if have>=need else "Опыт %s · %d/%d"%["алхимии" if track=="alchemy" else "ремесла",have,need]

static func page(g:RefCounted,key:String,holding:=false)->String:
	var sheet:Array=SHEETS[key]
	var known:bool=key in g.artisans.known
	var secret:bool=sheet[4]>=3 and not known and not holding and not g.inventory.get(sheet[0],0)
	var r:Array=g.workshop.recipes[key]
	var state:="Уже изучено" if known else requirement(g,key)
	if not state:state="Изучите свиток в сумке"
	var about:String="Запечатанный свиток" if secret else sheet[5]
	if not secret and holding:
		about="%s ×%d · %s\n%s"%[g.Cargo.label(r[2]),r[3],g.Data.RARITY[g.Data.rarity(r[2],r[4] if r.size()==5 else 0)],about]
	return "%s · %s\n%s\n%s\n%s"%[g.Data.STATIONS[r[1]].title,g.Data.RARITY[sheet[4]],about,sheet[2],state]

static func study(g:RefCounted,id:String)->String:
	var key:=route(id)
	if not key or g.inventory.get(id,0)<=0:return "Нет свитка в сумке"
	if g.order or g.techniques.Card.locked(g):return "Закончите действие"
	if key in g.artisans.known:return "Уже изучено · свиток сохранён"
	var why:=requirement(g,key)
	if why:return why
	g.inventory[id]-=1
	g.artisans.known[key]=true
	g.cargo.sync(g.inventory,g.workshop.tools)
	return ""
