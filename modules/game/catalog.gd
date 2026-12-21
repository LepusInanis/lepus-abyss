extends RefCounted

const Arsenal := preload("res://modules/game/arsenal.gd")
const ITEMS := {
	"club":"Дубина","dagger":"Кинжал","sword":"Меч","spear":"Копьё",
	"battleaxe":"Секира","maul":"Боевой молот","bow":"Лук","shield":"Щит",
	"wood":"Дерево", "stone":"Камень", "board":"Брус", "fiber":"Шнур",
	"radish":"Редис", "wheat":"Пшеница", "berry":"Ягоды",
	"perch":"Окунь", "mullet":"Кефаль", "trout":"Форель", "moonfish":"Лунник",
	"supper":"Уха", "stew":"Похлёбка",
	"quartz":"Кварц", "resin":"Смола", "shell":"Ракушка",
	"bait":"Наживка","meat":"Дичь"
}
const GEAR := {"tools":"Инструменты","weapons":"Оружие","armor":"Броня","shields":"Щиты","bags":"Сумки"}

static func gear_group(id: String) -> String:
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
const STATIONS := {"hand":"Вручную", "bench":"У верстака", "fire":"У горящего костра"}
# Inputs, production station, output stack, quantity.
const RECIPES := Balance.RECIPES

static func recipes() -> Dictionary:
	var result := RECIPES.duplicate(true)
	for fish: String in preload("res://modules/game/angling.gd").SPECIES:
		result["soup_" + fish] = [{fish:1},"fire","supper",2 if fish == "moonfish" else 1]
	for grade in GRADES.size():
		for tool: String in TOOLS:
			var cost: Dictionary = GRADES[grade].extra.duplicate()
			cost["wood"] = 1
			var key := tool + str(grade)
			result[key] = [cost,"bench" if grade == 2 else "hand",tool,1,grade]
	for key: String in Arsenal.WEAPONS:
		if key!="fists":
			result[key] = [Arsenal.WEAPONS[key].materials,"hand",key,1]
	return result
