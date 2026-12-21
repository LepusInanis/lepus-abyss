class_name VDBestiaryData
extends RefCounted
## DEMO bestiary knowledge (TASK-ART-010, stage 6). The bestiary shows only what the hero has
## learned: every fact has a study threshold (0..1) and is hidden until the study degree of that
## creature reaches it. Study grows from knowledge sources (observation, hunting, butchering,
## books, stories); the numbers here are demo. Codex replaces `ENTRIES` + `study` with the
## game's knowledge records; the window only needs `known(entry)`.
##
## entry: {id, model: {variant} | {species, base}, group, study, name, rarity,
##         behaviour, abilities [[text, t]], loot [[def, t]], habitats [[name, t]], sources {kind: n}}

const SOURCES := {&"observe": "Наблюдение", &"hunt": "Охота", &"butcher": "Разделка", &"book": "Книги", &"story": "Рассказы"}
const GROUPS := {&"deer": "Олени", &"predator": "Хищники", &"small": "Мелкие звери", &"boar": "Кабаны"}
## Thresholds of the fact kinds.
const T_NAME := 0.05
const T_RARITY := 0.2
const T_BEHAVIOUR := 0.1
const T_STATES := 0.3

const ENTRIES := [
	{"id": &"deer.common", "model": {"variant": &"deer.common"}, "group": &"deer", "study": 1.0,
		"behaviour": "Пасётся на опушках на рассвете и в сумерках. Пугливый: убегает от бегущего героя, не замечает идущего против ветра.",
		"abilities": [["Рывок при испуге", 0.4], ["Чуткий слух", 0.6]],
		"loot": [["meat", 0.2], ["hide_deer", 0.3], ["antler", 0.5], ["sinew", 0.7]],
		"habitats": [["Светлый лес", 0.3], ["Луга у реки", 0.6]],
		"sources": {&"observe": 14, &"hunt": 6, &"butcher": 5, &"book": 1}},
	{"id": &"deer.old", "model": {"variant": &"deer.old"}, "group": &"deer", "study": 0.62,
		"behaviour": "Держится в стороне от стада, выходит на поляны позже всех. Медленнее молодых, но не уступает дорогу.",
		"abilities": [["Удар рогами", 0.5], ["Упорство", 0.8]],
		"loot": [["meat", 0.3], ["hide_deer", 0.35], ["antler", 0.55], ["bone", 0.75]],
		"habitats": [["Старый ельник", 0.6], ["Каменный распадок", 0.9]],
		"sources": {&"observe": 5, &"story": 2}},
	{"id": &"deer.albino", "model": {"variant": &"deer.albino"}, "group": &"deer", "study": 0.34,
		"behaviour": "Появляется у воды в тумане. Исчезает, если на него долго смотреть с открытого места.",
		"abilities": [["Незаметность в тумане", 0.55]],
		"loot": [["hide_deer", 0.45], ["antler", 0.7]],
		"habitats": [["Туманная гряда", 0.6]],
		"sources": {&"observe": 2, &"story": 1}},
	{"id": &"deer.elite", "model": {"variant": &"deer.elite"}, "group": &"deer", "study": 0.46,
		"behaviour": "Вожак: ведёт стадо и встаёт между ним и угрозой. Кору и мох на спине носит годами.",
		"abilities": [["Таран", 0.4], ["Зов стада", 0.6], ["Корявая шкура", 0.85]],
		"loot": [["meat", 0.35], ["hide_deer", 0.4], ["antler", 0.5], ["bone", 0.6]],
		"habitats": [["Глубокая чаща", 0.7]],
		"sources": {&"observe": 3, &"hunt": 1}},
	{"id": &"deer.magic", "model": {"variant": &"deer.magic"}, "group": &"deer", "study": 0.08,
		"behaviour": "Пасётся только при полной луне, следы светятся до утра.",
		"abilities": [["Лунный след", 0.5]],
		"loot": [["antler", 0.6], ["gem_amethyst", 0.9]],
		"habitats": [["Лунные поляны", 0.7]],
		"sources": {&"observe": 1}},
	{"id": &"fox", "model": {"species": &"fox", "base": 0}, "group": &"predator", "study": 0.72,
		"behaviour": "Мышкует на лугах, ворует еду из оставленных сумок у костра.",
		"abilities": [["Прыжок на добычу", 0.4], ["Хитрость", 0.7]],
		"loot": [["pelt_fox", 0.3], ["meat", 0.5]],
		"habitats": [["Луга", 0.4], ["Опушки", 0.6]],
		"sources": {&"observe": 9, &"hunt": 2, &"butcher": 2}},
	{"id": &"wolf", "model": {"species": &"wolf", "base": 0}, "group": &"predator", "study": 0.28,
		"behaviour": "Ходит стаей по ночам. Обходит костры, держится на краю света.",
		"abilities": [["Окружение", 0.45], ["Вой", 0.55]],
		"loot": [["hide_deer", 0.5], ["bone", 0.6]],
		"habitats": [["Северный лес", 0.5]],
		"sources": {&"observe": 2, &"story": 3}},
	{"id": &"rabbit", "model": {"species": &"rabbit", "base": 0}, "group": &"small", "study": 0.9,
		"behaviour": "Кормится у огородов, замирает при опасности, затем бросается в сторону.",
		"abilities": [["Петляние", 0.5]],
		"loot": [["meat", 0.3], ["pelt_fox", 0.8]],
		"habitats": [["Огороды", 0.3], ["Луга", 0.5]],
		"sources": {&"observe": 20, &"hunt": 4}},
	{"id": &"boar", "model": {"species": &"boar", "base": 0}, "group": &"boar", "study": 0.18,
		"behaviour": "Роет землю под дубами. Не убегает: разворачивается и бежит навстречу.",
		"abilities": [["Натиск", 0.4]],
		"loot": [["meat", 0.3], ["hide_deer", 0.4], ["bone", 0.6]],
		"habitats": [["Дубрава", 0.5]],
		"sources": {&"observe": 1, &"story": 1}},
]


static func entry(id: StringName) -> Dictionary:
	for e in ENTRIES:
		if e.id == id:
			return e
	return {}


static func full_name(e: Dictionary) -> String:
	var m: Dictionary = e.model
	if m.has("variant"):
		return String(VDCreatureVariants.get_def(m.variant).name)
	return {&"fox": "Лиса", &"wolf": "Волк", &"rabbit": "Кролик", &"boar": "Кабан"}.get(m.species, String(m.species))


static func true_rarity(e: Dictionary) -> int:
	var m: Dictionary = e.model
	return int(VDCreatureVariants.get_def(m.variant).rarity) if m.has("variant") else 0


## Only the facts the hero knows. Unknown facts are absent (not just hidden in the UI), and
## `hidden` counts what is still to learn so the window can say "ещё N неизвестных сведений".
static func known(e: Dictionary) -> Dictionary:
	var s: float = e.study
	var k := {"id": e.id, "study": s, "group": e.group, "sources": e.sources, "hidden": 0}
	k["name"] = full_name(e) if s >= T_NAME else "Неизвестное существо"
	if s >= T_RARITY:
		k["rarity"] = true_rarity(e)
	else:
		k.hidden += 1
	if s >= T_BEHAVIOUR:
		k["behaviour"] = e.behaviour
	else:
		k.hidden += 1
	k["states"] = [&"idle", &"walk", &"eat", &"run", &"sleep"] if s >= T_STATES else [&"idle", &"walk"]
	for f in ["abilities", "loot", "habitats"]:
		var out := []
		for it in e[f]:
			if s >= float(it[1]):
				out.append(it[0])
			else:
				k.hidden += 1
		k[f] = out
	return k


## Search over KNOWN facts only (name, behaviour, known loot names, known habitats).
static func matches(k: Dictionary, q: String, inv: VDInvModel = null) -> bool:
	q = q.strip_edges().to_lower()
	if q == "":
		return true
	var hay := [String(k.name), String(k.get("behaviour", ""))]
	hay.append_array(k.habitats)
	for d in k.loot:
		hay.append(String(inv.def(d)[0]) if inv else String(d))
	for h in hay:
		if String(h).to_lower().contains(q):
			return true
	return false
