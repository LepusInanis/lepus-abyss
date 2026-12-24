extends RefCounted

const Arsenal := preload("res://modules/game/arsenal.gd")
const ITEMS := {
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
	"ore":"Железная руда","ingot":"Слиток железа","wood":"Дерево", "stone":"Камень", "board":"Брус", "fiber":"Шнур",
	"radish":"Редис", "wheat":"Пшеница", "berry":"Ягоды",
	"perch":"Окунь", "mullet":"Кефаль", "trout":"Форель", "moonfish":"Лунник",
	"flask":"Фляга","spring":"Фляга воды","wrap":"Повязка","seal_mine":"Знак Бурильщика","seal_crypt":"Знак Смотрителя",
	"supper":"Уха", "stew":"Похлёбка",
	"quartz":"Кварц", "resin":"Смола", "shell":"Ракушка",
	"spinner":"Медная блесна","bait":"Наживка","meat":"Дичь"
}
const GEAR := {"tools":"Инструменты","weapons":"Оружие","armor":"Броня","shields":"Щиты","bags":"Сумки"}

static func gear_group(id: String) -> String:
	if id.begins_with("bag."):
		return "bags"
	if id.begins_with("armor.") or id in ["boots","shirt"]:
		return "armor"
	if id in TOOLS:
		return "tools"
	if id=="shield":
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
	"furnace":{"title":"Переплавка","at":"У печи","verb":"Переплавить","missing":"Подойдите к печи","purpose":"Железо и медь выплавляют из добытой руды. Втулки отливают из меди. На каждую плавку нужно полено."}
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
		result[weapon] = [Arsenal.WEAPONS[weapon].materials,"bench" if weapon in ["club","bow","shield"] else "forge",weapon,1]
	result.merge(advanced)
	result.merge(RECIPES.duplicate(true))
	for fish: String in preload("res://modules/game/angling.gd").SPECIES:
		result["soup_" + fish] = [{fish:1},"fire","supper",2 if fish == "moonfish" else 1]
	return result
