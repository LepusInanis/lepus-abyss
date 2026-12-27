extends RefCounted

# Zone definitions come from installed regions, never from player saves.
# rights: {bounds:Rect2, denied:Array, exceptions:[{bounds:Rect2, action:String}]}
var zones: Array[Dictionary] = []
var stations: Array[Dictionary] = []
var sightings := {}
var events := {}
const SOURCES := {"seen":"Наблюдение","book":"Книга","rumour":"Слух","track":"Следы",
	"study":"Исследование","combat":"Бой","loot":"Добыча"}
const VARIANTS := ["common","regional","albino","unique","mutant"]
const RANKS := ["normal","elite","boss"]

func allowed(action: String, target: Vector2) -> bool:
	for zone in zones:
		if not zone.bounds.has_point(target) or action not in zone.denied:
			continue
		var exception := false
		for area: Dictionary in zone.get("exceptions",[]):
			if area.action==action and area.bounds.has_point(target):
				exception = true
				break
		if not exception:
			return false
	return true

func at_station(kind: String, position: Vector2, floor_id: int=0, building: String="") -> bool:
	for station in stations:
		if building and station.get("building","")!=building:
			continue
		if station.kind==kind and station.floor==floor_id and position.distance_to(station.at)<=station.radius:
			return true
	return false

# Coarse sectors are sufficient for the island. No actor position reaches the journal.
var land:RefCounted
var depths:RefCounted
func sector(at: Vector2) -> int:
	if land:
		if at.x>400:
			for id:String in land.doors:
				if id in depths.BASE and at.distance_to(depths.BASE[id])<64:
					at=land.doors[id]
					break
		if at.x< -48 or land.PORT.has_point(at):return 8+land.region(at)
	elif at.x< -48:return 8+preload("res://modules/world/frontier.gd").region(at)
	return clampi(floori((at.x+48)/32),0,2)+3*clampi(floori((at.y+48)/32),0,2)

func discover(kind: String, source: String, at: Vector2) -> void:
	if source not in SOURCES:
		return
	if kind not in sightings:
		sightings[kind] = {}
	var info: Dictionary = sightings[kind]
	info[source] = info.get(source,0) | (1<<sector(at))

func reserve(region: String, event: String, kind: String, variant: String, rank: String, rarity: String) -> bool:
	var key := region+"/"+event
	if not region or not event or key in events or variant not in VARIANTS or rank not in RANKS or not kind or not rarity:
		return false
	events[key] = [kind,variant,rank,rarity]
	return true

func encode() -> Dictionary:
	return {"seen":sightings,"events":events}

func restore(data: Variant, known: Array) -> bool:
	if not data is Dictionary or not data.get("seen") is Dictionary or not data.get("events") is Dictionary or data.events.size()>4096:
		return false
	for key: String in data.seen:
		if key not in known or not data.seen[key] is Dictionary:
			return false
		var info := {}
		for source: String in data.seen[key]:
			var bits: Variant = data.seen[key][source]
			if source not in SOURCES or not bits is float or bits!=floorf(bits) or bits<1 or bits>65535:
				return false
			info[source] = int(bits)
		sightings[key] = info
	for id: String in data.events:
		var row: Variant = data.events[id]
		if not row is Array or row.size()!=4 or id.length()>128 or id.count("/")!=1:
			return false
		for value: Variant in row:
			if not value is String or value.length()>64:
				return false
		if not reserve(id.get_slice("/",0),id.get_slice("/",1),row[0],row[1],row[2],row[3]):
			return false
	return true
