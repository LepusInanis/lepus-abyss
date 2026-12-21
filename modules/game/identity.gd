extends RefCounted
var hero_name := "Путник"
var race := "lepus"
var appearance := {}

func encode() -> Dictionary:
	return {"name":hero_name,"race":race,"look":appearance}

func restore(data: Variant) -> bool:
	if not data is Dictionary or not data.get("name") is String or not data.get("race") is String or not data.get("look") is Dictionary:
		return false
	var nickname: String = data.name.strip_edges()
	if nickname.length()<1 or nickname.length()>24 or nickname.contains("\n") or nickname.contains("\r"):
		return false
	var id := StringName(data.race)
	if id not in VDRaces.IDS or (not data.look and id!=&"lepus"):
		return false
	var next := {}
	if data.look:
		var options: Dictionary = VDRaces.OPTIONS[id]
		var profile: Dictionary = VDRaces.RACES[id]
		var shape: Dictionary = data.look
		if shape.get("race")!=id:
			return false
		next = VDRaces.default_appearance(id)
		for k: String in next:
			if k=="race":
				continue
			var n: Variant = shape.get(k)
			if not (n is float or n is int) or not is_finite(n):
				return false
			if k in ["build","height"]:
				if n<profile[k][0]-0.00001 or n>profile[k][1]+0.00001:
					return false
				next[k] = float(n)
			else:
				var limit: int = VDRaces.OUTFITS.size() if k=="outfit" else (2147483647 if k=="seed" else (options[k].size() if k in options else int(next[k])+1))
				if n!=floorf(n) or n<0 or n>=limit:
					return false
				next[k] = int(n)
	race = data.race
	hero_name = nickname
	appearance = next
	return true
