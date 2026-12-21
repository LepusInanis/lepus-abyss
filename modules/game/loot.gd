extends RefCounted

const LIMIT := 100000 # Current save format, per item. Physical bags come later.
const ITEMS := preload("res://modules/game/catalog.gd").ITEMS
const TYPES := ["wood","stone","meat","shell","quartz","resin","fiber"]
var sources := {}
var serial := 0

func drop(point: Vector2, items: Dictionary) -> void:
	serial += 1
	sources[str(serial)] = {"at":point,"items":items}

func nearest(pos: Vector2, reach: float, required: String="") -> String:
	var result := ""
	for id: String in sources:
		var source: Dictionary = sources[id]
		if required and not source.items.has(required):
			continue
		var distance := pos.distance_to(source.at)
		if distance<=reach:
			reach = distance
			result = id
	return result

func label(id: String) -> String:
	var parts := PackedStringArray()
	for key: String in sources[id].items:
		parts.append("%s ×%d"%[ITEMS[key],sources[id].items[key]])
	return " · ".join(parts)

func take(id: String, pos: Vector2, bag: Dictionary, reach: float) -> String:
	if not sources.has(id) or pos.distance_to(sources[id].at)>reach:
		return "Подойдите к добыче"
	var stock: Dictionary = sources[id].items
	for key: String in stock:
		if bag.get(key,0)+stock[key]>LIMIT:
			return "Нет места · "+ITEMS[key]
	for key: String in stock:
		bag[key] = bag.get(key,0)+stock[key]
	sources.erase(id)
	return ""

func encode() -> Dictionary:
	var rows := {}
	for id: String in sources:
		var p: Vector2 = sources[id].at
		rows[id] = [p.x,p.y,sources[id].items]
	return {"serial":serial,"rows":rows}

func restore(data: Variant) -> bool:
	if not data is Dictionary or not data.get("rows") is Dictionary or data.rows.size()>8192:
		return false
	var n: Variant = data.get("serial")
	if not n is float or n!=floorf(n) or n<0 or n>1e12:
		return false
	serial = int(n)
	for id: String in data.rows:
		var row: Variant = data.rows[id]
		if str(id.to_int())!=id or id.to_int()<1 or id.to_int()>serial:
			return false
		if not row is Array or row.size()!=3 or not row[2] is Dictionary or row[2].is_empty():
			return false
		for i in 2:
			if not row[i] is float or not is_finite(row[i]) or absf(row[i])>48:
				return false
		var items := {}
		for key: String in row[2]:
			var amount: Variant = row[2][key]
			if key not in TYPES or not amount is float or amount!=floorf(amount) or amount<1 or amount>LIMIT:
				return false
			items[key] = int(amount)
		sources[id] = {"at":Vector2(row[0],row[1]),"items":items}
	return true
