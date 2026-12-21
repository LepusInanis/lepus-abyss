extends RefCounted

const SKILLS := {
	"skinning":["Разделка","Снимайте шкуры кинжалом. Опыт сокращает время разделки."],
	"logging":["Лесное дело", "Добывайте древесину. Уровень увеличивает шанс дополнительной древесины."],
	"mining":["Горное дело", "Разбивайте камни. Повышается шанс дополнительного камня."],
	"building":["Строительство", "Расширяйте поселение. Новый рекорд числа модулей увеличивает опыт. Растёт радиус стройки."],
	"craft":["Ремесло", "Создавайте предметы. Снижается износ инструментов."],
	"farm":["Земледелие", "Собирайте созревший урожай. Посадки растут быстрее."],
	"fish":["Рыбалка", "Вытаскивайте рыбу. Зона удачной подсечки расширяется."],
	"explore":["Исследование", "Посещайте новые участки по 6 метров. Растёт радиус сбора."]
}
var xp := {}
var visited := {}
var record := 0

func _init() -> void:
	for key: String in SKILLS:
		xp[key] = 0

func award(key: String, amount: int) -> void:
	xp[key] += amount

func level(key: String) -> int:
	return 1 + int(sqrt(xp[key] / 10.0))

func next(key: String) -> int:
	return 10 * level(key) * level(key)

# Levels keep increasing. Physical effects approach a bounded maximum.
func effect(key: String) -> float:
	var n := level(key) - 1
	return float(n) / (n + 8.0)

func explore(p: Vector2) -> void:
	var cell := Vector2i(((p + Vector2.ONE * 3) / 6).floor())
	var id := "%d,%d" % [cell.x, cell.y]
	if not visited.has(id):
		visited[id] = true
		award("explore", 4)

func structure(count: int) -> void:
	if count > record:
		record = count
		award("building", 5)

func encode() -> Dictionary:
	return {"xp":xp, "record":record, "visited":visited.keys()}

func restore(data: Variant) -> bool:
	if not data is Dictionary or not data.has_all(["xp","record","visited"]):
		return false
	if not data.visited is Array or data.visited.size() > 4096 or not data.xp is Dictionary:
		return false
	if not data.record is float or data.record != floorf(data.record) or data.record < 0 or data.record > 1024:
		return false
	record = int(data.record)
	for id: Variant in data.visited:
		if not id is String or id.length() > 20:
			return false
		visited[id] = true
	for key: String in SKILLS:
		var n: Variant = data.xp.get(key,0.0)
		if not n is float or n < 0 or n > 1e15 or n != floorf(n):
			return false
		xp[key] = int(n)
	return true

func benefit(key: String, advance: int=0) -> String:
	var rank := level(key)-1+advance
	var value := float(rank)/(rank+8)
	match key:
		"skinning": return "−%.1f%% времени разделки"%(value*50)
		"mining","logging":
			return "+%.1f%% к находке, +%d силы"%[100*value*preload("res://modules/game/balance.gd").BONUS_CHANCE,floori(value*3)]
		"building": return "+%.2f м к радиусу"%[value*1.8]
		"craft": return "%.1f%% без износа"%[value*25]
		"farm": return "+%.1f%% к росту"%[value*40]
		"fish": return "+%.2f%% к зоне"%[value*8]
		_: return "+%.2f м к сбору"%[value*0.7]
