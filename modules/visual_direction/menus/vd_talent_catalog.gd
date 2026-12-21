class_name VDTalentCatalog
extends RefCounted
## Demo talent catalog for the talent-tree prototype (TASK-ART-009D), in the data shape of
## Codex's TASK-013 design (docs/ARCHITECTURE.md of codex/grand-rpg-design-013):
##   talent: {schema, id, revision, track, topic, tags, title_key, title, icon_id,
##            ranks: [{cost, requires: {all: [{talent, rank}], any: [...]}, effects: [...]}]}
##   layout: {schema, track, revision, positions: {id: [x, y]}, topics: [{id, title, color}]}
## IDs are permanent strings (<track>.<topic>.<n>); positions live in the separate layout (a new
## layout revision never changes ids); requirements only point to talents created earlier, so
## the graph is acyclic by construction (validate() checks it anyway); every track has an
## explicit root (<track>.root, learned at start).
##
## These are VISUAL DEMO talents (names and effects are placeholders, 40-110 per track): the
## real progression system and its talents belong to Codex. synthetic(n) builds a clearly
## labelled large graph (thousands of nodes) for performance checks only.

const SCHEMA := 1

## Fifteen directions (12 from TASK-ART-009 + naturalist, hunter, butchering), each with its own structure (layout kind) so the trees read differently.
const TRACKS := [
	{"id": "adventurer", "title": "Искатель приключений", "color": "e0605a", "icon": "skill_combat", "layout": "radial",
		"topics": [["blade", "Клинок", "e0605a", ["Выпад", "Рассечение", "Стойка", "Парирование", "Вихрь"]],
			["bow", "Стрелок", "7fcf6a", ["Меткость", "Залп", "Тетива", "Ловушка", "Ветер"]],
			["guard", "Страж", "5aa8f0", ["Щит", "Твердыня", "Опора", "Отражение", "Бастион"]],
			["path", "Следопыт", "e2b85a", ["Тропа", "Чутьё", "Рывок", "Уклонение", "Выживание"]],
			["abyss", "Мистик Бездны", "b07cf6", ["Руна", "Тень", "Эхо", "Разлом", "Затмение"]]]},
	{"id": "smith", "title": "Кузнец", "color": "e08a4a", "icon": "skill_craft", "layout": "columns",
		"topics": [["smelt", "Плавка", "e08a4a", ["Горн", "Шлак", "Сплав", "Тигель", "Слиток"]],
			["weapon", "Оружейник", "e0605a", ["Закалка", "Баланс", "Острие", "Гарда", "Шедевр"]],
			["armor", "Бронник", "5aa8f0", ["Пластина", "Кольчуга", "Заклёпка", "Подгонка", "Латы"]],
			["tool", "Инструментальщик", "7fcf6a", ["Топор", "Кирка", "Ремонт", "Заточка", "Механизм"]],
			["rune", "Рунный кузнец", "b07cf6", ["Гравировка", "Абиссит", "Резонанс", "Печать", "Чары"]]]},
	{"id": "fisher", "title": "Рыбак", "color": "5aaee0", "icon": "skill_fish", "layout": "lanes",
		"topics": [["river", "Река", "5aaee0", ["Течение", "Перекат", "Заводь", "Брод", "Рябь"]],
			["lake", "Озеро", "7fcfb0", ["Глубина", "Тишь", "Камыш", "Мель", "Омут"]],
			["sea", "Море", "4a7fe0", ["Прибой", "Шторм", "Риф", "Отлив", "Косяк"]],
			["deep", "Бездна вод", "b07cf6", ["Мрак", "Свечение", "Давление", "Эхо", "Левиафан"]],
			["gear", "Снасти", "e2b85a", ["Леска", "Крючок", "Катушка", "Наживка", "Сеть"]]]},
	{"id": "trader", "title": "Торговец", "color": "e2b85a", "icon": "item_coin", "layout": "clusters",
		"topics": [["market", "Рынок", "e2b85a", ["Прилавок", "Цена", "Спрос", "Торг", "Ярмарка"]],
			["caravan", "Караван", "e08a4a", ["Обоз", "Охрана", "Привал", "Тропа", "Верблюд"]],
			["contract", "Контракты", "7fcf6a", ["Договор", "Залог", "Печать", "Поставка", "Гарантия"]],
			["bank", "Казна", "f0d070", ["Вклад", "Процент", "Векселя", "Сейф", "Кредит"]],
			["guild", "Гильдия", "b07cf6", ["Устав", "Связи", "Репутация", "Совет", "Монополия"]]]},
	{"id": "engineer", "title": "Инженер", "color": "8fb4c8", "icon": "skill_building", "layout": "grid",
		"topics": [["mech", "Механика", "8fb4c8", ["Шестерня", "Рычаг", "Вал", "Подшипник", "Пружина"]],
			["steam", "Пар", "e08a4a", ["Котёл", "Поршень", "Клапан", "Давление", "Турбина"]],
			["auto", "Автоматизация", "7fcf6a", ["Манипулятор", "Сортировка", "Таймер", "Логика", "Сборщик"]],
			["belt", "Конвейеры", "e2b85a", ["Лента", "Разделитель", "Подъёмник", "Склад", "Маршрут"]],
			["power", "Энергия", "b07cf6", ["Генератор", "Провод", "Накопитель", "Кристалл", "Сеть"]]]},
	{"id": "farmer", "title": "Фермер", "color": "7fcf6a", "icon": "skill_farm", "layout": "ring",
		"topics": [["spring", "Весна", "9fd86a", ["Посев", "Росток", "Полив", "Рассада", "Почка"]],
			["summer", "Лето", "e2c84a", ["Зной", "Цветение", "Прополка", "Пчёлы", "Рост"]],
			["autumn", "Осень", "e08a4a", ["Жатва", "Сбор", "Сушка", "Семена", "Амбар"]],
			["winter", "Зима", "9fc8e8", ["Теплица", "Покой", "Компост", "Запас", "Плуг"]]]},
	{"id": "builder", "title": "Строитель", "color": "c8a070", "icon": "skill_building", "layout": "pyramid",
		"topics": [["base", "Основание", "a39a8a", ["Фундамент", "Свая", "Кладка", "Опора", "Дренаж"]],
			["wood", "Дерево", "c8a070", ["Сруб", "Балка", "Стропило", "Настил", "Резьба"]],
			["stone", "Камень", "b8b0a0", ["Тёсаный камень", "Арка", "Свод", "Колонна", "Башня"]],
			["roof", "Кровля", "8f4d3a", ["Черепица", "Конёк", "Водосток", "Мансарда", "Шпиль"]],
			["decor", "Убранство", "b07cf6", ["Витраж", "Фонарь", "Гобелен", "Камин", "Герб"]]]},
	{"id": "alchemist", "title": "Алхимик", "color": "6fd6b0", "icon": "item_potion", "layout": "hex",
		"topics": [["fire", "Огонь", "e0605a", ["Сера", "Пламя", "Кальцинация", "Пепел", "Феникс"]],
			["water", "Вода", "5aaee0", ["Раствор", "Дистилляция", "Роса", "Ртуть", "Эликсир"]],
			["earth", "Земля", "c8a070", ["Соль", "Минерал", "Коагуляция", "Пыль", "Камень мудрецов"]],
			["air", "Воздух", "cfe8f0", ["Пар", "Возгонка", "Эфир", "Дым", "Дуновение"]],
			["aether", "Квинтэссенция", "b07cf6", ["Абиссит", "Трансмутация", "Ребис", "Синтез", "Великое делание"]]]},
	{"id": "cook", "title": "Повар", "color": "f0a060", "icon": "item_stew", "layout": "clusters",
		"topics": [["fire", "Огонь и жар", "e0605a", ["Жарка", "Гриль", "Копчение", "Угли", "Вертел"]],
			["bake", "Выпечка", "e2c84a", ["Тесто", "Хлеб", "Пирог", "Закваска", "Печь"]],
			["brew", "Напитки", "8fb4c8", ["Отвар", "Чай", "Сидр", "Настой", "Медовуха"]],
			["preserve", "Заготовки", "7fcf6a", ["Соление", "Сушка", "Варенье", "Погреб", "Маринад"]],
			["feast", "Пир", "b07cf6", ["Специи", "Сервировка", "Банкет", "Рецепт", "Шеф"]]]},
	{"id": "logistician", "title": "Логист", "color": "a0b0e0", "icon": "action_map", "layout": "lanes",
		"topics": [["road", "Дороги", "c8a070", ["Тракт", "Мост", "Перекрёсток", "Брусчатка", "Застава"]],
			["cart", "Повозки", "e08a4a", ["Телега", "Колесо", "Упряжь", "Фургон", "Обоз"]],
			["river", "Речные пути", "5aaee0", ["Баржа", "Шлюз", "Пристань", "Буксир", "Паром"]],
			["store", "Склады", "a39a8a", ["Стеллаж", "Учёт", "Погрузка", "Навес", "Депо"]],
			["route", "Маршруты", "b07cf6", ["Карта", "График", "Узел", "Портал", "Сеть"]]]},
	{"id": "mage", "title": "Маг", "color": "b07cf6", "icon": "skill_explore", "layout": "orbits",
		"topics": [["fire", "Пламя", "e0605a", ["Искра", "Жар", "Огненный шар", "Пожар", "Солнце"]],
			["frost", "Лёд", "9fc8e8", ["Иней", "Стужа", "Лёд", "Метель", "Вечная зима"]],
			["storm", "Буря", "e2c84a", ["Разряд", "Гром", "Молния", "Ураган", "Небо"]],
			["life", "Жизнь", "7fcf6a", ["Росток", "Исцеление", "Рост", "Возрождение", "Древо"]],
			["void", "Бездна", "b07cf6", ["Шёпот", "Тень", "Пустота", "Разлом", "Бездна"]]]},
	{"id": "miner", "title": "Добытчик", "color": "a39a8a", "icon": "skill_mining", "layout": "depth",
		"topics": [["shaft", "Шахта", "a39a8a", ["Крепь", "Ствол", "Штрек", "Вентиляция", "Лифт"]],
			["ore", "Руда", "c87a50", ["Медь", "Железо", "Серебро", "Золото", "Мифрил"]],
			["gem", "Самоцветы", "5aaee0", ["Кварц", "Аметист", "Сапфир", "Рубин", "Алмаз"]],
			["deep", "Глубины", "6a8a7a", ["Пещера", "Подземная река", "Лава", "Тьма", "Ядро"]],
			["abyss", "Бездна", "b07cf6", ["Абиссит", "Эхо", "Разлом", "Свечение", "Сердце"]]]},
	# TASK-ART-010: three directions around wildlife (they feed the bestiary's study degree).
	{"id": "naturalist", "title": "Натуралист", "color": "8fd08a", "icon": "bag.herbalist", "layout": "hex",
		"topics": [["observe", "Наблюдение", "8fd08a", ["Взгляд", "Следы", "Повадки", "Тишина", "Терпение"]],
			["herb", "Травничество", "c8d86a", ["Сбор трав", "Корни", "Сушка трав", "Гербарий", "Редкие травы"]],
			["fauna", "Знание зверей", "e2b85a", ["Описание", "Ареал", "Разновидности", "Миграции", "Бестиарий"]],
			["grow", "Сады дикой природы", "6fd6b0", ["Подкормка", "Гнездо", "Кормушка", "Заповедник", "Равновесие"]],
			["myst", "Тайны природы", "b07cf6", ["Знаки", "Чудо-зверь", "Древний лес", "Шёпот листвы", "Хранитель"]]]},
	{"id": "hunter", "title": "Охотник", "color": "c8905a", "icon": "weapon.bow_wood", "layout": "radial",
		"topics": [["track", "Выслеживание", "c8905a", ["Следопыт", "Ветер", "Запах", "Засада", "Погоня"]],
			["bow", "Охотничий лук", "7fcf6a", ["Натяг", "Выстрел в упор", "Дальний выстрел", "Тетива", "Без промаха"]],
			["trap", "Ловушки", "a39a8a", ["Силок", "Капкан", "Яма", "Сеть", "Приманка"]],
			["big", "Крупная дичь", "e0605a", ["Лось", "Кабан", "Медведь", "Вожак", "Легенда леса"]],
			["ethic", "Охотничий кодекс", "e2b85a", ["Чистый выстрел", "Мера", "Сезон", "Уважение", "Наследие"]]]},
	{"id": "butcher", "title": "Обработка добычи", "color": "b86a5a", "icon": "hide_deer", "layout": "columns",
		"topics": [["cut", "Разделка", "b86a5a", ["Нож", "Сустав", "Быстрая разделка", "Без потерь", "Мастер разделки"]],
			["hide", "Шкуры", "c8a070", ["Снятие шкуры", "Скребок", "Дубление", "Целая шкура", "Мех"]],
			["bone", "Кость и рог", "e6dcc4", ["Кость", "Рог", "Сухожилие", "Клей", "Резьба по кости"]],
			["meat", "Мясо", "e08a6a", ["Свежесть", "Вяление", "Копчение мяса", "Соль", "Кладовая"]],
			["trophy", "Трофеи", "b07cf6", ["Чучело", "Рога-трофей", "Редкая шкура", "Зал трофеев", "Реликвия"]]]},
]

const ROMAN := ["", " II", " III", " IV", " V", " VI", " VII", " VIII", " IX", " X"]


static func track_ids() -> Array:
	return TRACKS.map(func(t: Dictionary) -> String: return t.id)


static func track_def(id: String) -> Dictionary:
	for t: Dictionary in TRACKS:
		if t.id == id:
			return t
	return {}


## Builds one track: {track, title, color, icon, layout_kind, synthetic, talents: [...], layout: {...}}.
static func build(id: String) -> Dictionary:
	var td := track_def(id)
	if td.is_empty():
		return {}
	var rng := RandomNumberGenerator.new()
	rng.seed = hash("talents|" + id)
	var nt: int = td.topics.size()
	var nodes: Array = []
	match String(td.layout):
		"radial":
			nodes = _layout_radial(nt, rng)
		"orbits":
			nodes = _layout_orbits(nt, rng)
		"columns":
			nodes = _layout_columns(nt, rng)
		"pyramid":
			nodes = _layout_pyramid(nt, rng)
		"lanes":
			nodes = _layout_lanes(nt, rng)
		"grid":
			nodes = _layout_grid(nt, rng)
		"ring":
			nodes = _layout_ring(nt, rng)
		"hex":
			nodes = _layout_hex(nt, rng)
		"clusters":
			nodes = _layout_clusters(nt, rng)
		"depth":
			nodes = _layout_depth(nt, rng)
	return _assemble(td, nodes, rng, false)


## Synthetic large graph for performance tests only (clearly labelled, not game content).
static func synthetic(count: int) -> Dictionary:
	var rng := RandomNumberGenerator.new()
	rng.seed = 4400 + count
	var td := {"id": "synthetic", "title": "Синтетика %d (тест производительности)" % count, "color": "8a8496",
		"icon": "skill_explore", "layout": "synthetic", "topics": []}
	for t in 12:
		td.topics.append(["s%02d" % t, "Сектор %d" % (t + 1), Color.from_hsv(t / 12.0, 0.35, 0.85).to_html(false), ["Узел"]])
	var nodes := []
	var per := maxi(1, count / 12)
	for t in 12:
		var a0 := TAU * t / 12.0
		var made := 0
		var ring := 0
		var prev_ring := []
		while made < per:
			var n_ring := 3 + ring * 2
			var cur := []
			for k in n_ring:
				if made >= per:
					break
				var a := a0 + (TAU / 12.0) * 0.86 * ((k + 0.5) / n_ring - 0.5)
				var r := 160.0 + ring * 70.0
				var req: Array = [] if prev_ring.is_empty() else [prev_ring[mini(k * prev_ring.size() / n_ring, prev_ring.size() - 1)]]
				cur.append(nodes.size())
				nodes.append({"t": t, "tier": ring, "pos": Vector2(cos(a), sin(a)) * r, "all": req, "any": []})
				made += 1
			prev_ring = cur
			ring += 1
	return _assemble(td, nodes, rng, true)


# ------------------------------------------------------------------ assemble (TASK-013 shape)

## nodes: [{t (topic index), tier, pos, all: [node idx], any: [node idx]}] -> talents + layout.
static func _assemble(td: Dictionary, nodes: Array, rng: RandomNumberGenerator, synth: bool) -> Dictionary:
	var track: String = td.id
	var topics: Array = td.topics
	var talents := []
	var positions := {}
	var root_id := "%s.root" % track
	talents.append({"schema": SCHEMA, "id": root_id, "revision": 1, "track": track, "topic": "root", "tags": ["root"],
		"title_key": "talent.%s.root" % track, "title": td.title, "icon_id": td.icon,
		"ranks": [{"cost": 0, "requires": {}, "effects": [{"kind": "unlock_track", "track": track}]}]})
	positions[root_id] = [0.0, 0.0]
	var ids := []
	var per_topic := {}
	var max_tier := {}
	for n: Dictionary in nodes:
		max_tier[n.t] = maxi(int(max_tier.get(n.t, 0)), int(n.tier))
	for i in nodes.size():
		var n: Dictionary = nodes[i]
		var tp: Array = topics[n.t]
		var k: int = per_topic.get(n.t, 0)
		per_topic[n.t] = k + 1
		var tid := "%s.%s.%03d" % [track, tp[0], k + 1]
		ids.append(tid)
		var kind := "passive"
		if int(n.tier) == int(max_tier[n.t]) and not synth:
			kind = "keystone"
		elif (k % 5 == 3) and not synth:
			kind = "active"
		var words: Array = tp[3]
		var title: String = ("%s %04d" % [tp[1], k + 1]) if synth else String(words[(k * 3 + int(n.tier)) % words.size()]) + ROMAN[mini(k / words.size(), ROMAN.size() - 1)]
		var req := {}
		var all: Array = (n.all as Array).map(func(j: int) -> Dictionary: return {"talent": "", "rank": 1, "_i": j})
		var any: Array = (n.any as Array).map(func(j: int) -> Dictionary: return {"talent": "", "rank": 1, "_i": j})
		if all.is_empty() and any.is_empty():
			all = [{"talent": root_id, "rank": 1}]
		for e: Dictionary in all + any:
			if e.has("_i"):
				e.talent = ids[e._i]
				e.erase("_i")
		if not all.is_empty():
			req.all = all
		if not any.is_empty():
			req.any = any
		var ranks := []
		var n_ranks := 1 if kind != "passive" else 1 + (k % 3)
		for r in n_ranks:
			var rr := {"cost": 1 if kind == "passive" else (2 if kind == "active" else 3), "requires": req if r == 0 else {},
				"effects": [_effect(track, String(tp[0]), kind, k, r)]}
			ranks.append(rr)
		talents.append({"schema": SCHEMA, "id": tid, "revision": 1, "track": track, "topic": "%s.%s" % [track, tp[0]],
			"tags": [kind] + (["synthetic"] if synth else []), "title_key": "talent.%s" % tid.replace(".", "_"),
			"title": title, "icon_id": td.icon, "ranks": ranks})
		var p: Vector2 = n.pos
		positions[tid] = [snappedf(p.x, 0.1), snappedf(p.y, 0.1)]
	var tops := []
	for tp: Array in topics:
		tops.append({"id": "%s.%s" % [track, tp[0]], "title": tp[1], "color": tp[2]})
	return {"track": track, "title": td.title, "color": td.color, "icon": td.icon, "layout_kind": td.layout,
		"synthetic": synth, "talents": talents,
		"layout": {"schema": SCHEMA, "track": track, "revision": 1, "positions": positions, "topics": tops}}


static func _effect(track: String, topic: String, kind: String, k: int, rank: int) -> Dictionary:
	match kind:
		"active":
			return {"kind": "grant_ability", "ability": "%s.%s.ability_%d" % [track, topic, k], "text": "Новая способность"}
		"keystone":
			return {"kind": "specialization", "topic": "%s.%s" % [track, topic], "text": "Мастерство направления"}
	var stats := ["скорость работы", "качество", "выносливость", "шанс редкой находки", "опыт", "прочность"]
	var v := 2 + (k + rank) % 5
	return {"kind": "modifier", "stat": "%s.%s.%d" % [track, topic, k % stats.size()], "value": v,
		"text": "+%d%% %s" % [v, stats[k % stats.size()]]}


# ------------------------------------------------------------------ layouts (one per structure)

## Sectors around the root, tiers outward; neighbours share alternative links.
static func _layout_radial(nt: int, rng: RandomNumberGenerator) -> Array:
	var out := []
	var tiers := 8
	var last := {}
	for t in nt:
		var a0 := TAU * t / nt - PI * 0.5
		var prev := []
		for i in tiers:
			var count := 1 + (i % 3) + (1 if i > 3 else 0)
			var cur := []
			for k in count:
				var sp := ((k + 0.5) / count - 0.5) * (TAU / nt) * 0.78 * minf(1.0, 0.45 + i * 0.12)
				var a := a0 + sp + rng.randf_range(-0.02, 0.02)
				var all: Array = [] if prev.is_empty() else [prev[mini(k * prev.size() / count, prev.size() - 1)]]
				var any := []
				if i in [3, 6] and k == count - 1 and last.has("%d|%d" % [(t + 1) % nt, i - 1]):
					any = [all[0], last["%d|%d" % [(t + 1) % nt, i - 1]]]
					all = []
				cur.append(out.size())
				out.append({"t": t, "tier": i, "pos": Vector2(cos(a), sin(a)) * (170.0 + i * 95.0), "all": all, "any": any})
			last["%d|%d" % [t, i]] = cur[0]
			prev = cur
	return out


## Schools as concentric orbits (rings) split into arcs; more talents on the outer orbits.
static func _layout_orbits(nt: int, rng: RandomNumberGenerator) -> Array:
	var out := []
	var rings := 6
	for t in nt:
		var a0 := TAU * t / nt - PI * 0.5
		var prev := []
		for i in rings:
			var count := 2 + i
			var cur := []
			for k in count:
				var a := a0 + ((k + 0.5) / count - 0.5) * (TAU / nt) * 0.86
				var all: Array = [] if prev.is_empty() else [prev[mini(k * prev.size() / count, prev.size() - 1)]]
				if i >= 3 and k % 3 == 1 and prev.size() > 1:
					all.append(prev[mini(k * prev.size() / count + 1, prev.size() - 1)])
				cur.append(out.size())
				out.append({"t": t, "tier": i, "pos": Vector2(cos(a), sin(a)) * (190.0 + i * 120.0), "all": all, "any": []})
			prev = cur
	return out


## Columns by discipline, tiers upwards; alloys feed weapons and armour (alternative links).
static func _layout_columns(nt: int, rng: RandomNumberGenerator) -> Array:
	var out := []
	var tiers := 9
	var col_last := {}
	for i in tiers:
		for t in nt:
			var count := 1 + (1 if i % 2 == 1 else 0) + (1 if i in [4, 7] else 0)
			var prev: Array = col_last.get(t, [])
			var cur := []
			for k in count:
				var x := (t - (nt - 1) * 0.5) * 360.0 + (k - (count - 1) * 0.5) * 100.0
				var all: Array = [] if prev.is_empty() else [prev[mini(k, prev.size() - 1)]]
				var any := []
				if i in [3, 6] and k == 0 and t > 0 and col_last.has(t - 1):
					any = [all[0], (col_last[t - 1] as Array)[0]] if not all.is_empty() else [(col_last[t - 1] as Array)[0]]
					all = []
				cur.append(out.size())
				out.append({"t": t, "tier": i, "pos": Vector2(x, 380.0 - i * 125.0), "all": all, "any": any})
			col_last[t] = cur
	return out


## Pyramid: a wide foundation row narrowing to a single crown; each talent rests on two below.
static func _layout_pyramid(nt: int, rng: RandomNumberGenerator) -> Array:
	var out := []
	var rows := 9
	var prev := []
	for i in rows:
		var w := maxi(1, 13 - i * 3 / 2)
		var cur := []
		for k in w:
			var x := (k - (w - 1) * 0.5) * 112.0
			var t := clampi(int(float(k) / w * nt), 0, nt - 1) if i < rows - 2 else (k % nt)
			var all := []
			if not prev.is_empty():
				var f := float(k) / maxf(w - 1, 1) * (prev.size() - 1)
				all.append(prev[int(floor(f))])
				if int(ceil(f)) != int(floor(f)):
					all.append(prev[int(ceil(f))])
			cur.append(out.size())
			out.append({"t": t, "tier": i, "pos": Vector2(x, 420.0 - i * 115.0), "all": all, "any": []})
		prev = cur
	return out


## Horizontal lanes (waters / transport modes); a talent follows the previous one in its lane,
## lanes exchange alternative links every few steps, some steps fork.
static func _layout_lanes(nt: int, rng: RandomNumberGenerator) -> Array:
	var out := []
	var steps := 11
	var lane_last := {}
	for i in steps:
		for t in nt:
			var y := (t - (nt - 1) * 0.5) * 165.0
			var fork := i % 4 == 2
			var prev: int = lane_last.get(t, -1)
			var cur := -1
			for k in (2 if fork else 1):
				var all: Array = [] if prev < 0 else [prev]
				var any := []
				if i % 3 == 2 and k == 0 and lane_last.has((t + 1) % nt) and prev >= 0:
					any = [prev, lane_last[(t + 1) % nt]]
					all = []
				var off := 0.0 if not fork else (k - 0.5) * 70.0
				out.append({"t": t, "tier": i, "pos": Vector2(-650.0 + i * 135.0, y + off), "all": all, "any": any})
				if k == 0:
					cur = out.size() - 1
			lane_last[t] = cur
	return out


## Technology grid (eras x domains): a talent needs the one on its left and, later, a neighbour
## domain's previous era too (several requirements, like a factory tech tree). Gaps vary rows.
static func _layout_grid(nt: int, rng: RandomNumberGenerator) -> Array:
	var out := []
	var cols := 10
	var cell := {}
	for c in cols:
		for t in nt:
			if c > 0 and (c + t * 3) % 7 == 0:
				continue   # gap
			var all := []
			for back in [1, 2]:
				if cell.has(Vector2i(c - back, t)):
					all.append(cell[Vector2i(c - back, t)])
					break
			if c >= 2 and (c + t) % 3 == 0:
				var nb := Vector2i(c - 1, t + (1 if t < nt - 1 else -1))
				if cell.has(nb):
					all.append(cell[nb])
			cell[Vector2i(c, t)] = out.size()
			out.append({"t": t, "tier": c, "pos": Vector2(-720.0 + c * 160.0, (t - (nt - 1) * 0.5) * 140.0), "all": all, "any": []})
	return out


## Seasons around the year: three rings per quarter; a talent needs the previous one on its ring
## and the inner ring's talent beside it.
static func _layout_ring(nt: int, rng: RandomNumberGenerator) -> Array:
	var out := []
	var per := 5
	var ring_idx := {}
	for ring in 3:
		for t in nt:
			for k in per:
				var a := TAU * (t + (k + 0.5) / per) / nt - PI * 0.5
				var all := []
				var key_prev := Vector3i(ring, t, k - 1)
				if ring_idx.has(key_prev):
					all.append(ring_idx[key_prev])
				elif ring == 0 and t > 0:
					all.append(ring_idx[Vector3i(0, t - 1, per - 1)])
				if ring > 0:
					all.append(ring_idx[Vector3i(ring - 1, t, k)])
				ring_idx[Vector3i(ring, t, k)] = out.size()
				out.append({"t": t, "tier": ring * per + k, "pos": Vector2(cos(a), sin(a)) * (240.0 + ring * 150.0), "all": all, "any": []})
	return out


## Hexagonal lattice of elements around the centre; inner neighbours are alternatives.
static func _layout_hex(nt: int, rng: RandomNumberGenerator) -> Array:
	var out := []
	var idx := {}
	var radius := 5
	var size := 92.0
	var cells := []
	for q in range(-radius, radius + 1):
		for r in range(maxi(-radius, -q - radius), mini(radius, -q + radius) + 1):
			var ring := (absi(q) + absi(r) + absi(-q - r)) / 2
			if ring == 0:
				continue
			cells.append(Vector3i(q, r, ring))
	cells.sort_custom(func(a: Vector3i, b: Vector3i) -> bool: return a.z < b.z or (a.z == b.z and (a.x * 31 + a.y) < (b.x * 31 + b.y)))
	for c: Vector3i in cells:
		var p := Vector2(size * (sqrt(3.0) * c.x + sqrt(3.0) * 0.5 * c.y), size * 1.5 * c.y)
		var t := clampi(int(posmod(int(floor((atan2(p.y, p.x) + PI) / TAU * nt)), nt)), 0, nt - 1)
		var inner := []
		for d in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1), Vector2i(1, -1), Vector2i(-1, 1)]:
			var nb := Vector2i(c.x + d.x, c.y + d.y)
			if idx.has(nb) and int(idx[nb][1]) < c.z:
				inner.append(idx[nb][0])
		idx[Vector2i(c.x, c.y)] = [out.size(), c.z]
		var all: Array = inner if inner.size() <= 1 else []
		var any: Array = inner if inner.size() > 1 else []
		out.append({"t": t, "tier": c.z, "pos": p, "all": all, "any": any})
	return out


## Constellations: a chain of hubs, each with a small tree of recipes / deals around it.
static func _layout_clusters(nt: int, rng: RandomNumberGenerator) -> Array:
	var out := []
	var hubs := []
	for t in nt:
		var a := TAU * t / nt - PI * 0.5
		var c := Vector2(cos(a), sin(a)) * 470.0
		var hub_all: Array = [] if hubs.is_empty() else [hubs[hubs.size() - 1]]
		hubs.append(out.size())
		out.append({"t": t, "tier": 0, "pos": c, "all": hub_all, "any": []})
		var inner := []
		for k in 4:
			var b := a + TAU * k / 4.0 + 0.4
			inner.append(out.size())
			out.append({"t": t, "tier": 1, "pos": c + Vector2(cos(b), sin(b)) * 120.0, "all": [hubs[t]], "any": []})
		for k in 8:
			var b := a + TAU * k / 8.0 + 0.15
			var any := []
			var all := [inner[k / 2]]
			if k == 7 and t > 0:
				any = [inner[k / 2], hubs[t - 1]]
				all = []
			out.append({"t": t, "tier": 2 + (1 if k % 4 == 3 else 0), "pos": c + Vector2(cos(b), sin(b)) * 235.0, "all": all, "any": any})
	return out


## Shafts downwards: each level branches, tunnels between neighbouring shafts are alternatives.
static func _layout_depth(nt: int, rng: RandomNumberGenerator) -> Array:
	var out := []
	var levels := 10
	var prev := []
	for i in levels:
		var w := mini(2 + i, 9)
		var cur := []
		for k in w:
			var x := (k - (w - 1) * 0.5) * 135.0 + rng.randf_range(-12.0, 12.0)
			var t := clampi(int(float(k) / w * nt), 0, nt - 1)
			var all := []
			var any := []
			if not prev.is_empty():
				var f := int(round(float(k) / maxf(w - 1, 1) * (prev.size() - 1)))
				all.append(prev[f])
				if i % 3 == 2 and f + 1 < prev.size():
					any = [prev[f], prev[f + 1]]
					all = []
			cur.append(out.size())
			out.append({"t": t, "tier": i, "pos": Vector2(x, -480.0 + i * 120.0), "all": all, "any": any})
		prev = cur
	return out


# ------------------------------------------------------------------ validation

## Errors of a built track: duplicate ids, unknown requirements, cycles, missing root.
static func validate(track: Dictionary) -> Array:
	var errs := []
	var by_id := {}
	for t: Dictionary in track.talents:
		if by_id.has(t.id):
			errs.append("duplicate id " + t.id)
		by_id[t.id] = t
	if not by_id.has("%s.root" % track.track):
		errs.append("no root")
	for t: Dictionary in track.talents:
		if not (track.layout.positions as Dictionary).has(t.id):
			errs.append("no position " + t.id)
		for r: Dictionary in t.ranks:
			for g in ["all", "any"]:
				for e: Dictionary in (r.requires as Dictionary).get(g, []):
					if not by_id.has(e.talent):
						errs.append("%s requires unknown %s" % [t.id, e.talent])
	# cycles: DFS colours
	var colour := {}
	for t: Dictionary in track.talents:
		if _cyclic(t.id, by_id, colour):
			errs.append("cycle at " + t.id)
			break
	return errs


static func _cyclic(id: String, by_id: Dictionary, colour: Dictionary) -> bool:
	var st: int = colour.get(id, 0)
	if st == 1:
		return true
	if st == 2:
		return false
	colour[id] = 1
	for r: Dictionary in (by_id[id] as Dictionary).ranks:
		for g in ["all", "any"]:
			for e: Dictionary in (r.requires as Dictionary).get(g, []):
				if by_id.has(e.talent) and _cyclic(e.talent, by_id, colour):
					return true
	colour[id] = 2
	return false
