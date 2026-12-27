extends RefCounted
var hero_name := "Путник"
var race := "lepus"
var appearance := {}
const DEFAULT_BUST := 0.5
const PROPORTIONS := {"muscle":"Мускулатура","waist":"Талия","hips":"Бёдра"}
const DEFAULT_STYLE := {"sex":"m","mood":"serious","tail":1.0}
const MOODS := ["cute","neutral","serious","grim","intimidating"]
var style := DEFAULT_STYLE.duplicate()

func encode() -> Dictionary:
	return {"name":hero_name,"race":race,"look":appearance,"style":style}

func restore(data: Variant) -> bool:
	if not data is Dictionary or not data.get("name") is String or not data.get("race") is String or not data.get("look") is Dictionary:
		return false
	var nickname: String = data.name.strip_edges()
	if nickname.length()<1 or nickname.length()>24 or nickname.contains("\n") or nickname.contains("\r"):
		return false
	var id := StringName(data.race)
	if id not in VDRaces.IDS or (not data.look and id!=&"lepus"):
		return false
	var details: Variant = data.get("style",DEFAULT_STYLE)
	if not details is Dictionary or details.get("sex") not in ["m","f"] or details.get("mood") not in MOODS:
		return false
	var width: Variant = details.get("tail")
	if not (width is float or width is int) or not is_finite(width) or width<0.75 or width>1.26:
		return false
	# Keep older style dictionaries unchanged until this parameter is edited.
	var bust: Variant = details.get("bust",DEFAULT_BUST)
	if not (bust is float or bust is int) or not is_finite(bust) or bust<0 or bust>1:
		return false
	var proportions:={}
	for key:String in PROPORTIONS:
		if details.has(key):
			var value:Variant=details[key]
			if not (value is float or value is int) or not is_finite(value) or value<0 or value>1:
				return false
			proportions[key]=float(value)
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
	style = {"sex":details.sex,"mood":details.mood,"tail":float(width)}
	if details.get("layers",false)==true:style.layers = true
	if details.has("bust"):
		style.bust = float(bust)
	style.merge(proportions)
	race = data.race
	hero_name = nickname
	appearance = next
	return true
