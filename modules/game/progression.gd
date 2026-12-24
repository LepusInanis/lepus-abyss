extends RefCounted

const TRACKS := {
	"adventure":"Искатель приключений","smith":"Кузнец","angler":"Рыбак",
	"merchant":"Торговец","engineer":"Инженер","farmer":"Фермер","builder":"Строитель",
	"alchemist":"Алхимик","cook":"Повар","logistics":"Логист","mage":"Маг",
	"gather":"Добытчик","nature":"Натуралист","hunt":"Охотник","process":"Обработка добычи"
}
const PRACTICE := {"logging":"gather","mining":"gather","building":"builder","craft":"engineer",
	"farm":"farmer","fish":"angler","explore":"adventure","skinning":"process"}
# A base of 10 means the ordinary physical ability. Only the surplus adds
# a diminishing bonus. Old allocations keep their exact n/(n+6) curve.
const BASE := 10
const SOFTEN := 6.0
const GEAR := {"armor.hood":"sense","armor.bracers":"aim","boots":"agility","armor.cuirass_leather":"vitality"}
const STATS := {
	"strength":["Сила","Груз и усилие","кг",12.0],
	"agility":["Ловкость","Разделка и уклон","% времени",-20.0],
	"endurance":["Выносливость","Силы и отдых","/с",3.0],
	"vitality":["Живучесть","ОЗ и лечение","ОЗ",8.0],
	"mind":["Интеллект","Нагрев и допуск","%",50.0],
	"sense":["Восприятие","Сбор и обзор","м",0.5],
	"aim":["Точность","Леска и рез","п. п.",6.0]
}
# Show only paths with a source of XP and at least one playable technique.
const SOURCES := {
	"gather":"Рубите деревья или разбивайте валуны.",
	"builder":"Стройте новые части поселения.",
	"engineer":"Обрабатывайте дерево и собирайте вещи.",
	"smith":"Плавьте руду и куйте предметы.",
	"cook":"Готовьте блюда на горящем костре.",
	"farmer":"Выращивайте и собирайте урожай.",
	"angler":"Вытаскивайте рыбу на берег.",
	"merchant":"Торгуйте с городским купцом.",
	"adventure":"Исследуйте новые земли.",
	"nature":"Открывайте ранее неизвестные виды.",
	"hunt":"Побеждайте противников.",
	"process":"Разделывайте туши кинжалом."
}
const PRACTICES := {"gather":["logging","mining"],"builder":["building"],"farmer":["farm"],
	"angler":["fish"],"engineer":["craft"],"smith":["craft"],"cook":["craft"],
	"adventure":["explore"],"process":["skinning"]}
# Each inner array is a conjunction. Any completed route unlocks the node.
const TREE := {
	"temper":{"track":"smith","name":"Чутьё горна","type":"passive","cap":2,"routes":[],"effect":"Нагрев быстрее на 8% базовой скорости, +8 п. п. к оценке и медленнее остывание за ранг"},
	"pack":{"track":"gather","name":"Укладка","type":"passive","cap":3,"routes":[],"effect":"+2 кг за ранг"},
	"wind":{"track":"adventure","name":"Второе дыхание","type":"active","cap":1,"routes":[],"effect":"+30 сил раз в 90 с"},
	"soil":{"track":"farmer","name":"Живая почва","type":"passive","cap":2,"routes":[],"effect":"+10% роста за ранг"},
	"line":{"track":"angler","name":"Чуткая леска","type":"passive","cap":2,"routes":[],"effect":"+2 п. п. допуска натяжения за ранг"},
	"survey":{"track":"builder","name":"Землемер","type":"key","cap":1,"routes":[["pack"],["soil","line"]],"effect":"Строительство на 1 м дальше"},
	"joinery":{"track":"engineer","name":"Шаблон плотника","type":"passive","cap":1,"routes":[],"effect":"Пропускает разметку при распиле. Готовая рукоять или ясень дают +3 прочности при сборке, до предела."},
	"simmer":{"track":"cook","name":"Томление","type":"passive","cap":1,"routes":[],"effect":"Горячее блюдо даёт ещё одну порцию."},
	"bargain":{"track":"merchant","name":"Договор поставки","type":"passive","cap":1,"routes":[],"effect":"Снижает закупочную цену у городского купца на 20% с округлением в монетах."},
	"watch":{"track":"nature","name":"Полевой бинокль","type":"passive","cap":1,"routes":[],"effect":"Замечайте зверей на 3 м дальше. По-прежнему требуется прямая видимость."},
	"parry":{"track":"hunt","name":"Встречный шаг","type":"passive","cap":1,"routes":[],"effect":"Окно ручного блока на 0,25 с длиннее для любого оружия."},
	"carve":{"track":"process","name":"Цельная шкура","type":"passive","cap":1,"routes":[],"effect":"Сохраняет ещё одну пригодную часть шкуры при разделке пушного зверя."},
	"release":{"track":"angler","name":"Бережный отпуск","type":"passive","cap":1,"routes":[["line"]],"effect":"Отпущенный улов не расходует прочность снасти."},
	"irrigate":{"track":"farmer","name":"Борозды","type":"passive","cap":1,"routes":[["soil"]],"effect":"Поливайте одновременно грядку и четыре соседние по сторонам света."}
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

# These two dictionaries are derived from the worn slots and meal counter.
# Never serialize them, otherwise loading would double-apply the same item.
var gear := {}
var temporary := {}

func sync(worn: Dictionary, meals: int) -> void:
	gear.clear()
	for item: String in worn.values():
		if GEAR.has(item):
			gear[GEAR[item]] = 1
	temporary = {"endurance":1} if meals>0 else {}

# Use already recorded professional practice. Never add, consume or serialize XP twice.
const TRAINING := {
	"strength":["gather","builder"], "agility":["engineer","process"],
	"endurance":["adventure","farmer"], "vitality":["cook","hunt"],
	"mind":["merchant","smith"], "sense":["nature","adventure"], "aim":["angler","hunt"]
}

func training(key: String) -> int:
	var xp := 0
	for track: String in TRAINING[key]:
		xp += tracks[track]
	return floori(sqrt(xp/120.0))

func max_hp(extra: int=0) -> float:
	return 100.0+roundf(35*stat("vitality",extra))

func max_energy(extra: int=0) -> float:
	return 100.0+roundf(45*stat("endurance",extra))

func total(key: String, extra: int=0) -> int:
	return BASE+training(key)+int(spent.get(key,0))+int(gear.get(key,0))+int(temporary.get(key,0))+extra

func stat(key: String, extra: int=0) -> float:
	var n := float(total(key,extra)-BASE)
	return n/(n+SOFTEN)

func bonus(key: String, extra: int=0) -> float:
	return stat(key,extra)*float(STATS[key][3])

func capacity(base_grams: int, extra: int=0) -> int:
	return base_grams+roundi(1000.0*bonus("strength",extra))+2000*rank("pack")

func range_bonus(extra: int=0) -> float:
	return 3.0*rank("watch")+2.0*bonus("sense",extra)

func dodge_discount(extra: int=0) -> float:
	return stat("agility",extra)*0.35

func preview(key: String, extra: int) -> String:
	var amount := bonus(key,extra)
	match key:
		"agility": return "−%.2f%% · уклон −%.2f с"%[-amount,dodge_discount(extra)]
		"strength": return "%.2f кг · труд −%.1f%%"%[capacity(preload("res://modules/game/cargo.gd").BASE_LIMIT,extra)*0.001,stat(key,extra)*25]
		"endurance": return "%d сил · +%.1f/с"%[max_energy(extra),amount]
		"vitality": return "%d ОЗ · +%.1f ОЗ"%[max_hp(extra),amount]
		"aim": return "+%.1f п.п. · +%.1f пкс"%[amount,stat(key,extra)*16]
		"mind": return "+%.1f%% · +%.1f пкс"%[amount,stat(key,extra)*12]
		"sense": return "+%.2f м · обзор +%.2f м"%[amount,range_bonus(extra)]
	return "+%.2f %s"%[amount,STATS[key][2]]

func assign(plan: Dictionary) -> bool:
	var left := available()
	for key: String in plan:
		if key not in STATS or not plan[key] is int or plan[key]<0 or plan[key]>left:
			return false
		left -= plan[key]
	if left==available():
		return false
	for key: String in plan:
		if plan[key]>0:
			spent[key] = spent.get(key,0)+plan[key]
	return true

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
