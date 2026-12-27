extends RefCounted

const TRACKS := {
	"adventure":"Искатель приключений","smith":"Кузнец","angler":"Рыбак",
	"merchant":"Торговец","engineer":"Инженер","farmer":"Фермер","builder":"Строитель",
	"alchemist":"Алхимик","cook":"Повар","logistics":"Логист","mage":"Маг",
	"gather":"Добытчик","nature":"Натуралист","hunt":"Охотник","process":"Обработка добычи"
}
const PRACTICE := {"alchemy":"alchemist","logging":"gather","mining":"gather","building":"builder","craft":"engineer",
	"farm":"farmer","fish":"angler","explore":"adventure","skinning":"process"}
# A base of 10 means the ordinary physical ability. Only the surplus adds
# a diminishing bonus. Old allocations keep their exact n/(n+6) curve.
const BASE := 10
const SOFTEN := 6.0
const GEAR := {"armor.hood":"sense","armor.bracers":"aim","boots":"agility","armor.cuirass_leather":"vitality"}
const STATS := {
	"strength":["Сила","Груз и усилие","кг",12.0],
	"agility":["Ловкость","Разделка и уклон","% времени",-20.0],
	"endurance":["Выносливость","Энергия и отдых","/с",3.0],
	"vitality":["Живучесть","ОЗ и лечение","ОЗ",8.0],
	"mind":["Интеллект","Нагрев и допуск","%",50.0],
	"sense":["Восприятие","Сбор и обзор","м",0.5],
	"aim":["Точность","Леска и рез","из 100",6.0]
}
# Show only paths with a source of XP and at least one playable technique.
const SOURCES := {
	"alchemist":"Приготовьте состав в своей лаборатории.",
	"gather":"Рубите деревья или разбивайте валуны.",
	"builder":"Стройте новые части поселения.",
	"engineer":"Обрабатывайте дерево и собирайте вещи.",
	"smith":"Плавьте руду и куйте предметы.",
	"cook":"Готовьте блюда на горящем костре.",
	"farmer":"Выращивайте и собирайте урожай.",
	"angler":"Вытаскивайте рыбу на берег.",
	"merchant":"Торгуйте с городским купцом.",
	"adventure":"Исследуйте новые земли.",
	"nature":"Изучайте новые виды. Для повторной записи пройдите 30 м и наблюдайте в поле.",
	"hunt":"Побеждайте противников.",
	"process":"Разделывайте туши ножом."
}
const PRACTICES := {"alchemist":["alchemy"],"gather":["logging","mining"],"builder":["building"],"farmer":["farm"],
	"angler":["fish"],"engineer":["craft"],"smith":["craft"],"cook":["craft"],
	"adventure":["explore"],"process":["skinning"]}
# Each inner array is a conjunction. Any completed route unlocks the node.
const CORE := {
	# gather
	"pack":{"track":"gather","name":"Укладка","type":"passive","cap":3,"routes":[],"effect":"+2 кг за ранг"},
	"stroke":{"track":"gather","name":"Ритм","type":"passive","cap":1,"routes":[],"effect":"Тяжёлая работа топором и киркой требует на 20% меньше энергии."},
	"timber":{"track":"gather","name":"Роспуск","type":"passive","cap":1,"routes":[["pack"]],"effect":"+1 древесина при валке крупного дерева."},
	"streak":{"track":"gather","name":"Жила","type":"passive","cap":1,"routes":[["stroke"]],"effect":"+1 к силе удара кирки по руде."},
	"splitter":{"track":"gather","name":"Клинья","type":"passive","cap":1,"routes":[["timber"]],"effect":"+1 к силе топора при рубке."},
	"geode":{"track":"gather","name":"Друза","type":"passive","cap":1,"routes":[["streak"]],"effect":"+1 кварц при добыче камня из крупного валуна."},
	"bark":{"track":"gather","name":"Луб","type":"key","cap":1,"routes":[["splitter"]],"effect":"+1 шнур при рубке ясеня или дерева со смолой."},
	"wedge":{"track":"gather","name":"Щадящий скол","type":"key","cap":1,"routes":[["geode"]],"effect":"1 из 4 взмахов киркой в среднем не изнашивает инструмент."},
	# smith
	"temper":{"track":"smith","name":"Чутьё горна","type":"passive","cap":2,"routes":[],"effect":"За ранг заготовка нагревается на 8 % базовой скорости быстрее и медленнее остывает. Оценка изделия растёт на 8 из 100."},
	"jig":{"track":"smith","name":"Кондуктор","type":"passive","cap":1,"routes":[],"effect":"При ковке +12 пикселей к допуску позиционирования."},
	"flux":{"track":"smith","name":"Флюс","type":"passive","cap":1,"routes":[["temper"]],"effect":"Плавка даёт меньше потерь от примесей. Чистота металла +20 из 100."},
	"hammer":{"track":"smith","name":"Боёк","type":"passive","cap":1,"routes":[["jig"]],"effect":"Металл остывает на 8° за единицу усилия вместо 16°, конец стороны на 10° вместо 28°."},
	"tongs":{"track":"smith","name":"Клещи","type":"passive","cap":1,"routes":[["flux"]],"effect":"Можно лить и ковать от 70% температуры вместо 78%."},
	"harden":{"track":"smith","name":"Закалка","type":"passive","cap":1,"routes":[["hammer"]],"effect":"+3 прочности к кованому оружию, до предела."},
	"draft":{"track":"smith","name":"Тяга","type":"key","cap":1,"routes":[["tongs"]],"effect":"Ручная подкачка мехов даёт на 40% больше тепла."},
	"salvage":{"track":"smith","name":"Рихтовка","type":"key","cap":1,"routes":[["harden"]],"effect":"В кузнице и печи можно исправить два дефекта вместо одного."},
	# angler
	"line":{"track":"angler","name":"Чуткая леска","type":"passive","cap":2,"routes":[],"effect":"За каждый ранг допустимый диапазон натяжения шире на 2 деления из 100."},
	"twitch":{"track":"angler","name":"Пульсация","type":"passive","cap":1,"routes":[],"effect":"Правильная проводка блесны добавляет 12 из 100 к интересу рыбы."},
	"release":{"track":"angler","name":"Бережный отпуск","type":"passive","cap":1,"routes":[["line"]],"effect":"Отпущенный улов не расходует прочность снасти."},
	"strike_time":{"track":"angler","name":"Подсечка","type":"passive","cap":1,"routes":[["twitch"]],"effect":"+1 с на подсечку при всплеске."},
	"baitsave":{"track":"angler","name":"Прикорм","type":"passive","cap":1,"routes":[["release"]],"effect":"Каждый третий заброс сохраняет наживку."},
	"slack":{"track":"angler","name":"Фрикцион","type":"passive","cap":1,"routes":[["strike_time"]],"effect":"2,5 с до схода на слабине вместо 1,65."},
	"current":{"track":"angler","name":"Заводь","type":"key","cap":1,"routes":[["baitsave"]],"effect":"Вдвое меньше прирост ухода кефали в укрытие."},
	"night_line":{"track":"angler","name":"Сияние","type":"key","cap":1,"routes":[["slack"]],"effect":"Ночью с наживкой шанс встретить лунника растёт на 10 из 100."},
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
	"brace":{"track":"engineer","name":"Укрепление","type":"key","cap":1,"routes":[["dowel"]],"effect":"В среднем ещё 10 действий из 100 проходят без износа инструмента."},
	# farmer
	"soil":{"track":"farmer","name":"Живая почва","type":"passive","cap":2,"routes":[],"effect":"+10% роста за ранг"},
	"mulch":{"track":"farmer","name":"Мульча","type":"passive","cap":1,"routes":[],"effect":"Свежеобработанная земля содержит 75% воды вместо 40%."},
	"irrigate":{"track":"farmer","name":"Борозды","type":"passive","cap":1,"routes":[["soil"]],"effect":"Поливайте одновременно грядку и четыре соседние по сторонам света."},
	"seeds":{"track":"farmer","name":"Отбор","type":"passive","cap":1,"routes":[["mulch"]],"effect":"Собирайте ещё одно семя с каждой зрелой грядки."},
	"furrow":{"track":"farmer","name":"Борона","type":"passive","cap":1,"routes":[["irrigate"]],"effect":"Мотыга и лопата расходуют вдвое меньше энергии."},
	"sprout":{"track":"farmer","name":"Рассада","type":"passive","cap":1,"routes":[["seeds"]],"effect":"При посадке уже пройдено 15% роста."},
	"sickle":{"track":"farmer","name":"Серп","type":"key","cap":1,"routes":[["furrow"]],"effect":"При сборе пшеницы +1 зерно."},
	"berries":{"track":"farmer","name":"Садовод","type":"key","cap":1,"routes":[["sprout"]],"effect":"При сборе ягод +1 плод."},
	# builder
	"scaffold":{"track":"builder","name":"Помост","type":"passive","cap":1,"routes":[],"effect":"Строительство требует на треть меньше энергии."},
	"mason":{"track":"builder","name":"Кладка","type":"passive","cap":1,"routes":[],"effect":"Для фундамента достаточно 2 камней вместо 3."},
	"survey":{"track":"builder","name":"Землемер","type":"key","cap":1,"routes":[["pack"],["soil","line"],["scaffold"]],"effect":"Строительство на 1 м дальше"},
	"stud":{"track":"builder","name":"Каркас","type":"passive","cap":1,"routes":[["mason"]],"effect":"Стена и окно требуют 1 дерево вместо 2."},
	"crane":{"track":"builder","name":"Подъёмник","type":"passive","cap":1,"routes":[["survey"]],"effect":"При сборке крыши расход энергии равен нулю."},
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
	"carbs":{"track":"cook","name":"Крахмал","type":"key","cap":1,"routes":[["stewpot"]],"effect":"Горячая еда сразу восстанавливает ещё 30 энергии."},
	# adventure
	"wind":{"track":"adventure","name":"Второе дыхание","type":"active","cap":1,"routes":[],"effect":"+30 энергии раз в 90 с"},
	"stride":{"track":"adventure","name":"Привал","type":"passive","cap":1,"routes":[],"effect":"+2 энергии в секунду в покое после физической работы."},
	"spring":{"track":"adventure","name":"Порыв","type":"passive","cap":1,"routes":[["wind"]],"effect":"Второе дыхание восстанавливает 45 энергии вместо 30."},
	"camping":{"track":"adventure","name":"Постель","type":"passive","cap":1,"routes":[["stride"]],"effect":"Короткий отдых снимает ещё 15 усталости."},
	"olympus":{"track":"adventure","name":"Резерв","type":"passive","cap":1,"routes":[["spring"]],"effect":"Второе дыхание восстанавливается за 60 с вместо 90."},
	"forage":{"track":"adventure","name":"Привал в пути","type":"passive","cap":1,"routes":[["camping"]],"effect":"Отдых без сна дополнительно лечит на 8 ОЗ."},
	"breathe":{"track":"adventure","name":"Вдох","type":"key","cap":1,"routes":[["olympus"]],"effect":"Базовая цена уклонения ниже на 4 энергии до учёта нагрузки и навыков."},
	"scout":{"track":"adventure","name":"Разведка","type":"key","cap":1,"routes":[["forage"]],"effect":"За каждые два новых участка даётся 2 опыта вместо 1."},
	# nature
	"watch":{"track":"nature","name":"Полевой бинокль","type":"passive","cap":1,"routes":[],"effect":"Изучайте зверей для бестиария на 3 м дальше. Без других бонусов — с 7 м вместо 4 м. Зверь должен быть в кадре и на открытом месте."},
	"steps":{"track":"nature","name":"Тихий шаг","type":"passive","cap":1,"routes":[],"effect":"Травоядные замечают вас на 1,2 м ближе. В сводах бег слышен часовым с 3,74 вместо 4,54 м."},
	"night_eye":{"track":"nature","name":"Ночной взгляд","type":"passive","cap":1,"routes":[["watch"]],"effect":"После 18:57:36 и до 05:31:12 +2 м к изучению животных в кадре."},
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
	"opening":{"track":"hunt","name":"Контрудар","type":"passive","cap":1,"routes":[["shield"]],"effect":"Ответ после защиты наносит 165 % базового урона вместо 150 % до округления."},
	"spearwork":{"track":"hunt","name":"Остриё","type":"passive","cap":1,"routes":[["tracking"]],"effect":"Базовая цена выпада копьём ниже на 5 энергии до учёта нагрузки и навыков."},
	"riposte":{"track":"hunt","name":"Сталь","type":"key","cap":1,"routes":[["opening"]],"effect":"При блоке мечом окно защиты ещё на 0,15 с длиннее."},
	"heavy":{"track":"hunt","name":"Замах","type":"key","cap":1,"routes":[["spearwork"]],"effect":"Секира, молот, клевец · до учёта нагрузки и навыков удар дешевле на 6 энергии."},
	# process
	"carve":{"track":"process","name":"Цельная шкура","type":"passive","cap":1,"routes":[],"effect":"Сохраняет ещё одну пригодную часть шкуры при разделке пушного зверя."},
	"quickcut":{"track":"process","name":"Надрез","type":"passive","cap":1,"routes":[],"effect":"Сокращает время разделки на 25%."},
	"sinew":{"track":"process","name":"Жилы","type":"passive","cap":1,"routes":[["carve"]],"effect":"+1 сухожилие там, где они извлекаются."},
	"anatomy":{"track":"process","name":"Анатомия","type":"passive","cap":1,"routes":[["quickcut"]],"effect":"+1 мясо с крупного зверя."},
	"pelt":{"track":"process","name":"Белый мех","type":"passive","cap":1,"routes":[["sinew"]],"effect":"Ещё одна белая шкура с оленя-альбиноса."},
	"marrow":{"track":"process","name":"Косторез","type":"passive","cap":1,"routes":[["anatomy"]],"effect":"+1 кость при получении костей."},
	"paring":{"track":"process","name":"Заточка","type":"key","cap":1,"routes":[["pelt"]],"effect":"Ещё на 0,25 с быстрее разделка, минимум 0,4 с."},
	"tallow":{"track":"process","name":"Жировик","type":"key","cap":1,"routes":[["marrow"]],"effect":"Ещё 1 жир с крупного зверя."},
	"buckler":{"track":"hunt","name":"Отбив","type":"passive","cap":1,"routes":[["parry"]],"effect":"+0,09 с окна точного блока щитом."},
	"sidestep":{"track":"hunt","name":"Перекат","type":"passive","cap":1,"routes":[["archery"]],"effect":"Уклон с лёгким оружием до 1,3 кг требует на 3 энергии меньше."},
	"haft":{"track":"hunt","name":"Тыльный удар","type":"passive","cap":1,"routes":[["shield"],["tracking"]],"effect":"Копьё наносит 62% вместо 42% урона в упор."},
	"pivot":{"track":"hunt","name":"Разворот","type":"key","cap":1,"routes":[["tracking"],["haft","sidestep"]],"effect":"После парирования можно сразу сменить стойку и уклониться."},
	"skewer":{"track":"hunt","name":"Дальний выпад","type":"passive","cap":1,"routes":[["opening"]],"effect":"За точный выпад копьём с 2,4 м верните 4 энергии."},
	"quiver":{"track":"hunt","name":"Второе перо","type":"passive","cap":1,"routes":[["spearwork"]],"effect":"При стрельбе с расстояния от 5 м +2 урона."},
	"cleave":{"track":"hunt","name":"Противовес","type":"passive","cap":1,"routes":[["riposte"],["heavy"]],"effect":"После тяжёлого попадания восстановление короче на 0,15 с."},
	"blade":{"track":"hunt","name":"Подрез","type":"key","cap":1,"routes":[["heavy"],["cleave","quiver"]],"effect":"Раненому противнику ниже трети здоровья клинок наносит +2."},
	"den":{"track":"nature","name":"К логову","type":"passive","cap":1,"routes":[["watch"]],"effect":"Волков, лис и кабанов можно изучать на 3 м дальше."},
	"banks":{"track":"nature","name":"Чистый омут","type":"passive","cap":1,"routes":[["steps"]],"effect":"Изучайте окуня и форель в кадре на 4 м дальше. Для записи об улове всё равно нужна удочка."},
	"dawn":{"track":"nature","name":"Первая заря","type":"passive","cap":1,"routes":[["night_eye"],["caution"]],"effect":"С 5 до 8 утра дальность изучения больше на 4 м."},
	"dusk":{"track":"nature","name":"Вечерний дозор","type":"key","cap":1,"routes":[["caution"],["dawn","banks"]],"effect":"С 18 до 21 часа дальность изучения больше на 4 м."},
	"scars":{"track":"nature","name":"Шрамы","type":"passive","cap":1,"routes":[["study"]],"effect":"Изучайте элитных зверей на 5 м дальше."},
	"burrows":{"track":"nature","name":"Тихая тропа","type":"passive","cap":1,"routes":[["birdsong"]],"effect":"Кролик позволяет подойти на метр ближе."},
	"bough":{"track":"nature","name":"Ветви","type":"passive","cap":1,"routes":[["plume"],["recognise"]],"effect":"Олень подпускает ещё на 0,8 м ближе."},
	"oldstone":{"track":"nature","name":"Гул камней","type":"key","cap":1,"routes":[["recognise"],["bough","burrows"]],"effect":"Изучать подземных существ можно на 3 м дальше."},
	"cork":{"track":"adventure","name":"Пробка","type":"passive","cap":1,"routes":[["wind"]],"effect":"Фляга восполняет ещё 20 воды."},
	"linen":{"track":"adventure","name":"Компресс","type":"passive","cap":1,"routes":[["stride"]],"effect":"Перевязка даёт ещё 7 ОЗ."},
	"tread":{"track":"adventure","name":"Босой шаг","type":"passive","cap":1,"routes":[["spring"],["camping"]],"effect":"Босиком восстановление стоя +1,5 энергии/с."},
	"brink":{"track":"adventure","name":"На пределе","type":"key","cap":1,"routes":[["camping"],["tread","linen"]],"effect":"Второе дыхание ниже 20 энергии восстанавливает ещё 16."},
	"restitch":{"track":"adventure","name":"Вторая петля","type":"passive","cap":1,"routes":[["olympus"]],"effect":"Перевязка требует на 3 энергии меньше."},
	"bivouac":{"track":"adventure","name":"Бивак","type":"passive","cap":1,"routes":[["forage"]],"effect":"Под землёй отдых стоя даёт ещё 2 энергии/с."},
	"knots":{"track":"adventure","name":"Узел спасателя","type":"passive","cap":1,"routes":[["breathe"],["scout"]],"effect":"На перевязку при ОЗ ниже 30 нужно на 4 с меньше ожидания."},
	"ascent":{"track":"adventure","name":"Подъём","type":"key","cap":1,"routes":[["scout"],["knots","bivouac"]],"effect":"Второе дыхание снимает 8 усталости."},
	"kindling":{"track":"gather","name":"Хворост","type":"passive","cap":1,"routes":[["pack"]],"effect":"При валке небольшого дерева найдите ещё 1 древесину."},
	"seam":{"track":"gather","name":"Жила","type":"passive","cap":1,"routes":[["stroke"]],"effect":"У крупных медных жил +1 руда."},
	"shale":{"track":"gather","name":"Сланец","type":"passive","cap":1,"routes":[["timber"],["streak"]],"effect":"К малым камням при работе киркой +1 камень."},
	"sapwood":{"track":"gather","name":"Заболонь","type":"key","cap":1,"routes":[["streak"],["shale","seam"]],"effect":"С ясеня можно собрать смолу."},
	"vein":{"track":"gather","name":"Вкрапление","type":"passive","cap":1,"routes":[["splitter"]],"effect":"Залежи железа дают ещё камень."},
	"wedges":{"track":"gather","name":"Лучина","type":"passive","cap":1,"routes":[["geode"]],"effect":"К крупному дереву +1 волокно."},
	"coldrock":{"track":"gather","name":"Горный воздух","type":"passive","cap":1,"routes":[["bark"],["wedge"]],"effect":"Ночью добыча руды и камня требует на 20% меньше энергии."},
	"logger":{"track":"gather","name":"Вальщик","type":"key","cap":1,"routes":[["wedge"],["coldrock","wedges"]],"effect":"Если вы сыты, рубка требует на четверть меньше энергии."},
	"brush":{"track":"process","name":"Очёс","type":"passive","cap":1,"routes":[["carve"]],"effect":"При съёме лисьей шкуры остаётся волокно."},
	"lard":{"track":"process","name":"Шпик","type":"passive","cap":1,"routes":[["quickcut"]],"effect":"При разделке мяса кабана +1 жир."},
	"awl":{"track":"process","name":"Шило","type":"passive","cap":1,"routes":[["sinew"],["anatomy"]],"effect":"При аккуратном первом снятии шкуры сохраняется костяная заготовка."},
	"hound":{"track":"process","name":"Клык","type":"key","cap":1,"routes":[["anatomy"],["awl","lard"]],"effect":"С волка ещё клык при разделке мяса."},
	"hare":{"track":"process","name":"Подпушь","type":"passive","cap":1,"routes":[["pelt"]],"effect":"Если кроличья шкура снята первой, +1 шкура."},
	"antler":{"track":"process","name":"Развилка","type":"passive","cap":1,"routes":[["marrow"]],"effect":"При отделении мяса оленя сохраняется второй рог."},
	"fillet":{"track":"process","name":"Филе","type":"passive","cap":1,"routes":[["paring"],["tallow"]],"effect":"Если отделить мясо первым у мелкого зверя, +1 порция."},
	"sole":{"track":"process","name":"Мездра","type":"key","cap":1,"routes":[["tallow"],["fillet","antler"]],"effect":"При снятии шкуры с кабана извлечь ещё сухожилие."},
	"lintel":{"track":"builder","name":"Наличник","type":"passive","cap":1,"routes":[["scaffold"]],"effect":"Дверь требует на 1 дерево меньше."},
	"rack":{"track":"builder","name":"Полки","type":"passive","cap":1,"routes":[["mason"]],"effect":"Сундук требует на 1 дерево меньше."},
	"lath":{"track":"builder","name":"Обрешётка","type":"passive","cap":1,"routes":[["survey"],["stud"]],"effect":"Крыша требует на 1 дерево меньше."},
	"stove":{"track":"builder","name":"Малая печь","type":"key","cap":1,"routes":[["stud"],["lath","rack"]],"effect":"Экономия 1 камня на печи."},
	"joints":{"track":"builder","name":"Шип и паз","type":"passive","cap":1,"routes":[["crane"]],"effect":"Верстак требует на 1 дерево меньше."},
	"walling":{"track":"builder","name":"Частокол","type":"passive","cap":1,"routes":[["beam"]],"effect":"Забор требует на 1 дерево меньше."},
	"glass":{"track":"builder","name":"Подставка","type":"passive","cap":1,"routes":[["hearth"],["yard"]],"effect":"Лаборатория требует на 1 камень меньше."},
	"screw":{"track":"builder","name":"Винтовая пара","type":"key","cap":1,"routes":[["yard"],["glass","walling"]],"effect":"Экономия 1 доски на прессе."},
	"bales":{"track":"merchant","name":"Опт","type":"passive","cap":1,"routes":[["bargain"]],"effect":"Сумки при покупке дешевле на монету."},
	"ironprice":{"track":"merchant","name":"Приёмка","type":"passive","cap":1,"routes":[["fresh"]],"effect":"За стальные изделия платят ещё 6 монет."},
	"apothecary":{"track":"merchant","name":"Аптека","type":"passive","cap":1,"routes":[["ore_trade"],["harvest_fair"]],"effect":"За отборные эликсиры платят ещё 3 монеты."},
	"wholesale":{"track":"merchant","name":"Подряд","type":"key","cap":1,"routes":[["harvest_fair"],["apothecary","ironprice"]],"effect":"При покупке металлической брони цена ниже на 4 монеты."},
	"stickers":{"track":"merchant","name":"Образцы","type":"passive","cap":1,"routes":[["foundry"]],"effect":"Покупка эликсиров дешевле на 2 монеты."},
	"carter":{"track":"merchant","name":"Подвоз","type":"passive","cap":1,"routes":[["furrier"]],"effect":"Покупка досок и рукоятей дешевле на монету."},
	"firstaid":{"track":"merchant","name":"Полевая сумка","type":"passive","cap":1,"routes":[["account"],["auction"]],"effect":"При покупке повязок экономия 1 монеты."},
	"relics":{"track":"merchant","name":"Реликвии","type":"key","cap":1,"routes":[["auction"],["firstaid","carter"]],"effect":"За оружие трёх дальних залов платят ещё 12 монет."},
	"roots":{"track":"farmer","name":"Корнеплоды","type":"passive","cap":1,"routes":[["soil"]],"effect":"При поливе выше 40% соберите ещё одну редьку."},
	"dew":{"track":"farmer","name":"Роса","type":"passive","cap":1,"routes":[["mulch"]],"effect":"Ночью расход воды вдвое меньше."},
	"grain":{"track":"farmer","name":"Полный колос","type":"passive","cap":1,"routes":[["irrigate"],["seeds"]],"effect":"За пшеницу с лучшей почвы ещё 2 семени."},
	"canopy":{"track":"farmer","name":"Тень","type":"key","cap":1,"routes":[["seeds"],["grain","dew"]],"effect":"Ягоды не теряют скорость роста от нехватки света."},
	"soilbed":{"track":"farmer","name":"Гряды","type":"passive","cap":1,"routes":[["furrow"]],"effect":"Тощая почва получает один класс плодородия."},
	"coast":{"track":"farmer","name":"Лиман","type":"passive","cap":1,"routes":[["sprout"]],"effect":"У берега расход воды вдвое меньше."},
	"winter":{"track":"farmer","name":"Спящий корень","type":"passive","cap":1,"routes":[["sickle"],["berries"]],"effect":"Новая грядка получает запас воды до 90%."},
	"perennial":{"track":"farmer","name":"Многолетники","type":"key","cap":1,"routes":[["berries"],["winter","coast"]],"effect":"После сбора ягод остаток воды не опускается ниже 60%."},
	"castline":{"track":"angler","name":"Мах","type":"passive","cap":1,"routes":[["line"]],"effect":"Дальность заброса больше на 0,8 м."},
	"spoon":{"track":"angler","name":"Лепесток","type":"passive","cap":1,"routes":[["twitch"]],"effect":"Для проводки достаточно рывков от 0,22 с."},
	"surge":{"track":"angler","name":"Фрикцион","type":"passive","cap":1,"routes":[["release"],["strike_time"]],"effect":"Рывки форели тянут леску слабее на треть."},
	"gill":{"track":"angler","name":"Реверс","type":"key","cap":1,"routes":[["strike_time"],["surge","spoon"]],"effect":"Правильная работа против кефали быстрее выводит её из укрытия."},
	"floorline":{"track":"angler","name":"Донка","type":"passive","cap":1,"routes":[["baitsave"]],"effect":"Длинная пауза на глубине срабатывает на 0,2 с быстрее."},
	"silk":{"track":"angler","name":"Шёлк","type":"passive","cap":1,"routes":[["slack"]],"effect":"За пределами верной зоны теряется вдвое меньше прогресса."},
	"longfight":{"track":"angler","name":"Выдержка","type":"passive","cap":1,"routes":[["current"],["night_line"]],"effect":"На вываживание лунника даётся ещё 5 с."},
	"beacon":{"track":"angler","name":"Сигнал","type":"key","cap":1,"routes":[["night_line"],["longfight","silk"]],"effect":"Погоня за блесной заметна после трети ожидания."},
	"banked":{"track":"smith","name":"Угли","type":"passive","cap":1,"routes":[["temper"]],"effect":"Удвоено время остывания при ковке."},
	"crucible":{"track":"smith","name":"Тигель","type":"passive","cap":1,"routes":[["jig"]],"effect":"На плавке нагрев останавливается на целевой температуре."},
	"evenheat":{"track":"smith","name":"Отпуск","type":"passive","cap":1,"routes":[["flux"],["hammer"]],"effect":"Повторный нагрев без затрат энергии."},
	"apron":{"track":"smith","name":"Фартук","type":"key","cap":1,"routes":[["hammer"],["evenheat","crucible"]],"effect":"При работе с бронёй снижена на треть потеря качества формы."},
	"anvil":{"track":"smith","name":"Край наковальни","type":"passive","cap":1,"routes":[["tongs"]],"effect":"Сильные удары требуют на четверть меньше энергии."},
	"mandrel":{"track":"smith","name":"Оправка","type":"passive","cap":1,"routes":[["harden"]],"effect":"Вдвое проще исправить дефект по затратам энергии."},
	"pattern":{"track":"smith","name":"Профиль","type":"passive","cap":1,"routes":[["draft"],["salvage"]],"effect":"У клинков снижена на четверть потеря качества формы."},
	"ladle":{"track":"smith","name":"Ковш","type":"key","cap":1,"routes":[["salvage"],["pattern","mandrel"]],"effect":"Партия слитков сохраняет выход от 60% качества."},
	"vise":{"track":"engineer","name":"Тиски","type":"passive","cap":1,"routes":[["joinery"]],"effect":"Вдвое меньше усилие на установку упора."},
	"bladeguide":{"track":"engineer","name":"Направляющая","type":"passive","cap":1,"routes":[["fixture"]],"effect":"При пилении меньше затраты энергии на треть."},
	"glueline":{"track":"engineer","name":"Проклейка","type":"passive","cap":1,"routes":[["fiberwork"],["truing"]],"effect":"При распиле досок с клеем нет потери выхода."},
	"stitcher":{"track":"engineer","name":"Намётка","type":"key","cap":1,"routes":[["truing"],["glueline","bladeguide"]],"effect":"Ошибка крепления на коже снижает оценку вполовину меньше."},
	"bending":{"track":"engineer","name":"Гнутьё","type":"passive","cap":1,"routes":[["axle"]],"effect":"При выточке рукоятей усилие снижено вдвое."},
	"lathe":{"track":"engineer","name":"Точение","type":"passive","cap":1,"routes":[["dowel"]],"effect":"У рукоятей сохраняется выход от 58% качества."},
	"warp":{"track":"engineer","name":"Нить","type":"passive","cap":1,"routes":[["sawyer"],["brace"]],"effect":"Возврат обрезков ткани от 81% качества."},
	"mortise":{"track":"engineer","name":"Врезка","type":"key","cap":1,"routes":[["brace"],["warp","lathe"]],"effect":"Брак сборки при соединении дерева стоит не более половины оценки."},
	"porridge":{"track":"cook","name":"Навар","type":"passive","cap":1,"routes":[["simmer"]],"effect":"Похлёбка даёт ещё 8 воды."},
	"sorbet":{"track":"cook","name":"Ягодный лёд","type":"passive","cap":1,"routes":[["stock"]],"effect":"Ягоды снижают перегрев на 9 пунктов."},
	"salt":{"track":"cook","name":"Рассол","type":"passive","cap":1,"routes":[["snack"],["fish_broth"]],"effect":"Рыбный ужин снимает ещё 7 усталости."},
	"ember":{"track":"cook","name":"Угли костра","type":"key","cap":1,"routes":[["fish_broth"],["salt","sorbet"]],"effect":"Ошибочная последовательность варки сохраняет не менее 90% оценки этапа."},
	"bouillon":{"track":"cook","name":"Горячее","type":"passive","cap":1,"routes":[["ration"]],"effect":"Похлёбка уменьшает переохлаждение на 12 пунктов."},
	"potluck":{"track":"cook","name":"Общий котёл","type":"passive","cap":1,"routes":[["stewpot"]],"effect":"От 60% качества при готовке сохраняется вся партия."},
	"pickle":{"track":"cook","name":"Закуска","type":"passive","cap":1,"routes":[["tea"],["carbs"]],"effect":"После редьки +8 энергии."},
	"smoke":{"track":"cook","name":"Копчение","type":"key","cap":1,"routes":[["carbs"],["pickle","potluck"]],"effect":"Рыбный ужин даёт ещё один сытный сбор."},
	"clarify":{"track":"alchemist","name":"Светлый осадок","type":"passive","cap":2,"routes":[],"effect":"+1 чистота при отжиме"},
	"decant":{"track":"alchemist","name":"Мерная колба","type":"passive","cap":1,"routes":[],"effect":"+1 флакон при чистоте от 95%"},
	"macerate":{"track":"alchemist","name":"Зеркальная проба","type":"passive","cap":2,"routes":[["clarify"]],"effect":"+1 бесплатная коррекция"},
	"essence":{"track":"alchemist","name":"Концентрат","type":"passive","cap":2,"routes":[["decant"]],"effect":"Для густого состава требуется на 5 единиц качества из 100 меньше."},
	"conserve":{"track":"alchemist","name":"Капельница","type":"passive","cap":3,"routes":[["macerate"]],"effect":"−15% усилие в лаборатории"},
	"distill":{"track":"alchemist","name":"Перегонка","type":"passive","cap":3,"routes":[["essence"]],"effect":"−2 с между дозами"},
	"catalyst":{"track":"alchemist","name":"Долгая выдержка","type":"passive","cap":3,"routes":[["conserve"]],"effect":"+10% длительность принятой дозы"},
	"bloom":{"track":"alchemist","name":"Полное цветение","type":"passive","cap":2,"routes":[["distill"]],"effect":"+1 чистота с растениями"},
	"water":{"track":"alchemist","name":"Водная школа","type":"passive","cap":2,"routes":[["catalyst"],["bloom"]],"effect":"+1 чистота водных компонентов"},
	"oiling":{"track":"alchemist","name":"Холодное масло","type":"passive","cap":3,"routes":[["bloom"]],"effect":"+10 с действия масла"},
	"quicksilver":{"track":"alchemist","name":"Второе дыхание Прилива","type":"passive","cap":3,"routes":[["water"]],"effect":"+5 энергии при приёме Прилива"},
	"sparks":{"track":"alchemist","name":"Горячее сердце","type":"passive","cap":2,"routes":[["oiling"]],"effect":"+1 сила Светоча"},
	"cask":{"track":"alchemist","name":"Резерв","type":"key","cap":1,"routes":[["quicksilver"]],"effect":"Без штрафа за неверное крепление шва"},
	"herb":{"track":"alchemist","name":"Горькая трава","type":"key","cap":1,"routes":[["sparks"]],"effect":"Слёзы луны лечат ещё на 6 ОЗ"},
	"reserve":{"track":"alchemist","name":"Укрытый жар","type":"key","cap":1,"routes":[["cask"]],"effect":"Светоч при приёме снимает 10 холода"},
	"moonrise":{"track":"alchemist","name":"Восход","type":"key","cap":1,"routes":[["herb"]],"effect":"Прилив при приёме снимает 5 усталости"},

}
static var TREE:Dictionary=combined()

static func combined()->Dictionary:
	var map:=CORE.duplicate()
	for entries:Dictionary in [preload("res://modules/game/home_schools.gd").NODES,
			preload("res://modules/game/trade_schools.gd").NODES,preload("res://modules/game/field_schools.gd").NODES,
			preload("res://modules/game/hunt_schools.gd").NODES]:
		for id:String in entries:
			assert(not map.has(id),id)
			map[id]=entries[id]
	return map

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

# Fresh characters pay a one-off apprenticeship at the start of each path.
# Schema 1–3 characters retain every level, including partially paid levels.
var apprenticeship:=true
func study(track:String)->int:
	if not apprenticeship:return 0
	return {"":70,"angler":140,"adventure":70,"gather":60,"merchant":10,"builder":15,
		"nature":30,"hunt":40,"smith":24,"alchemist":18,"farmer":15}.get(track,25)

func level(track: String="") -> int:
	return Pace.level(maxi(0,(int(tracks[track]) if track else experience>>1)-study(track)),origins.get(track,0))

func threshold(rank: int, track: String="") -> int:
	return (1 if track else 2)*(Pace.threshold(rank,origins.get(track,0))+(study(track) if rank else 0))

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

const BASE_OBSERVATION_M := 4.0
const WATCH_M := 3.0

func observation_radius(a: RefCounted, clock: float, field_bonus: float) -> float:
	return BASE_OBSERVATION_M+observation(a,clock)+field_bonus

func range_bonus(extra: int=0) -> float:
	return WATCH_M*rank("watch")+2.0*bonus("sense",extra)

func observation(a: RefCounted, clock: float) -> float:
	var bonus_m := range_bonus()
	if clock<0.23 or clock>0.79:
		bonus_m += 2*rank("night_eye")
	if a.bird:
		bonus_m += 3*rank("plume")
	if a.variant in ["regional","albino"]:
		bonus_m += 2*rank("recognise")
	if a.kind in ["wolf","fox","boar"]:bonus_m+=3*rank("den")
	if a.fish:bonus_m+=4*rank("banks")
	if a.elite:bonus_m+=5*rank("scars")
	if a.instance:bonus_m+=3*rank("oldstone")
	if clock*24>=5 and clock*24<8:bonus_m+=4*rank("dawn")
	if clock*24>=18 and clock*24<21:bonus_m+=4*rank("dusk")
	return bonus_m

func dodge_discount(extra: int=0) -> float:
	return stat("agility",extra)*0.35

func preview(key: String, extra: int) -> String:
	return _stat_text(key,extra).replace(".",",").trim_suffix(",")

func _stat_text(key:String,extra:int)->String:
	var amount := bonus(key,extra)
	match key:
		"agility": return "−%.2f%% · уклон −%.2f с"%[-amount,dodge_discount(extra)]
		"strength": return "%.2f кг · труд −%.1f%%"%[capacity(preload("res://modules/game/cargo.gd").BASE_LIMIT,extra)*0.001,stat(key,extra)*25]
		"endurance": return "%d энергии · +%.1f/с"%[max_energy(extra),amount]
		"vitality": return "%d ОЗ · +%.1f ОЗ"%[max_hp(extra),amount]
		"aim": return "+%.1f из 100 · +%.1f пкс"%[amount,stat(key,extra)*16]
		"mind": return "+%.1f%% · +%.1f пкс"%[amount,stat(key,extra)*12]
		"sense": return "+%.2f м · изучение +%.2f м"%[amount,range_bonus(extra)]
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
	return {"schema":4 if apprenticeship else 3,"origins":origins,"xp":experience,"tracks":tracks,"stats":spent,"talents":ranks,"standing":standing,"cooldown":cooldown}

func restore(data: Variant) -> bool:
	if not data is Dictionary or (data.get("schema")!=1 and data.get("schema")!=2 and data.get("schema")!=3 and data.get("schema")!=4) or not data.has_all(["xp","tracks","stats","talents","standing","cooldown"]):
		return false
	if not data.cooldown is float or data.cooldown<0 or data.cooldown>90 or not is_finite(data.cooldown):
		return false
	apprenticeship=data.schema==4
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
	if data.schema>=2:
		anchor = data.get("origins")
		if not anchor is Dictionary or anchor.size()>tracks.size()+1 or (apprenticeship and anchor):return false
	for id: String in tracks:
		if not Pace.migrate(origins,id,tracks[id],anchor,data.schema==2):return false
	if not Pace.migrate(origins,"",experience>>1,anchor,data.schema==2):return false
	for key: String in ranks:
		if not routes_met(TREE[key]) or available(TREE[key].track)<0:
			return false
	return available()>=0 and data.xp==experience
