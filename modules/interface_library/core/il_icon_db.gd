class_name ILIconDB
extends RefCounted
## Data of every icon: id -> [category, Russian name, quality, game]. No textures here.
##
## `game` says where the id comes from:
##   "codex" - an id used by the game today (branch codex/living-world-0.4.0, v0.4.x);
##   "lib"   - an object of the Claude libraries the game does not use yet (ores, gems,
##             weapons...), ready for later content;
##   "ui"    - interface-only (actions, needs, stations).
## The game ids map 1:1: items keep their catalog id ("wood"), everything else carries a
## prefix: tool_<tool>_<grade>, piece_<kind>, station_<id>, skill_<id>, need_<id>,
## outfit_<id>, action_<id>, weapon_<kind>_<material>.

const CATEGORIES := {
	&"wood_stone": "Древесина и камни",
	&"ore_mineral": "Руды и минералы",
	&"plant_seed": "Растения и семена",
	&"food": "Еда",
	&"fish": "Рыбы",
	&"tool": "Инструменты",
	&"building": "Строительство",
	&"crafting": "Ремесленные материалы",
	&"skill": "Навыки",
	&"need": "Потребности",
	&"outfit": "Одежда и снаряжение",
	&"weapon": "Оружие",
	&"action": "Действия",
}

const ICONS := {
	# --- wood and stone (catalog.gd ITEMS)
	&"wood": [&"wood_stone", "Дерево", 0, "codex"],
	&"stone": [&"wood_stone", "Камень", 0, "codex"],
	# --- ores and minerals
	&"quartz": [&"ore_mineral", "Кварц", 1, "codex"],
	&"ore_coal": [&"ore_mineral", "Уголь", 0, "lib"],
	&"ore_copper": [&"ore_mineral", "Медная руда", 0, "lib"],
	&"ore_iron": [&"ore_mineral", "Железная руда", 1, "lib"],
	&"ore_silver": [&"ore_mineral", "Серебряная руда", 1, "lib"],
	&"ore_gold": [&"ore_mineral", "Золотая руда", 2, "lib"],
	&"ore_crystal": [&"ore_mineral", "Кристаллическая руда", 2, "lib"],
	&"ore_abyssite": [&"ore_mineral", "Абиссит", 3, "lib"],
	&"gem_amethyst": [&"ore_mineral", "Аметист", 2, "lib"],
	&"gem_emerald": [&"ore_mineral", "Изумруд", 2, "lib"],
	&"gem_sapphire": [&"ore_mineral", "Сапфир", 2, "lib"],
	&"gem_ruby": [&"ore_mineral", "Рубин", 3, "lib"],
	&"gem_moonstone": [&"ore_mineral", "Лунный камень", 3, "lib"],
	&"gem_abyssite": [&"ore_mineral", "Самоцвет Бездны", 4, "lib"],
	# --- plants and seeds (catalog.gd ITEMS, garden.gd CROPS)
	&"radish": [&"plant_seed", "Редис", 0, "codex"],
	&"wheat": [&"plant_seed", "Пшеница", 0, "codex"],
	&"berry": [&"plant_seed", "Ягоды", 0, "codex"],
	&"seed_radish": [&"plant_seed", "Семена редиса", 0, "codex"],
	&"seed_wheat": [&"plant_seed", "Семена пшеницы", 0, "codex"],
	&"seed_berry": [&"plant_seed", "Семена ягод", 0, "codex"],
	&"mushroom_red": [&"plant_seed", "Мухомор", 0, "lib"],
	&"mushroom_brown": [&"plant_seed", "Боровик", 0, "lib"],
	&"mushroom_glow": [&"plant_seed", "Светящийся гриб", 2, "lib"],
	# --- food
	&"supper": [&"food", "Уха", 1, "codex"],
	&"stew": [&"food", "Похлёбка", 1, "codex"],
	&"meat": [&"food", "Дичь", 0, "codex"],
	# --- fish (angling.gd SPECIES; quality = rarity)
	&"perch": [&"fish", "Окунь", 0, "codex"],
	&"mullet": [&"fish", "Кефаль", 0, "codex"],
	&"trout": [&"fish", "Форель", 1, "codex"],
	&"moonfish": [&"fish", "Лунник", 2, "codex"],
	&"carp": [&"fish", "Карп", 1, "lib"],
	&"catfish": [&"fish", "Сом", 2, "lib"],
	# --- tools (catalog.gd TOOLS x GRADES)
	&"tool_axe_0": [&"tool", "Деревянный топор", 0, "codex"],
	&"tool_axe_1": [&"tool", "Каменный топор", 1, "codex"],
	&"tool_axe_2": [&"tool", "Усиленный топор", 2, "codex"],
	&"tool_pick_0": [&"tool", "Деревянная кирка", 0, "codex"],
	&"tool_pick_1": [&"tool", "Каменная кирка", 1, "codex"],
	&"tool_pick_2": [&"tool", "Усиленная кирка", 2, "codex"],
	&"tool_spade_0": [&"tool", "Деревянная лопата", 0, "codex"],
	&"tool_spade_1": [&"tool", "Каменная лопата", 1, "codex"],
	&"tool_spade_2": [&"tool", "Усиленная лопата", 2, "codex"],
	&"tool_hoe_0": [&"tool", "Деревянная мотыга", 0, "codex"],
	&"tool_hoe_1": [&"tool", "Каменная мотыга", 1, "codex"],
	&"tool_hoe_2": [&"tool", "Усиленная мотыга", 2, "codex"],
	&"tool_rod_0": [&"tool", "Деревянная удочка", 0, "codex"],
	&"tool_rod_1": [&"tool", "Удочка с каменным грузом", 1, "codex"],
	&"tool_rod_2": [&"tool", "Усиленная удочка", 2, "codex"],
	&"tool_hammer": [&"tool", "Молоток", 0, "lib"],
	&"tool_watering_can": [&"tool", "Лейка", 0, "lib"],
	# --- building (settlement.gd PIECES) and stations (catalog.gd STATIONS)
	&"piece_base": [&"building", "Фундамент", 0, "codex"],
	&"piece_wall": [&"building", "Стена", 0, "codex"],
	&"piece_floor": [&"building", "Пол", 0, "codex"],
	&"piece_roof": [&"building", "Крыша", 0, "codex"],
	&"piece_door": [&"building", "Дверь", 0, "codex"],
	&"piece_window": [&"building", "Окно", 0, "codex"],
	&"piece_fence": [&"building", "Забор", 0, "codex"],
	&"piece_chest": [&"building", "Сундук", 0, "codex"],
	&"piece_bench": [&"building", "Верстак", 0, "codex"],
	&"piece_fire": [&"building", "Костёр", 0, "codex"],
	&"piece_wall_stone": [&"building", "Каменная стена", 1, "lib"],
	&"piece_lantern": [&"building", "Фонарь", 0, "lib"],
	&"station_hand": [&"building", "Вручную", 0, "codex"],
	# --- crafting materials
	&"board": [&"crafting", "Брус", 0, "codex"],
	&"fiber": [&"crafting", "Шнур", 0, "codex"],
	&"resin": [&"crafting", "Смола", 0, "codex"],
	&"shell": [&"crafting", "Ракушка", 0, "codex"],
	&"bait": [&"crafting", "Наживка", 0, "codex"],
	# --- skills (mastery.gd SKILLS)
	&"skill_logging": [&"skill", "Лесное дело", 0, "codex"],
	&"skill_mining": [&"skill", "Горное дело", 0, "codex"],
	&"skill_building": [&"skill", "Строительство", 0, "codex"],
	&"skill_craft": [&"skill", "Ремесло", 0, "codex"],
	&"skill_farm": [&"skill", "Земледелие", 0, "codex"],
	&"skill_fish": [&"skill", "Рыбалка", 0, "codex"],
	&"skill_explore": [&"skill", "Исследование", 0, "codex"],
	&"skill_combat": [&"skill", "Бой", 0, "lib"],
	# --- needs (vitals.gd)
	&"need_health": [&"need", "Здоровье", 0, "codex"],
	&"need_stamina": [&"need", "Выносливость", 0, "codex"],
	&"need_food": [&"need", "Сытость", 0, "codex"],
	&"need_water": [&"need", "Жажда", 0, "codex"],
	&"need_fatigue": [&"need", "Усталость", 0, "codex"],
	&"need_temperature": [&"need", "Температура", 0, "codex"],
	# --- outfits (traveler.gd OUTFITS) and gear
	&"outfit_traveler": [&"outfit", "Костюм путника", 0, "codex"],
	&"outfit_farmer": [&"outfit", "Костюм фермера", 0, "codex"],
	&"outfit_miner": [&"outfit", "Костюм шахтёра", 0, "codex"],
	&"outfit_fisher": [&"outfit", "Костюм рыбака", 0, "codex"],
	&"outfit_abyss": [&"outfit", "Облачение Бездны", 3, "codex"],
	&"gear_backpack": [&"outfit", "Рюкзак", 0, "lib"],
	&"gear_lantern": [&"outfit", "Ручной фонарь", 1, "lib"],
}

## Short game ids -> icon ids (Codex station ids, recipe keys like "axe0" are resolved in code).
const ALIASES := {
	&"station_bench": &"piece_bench",
	&"station_fire": &"piece_fire",
	&"hand": &"station_hand",
	&"camp": &"piece_fire",
}

## Weapons and actions are appended by ILIconDB.all() so their lists live next to their makers.
const WEAPON_KINDS := [&"club", &"dagger", &"sword", &"spear", &"battle_axe", &"war_hammer", &"bow", &"arrow", &"shield"]
const WEAPON_RU := {&"club": "Дубина", &"dagger": "Кинжал", &"sword": "Меч", &"spear": "Копьё", &"battle_axe": "Боевой топор",
	&"war_hammer": "Боевой молот", &"bow": "Лук", &"arrow": "Стрелы", &"shield": "Щит"}
const WEAPON_MATERIALS := [&"wood", &"stone", &"copper", &"iron", &"abyssite"]
const MATERIAL_RU := {&"wood": "деревянный", &"stone": "каменный", &"copper": "медный", &"iron": "железный", &"abyssite": "абисситовый"}

const ACTIONS := {
	&"chop": "Рубить", &"mine": "Добывать", &"dig": "Копать", &"till": "Рыхлить", &"sow": "Сеять", &"water": "Полить",
	&"harvest": "Собрать урожай", &"fish": "Рыбачить", &"build": "Строить", &"craft": "Создать", &"eat": "Съесть",
	&"drink": "Пить", &"rest": "Отдых", &"sleep": "Спать", &"sit": "Сесть", &"camp": "Лагерь", &"pack": "Собрать лагерь",
	&"collect": "Подобрать", &"attack": "Атака", &"evade": "Уклон", &"block": "Блок", &"shoot": "Выстрел",
	&"interact": "Взаимодействие", &"place": "Поставить", &"rotate": "Повернуть", &"take": "Взять", &"put": "Положить",
	&"open": "Открыть", &"door": "Дверь", &"bag": "Сумка", &"map": "Карта", &"menu": "Меню", &"settings": "Настройки",
	&"close": "Закрыть", &"confirm": "Готово", &"back": "Назад", &"info": "Сведения", &"lock": "Закрыто", &"talk": "Говорить",
	&"pause": "Пауза", &"recipes": "Рецепты", &"quest": "Задание", &"drop": "Выбросить", &"split": "Разделить",
}

static var _all := {}


## Every icon: id -> {category, name, quality, game}.
static func all() -> Dictionary:
	if not _all.is_empty():
		return _all
	for id: StringName in ICONS:
		var e: Array = ICONS[id]
		_all[id] = {"category": e[0], "name": e[1], "quality": e[2], "game": e[3]}
	for kind: StringName in WEAPON_KINDS:
		for mi in WEAPON_MATERIALS.size():
			var mat: StringName = WEAPON_MATERIALS[mi]
			if kind == &"bow" and mat == &"stone":
				continue  # bows have no stone variant; see WLWeapons.MATERIALS_FOR
			var nm := "%s (%s)" % [WEAPON_RU[kind], MATERIAL_RU[mat]]
			_all[StringName("weapon_%s_%s" % [kind, mat])] = {"category": &"weapon", "name": nm, "quality": mi if mi < 4 else 4, "game": "lib"}
	for a: StringName in ACTIONS:
		_all[StringName("action_" + a)] = {"category": &"action", "name": ACTIONS[a], "quality": 0, "game": "ui"}
	return _all
