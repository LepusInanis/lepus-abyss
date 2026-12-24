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
	"process":"Разделывайте туши ножом."
}
const PRACTICES := {"gather":["logging","mining"],"builder":["building"],"farmer":["farm"],
	"angler":["fish"],"engineer":["craft"],"smith":["craft"],"cook":["craft"],
	"adventure":["explore"],"process":["skinning"]}
# Each inner array is a conjunction. Any completed route unlocks the node.
const TREE := {
	# gather
	"pack":{"track":"gather","name":"Укладка","type":"passive","cap":3,"routes":[],"effect":"+2 кг за ранг"},
	"stroke":{"track":"gather","name":"Ритм","type":"passive","cap":1,"routes":[],"effect":"Тяжёлая работа топором и киркой требует на 20% меньше сил."},
	"timber":{"track":"gather","name":"Роспуск","type":"passive","cap":1,"routes":[["pack"]],"effect":"+1 древесина при валке крупного дерева."},
	"streak":{"track":"gather","name":"Жила","type":"passive","cap":1,"routes":[["stroke"]],"effect":"+1 к силе удара кирки по руде."},
	"splitter":{"track":"gather","name":"Клинья","type":"passive","cap":1,"routes":[["timber"]],"effect":"+1 к силе топора при рубке."},
	"geode":{"track":"gather","name":"Друза","type":"passive","cap":1,"routes":[["streak"]],"effect":"+1 кварц при добыче камня из крупного валуна."},
	"bark":{"track":"gather","name":"Луб","type":"key","cap":1,"routes":[["splitter"]],"effect":"+1 шнур при рубке ясеня или дерева со смолой."},
	"wedge":{"track":"gather","name":"Щадящий скол","type":"key","cap":1,"routes":[["geode"]],"effect":"1 из 4 взмахов киркой в среднем не изнашивает инструмент."},
	# smith
	"temper":{"track":"smith","name":"Чутьё горна","type":"passive","cap":2,"routes":[],"effect":"Нагрев быстрее на 8% базовой скорости, +8 п. п. к оценке и медленнее остывание за ранг"},
	"jig":{"track":"smith","name":"Кондуктор","type":"passive","cap":1,"routes":[],"effect":"При ковке +12 пикселей к допуску позиционирования."},
	"flux":{"track":"smith","name":"Флюс","type":"passive","cap":1,"routes":[["temper"]],"effect":"При плавке меньше потерь от примесей, +20 п.п. к чистоте."},
	"hammer":{"track":"smith","name":"Боёк","type":"passive","cap":1,"routes":[["jig"]],"effect":"Металл остывает на 8° за единицу силы вместо 16°, конец стороны на 10° вместо 28°."},
	"tongs":{"track":"smith","name":"Клещи","type":"passive","cap":1,"routes":[["flux"]],"effect":"Можно лить и ковать от 70% температуры вместо 78%."},
	"harden":{"track":"smith","name":"Закалка","type":"passive","cap":1,"routes":[["hammer"]],"effect":"+3 прочности к кованому оружию, до предела."},
	"draft":{"track":"smith","name":"Тяга","type":"key","cap":1,"routes":[["tongs"]],"effect":"Ручная подкачка мехов даёт на 40% больше тепла."},
	"salvage":{"track":"smith","name":"Рихтовка","type":"key","cap":1,"routes":[["harden"]],"effect":"В кузнице и печи можно исправить два дефекта вместо одного."},
	# angler
	"line":{"track":"angler","name":"Чуткая леска","type":"passive","cap":2,"routes":[],"effect":"+2 п. п. допуска натяжения за ранг"},
	"twitch":{"track":"angler","name":"Пульсация","type":"passive","cap":1,"routes":[],"effect":"+12 п.п. интереса к правильно ведомой блесне."},
	"release":{"track":"angler","name":"Бережный отпуск","type":"passive","cap":1,"routes":[["line"]],"effect":"Отпущенный улов не расходует прочность снасти."},
	"strike_time":{"track":"angler","name":"Подсечка","type":"passive","cap":1,"routes":[["twitch"]],"effect":"+1 с на подсечку при всплеске."},
	"baitsave":{"track":"angler","name":"Прикорм","type":"passive","cap":1,"routes":[["release"]],"effect":"Каждый третий заброс сохраняет наживку."},
	"slack":{"track":"angler","name":"Фрикцион","type":"passive","cap":1,"routes":[["strike_time"]],"effect":"2,5 с до схода на слабине вместо 1,65."},
	"current":{"track":"angler","name":"Заводь","type":"key","cap":1,"routes":[["baitsave"]],"effect":"Вдвое меньше прирост ухода кефали в укрытие."},
	"night_line":{"track":"angler","name":"Сияние","type":"key","cap":1,"routes":[["slack"]],"effect":"Ночью +10 п.п. к встрече лунника на наживку."},
	# merchant
	"bargain":{"track":"merchant","name":"Договор поставки","type":"passive","cap":1,"routes":[],"effect":"Снижает закупочную цену у городского купца на 20% с округлением в монетах."},
	"fresh":{"track":"merchant","name":"Прилавок","type":"passive","cap":1,"routes":[],"effect":"+1 монета за свежую рыбу, ниже цены обратного выкупа."},
	"ore_trade":{"track":"merchant","name":"Караван","type":"passive","cap":1,"routes":[["bargain"]],"effect":"При покупке руды цена снижается ещё на 1 монету, не ниже цены сдачи +1."},
	"harvest_fair":{"track":"merchant","name":"Ярмарка","type":"passive","cap":1,"routes":[["fresh"]],"effect":"+1 монета за пшеницу, редис и ягоды."},
	"foundry":{"track":"merchant","name":"Оптовик","type":"passive","cap":1,"routes":[["ore_trade"]],"effect":"−2 монеты за слиток железа или меди, минимум цена сдачи +1."},
	"furrier":{"track":"merchant","name":"Меховщик","type":"passive","cap":1,"routes":[["harvest_fair"]],"effect":"+2 монеты за шкуру любого окраса."},
	"account":{"track":"merchant","name":"Счёты","type":"key","cap":1,"routes":[["foundry"]],"effect":"До исчерпания дневного опыта каждая партия приносит ещё 1 опыта."},
	"auction":{"track":"merchant","name":"Аукцион","type":"key","cap":1,"routes":[["furrier"]],"effect":"+3 монеты за осколок сердца, лунник или лунный камень."},
	# engineer
	"joinery":{"track":"engineer","name":"Шаблон плотника","type":"passive","cap":1,"routes":[],"effect":"Пропускает разметку при распиле. Готовая рукоять или ясень дают +3 прочности при сборке, до предела."},
	"fixture":{"track":"engineer","name":"Тиски","type":"passive","cap":1,"routes":[],"effect":"На верстаке +10 пикселей допуска при подгонке."},
	"fiberwork":{"track":"engineer","name":"Шпагат","type":"passive","cap":1,"routes":[["joinery"]],"effect":"Из полена получается 4 шнура вместо 3."},
	"truing":{"track":"engineer","name":"Юстировка","type":"passive","cap":1,"routes":[["fixture"]],"effect":"На верстаке можно исправить два дефекта вместо одного."},
	"axle":{"track":"engineer","name":"Втулка","type":"passive","cap":1,"routes":[["fiberwork"]],"effect":"При ручной сборке +5 к прочности инструмента, до предела."},
	"dowel":{"track":"engineer","name":"Шкант","type":"passive","cap":1,"routes":[["truing"]],"effect":"Подгонка рукояти допускает отклонение угла ещё на 15°."},
	"sawyer":{"track":"engineer","name":"Распил","type":"key","cap":1,"routes":[["axle"]],"effect":"С полена 3 бруса вместо 2 при качестве не ниже 90%."},
	"brace":{"track":"engineer","name":"Укрепление","type":"key","cap":1,"routes":[["dowel"]],"effect":"В среднем +10 п.п. к вероятности не износить рабочий инструмент."},
	# farmer
	"soil":{"track":"farmer","name":"Живая почва","type":"passive","cap":2,"routes":[],"effect":"+10% роста за ранг"},
	"mulch":{"track":"farmer","name":"Мульча","type":"passive","cap":1,"routes":[],"effect":"Свежеобработанная земля содержит 75% воды вместо 40%."},
	"irrigate":{"track":"farmer","name":"Борозды","type":"passive","cap":1,"routes":[["soil"]],"effect":"Поливайте одновременно грядку и четыре соседние по сторонам света."},
	"seeds":{"track":"farmer","name":"Отбор","type":"passive","cap":1,"routes":[["mulch"]],"effect":"Собирайте ещё одно семя с каждой зрелой грядки."},
	"furrow":{"track":"farmer","name":"Борона","type":"passive","cap":1,"routes":[["irrigate"]],"effect":"Мотыга и лопата расходуют вдвое меньше сил."},
	"sprout":{"track":"farmer","name":"Рассада","type":"passive","cap":1,"routes":[["seeds"]],"effect":"При посадке уже пройдено 15% роста."},
	"sickle":{"track":"farmer","name":"Серп","type":"key","cap":1,"routes":[["furrow"]],"effect":"При сборе пшеницы +1 зерно."},
	"berries":{"track":"farmer","name":"Садовод","type":"key","cap":1,"routes":[["sprout"]],"effect":"При сборе ягод +1 плод."},
	# builder
	"scaffold":{"track":"builder","name":"Помост","type":"passive","cap":1,"routes":[],"effect":"Строительство требует на треть меньше сил."},
	"mason":{"track":"builder","name":"Кладка","type":"passive","cap":1,"routes":[],"effect":"Для фундамента достаточно 2 камней вместо 3."},
	"survey":{"track":"builder","name":"Землемер","type":"key","cap":1,"routes":[["pack"],["soil","line"],["scaffold"]],"effect":"Строительство на 1 м дальше"},
	"stud":{"track":"builder","name":"Каркас","type":"passive","cap":1,"routes":[["mason"]],"effect":"Стена и окно требуют 1 дерево вместо 2."},
	"crane":{"track":"builder","name":"Подъёмник","type":"passive","cap":1,"routes":[["survey"]],"effect":"При сборке крыши расход сил равен нулю."},
	"beam":{"track":"builder","name":"Ферма","type":"passive","cap":1,"routes":[["stud"]],"effect":"Для стойки требуется 1 дерево вместо 2."},
	"hearth":{"track":"builder","name":"Печник","type":"key","cap":1,"routes":[["crane"]],"effect":"Дрова поддерживают костёр 150 с вместо 120."},
	"yard":{"track":"builder","name":"Мастерская","type":"key","cap":1,"routes":[["beam"]],"effect":"Для кузницы достаточно 3 камней вместо 4."},
	# cook
	"simmer":{"track":"cook","name":"Томление","type":"passive","cap":1,"routes":[],"effect":"Горячее блюдо даёт ещё одну порцию."},
	"stock":{"track":"cook","name":"Бульон","type":"passive","cap":1,"routes":[],"effect":"Горячее блюдо восстанавливает ещё 12 воды."},
	"snack":{"track":"cook","name":"Перекус","type":"passive","cap":1,"routes":[["simmer"]],"effect":"Сырой редис и ягоды насыщают ещё на 10."},
	"fish_broth":{"track":"cook","name":"Уха","type":"passive","cap":1,"routes":[["stock"]],"effect":"Уха восстанавливает ещё 12 ОЗ."},
	"ration":{"track":"cook","name":"Паёк","type":"passive","cap":1,"routes":[["snack"]],"effect":"У сытости после горячей еды на один ударный сбор больше."},
	"stewpot":{"track":"cook","name":"Похлёбка","type":"passive","cap":1,"routes":[["fish_broth"]],"effect":"Похлёбка снимает 12 усталости."},
	"tea":{"track":"cook","name":"Настой","type":"key","cap":1,"routes":[["ration"]],"effect":"Ягоды утоляют жажду ещё на 12."},
	"carbs":{"track":"cook","name":"Крахмал","type":"key","cap":1,"routes":[["stewpot"]],"effect":"Горячая еда сразу восстанавливает ещё 30 сил."},
	# adventure
	"wind":{"track":"adventure","name":"Второе дыхание","type":"active","cap":1,"routes":[],"effect":"+30 сил раз в 90 с"},
	"stride":{"track":"adventure","name":"Привал","type":"passive","cap":1,"routes":[],"effect":"+2 силы в секунду в покое после физической работы."},
	"spring":{"track":"adventure","name":"Порыв","type":"passive","cap":1,"routes":[["wind"]],"effect":"Второе дыхание восстанавливает 45 сил вместо 30."},
	"camping":{"track":"adventure","name":"Постель","type":"passive","cap":1,"routes":[["stride"]],"effect":"Короткий отдых снимает ещё 15 усталости."},
	"olympus":{"track":"adventure","name":"Резерв","type":"passive","cap":1,"routes":[["spring"]],"effect":"Второе дыхание восстанавливается за 60 с вместо 90."},
	"forage":{"track":"adventure","name":"Привал в пути","type":"passive","cap":1,"routes":[["camping"]],"effect":"Отдых без сна дополнительно лечит на 8 ОЗ."},
	"breathe":{"track":"adventure","name":"Вдох","type":"key","cap":1,"routes":[["olympus"]],"effect":"Возвращает 4 силы после успешного начала уклонения."},
	"scout":{"track":"adventure","name":"Разведка","type":"key","cap":1,"routes":[["forage"]],"effect":"За каждые два новых участка даётся 2 опыта вместо 1."},
	# nature
	"watch":{"track":"nature","name":"Полевой бинокль","type":"passive","cap":1,"routes":[],"effect":"Замечайте зверей на 3 м дальше. По-прежнему требуется прямая видимость."},
	"steps":{"track":"nature","name":"Тихий шаг","type":"passive","cap":1,"routes":[],"effect":"Пугливые травоядные замечают вас на 1,2 м ближе."},
	"night_eye":{"track":"nature","name":"Сумерки","type":"passive","cap":1,"routes":[["watch"]],"effect":"Ночью +2 м к дальности наблюдения."},
	"caution":{"track":"nature","name":"Следопыт","type":"passive","cap":1,"routes":[["steps"]],"effect":"Радиус защиты территории волком и кабаном сокращается с 5 до 4 м."},
	"study":{"track":"nature","name":"Дневник","type":"passive","cap":1,"routes":[["night_eye"]],"effect":"За впервые встреченный вид ещё 5 опыта натуралиста."},
	"birdsong":{"track":"nature","name":"Свист","type":"passive","cap":1,"routes":[["caution"]],"effect":"На 1,5 м ближе к птицам до их взлёта."},
	"plume":{"track":"nature","name":"Орнитолог","type":"key","cap":1,"routes":[["study"]],"effect":"+3 м к дальности наблюдения птиц."},
	"recognise":{"track":"nature","name":"Приметы","type":"key","cap":1,"routes":[["birdsong"]],"effect":"+2 м к дальности наблюдения региональных форм и альбиносов."},
	# hunt
	"parry":{"track":"hunt","name":"Встречный шаг","type":"passive","cap":1,"routes":[],"effect":"Окно ручного блока на 0,25 с длиннее для любого оружия."},
	"archery":{"track":"hunt","name":"Дальнобой","type":"passive","cap":1,"routes":[],"effect":"При выстреле лук достаёт на 2 м дальше."},
	"shield":{"track":"hunt","name":"Стойка","type":"passive","cap":1,"routes":[["parry"]],"effect":"После блока щитом перезарядка защиты на 0,3 с короче."},
	"tracking":{"track":"hunt","name":"Натяжка","type":"passive","cap":1,"routes":[["archery"]],"effect":"После выстрела на 0,25 с быстрее готов следующий."},
	"opening":{"track":"hunt","name":"Контрудар","type":"passive","cap":1,"routes":[["shield"]],"effect":"+1 к урону ответа после успешной защиты."},
	"spearwork":{"track":"hunt","name":"Остриё","type":"passive","cap":1,"routes":[["tracking"]],"effect":"После удара копьём возвращается 5 сил."},
	"riposte":{"track":"hunt","name":"Сталь","type":"key","cap":1,"routes":[["opening"]],"effect":"При блоке мечом окно защиты ещё на 0,15 с длиннее."},
	"heavy":{"track":"hunt","name":"Замах","type":"key","cap":1,"routes":[["spearwork"]],"effect":"Секира и молот возвращают 6 сил после начала удара."},
	# process
	"carve":{"track":"process","name":"Цельная шкура","type":"passive","cap":1,"routes":[],"effect":"Сохраняет ещё одну пригодную часть шкуры при разделке пушного зверя."},
	"quickcut":{"track":"process","name":"Надрез","type":"passive","cap":1,"routes":[],"effect":"Сокращает время разделки на 25%."},
	"sinew":{"track":"process","name":"Жилы","type":"passive","cap":1,"routes":[["carve"]],"effect":"+1 сухожилие там, где они извлекаются."},
	"anatomy":{"track":"process","name":"Анатомия","type":"passive","cap":1,"routes":[["quickcut"]],"effect":"+1 мясо с крупного зверя."},
	"pelt":{"track":"process","name":"Белый мех","type":"passive","cap":1,"routes":[["sinew"]],"effect":"Ещё одна белая шкура с оленя-альбиноса."},
	"marrow":{"track":"process","name":"Косторез","type":"passive","cap":1,"routes":[["anatomy"]],"effect":"+1 кость при получении костей."},
	"paring":{"track":"process","name":"Заточка","type":"key","cap":1,"routes":[["pelt"]],"effect":"Ещё на 0,25 с быстрее разделка, минимум 0,4 с."},
	"tallow":{"track":"process","name":"Жировик","type":"key","cap":1,"routes":[["marrow"]],"effect":"Ещё 1 жир с крупного зверя."},
}
const Pace := preload("res://modules/game/pace.gd")
var origins := {}
var last := {}
var events: Array[Dictionary] = []
var experience := 0
var tracks := {}
var spent := {}
var ranks := {}
var standing := {}
var cooldown := 0.0

func _init() -> void:
	for id: String in TRACKS:
		tracks[id] = 0

func earn(id: String, points: int, result: String="", practice: String="") -> void:
	if points>0 and id in tracks:
		var prior := level(id)
		var hero := level()
		experience += points
		tracks[id] += points
		if not result:
			result = {"nature":"Полевые сведения","hunt":"Победа","merchant":"Сделка или заказ"}.get(id,TRACKS[id])
		last[id] = "+%d · %s"%[points,result]
		events.append({"hero":points,"track":id,"practice":practice,"result":result,"talent":level(id)-prior,"stat":level()-hero})
		if events.size()>32:events.pop_front()

func reputation(faction: String, change: int) -> void:
	if faction and faction.length()<=64:
		standing[faction] = standing.get(faction,0)+change

func level(track: String="") -> int:
	return Pace.level(tracks[track] if track else experience>>1,origins.get(track,0))

func threshold(rank: int, track: String="") -> int:
	return (1 if track else 2)*Pace.threshold(rank,origins.get(track,0))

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

func observation(a: RefCounted, clock: float) -> float:
	var bonus_m := range_bonus()
	if clock<0.23 or clock>0.79:
		bonus_m += 2*rank("night_eye")
	if a.bird:
		bonus_m += 3*rank("plume")
	if a.variant in ["regional","albino"]:
		bonus_m += 2*rank("recognise")
	return bonus_m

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
	return {"schema":2,"origins":origins,"xp":experience,"tracks":tracks,"stats":spent,"talents":ranks,"standing":standing,"cooldown":cooldown}

func restore(data: Variant) -> bool:
	if not data is Dictionary or (data.get("schema")!=1 and data.get("schema")!=2) or not data.has_all(["xp","tracks","stats","talents","standing","cooldown"]):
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
					tracks[key] = int(value)
					experience += int(value)
				"stats":
					if key not in STATS: return false
					spent[key] = int(value)
				"talents":
					if key not in TREE or value<1 or value>TREE[key].cap: return false
					ranks[key] = int(value)
				"standing":
					if not key or key.length()>64: return false
					reputation(key,int(value))
	var anchor: Variant = null
	if data.schema==2:
		anchor = data.get("origins")
		if not anchor is Dictionary or anchor.size()>tracks.size()+1:return false
	for id: String in tracks:
		if not Pace.migrate(origins,id,tracks[id],anchor):return false
	if not Pace.migrate(origins,"",experience>>1,anchor):return false
	for key: String in ranks:
		if not routes_met(TREE[key]) or available(TREE[key].track)<0:
			return false
	return available()>=0 and data.xp==experience
