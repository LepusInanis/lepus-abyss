extends RefCounted

const Schools := preload("res://modules/game/trade_schools.gd")
const Profile := preload("res://modules/game/profile.gd")
const Data := preload("res://modules/game/catalog.gd")
var recipes := Data.recipes()
var tools: Dictionary = {}
var counter := 0

func grade(tool: String) -> int:
	return tools[tool].grade if tools.has(tool) and tools[tool].left>0 else -1

func wear(tool: String) -> int:
	var level := grade(tool)
	if level < 0:
		return 0
	tools[tool].left -= 1
	return Data.GRADES[level].bonus

# Replacing the cutting edge restores that particular tool to its design
# capacity. It cannot turn a light handle into a reinforced ash handle.
static func capacity(t: Dictionary) -> int:
	var uses: int = Data.GRADES[int(t.grade)].uses
	var trim: int = t.get("form",{}).get("trim",0)
	return uses-roundi(trim*.00065*uses)

func repair(tool: String, bag: Dictionary, copy: Dictionary={}) -> String:
	if not tools.has(tool):
		return "Нет инструмента"
	var t: Dictionary = copy if copy else tools[tool]
	var limit := capacity(t)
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
	if key in Data.Folio.SHEETS:return Data.Folio.SHEETS[key][1]
	var r: Array = recipes[key]
	if key in Schools.NODES:
		var output: String=Data.TOOLS[r[2]] if r.size()==5 else Data.ITEMS[r[2]]
		return "%s · %s ×%d"%[Schools.NODES[key].name,output,r[3]]
	var alternate := {"fine_axe":"Топор III · чистый","fine_sword":"Меч · чистый","fine_greaves":"Поножи · чистые","temper_axe":"Топор III · сталь","steel":"Проба стали","heartwood":"Сердцевинная рукоять","flux_iron":"Очищенная плавка ×2","socket_axe":"Топор III · лёгкий","ash_axe":"Топор III · ясень","batch_iron":"Двойная плавка ×2","haft_sword":"Меч · с рукоятью","haft_axe":"Топор II · на шнуре","bronze_pick":"Кирка III · медь","moon_rod":"Удочка III · лунная"}
	if key in alternate:
		return alternate[key]
	if r.size() == 5:
		return "%s  ·  %s" % [Data.TOOLS[r[2]], ["I","II","III"][r[4]]]
	return "%s  ×%d" % [Data.ITEMS[r[2]], r[3]]

func problem(key: String, bag: Dictionary, station: String, paid: bool=false) -> String:
	if not recipes.has(key):
		return "Рецепт неизвестен"
	var r: Array = recipes[key]
	if not Data.STATIONS.has(r[1]):
		return "Неизвестное рабочее место"
	if r[1]!=station:
		return Data.STATIONS[r[1]].missing
	if r.size()==5 and tools.has(r[2]):
		if tools[r[2]].get("spares",[]).size()>=40:
			return "Нет места для ещё одной копии"
	if paid:
		return ""
	for item: String in r[0]:
		if bag.get(item, 0) < r[0][item]:
			return "Недостаточно материалов"
	return ""

# The active instance data is also the legacy hotbar target. Swap whole
# records, never combine condition or grade of two physical tools.
func instance(row: Array) -> Dictionary:
	var active: Dictionary = tools[row[0]]
	if row.size()<3 or active.get("serial",0)==row[2]:
		return active
	for t: Dictionary in active.get("spares",[]):
		if t.serial==row[2]:
			return t
	return {}

func choose(row: Array) -> bool:
	if row.size()<3 or not row[0] in tools:
		return false
	var old: Dictionary = tools[row[0]]
	var selected := instance(row)
	if not selected or selected.serial==old.serial:
		return false
	var more: Array = old.spares
	more.erase(selected)
	old.erase("spares")
	more.append(old)
	selected.spares = more
	tools[row[0]] = selected
	return true

static func make_tool(target: Dictionary, r: Array, candidate: int=1) -> void:
	var key: String = r[2]
	var t := {"grade":r[4],"left":Data.GRADES[r[4]].uses}
	if key in target:
		var old: Dictionary = target[key].duplicate(true)
		var more: Array = old.get("spares",[])
		old.erase("spares")
		old.serial = old.get("serial",1)
		more.append(old)
		t.spares = more
		for prev: Dictionary in more:
			candidate = maxi(candidate,prev.serial+1)
	if candidate>1:
		t.serial = candidate
	target[key] = t

func apply_recipe(key: String, bag: Dictionary, bonus: int=0) -> void:
	var r: Array = recipes[key]
	if r.size()==5:
		make_tool(tools,r,counter+1)
		counter = tools[r[2]].get("serial",1)
	else:
		bag[r[2]] = bag.get(r[2],0)+r[3]+bonus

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
		if not Profile.valid_finish(t) or t.left>capacity(t):return false
		if t.has("form"):tools[key].form={"quality":int(t.form.quality),"trim":int(t.form.trim)}
		if t.has("serial"):
			if not t.serial is float or floorf(t.serial)!=t.serial or t.serial<1 or t.serial>1_000_000_000:
				return false
			tools[key].serial = int(t.serial)
		if t.has("spares"):
			if legacy or not t.spares is Array or t.spares.is_empty() or t.spares.size()>40:
				return false
			var used := []
			for v: Variant in [t]+t.spares:
				if not v is Dictionary or not v.has_all(["serial","grade","left"]):
					return false
				for n: Variant in [v.serial,v.grade,v.left]:
					if not n is float or not is_finite(n) or floorf(n)!=n:
						return false
				if v.serial<1 or v.serial>1_000_000_000 or v.serial in used or v.grade<0 or v.grade>=Data.GRADES.size() or v.left<0 or v.left>Data.GRADES[int(v.grade)].uses:
					return false
				used.append(v.serial)
			tools[key].serial = int(t.serial)
			tools[key].spares = []
			for spare: Dictionary in t.spares:
				if not Profile.valid_finish(spare) or spare.left>capacity(spare):return false
				tools[key].spares.append({"serial":int(spare.serial),"grade":int(spare.grade),"left":int(spare.left)})
				if spare.has("form"):tools[key].spares.back().form={"quality":int(spare.form.quality),"trim":int(spare.form.trim)}
	return true
