extends RefCounted

# Strike time includes wind-up. Stamina cost and mass also affect defensive play.
const LIFE := {"club":28,"dagger":44,"sword":60,"spear":42,"battleaxe":52,"maul":56,"bow":44,"shield":64}
const WEAPONS := {
	"fists":{"name":"Кулаки","period":0.69,"reach":1.16,"damage":1,"type":2,"material":"руки","tier":0,"cost":15,"kg":0.0,"style":"Ближний бой. Короткий удар. Против крупного зверя следите за замахом.","materials":{}},
	"club":{"name":"Дубина","period":0.95,"reach":1.85,"damage":5,"type":2,"material":"дерево","tier":1,"cost":10,"kg":1.2,"style":"Простой взмах. После блока усиливает урон.","materials":{"wood":1}},
	"dagger":{"name":"Нож для снятия шкуры","period":0.48,"reach":1.42,"damage":4,"type":1,"material":"железо","tier":1,"cost":8,"kg":0.4,"style":"Для разделки и быстрого выпада. Контратака сильнее.","materials":{"wood":2,"ingot":1}},
	"sword":{"name":"Меч","period":0.84,"reach":2.05,"damage":9,"type":0,"material":"железо","tier":2,"cost":14,"kg":1.5,"style":"Рубящий удар. Дольше парирует.","materials":{"wood":2,"ingot":2}},
	"spear":{"name":"Копьё","period":1.1,"reach":3.4,"damage":8,"type":1,"material":"железо","tier":2,"cost":17,"kg":1.8,"style":"Длинный выпад. Держите дистанцию.","materials":{"wood":3,"ingot":1}},
	"battleaxe":{"name":"Секира","period":1.32,"reach":2.15,"damage":14,"type":0,"material":"железо","tier":3,"cost":21,"kg":2.7,"style":"Тяжёлый замах. Усиленный ответ после защиты.","materials":{"wood":3,"ingot":2}},
	"maul":{"name":"Боевой молот","period":1.62,"reach":1.92,"damage":17,"type":2,"material":"железо","tier":3,"cost":28,"kg":3.6,"style":"Мощный медленный удар. Следите за замахом врага.","materials":{"wood":2,"ingot":2}},
	"bow":{"name":"Лук","period":1.46,"reach":8.5,"damage":7,"type":1,"material":"дерево","tier":2,"cost":18,"kg":0.9,"style":"Выстрел с места. Нужна прямая видимость.","materials":{"wood":2,"fiber":1}},
	"shield":{"name":"Щит","period":1.18,"reach":1.52,"damage":4,"type":2,"material":"дерево","tier":1,"cost":11,"kg":2.1,"style":"Удар кромкой. Блок гасит одиночный удар.","materials":{"wood":2,"fiber":1}}
}

static func describe(id: String) -> String:
	var w: Dictionary = WEAPONS[id]
	return "Ур. %d · %s · %s %d ·  %.2f м  ·  %.2f с\n%d сил  ·  %.1f кг\n%s"%[w.tier,w.material,["Руб.","Кол.","Дроб."][w.type],w.damage,w.reach,w.period,w.cost,w.kg,w.style]
