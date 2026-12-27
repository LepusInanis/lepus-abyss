extends RefCounted

const Arsenal := preload("res://modules/game/arsenal.gd")
const ITEMS := {
	"print.broth":"Свиток · Семь вёсел",
	"print.focus":"Свиток · Сосновый шаг",
	"print.saber":"Свиток · Линия киля",
	"print.beam":"Свиток · Брус в распор",
	"print.line":"Свиток · Шлейф пера",
	"print.pack":"Свиток · Стяжка по спине",
	"print.rule":"Свиток · Лекало шпангоута",
	"print.pick":"Свиток · Клин скалолаза",
	"print.cloak":"Свиток · Северный ворс",
	"print.reed":"Свиток · Подвижная кромка",
	"print.oath":"Свиток · Клятва без имени",
	"print.shell":"Свиток · Броня прилива",
	"broth":"Семь вёсел","rule":"Лекало шпангоута",
	"elixir.focus":"Сосновый шаг","elixir.focus.prime":"Сосновый шаг · густой",
	"barbed_bow":"Сучковый лук",
	"rim_shield":"Круглый щит",
	"oak_battleaxe":"Дубовый секач",
	"iron_battleaxe":"Бортовой топор",
	"iron_maul":"Кувалда дорожника",
	"nameless_sword":"Клятва без имени",
	"fault_warpick":"След проходчика",
	"echo_shield":"Зеркало памяти",
	"armor.angler":"Шляпа рыболова",
	"armor.scout":"Гамаши следопыта",
	"armor.apron":"Фартук каменщика",
	"armor.gloves":"Рукавицы плотника",
	"armor.laces":"Обмотки тропы",
	"armor.strap":"Наплечный ремень",
	"armor.sash":"Перевязь ловчего",
	"armor.mantle":"Мантия севера",
	"armor.aegis":"Панцирь устья",
	"seal_tide":"Печать резонатора","seal_amber":"Печать обители","seal_roost":"Печать гнезда",
	"copper_sword":"Медный тесак",
	"steel_sword":"Судейский меч",
	"copper_spear":"Копьё дозорного",
	"steel_spear":"Пика ополчения",
	"stone_maul":"Каменный молот",
	"steel_maul":"Осадный молот",
	"copper_warpick":"Клевец стражи",
	"warpick":"Вороний клюв",
	"steel_warpick":"Клевец горца",
	"bone_dirk":"Костяной кортик",
	"dirk":"Боевой кинжал",
	"steel_dirk":"Зуб прилива",
	"copper_sabre":"Абордажная сабля",
	"sabre":"Сабля лоцмана",
	"steel_sabre":"Тростниковая сабля",
	"longbow":"Лук из ясеня",
	"tower":"Башенный щит",
	"tide_sabre":"Сабля «Бурун»",
	"roost_spear":"Перо пустельги",
	"amber_maul":"Тягучий янтарь",
	"armor.gambeson":"Стёганка",
	"armor.mail":"Кольчуга",
	"armor.scale":"Чешуйчатая кираса",
	"armor.cap":"Шапочка шкипера",
	"armor.helm":"Шлем часового",
	"armor.gauntlets":"Латные рукавицы",
	"armor.sandals":"Плетёные сандалии",
	"armor.sabatons":"Кованые сапоги",
	"steel":"Отборная сталь",
	"heartwood":"Сердцевинная рукоять",
	"elixir.tide":"Прилив энергии",
	"elixir.tide.prime":"Прилив энергии · густой",
	"elixir.hearth":"Светоч",
	"elixir.hearth.prime":"Светоч · густой",
	"elixir.edge":"Масло инструмента",
	"elixir.edge.prime":"Масло инструмента · густой",
	"elixir.sap":"Глаз мастера",
	"elixir.sap.prime":"Глаз мастера · густой",
	"elixir.moon":"Слёзы луны",
	"elixir.moon.prime":"Слёзы луны · густой",

	"white_hide":"Белая шкура","heart_shard":"Осколок сердца",
	"copper_ore":"Медная руда","copper":"Слиток меди","moonstone":"Лунный камень",
	"ash_haft":"Ясеневое топорище","ash":"Ясень","handle":"Рукоять","copper_ring":"Медная втулка",
	"bag.field":"Полевой рюкзак","bag.frame":"Рамный рюкзак","bag.pouch":"Поясная сумка",
	"bag.satchel":"Наплечная сумка","bag.creel":"Рыбацкая корзина",
	"armor.hood":"Капюшон","armor.pauldrons_leather":"Наплечники","armor.cuirass_leather":"Нагрудник",
	"armor.bracers":"Наручи","armor.greaves_iron":"Поножи","armor.cloak":"Плащ","boots":"Сапоги","shirt":"Дорожный костюм",
	"hide":"Шкура","bone":"Кость","horn":"Рога","fang":"Клык","sinew":"Сухожилие",
	"fat":"Жир","feather":"Перо","scale":"Чешуя",
	"club":"Дубина","dagger":"Нож для снятия шкуры","sword":"Меч","spear":"Копьё",
	"battleaxe":"Секира","maul":"Боевой молот","bow":"Лук","shield":"Щит",
	"fine_iron":"Очищенное железо","ore":"Железная руда","ingot":"Слиток железа","wood":"Дерево", "stone":"Камень", "board":"Брус", "fiber":"Шнур",
	"radish":"Редис", "wheat":"Пшеница", "berry":"Ягоды",
	"perch":"Окунь", "mullet":"Кефаль", "trout":"Форель", "moonfish":"Лунник",
	"flask":"Фляга","spring":"Фляга воды","wrap":"Повязка","seal_mine":"Знак Бурильщика","seal_crypt":"Знак Смотрителя",
	"supper":"Уха", "stew":"Похлёбка",
	"quartz":"Кварц", "resin":"Смола", "shell":"Ракушка",
	"spinner":"Медная блесна","bait":"Наживка","meat":"Дичь"
}
const TEXTILES := {
	"armor.angler":["вощёный лён",1],
	"armor.scout":["замша",2],
	"armor.apron":["кожа",2],
	"armor.gloves":["кожа",2],
	"armor.laces":["кожа",1],
	"armor.strap":["кожа",1],
	"armor.sash":["замша",2],
	"armor.mantle":["белый мех",3],
	"armor.aegis":["чистая сталь",3],
	"armor.gambeson":["лён",1],"armor.mail":["железо",2],"armor.scale":["сталь",3],"armor.cap":["лён",1],"armor.helm":["железо",2],"armor.gauntlets":["сталь",3],"armor.sandals":["лыко",1],"armor.sabatons":["железо",2],"armor.bracers":["кожа",1],"armor.cuirass_leather":["кожа",2],"armor.hood":["лён",1],"armor.cloak":["лён",1],"armor.greaves_iron":["железо",2],"armor.pauldrons_leather":["кожа",2],"shirt":["лён",1],"boots":["кожа",1]}
const FEATURES := {
	"armor.angler":"Под дождём на 25% медленнее промокаете.",
	"armor.scout":"На ходу устаёте от ходьбы на четверть медленнее.",
	"armor.apron":"На 14% меньше энергии на добычу камня и руды.",
	"armor.gloves":"На 12% меньше энергии на рубку леса и стройку.",
	"armor.laces":"Уклонение требует на 1,5 энергии меньше.",
	"armor.strap":"Балансир щита уменьшает расход энергии на удержание на 15%.",
	"armor.sash":"Из перевязи проще достать стрелу. На подготовку выстрела уходит на 0,1 с меньше.",
	"armor.mantle":"Сильная защита от холода. В жару быстро перегревает.",
	"armor.aegis":"Отличная защита от дробящего удара. Уступает чешуйчатой броне против клинков.",
}
const RARITY := ["Обычная","Необычная","Редкая","Эпическая","Легендарная"]
const INK := [Color("c3c4ce"),Color("82e0aa"),Color("7dc8ff"),Color("d9a8ff"),Color("ffba60")]

# Rarity is a provenance class. The same recipe with a different finish
# never changes class. No random roll on load, trade or partial pickup.
const Folio:=preload("res://modules/game/folio.gd")
static func rarity(id: String, grade: int=0) -> int:
	if id.begins_with("print."):
		var key:=Folio.route(id)
		return Folio.SHEETS[key][4] if key else 0
	if id in ["broth","rule","elixir.focus"]:return 1
	if id in Arsenal.HEIRLOOMS:return 4
	if id in Arsenal.RELICS or id in ["nameless_sword","armor.aegis"]:return 3
	if id in ["armor.mantle","moonstone","moonfish","heart_shard","white_hide","steel_sabre","armor.scale","elixir.moon"] or id.ends_with(".prime"):
		return 2
	if id in TOOLS:return int(grade==2)
	if id in Arsenal.LIFE:return int(Arsenal.WEAPONS[id].tier>=3)
	if id in TEXTILES:return int(TEXTILES[id][1]>=2)
	return int(id.begins_with("elixir.") or id.begins_with("seal_") or id in ["fine_iron","steel","heartwood","bag.frame","ash_haft","scale","sinew","trout"])

const GEAR := {"tools":"Инструменты","weapons":"Оружие","armor":"Броня","shields":"Щиты","bags":"Сумки"}

static func gear_group(id: String) -> String:
	if id.begins_with("bag."):
		return "bags"
	if id.begins_with("armor.") or id in ["boots","shirt"]:
		return "armor"
	if id in TOOLS:
		return "tools"
	if id in Arsenal.LIFE and Arsenal.family(id)=="shield":
		return "shields"
	if id in Arsenal.LIFE:
		return "weapons"
	return ""

const TOOLS := {"axe":"Топор", "pick":"Кирка", "spade":"Лопата", "hoe":"Мотыга", "rod":"Удочка"}
# Material determines lifetime and yield bonus.
const Balance := preload("res://modules/game/balance.gd")
const GRADES := Balance.GRADES
# Keys match settlement part IDs. The journal and field actions share this catalogue.
const STATIONS := {
	"hand":{"title":"Ручное создание","at":"Вручную","verb":"Создать","missing":"","purpose":"Первые инструменты, шнур и простые наживки."},
	"fire":{"title":"Кулинария","at":"У горящего костра","verb":"Приготовить","missing":"Нужен горящий костёр рядом","purpose":"Обогрев и готовка. Добавьте дрова и разожгите."},
	"forge":{"title":"Кузнечное дело","at":"У кузницы","verb":"Изготовить","missing":"Подойдите к кузнице","purpose":"Ковка оружия, поножей и усиленных инструментов III. Молот и клещи у наковальни. Старый инструмент не нужен."},
	"bench":{"title":"Верстак","at":"У верстака","verb":"Изготовить","missing":"Подойдите к верстаку","purpose":"Брус, детали и инструменты II с каменной насадкой."},
	"furnace":{"title":"Переплавка","at":"У печи","verb":"Переплавить","missing":"Подойдите к печи","purpose":"Железо и медь выплавляют из добытой руды. Втулки отливают из меди. На каждую плавку нужно полено."},
	"lab":{"title":"Алхимия","at":"У лаборатории","verb":"Исследовать","missing":"Поставьте свою лабораторию за городом","purpose":"Выберите ведущую ноту, крепость и фильтр. Высокая чистота даёт более ценный густой состав."},
}
const TOOL_STATIONS := ["hand","bench","forge"]
# Inputs, production station, output stack, quantity.
const RECIPES := Balance.RECIPES

static func recipes() -> Dictionary:
	# Keep basic tools first in material links, weapons first at the forge.
	var result := {}
	var advanced := {}
	for grade in GRADES.size():
		var target := advanced if TOOL_STATIONS[grade]=="forge" else result
		for tool: String in TOOLS:
			var cost: Dictionary = GRADES[grade].extra.duplicate()
			cost["wood"] = 2 if grade==2 else 1
			var key := tool + str(grade)
			target[key] = [cost,TOOL_STATIONS[grade],tool,1,grade]
	for weapon: String in Arsenal.LIFE:
		if weapon in Arsenal.RELICS:continue
		var basic: bool = Arsenal.WEAPONS[weapon].tier==1 and weapon!="dagger"
		var station := "bench" if basic or weapon in ["bow","shield","longbow","tower","rim_shield"] else "forge"
		result[weapon] = [Arsenal.WEAPONS[weapon].materials,station,weapon,1]
	result["armor.gambeson"] = [{"fiber":5,"hide":1},"bench","armor.gambeson",1]
	result["armor.mail"] = [{"ingot":3,"fiber":2},"forge","armor.mail",1]
	result["armor.scale"] = [{"steel":2,"scale":5,"hide":1},"forge","armor.scale",1]
	result["armor.cap"] = [{"fiber":2},"bench","armor.cap",1]
	result["armor.helm"] = [{"ingot":2,"hide":1},"forge","armor.helm",1]
	result["armor.gauntlets"] = [{"steel":1,"hide":1},"forge","armor.gauntlets",1]
	result["armor.sandals"] = [{"fiber":2},"bench","armor.sandals",1]
	result["armor.sabatons"] = [{"ingot":1,"hide":1},"forge","armor.sabatons",1]
	result["armor.angler"] = [{"hide":1,"fiber":1},"bench","armor.angler",1]
	result["armor.scout"] = [{"hide":2,"sinew":1},"bench","armor.scout",1]
	result["armor.apron"] = [{"hide":2,"copper_ring":1,"fiber":1},"bench","armor.apron",1]
	result["armor.gloves"] = [{"hide":1,"sinew":1,"fiber":1},"bench","armor.gloves",1]
	result["armor.laces"] = [{"hide":1,"fiber":1},"bench","armor.laces",1]
	result["armor.strap"] = [{"hide":1,"fiber":1},"bench","armor.strap",1]
	result["armor.sash"] = [{"hide":1,"fang":2,"copper_ring":1},"bench","armor.sash",1]
	result["armor.mantle"] = [{"hide":1,"white_hide":1,"sinew":2,"fiber":1},"bench","armor.mantle",1]
	result["armor.aegis"] = [{"fine_iron":3,"steel":1,"scale":5,"heart_shard":1,"hide":1},"forge","armor.aegis",1]
	result.merge(advanced)
	result.merge(RECIPES.duplicate(true))
	for fish: String in preload("res://modules/game/angling.gd").SPECIES:
		result["soup_" + fish] = [{fish:1},"fire","supper",2 if fish == "moonfish" else 1]
	result.merge(Folio.ROUTES.duplicate(true))
	return result
