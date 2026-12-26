extends RefCounted

const LIMIT := 100000 # Per item in save
const Parcel := preload("res://modules/game/parcel.gd")
const ITEMS := Parcel.Data.ITEMS
const TYPES := ["ground","corpse","monster","humanoid","cache"]
const CUTS := {
	"marmot":{"hide":1,"bone":1},
	"ibex":{"horn":2,"hide":1},
	"crane":{"feather":4,"sinew":1},
	"marten":{"hide":1,"fang":1},
	"tortoise":{"shell":3,"scale":2},
	"lynx":{"hide":1,"fang":2},
	"heron":{"feather":2,"bait":3},
	"stagbug":{"resin":2,"horn":1},
	"hyena":{"hide":1,"fang":2},
	"rabbit":{"hide":1,"bone":1},"fox":{"hide":1,"fang":1},"boar":{"hide":2,"fat":1,"fang":1},
	"deer":{"hide":2,"horn":1,"sinew":1},"wolf":{"hide":1,"fang":2,"bone":1},
	"robin":{"feather":2},"gull":{"feather":3},"fish":{"scale":3}
}
var until_tick := 1.0
var sources := {}
var serial := 0

func drop(point: Vector2, items: Dictionary, kind: String="ground", species: String="") -> void:
	serial += 1
	sources[str(serial)] = {"at":point,"items":items.duplicate(),"kind":kind,"species":species,
		"cut":false,"ttl":600.0 if kind=="corpse" else 1800.0}

func carcass(point: Vector2, species: String, variant: String, elite: bool) -> void:
	drop(point,{},"corpse",species)
	sources[str(serial)].body = {"skin":false,"meat":false,"variant":variant,"elite":elite}

func advance(dt: float) -> void:
	until_tick -= dt
	if until_tick>0:
		return
	var elapsed := 1.0-until_tick
	until_tick = 1.0
	for id: String in sources.keys():
		sources[id].ttl -= elapsed
		if sources[id].ttl<=0:
			sources.erase(id)

func can_cut(id: String) -> bool:
	return id in sources and sources[id].kind=="corpse" and not sources[id].cut and sources[id].species in CUTS

func nearest(pos: Vector2, reach: float, required: String="", clear: Callable=Callable()) -> String:
	var result := ""
	for id: String in sources:
		var source: Dictionary = sources[id]
		if required and not source.items.has(required):
			continue
		var distance := pos.distance_to(source.at)
		if distance<=reach and (not clear.is_valid() or clear.call(pos,source.at)):
			reach = distance
			result = id
	return result

func label(id: String) -> String:
	var parts := PackedStringArray()
	for key: String in sources[id].items:
		parts.append("%s ×%d"%[Parcel.Cargo.label(key),sources[id].items[key]])
	return "Туша · разделать" if parts.is_empty() else " · ".join(parts)

func encode() -> Dictionary:
	var rows := {}
	for id: String in sources:
		var p: Vector2 = sources[id].at
		var s: Dictionary = sources[id]
		rows[id] = [p.x,p.y,s.items,s.kind,s.species,s.cut,s.ttl]
		if s.has("parcel"):
			rows[id].append(s.parcel)
		elif s.has("body"):
			rows[id].append(s.body)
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
		if not row is Array or row.size() not in [3,7,8] or not row[2] is Dictionary:
			return false
		for i in 2:
			if not row[i] is float or not is_finite(row[i]) or absf(row[i])>1068:
				return false
		var items := {}
		for key: String in row[2]:
			var amount: Variant = row[2][key]
			if (key not in ITEMS and (key not in Parcel.Data.TOOLS or row.size()!=8)) or not amount is float or amount!=floorf(amount) or amount<1 or amount>LIMIT:
				return false
			items[key] = int(amount)
		if row.size()==3:
			row.append_array(["ground","",false,1800.0])
		if not row[3] is String or row[3] not in TYPES or not row[4] is String or not row[5] is bool:
			return false
		if not row[6] is float or not is_finite(row[6]) or row[6]<=0 or row[6]>1800:
			return false
		if row[3]=="corpse" and row[4] not in CUTS:
			return false
		if items.is_empty() and (row[3]!="corpse" or row[5]):
			return false
		sources[id] = {"at":Vector2(row[0],row[1]),"items":items,"kind":row[3],"species":row[4],"cut":row[5],"ttl":row[6]}
		if row.size()==8 and row[3]=="corpse":
			var b: Variant = row[7]
			if not b is Dictionary or b.size()!=4 or not b.get("skin") is bool or not b.get("meat") is bool or not b.get("elite") is bool:
				return false
			if b.get("variant") not in ["common","albino","regional","unique",""] or (b.skin and b.meat)!=row[5]:
				return false
			if not b.skin and not b.meat and items:
				return false
			sources[id].body = b
		elif row.size()==8:
			var p := Parcel.decode(row[7])
			if not p or not p.has("left") or row[3]!="ground" or items!={p.id:p.n}:
				return false
			sources[id].parcel = p
	return true
