extends RefCounted

# Strike time includes wind-up. Stamina cost and mass also affect defensive play.
const LIFE := {"barbed_bow":29,"rim_shield":78,"oak_battleaxe":27,"iron_battleaxe":44,"iron_maul":48,"nameless_sword":69,"fault_warpick":59,"echo_shield":72,
	"club":28,"dagger":44,"sword":60,"spear":42,"battleaxe":52,"maul":56,"bow":44,"shield":64,
	"copper_sword":38,"steel_sword":93,"copper_spear":31,"steel_spear":74,"stone_maul":27,"steel_maul":85,"copper_warpick":35,"warpick":57,"steel_warpick":79,"bone_dirk":29,"dirk":48,"steel_dirk":68,"copper_sabre":34,"sabre":54,"steel_sabre":73,"longbow":69,"tower":96,"tide_sabre":47,"roost_spear":53,"amber_maul":82}
const HEIRLOOMS := ["fault_warpick","echo_shield"]
const RELICS := HEIRLOOMS+["amber_maul","tide_sabre","roost_spear"]
const WEAPONS := {
	"barbed_bow":{"name":"Сучковый лук","period":1.17,"reach":6.65,"damage":5,"type":1,"material":"дерево","tier":1,"cost":13,"kg":0.72,"style":"Лёгкий короткий лук. Не годится для дальних засад.","materials":{"wood":1,"fiber":1}},
	"rim_shield":{"name":"Круглый щит","period":1.08,"reach":1.63,"damage":5,"type":2,"material":"медь","tier":2,"cost":13,"kg":2.52,"style":"Быстрый ответ кромкой. Блок расходует энергию всё время удержания.","materials":{"board":1,"copper_ring":2,"hide":1}},
	"oak_battleaxe":{"name":"Дубовый секач","period":1.16,"reach":1.83,"damage":9,"type":0,"material":"камень","tier":1,"cost":17,"kg":2.32,"style":"Сколотая кромка в расщепе. Слабее против панцирей.","materials":{"stone":2,"wood":2,"fiber":1}},
	"iron_battleaxe":{"name":"Бортовой топор","period":1.19,"reach":1.98,"damage":12,"type":0,"material":"железо","tier":2,"cost":20,"kg":2.6,"style":"Широкая кромка. Сбивает лёгкий замах при полном попадании.","materials":{"ingot":2,"handle":1}},
	"iron_maul":{"name":"Кувалда дорожника","period":1.4,"reach":1.75,"damage":14,"type":2,"material":"железо","tier":2,"cost":24,"kg":3.05,"style":"Короткая рукоять. Можно развернуться в тесном проходе.","materials":{"ingot":2,"handle":1,"fiber":1}},
	"nameless_sword":{"name":"Клятва без имени","period":0.93,"reach":2.03,"damage":10,"type":0,"material":"чистая сталь","tier":3,"cost":16,"kg":1.59,"style":"Контрудар обходит до 36 из 100 единиц брони. Долгий возврат в стойку.","materials":{"fine_iron":2,"steel":1,"white_hide":1,"moonstone":1,"handle":1}},
	"fault_warpick":{"name":"След проходчика","period":1.35,"reach":1.86,"damage":12,"type":2,"material":"звёздная сталь","tier":3,"cost":22,"kg":2.47,"style":"Найден в выработках. При срыве замаха противника возвращает 8 энергии.","materials":{}},
	"echo_shield":{"name":"Зеркало памяти","period":1.39,"reach":1.36,"damage":5,"type":2,"material":"звонкая бронза","tier":3,"cost":15,"kg":2.76,"style":"Щит хранителя. При парировании отражает 6 урона в следующий ответ этим щитом.","materials":{}},
	"fists":{"name":"Кулаки","period":0.69,"reach":1.16,"damage":1,"type":2,"material":"руки","tier":0,"cost":15,"kg":0.0,"style":"Ближний бой. Короткий удар. Против крупного зверя следите за замахом.","materials":{}},
	"club":{"name":"Дубина","period":0.95,"reach":1.85,"damage":5,"type":2,"material":"дерево","tier":1,"cost":10,"kg":1.2,"style":"Простой взмах. После блока усиливает урон.","materials":{"wood":1}},
	"dagger":{"name":"Нож для снятия шкуры","period":0.48,"reach":1.42,"damage":4,"type":1,"material":"железо","tier":1,"cost":8,"kg":0.4,"style":"Для разделки и быстрого выпада. Контратака сильнее.","materials":{"wood":2,"ingot":1}},
	"sword":{"name":"Меч","period":0.84,"reach":2.05,"damage":9,"type":0,"material":"железо","tier":2,"cost":14,"kg":1.5,"style":"Рубящий удар. Дольше парирует.","materials":{"wood":2,"ingot":2}},
	"spear":{"name":"Копьё","period":1.1,"reach":3.4,"damage":8,"type":1,"material":"железо","tier":2,"cost":17,"kg":1.8,"style":"Длинный выпад. Держите дистанцию.","materials":{"wood":3,"ingot":1}},
	"battleaxe":{"name":"Секира","period":1.32,"reach":2.15,"damage":14,"type":0,"material":"железо","tier":3,"cost":21,"kg":2.7,"style":"Тяжёлый замах. Усиленный ответ после защиты.","materials":{"wood":3,"ingot":2}},
	"maul":{"name":"Боевой молот","period":1.62,"reach":1.92,"damage":17,"type":2,"material":"железо","tier":3,"cost":28,"kg":3.6,"style":"Мощный медленный удар. Следите за замахом врага.","materials":{"wood":2,"ingot":2}},
	"bow":{"name":"Лук","period":1.46,"reach":8.5,"damage":7,"type":1,"material":"дерево","tier":2,"cost":18,"kg":0.9,"style":"Выстрел с места. Нужна прямая видимость.","materials":{"wood":2,"fiber":1}},
	"shield":{"name":"Щит","period":1.18,"reach":1.52,"damage":4,"type":2,"material":"дерево","tier":1,"cost":11,"kg":2.1,"style":"Удар кромкой. Блок гасит одиночный удар.","materials":{"wood":2,"fiber":1}},
	"copper_sword":{"name":"Медный тесак","period":0.78,"reach":1.81,"damage":6,"type":0,"material":"медь","tier":1,"cost":12,"kg":1.28,"style":"Короткое лезвие. Держитесь внутри выпада.","materials":{"copper":1,"wood":1}},
	"steel_sword":{"name":"Судейский меч","period":0.89,"reach":2.24,"damage":11,"type":0,"material":"сталь","tier":3,"cost":16,"kg":1.68,"style":"Удлинённая гарда. Надёжен в защите.","materials":{"steel":2,"heartwood":1,"hide":1}},
	"copper_spear":{"name":"Копьё дозорного","period":1.03,"reach":2.69,"damage":6,"type":1,"material":"медь","tier":1,"cost":15,"kg":1.41,"style":"Короткое древко. Не подпускайте цель.","materials":{"copper":1,"wood":2}},
	"steel_spear":{"name":"Пика ополчения","period":1.28,"reach":3.54,"damage":10,"type":1,"material":"сталь","tier":3,"cost":21,"kg":2.22,"style":"Длинная пика. Долгое восстановление.","materials":{"steel":2,"ash_haft":2,"sinew":1}},
	"stone_maul":{"name":"Каменный молот","period":1.48,"reach":1.74,"damage":11,"type":2,"material":"камень","tier":1,"cost":23,"kg":3.21,"style":"Тяжёлый удар с короткого замаха.","materials":{"stone":2,"wood":2,"fiber":1}},
	"steel_maul":{"name":"Осадный молот","period":1.82,"reach":2.1,"damage":19,"type":2,"material":"сталь","tier":4,"cost":32,"kg":4.03,"style":"Против жёстких панцирей. Долго поднимать.","materials":{"steel":3,"ash_haft":1,"heartwood":1}},
	"copper_warpick":{"name":"Клевец стражи","period":1.06,"reach":1.63,"damage":8,"type":2,"material":"медь","tier":1,"cost":16,"kg":1.94,"style":"Пробой за счёт узкого бойка. Бой вплотную.","materials":{"copper":1,"wood":2}},
	"warpick":{"name":"Вороний клюв","period":1.12,"reach":1.78,"damage":11,"type":2,"material":"железо","tier":2,"cost":18,"kg":2.11,"style":"Узкий боёк против брони. Малая дистанция.","materials":{"ingot":2,"handle":1}},
	"steel_warpick":{"name":"Клевец горца","period":1.21,"reach":1.84,"damage":13,"type":2,"material":"сталь","tier":3,"cost":20,"kg":2.23,"style":"Тяжёлый боёк против брони. Берегите энергию.","materials":{"steel":2,"heartwood":1,"copper_ring":1}},
	"bone_dirk":{"name":"Костяной кортик","period":0.45,"reach":1.26,"damage":4,"type":1,"material":"кость","tier":1,"cost":7,"kg":0.32,"style":"Быстрые уколы в упор. Для боя, без разделки.","materials":{"bone":1,"fiber":1}},
	"dirk":{"name":"Боевой кинжал","period":0.54,"reach":1.44,"damage":6,"type":1,"material":"железо","tier":2,"cost":9,"kg":0.54,"style":"Короткие серии уколов. Для боя, без разделки.","materials":{"ingot":1,"handle":1}},
	"steel_dirk":{"name":"Зуб прилива","period":0.52,"reach":1.52,"damage":7,"type":1,"material":"сталь","tier":3,"cost":10,"kg":0.62,"style":"Короткий ответный укол. Для боя, без разделки.","materials":{"steel":1,"heartwood":1,"fang":1}},
	"copper_sabre":{"name":"Абордажная сабля","period":0.7,"reach":1.76,"damage":6,"type":0,"material":"медь","tier":1,"cost":11,"kg":1.08,"style":"Лёгкая дуга. Слаба против брони.","materials":{"copper":1,"handle":1}},
	"sabre":{"name":"Сабля лоцмана","period":0.74,"reach":1.94,"damage":8,"type":0,"material":"железо","tier":2,"cost":12,"kg":1.22,"style":"Для уклонений и быстрых серий.","materials":{"ingot":2,"hide":1,"handle":1}},
	"steel_sabre":{"name":"Тростниковая сабля","period":0.72,"reach":2.02,"damage":9,"type":0,"material":"сталь","tier":3,"cost":13,"kg":1.29,"style":"Для быстрых связок. Слаба против пластин.","materials":{"steel":2,"heartwood":1,"moonstone":1}},
	"longbow":{"name":"Лук из ясеня","period":1.88,"reach":10.6,"damage":10,"type":1,"material":"ясень","tier":3,"cost":24,"kg":1.26,"style":"Мощный натяг с места. Нужна прямая видимость.","materials":{"ash":3,"sinew":2,"heartwood":1}},
	"tower":{"name":"Башенный щит","period":1.51,"reach":1.46,"damage":7,"type":2,"material":"железо","tier":3,"cost":16,"kg":3.61,"style":"Прочная окантовка. Тяжело уклоняться.","materials":{"board":2,"ingot":2,"hide":1}},
	"tide_sabre":{"name":"Сабля «Бурун»","period":0.6,"reach":1.91,"damage":8,"type":0,"material":"приливная сталь","tier":2,"cost":11,"kg":1.03,"style":"Лёгкая, хрупкая. Контрударом сбрасывает перезарядку уклонения.","materials":{}},
	"roost_spear":{"name":"Перо пустельги","period":0.96,"reach":2.84,"damage":8,"type":1,"material":"крылатый ясень","tier":2,"cost":14,"kg":1.26,"style":"Короткое древко. При попадании с 2,4 м уклонение готово на 0,44 с раньше.","materials":{}},
	"amber_maul":{"name":"Тягучий янтарь","period":1.99,"reach":2.02,"damage":20,"type":2,"material":"застывшая смола","tier":3,"cost":33,"kg":4.14,"style":"При срыве замаха враг вязнет ещё на полсекунды. Очень тяжёлый.","materials":{}},
}

static func family(id: String) -> String:
	if id=="longbow":return "bow"
	if id=="tower":return "shield"
	return id.get_slice("_",id.get_slice_count("_")-1)

static func describe(id: String) -> String:
	var w: Dictionary = WEAPONS[id]
	var base:="Ур. %d · %s · %s %d ·  "%[w.tier,w.material,["Руб.","Кол.","Дроб."][w.type],w.damage]
	return base+("%.2f м  ·  %.2f с\nБаза %d энергии  ·  %.1f кг"%[w.reach,w.period,w.cost,w.kg]).replace(".",",")+"\n"+w.style
