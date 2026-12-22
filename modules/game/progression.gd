extends RefCounted

const TRACKS := {
	"adventure":"Искатель приключений","smith":"Кузнец","angler":"Рыбак",
	"merchant":"Торговец","engineer":"Инженер","farmer":"Фермер","builder":"Строитель",
	"alchemist":"Алхимик","cook":"Повар","logistics":"Логист","mage":"Маг",
	"gather":"Добытчик","nature":"Натуралист","hunt":"Охотник","process":"Обработка добычи"
}
const PRACTICE := {"logging":"gather","mining":"gather","building":"builder","craft":"engineer",
	"farm":"farmer","fish":"angler","explore":"adventure","skinning":"process"}
const STATS := {"strength":["Сила","Вес груза"],"agility":["Ловкость","Скорость разделки"],
	"endurance":["Выносливость","Восстановление сил"],"vitality":["Живучесть","Лечение едой"],
	"mind":["Интеллект","Скорость производства"],"sense":["Восприятие","Радиус поиска"],
	"aim":["Точность","Подсечка"]}
# Each inner array is a conjunction. Any completed route unlocks the node.
const TREE := {
	"temper":{"track":"smith","name":"Чутьё горна","type":"passive","cap":2,"routes":[],"effect":"Нагрев быстрее на 8% базовой скорости, +8 п. п. к оценке и медленнее остывание за ранг"},
	"pack":{"track":"gather","name":"Укладка","type":"passive","cap":3,"routes":[],"effect":"+2 кг за ранг"},
	"wind":{"track":"adventure","name":"Второе дыхание","type":"active","cap":1,"routes":[],"effect":"+30 сил раз в 90 с"},
	"soil":{"track":"farmer","name":"Живая почва","type":"passive","cap":2,"routes":[],"effect":"+10% роста за ранг"},
	"line":{"track":"angler","name":"Чуткая леска","type":"passive","cap":2,"routes":[],"effect":"+2% подсечки за ранг"},
	"survey":{"track":"builder","name":"Землемер","type":"key","cap":1,"routes":[["pack"],["soil","line"]],"effect":"Строительство на 1 м дальше"}
}
var experience := 0
var tracks := {}
var spent := {}
var ranks := {}
var standing := {}
var cooldown := 0.0

func _init() -> void:
	for id: String in TRACKS:
		tracks[id] = 0

func earn(id: String, points: int) -> void:
	if points>0 and id in tracks:
		experience += points
		tracks[id] += points

func reputation(faction: String, change: int) -> void:
	if faction and faction.length()<=64:
		standing[faction] = standing.get(faction,0)+change

func level(track: String="") -> int:
	return 1+floori(sqrt((tracks[track]/10.0) if track else (experience/20.0)))

func available(track: String="") -> int:
	var points := level(track)-1
	for key: String in (ranks if track else spent):
		if not track:
			points -= spent[key]
		elif TREE[key].track==track:
			points -= ranks[key]
	return points

func stat(key: String) -> float:
	var n := float(spent.get(key,0))
	return n/(n+6)

func rank(key: String) -> int:
	return ranks.get(key,0)

func routes_met(node: Dictionary) -> bool:
	for route: Array in node.routes:
		if route.all(func(key: String) -> bool: return rank(key)>0):
			return true
	return node.routes.is_empty()

func requires(key: String) -> String:
	var choices := PackedStringArray()
	for route: Array in TREE[key].routes:
		var names := PackedStringArray()
		for id: String in route:
			names.append(TREE[id].name)
		choices.append(" + ".join(names))
	return " или ".join(choices)

func invest(key: String) -> bool:
	if key in STATS and available()>0:
		spent[key] = spent.get(key,0)+1
		return true
	if key not in TREE:
		return false
	var node: Dictionary = TREE[key]
	if available(node.track)<=0 or rank(key)>=node.cap or not routes_met(node):
		return false
	ranks[key] = rank(key)+1
	return true

static func valid_graph(graph: Dictionary) -> bool:
	var done := {}
	var waiting := graph.keys()
	while waiting:
		var before := waiting.size()
		for id: String in waiting.duplicate():
			var node: Dictionary = graph[id]
			if node.track not in TRACKS or node.cap<1:
				return false
			var ready := true
			for route: Array in node.routes:
				if not route or not done.has_all(route):
					ready = false
			if ready:
				done[id] = true
				waiting.erase(id)
		if waiting.size()==before:
			return false
	return true

func encode() -> Dictionary:
	return {"schema":1,"xp":experience,"tracks":tracks,"stats":spent,"talents":ranks,"standing":standing,"cooldown":cooldown}

func restore(data: Variant) -> bool:
	if not data is Dictionary or data.get("schema")!=1 or not data.has_all(["xp","tracks","stats","talents","standing","cooldown"]):
		return false
	if not data.cooldown is float or data.cooldown<0 or data.cooldown>90 or not is_finite(data.cooldown):
		return false
	cooldown = data.cooldown
	for group: String in ["tracks","stats","talents","standing"]:
		var entries: Variant = data[group]
		if not entries is Dictionary or entries.size()>10000:
			return false
		for key: String in entries:
			var value: Variant = entries[key]
			if not value is float or not is_finite(value) or absf(value)>1e15 or value!=floorf(value) or (value<0 and group!="standing"):
				return false
			match group:
				"tracks":
					if key not in TRACKS: return false
					earn(key,int(value))
				"stats":
					if key not in STATS: return false
					spent[key] = int(value)
				"talents":
					if key not in TREE or value<1 or value>TREE[key].cap: return false
					ranks[key] = int(value)
				"standing":
					if not key or key.length()>64: return false
					reputation(key,int(value))
	for key: String in ranks:
		if not routes_met(TREE[key]) or available(TREE[key].track)<0:
			return false
	return available()>=0 and data.xp==experience
