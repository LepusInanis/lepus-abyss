extends RefCounted

# Project legacy counters into unique physical slots. Transfers plan on a copy.
const Data := preload("res://modules/game/catalog.gd")
const BAGS := {
	"bag.field":["back",20,850,[]],"bag.frame":["back",28,1350,[]],
	"bag.pouch":["belt_l",4,140,[]],"bag.satchel":["extra",8,420,[]],
	"bag.creel":["profession",8,320,["perch","mullet","trout","moonfish","bait","spinner","scale"]]
}
const ARMOR := {
	"armor.gambeson":["chest",970],
	"armor.mail":["chest",3200],
	"armor.scale":["chest",3910],
	"armor.cap":["head",170],
	"armor.helm":["head",1220],
	"armor.gauntlets":["arms",890],
	"armor.sandals":["feet",210],
	"armor.sabatons":["feet",1270],
	"shirt":["outfit",390],
	"armor.hood":["head",350],"armor.pauldrons_leather":["shoulders",800],
	"armor.cuirass_leather":["chest",1800],"armor.bracers":["arms",400],
	"armor.greaves_iron":["legs",2100],"armor.cloak":["cloak",700],"boots":["feet",550]
}
const MASS := {"steel":580,"heartwood":150,
	"elixir.tide":100,"elixir.tide.prime":100,"elixir.hearth":100,"elixir.hearth.prime":100,"elixir.edge":100,"elixir.edge.prime":100,"elixir.sap":100,"elixir.sap.prime":100,"elixir.moon":100,"elixir.moon.prime":100,
	"ash_haft":185,"flask":190,"spring":840,"wrap":100,"seal_mine":110,"seal_crypt":125,"white_hide":650,"heart_shard":130,"copper_ore":680,"copper":510,"moonstone":180,"ash":385,"handle":155,"copper_ring":185,
	"ore":740,"ingot":600,"wood":350,"stone":550,"board":250,"fiber":40,"quartz":160,"resin":70,
	"shell":65,"spinner":35,"bait":10,"meat":450,"hide":650,"bone":220,"fat":120,"horn":380,
	"fang":50,"sinew":30,"feather":5,"scale":8,"perch":350,"mullet":520,"trout":630,
	"moonfish":740,"radish":80,"wheat":65,"berry":20,"stew":250,"supper":280}
const BASE_LIMIT := 40000
var limit := BASE_LIMIT
var worn := {"back":"bag.field"}
var cells := {}
var excess := {}

static func grams(id: String) -> int:
	if id in Data.Arsenal.LIFE:
		return roundi(Data.Arsenal.WEAPONS[id].kg*1000)
	if id in BAGS or id in ARMOR:
		return BAGS[id][2] if id in BAGS else ARMOR[id][1]
	return MASS.get(id,950)

static func stack(id: String) -> int:
	if id in Data.Arsenal.LIFE or id in Data.TOOLS or id in BAGS or id in ARMOR:
		return 1
	return 40 if id in ["bait","fiber","berry","feather","scale"] else 20

static func label(id: String) -> String:
	if id=="hands":return "При себе"
	return Data.TOOLS.get(id,Data.ITEMS.get(id,id))

static func tool_grams(id: String, t: Dictionary) -> int:
	return grams(id)-int(t.get("form",{}).get("trim",0))

static func properties(id: String, count: int) -> String:
	var rare := id in ["moonfish","moonstone"]
	return "%s ×%d  ·  %.2f кг\n%s  ·  %s  ·  Цена неизвестна"%[label(id),count,grams(id)*count/1000.0,"Отборное" if rare else "Обычное качество","Редкое" if rare else "Обычное"]

func active_bags() -> Array[String]:
	var bags: Array[String] = []
	if not worn.has("back"):bags.append("hands")
	for bag: String in worn.values():
		if bag in BAGS:bags.append(bag)
	return bags

static func size_of(bag: String) -> int:
	return 4 if bag=="hands" else BAGS[bag][1]

func slots() -> Array[String]:
	var result: Array[String] = []
	for bag: String in active_bags():
		for i in size_of(bag):
			result.append(bag+":"+str(i))
	return result

func accepts(address: String, id: String) -> bool:
	if address.begins_with("hands:"):return true
	var allowed: Array = BAGS[address.get_slice(":",0)][3]
	return not allowed or id in allowed

static func copies(tool: Variant) -> int:
	return 1+tool.get("spares",[]).size() if tool is Dictionary else 1

# Stable instance serials travel with their cells. Legacy singleton rows retain
# their two fields. A projected capacity check may pass true instead of a tool.
static func available_ids(tools: Dictionary) -> Dictionary:
	var ids := {}
	for key: String in tools:
		var t: Variant = tools[key]
		if copies(t)>1:
			ids[key] = [int(t.serial)]
			for extra: Dictionary in t.spares:
				ids[key].append(int(extra.serial))
	return ids

func mass(items: Dictionary, tools: Dictionary) -> int:
	var total := 0
	for id: String in items:
		total += grams(id)*int(items[id])
	for id: String in tools:
		if tools[id] is Dictionary:
			for t: Dictionary in [tools[id]]+tools[id].get("spares",[]):
				total += tool_grams(id,t)
		else:
			total += grams(id)*copies(tools[id])
	return total

func free_items(items: Dictionary, tools: Dictionary) -> Dictionary:
	var counts := items.duplicate()
	for id: String in tools:
		counts[id] = copies(tools[id])
	for id: String in worn.values():
		counts[id] = counts.get(id,0)-1
	return counts

func pack(items: Dictionary, tools: Dictionary, base: Dictionary) -> Dictionary:
	var counts := free_items(items,tools)
	var plan := {}
	var free := slots()
	var ids := available_ids(tools)
	for address: String in base:
		var id: String = base[address][0]
		var n := mini(counts.get(id,0),base[address][1])
		if n>0 and address in free and accepts(address,id):
			plan[address] = [id,n]
			if id in ids:
				var uid := int(base[address][2]) if base[address].size()==3 else int(ids[id][-1])
				if uid not in ids[id]:
					uid = ids[id][0]
				ids[id].erase(uid)
				plan[address].append(uid)
			counts[id] -= n
			free.erase(address)
	for id: String in counts.keys():
		if counts[id]>0:
			for address: String in plan:
				if plan[address][0]==id:
					var amount := mini(stack(id)-plan[address][1],counts[id])
					plan[address][1] += amount
					counts[id] -= amount
			for address: String in free.duplicate():
				if not counts[id]:
					break
				if accepts(address,id):
					var n := mini(stack(id),counts[id])
					plan[address] = [id,n]
					if id in ids:
						plan[address].append(ids[id].pop_front())
					counts[id] -= n
					free.erase(address)
		if counts[id]==0:
			counts.erase(id)
	return {"cells":plan,"excess":counts}

func sync(items: Dictionary, tools: Dictionary) -> void:
	var plan := pack(items,tools,cells)
	cells = plan.cells
	excess = plan.excess

func problem(items: Dictionary, tools: Dictionary) -> String:
	if mass(items,tools)>limit:
		return "Перегруз · предел %.1f кг"%(limit/1000.0)
	return "Нет подходящих ячеек" if pack(items,tools,cells).excess else ""

func move(src: String, dest: String, amount: int=0) -> String:
	if not cells.has(src) or dest not in slots() or src==dest:
		return "Выберите другую ячейку"
	var row: Array = cells[src]
	if not accepts(dest,row[0]):
		return "Корзина принимает только рыбу, чешую и наживку"
	var n := amount if amount>0 else int(row[1])
	if n>row[1] or amount<0:
		return "Недостаточно предметов"
	if cells.has(dest):
		var other: Array = cells[dest]
		if other[0]!=row[0] or row.size()==3:
			if n!=row[1] or not accepts(src,other[0]):
				return "Невозможен обмен"
			cells[src] = other
			cells[dest] = row
			return ""
		n = mini(n,stack(row[0])-other[1])
		if n<=0:
			return "Стопка заполнена"
		other[1] += n
	else:
		cells[dest] = row if row.size()==3 else [row[0],n]
	if row.size()==3:
		cells.erase(src)
		return ""
	row[1] -= n
	if not row[1]:
		cells.erase(src)
	return ""

func dress(id: String, items: Dictionary, tools: Dictionary) -> String:
	if items.get(id,0)<1 or (id not in BAGS and id not in ARMOR):
		return "Нет предмета"
	var slot: String = BAGS[id][0] if id in BAGS else ARMOR[id][0]
	var old := worn.duplicate()
	if worn.get(slot)==id:
		if slot=="back":
			return "Сначала выберите другой рюкзак"
		worn.erase(slot)
	else:
		worn[slot] = id
	var plan := pack(items,tools,cells)
	if plan.excess:
		worn = old
		return "Нет места для содержимого"
	cells = plan.cells
	excess.clear()
	return ""

func encode(items: Dictionary, tools: Dictionary) -> Dictionary:
	sync(items,tools)
	return {"worn":worn,"cells":cells,"excess":excess}

func restore(value: Variant, items: Dictionary, tools: Dictionary) -> bool:
	if not value is Dictionary or not value.get("worn") is Dictionary or not value.get("cells") is Dictionary or not value.get("excess") is Dictionary:
		return false
	worn = value.worn.duplicate()
	for slot: String in worn:
		var id: Variant = worn[slot]
		if not id is String or (id not in BAGS and id not in ARMOR) or items.get(id,0)<1:
			return false
		if slot!=(BAGS[id][0] if id in BAGS else ARMOR[id][0]):
			return false
	var counts := free_items(items,tools)
	var addresses := slots()
	var ids := available_ids(tools)
	for address: String in value.cells:
		var row: Variant = value.cells[address]
		if address not in addresses or not row is Array or row.size() not in [2,3] or not row[0] is String or not row[0] in counts:
			return false
		if not row[1] is float or row[1]!=floorf(row[1]) or row[1]<1 or row[1]>stack(row[0]) or not accepts(address,row[0]):
			return false
		counts[row[0]] -= int(row[1])
		cells[address] = [row[0],int(row[1])]
		if row[0] in ids:
			if row.size()!=3 or not row[2] is float or not is_finite(row[2]) or floorf(row[2])!=row[2] or int(row[2]) not in ids[row[0]]:
				return false
			ids[row[0]].erase(int(row[2]))
			cells[address].append(int(row[2]))
		elif row.size()!=2:
			return false
	for id: String in counts.keys():
		if counts[id]<0:
			return false
		if not counts[id]:
			counts.erase(id)
	if counts.size()!=value.excess.size():
		return false
	for id: String in counts:
		if not value.excess.get(id) is float or value.excess[id]!=counts[id]:
			return false
	excess = counts
	return true
