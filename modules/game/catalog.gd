extends RefCounted

const ITEMS := {
	"wood":"Дерево", "stone":"Камень", "board":"Брус", "fiber":"Шнур",
	"radish":"Редис", "wheat":"Пшеница", "berry":"Ягоды",
	"perch":"Окунь", "mullet":"Кефаль", "trout":"Форель", "moonfish":"Лунник",
	"supper":"Уха", "stew":"Похлёбка",
	"quartz":"Кварц", "resin":"Смола", "shell":"Ракушка",
	"bait":"Наживка","meat":"Дичь"
}
const TOOLS := {"axe":"Топор", "pick":"Кирка", "spade":"Лопата", "hoe":"Мотыга", "rod":"Удочка"}
# Material determines lifetime and yield bonus.
const GRADES := [
	{"name":"Деревянный", "uses":8, "bonus":1, "extra":{}},
	{"name":"Каменный", "uses":18, "bonus":2, "extra":{"stone":1}},
	{"name":"Усиленный", "uses":36, "bonus":3, "extra":{"board":1,"stone":1}}
]
const STATIONS := {"hand":"Вручную", "bench":"У верстака", "fire":"У костра или лагеря"}
# Inputs, production station, output stack, quantity.
const RECIPES := {
	"game_stew":[{"meat":1},"fire","stew",1],
	"grain_bait":[{"wheat":1},"hand","bait",8],
	"berry_bait":[{"berry":1},"hand","bait",6],
	"stew":[{"radish":1,"wheat":1},"fire","stew",2],
	"roe":[{"perch":1},"hand","bait",7],
	"crystal_hook":[{"quartz":1},"bench","bait",12],
	"glue":[{"resin":1,"wood":1},"hand","board",3],
	"shell_bait":[{"shell":1},"hand","bait",5],
	"board":[{"wood":2},"bench","board",2],
	"fiber":[{"wood":1},"hand","fiber",3],
	"bait":[{"fiber":1},"hand","bait",4]
}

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
	return result
