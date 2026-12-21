extends RefCounted

const Data := preload("res://modules/game/catalog.gd")
var recipes := Data.recipes()
var tools: Dictionary = {}

func grade(tool: String) -> int:
	return tools[tool].grade if tools.has(tool) and tools[tool].left>0 else -1

func wear(tool: String) -> int:
	var level := grade(tool)
	if level < 0:
		return 0
	tools[tool].left -= 1
	return Data.GRADES[level].bonus

func repair(tool: String, bag: Dictionary) -> String:
	if not tools.has(tool):
		return "Нет инструмента"
	var t: Dictionary = tools[tool]
	var limit: int = Data.GRADES[t.grade].uses
	if t.left>=limit:
		return "Износ отсутствует"
	var cost: Dictionary = Data.Balance.REPAIR[t.grade]
	for item: String in cost:
		if bag.get(item,0)<cost[item]:
			return "Для ремонта не хватает материалов"
	for item: String in cost:
		bag[item] -= cost[item]
	t.left = limit
	return ""

func label(key: String) -> String:
	var r: Array = recipes[key]
	if r.size() == 5:
		return "%s  ·  %s" % [Data.TOOLS[r[2]], ["I","II","III"][r[4]]]
	return "%s  ×%d" % [Data.ITEMS[r[2]], r[3]]

func problem(key: String, bag: Dictionary, bench: bool, fire: bool) -> String:
	if not recipes.has(key):
		return "Рецепт неизвестен"
	var r: Array = recipes[key]
	if r[1] == "bench" and not bench:
		return "Подойдите к верстаку"
	if r[1] == "fire" and not fire:
		return "Подойдите к огню"
	if r.size()==5 and tools.has(r[2]) and tools[r[2]].grade>=r[4]:
		return "Уже есть такой или лучше"
	for item: String in r[0]:
		if bag.get(item, 0) < r[0][item]:
			return "Недостаточно материалов"
	return ""

func craft(key: String, bag: Dictionary, bench: bool, fire: bool) -> String:
	var reason := problem(key, bag, bench, fire)
	if reason != "":
		return reason
	var r: Array = recipes[key]
	for item: String in r[0]:
		bag[item] -= r[0][item]
	if r.size() == 5:
		tools[r[2]] = {"grade":r[4], "left":Data.GRADES[r[4]].uses}
	else:
		bag[r[2]] = bag.get(r[2], 0) + r[3]
	return ""

func restore(data: Variant, legacy: bool=false) -> bool:
	if not data is Dictionary:
		return false
	for key: String in data:
		var t: Variant = data[key]
		if not Data.TOOLS.has(key) or not t is Dictionary or not t.has_all(["grade","left"]):
			return false
		if not t.grade is float or not t.left is float or t.grade != floorf(t.grade) or t.left != floorf(t.left):
			return false
		if t.grade < 0 or t.grade >= Data.GRADES.size() or t.left < 0 or t.left > Data.GRADES[int(t.grade)].uses:
			return false
		var grade_id := int(t.grade)
		var left := int(t.left)
		if legacy:
			var previous: int = Data.Balance.LEGACY_USES[grade_id]
			if left<1 or left>previous:
				return false
			left = ceili(float(left)*Data.GRADES[grade_id].uses/previous)
		tools[key] = {"grade":grade_id,"left":left}
	return true
