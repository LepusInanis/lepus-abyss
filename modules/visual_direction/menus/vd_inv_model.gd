class_name VDInvModel
extends RefCounted
## DEMO model behind the physical-inventory and loot prototypes (TASK-ART-010, stage 4). It uses
## the TASK-013 snapshot shape so the UI can later take Codex's real data unchanged:
##   containers [{id, kind: equipped|backpack|belt|extra|profession|ground|corpse|chest, item, slots, ...}]
##   items      [{id, def, count, in, slot, quality, life}]   hotbar [id | null x 8]
## The rules here (mass, slots, accepted categories, stacks of one batch, split = one new ID,
## sort keeps IDs, hotbar follows merges, no bags inside bags, a full bag cannot be taken off)
## are only what the UI needs to show results and failure reasons. They are NOT the game rules:
## Codex owns those (loot.take, inventory commands); replace this class with the game's
## snapshot + command results.

## Demo catalog: def -> [name, icon id, category, unit grams, stack, rarity 0-4, known price (-1 unknown), max life (0 none)]
const CATALOG := {
	"wood": ["Древесина", "wood", &"wood_stone", 800, 50, 0, 2, 0],
	"stone": ["Камень", "stone", &"wood_stone", 1200, 50, 0, 1, 0],
	"board": ["Доска", "board", &"crafting", 600, 40, 0, 5, 0],
	"fiber": ["Волокно", "fiber", &"crafting", 50, 99, 0, 1, 0],
	"resin": ["Смола", "resin", &"crafting", 100, 50, 1, 6, 0],
	"ore_copper": ["Медная руда", "ore_copper", &"ore_mineral", 1500, 30, 0, 8, 0],
	"ore_iron": ["Железная руда", "ore_iron", &"ore_mineral", 1800, 30, 1, 12, 0],
	"gem_amethyst": ["Аметист", "gem_amethyst", &"ore_mineral", 40, 20, 3, 120, 0],
	"berry": ["Ягоды", "berry", &"plants", 20, 60, 0, 1, 0],
	"mushroom_brown": ["Бурый гриб", "mushroom_brown", &"plants", 60, 40, 0, 2, 0],
	"mushroom_glow": ["Светящийся гриб", "mushroom_glow", &"plants", 50, 40, 2, -1, 0],
	"seed_wheat": ["Семена пшеницы", "seed_wheat", &"seeds", 5, 99, 0, 1, 0],
	"seed_radish": ["Семена редиса", "seed_radish", &"seeds", 5, 99, 0, 1, 0],
	"meat": ["Сырая оленина", "meat", &"food", 500, 20, 0, 6, 0],
	"stew": ["Похлёбка", "stew", &"food", 400, 10, 1, 14, 0],
	"trout": ["Форель", "trout", &"fish", 900, 10, 1, 18, 0],
	"perch": ["Окунь", "perch", &"fish", 450, 10, 0, 9, 0],
	"bait": ["Наживка", "bait", &"bait", 10, 99, 0, 1, 0],
	"arrow": ["Стрела", "weapon.bow_wood", &"ammo", 25, 50, 0, 1, 0],
	"hide_deer": ["Оленья шкура", "hide_deer", &"materials", 2600, 5, 1, 30, 0],
	"antler": ["Рог оленя", "antler", &"materials", 700, 10, 1, -1, 0],
	"bone": ["Кость", "bone", &"materials", 300, 20, 0, 2, 0],
	"sinew": ["Сухожилие", "sinew", &"materials", 60, 30, 1, 7, 0],
	"axe": ["Топор", "tool_axe_2", &"tools", 1600, 1, 1, 40, 84],
	"pick": ["Кирка", "tool_pick_1", &"tools", 2200, 1, 0, 30, 60],
	"rod": ["Удочка", "tool_rod_2", &"tools", 700, 1, 2, 55, 90],
	"knife": ["Нож свежевателя", "weapon.dagger_copper", &"tools", 300, 1, 1, 25, 70],
	"hammer": ["Молот", "tool_hammer", &"tools", 1400, 1, 0, 20, 50],
	"sword": ["Железный меч", "weapon.sword_iron", &"weapons", 1500, 1, 2, 90, 120],
	"ore_coal": ["Уголь", "ore_coal", &"ore_mineral", 400, 50, 0, 2, 0],
	"ingot_copper": ["Медный слиток", "ingot_copper", &"crafting", 900, 20, 0, 20, 0],
	"ingot_iron": ["Железный слиток", "ingot_iron", &"crafting", 1000, 20, 1, 30, 0],
	"nails": ["Гвозди", "nails", &"crafting", 5, 99, 0, 1, 0],
	"leather": ["Выделанная кожа", "leather", &"crafting", 600, 20, 1, 22, 0],
	"cloth": ["Ткань", "cloth", &"crafting", 300, 20, 0, 15, 0],
	"thread": ["Нить", "thread", &"crafting", 20, 99, 0, 2, 0],
	"rope": ["Верёвка", "rope", &"crafting", 250, 20, 0, 6, 0],
	"handle": ["Рукоять", "handle", &"crafting", 200, 20, 0, 4, 0],
	"potion_heal": ["Целебный настой", "potion_heal", &"food", 150, 10, 2, 45, 0],
	"roast_meat": ["Жареная оленина", "roast_meat", &"food", 400, 20, 0, 10, 0],
	"bait_fresh": ["Свежая наживка", "bait", &"bait", 10, 99, 0, 1, 0],
}
const CATEGORY_RU := {
	&"wood_stone": "Дерево и камень", &"crafting": "Ремесло", &"ore_mineral": "Руды и минералы", &"plants": "Травы",
	&"seeds": "Семена", &"food": "Еда", &"fish": "Рыба", &"bait": "Наживка", &"ammo": "Боеприпасы",
	&"materials": "Добыча с туш", &"tools": "Инструменты", &"weapons": "Оружие", &"bags": "Сумки", &"armor": "Броня",
}
const RARITY_RU := ["Обычная", "Необычная", "Редкая", "Эпическая", "Легендарная"]
const QUALITY_RU := ["Грубое", "Обычное", "Хорошее", "Отличное", "Мастерское"]
## Bag fill order for new stacks (TASK-013: stable order): bags that accept the category
## specifically first, then backpack, extra, belt.
const ORDER := {&"profession": 0, &"backpack": 1, &"extra": 2, &"belt": 3}
const CARRY_LIMIT := 40000   ## demo carry limit, grams (strength / talents later)

var containers: Array = []
var items: Array = []
var hotbar: Array = [null, null, null, null, null, null, null, null]
var _next := 100


## Demo hero: field backpack, belt pouch, belt satchel, herbalist bag, some loot.
static func demo() -> VDInvModel:
	var m := VDInvModel.new()
	m.containers.append({"id": "gear", "kind": &"equipped", "owner": "h1"})
	for bag in [["bag.field", "back"], ["bag.pouch", "belt_l"], ["bag.belt_satchel", "belt_r"], ["bag.herbalist", "profession"], ["bag.satchel", "extra"]]:
		m.equip_bag(bag[0], bag[1])
	var fill := [["axe", 1, 1, 61], ["pick", 1, 0, 14], ["rod", 1, 2, 77], ["wood", 6, 1, 0], ["stone", 4, 1, 0],
		["board", 5, 2, 0], ["ore_copper", 2, 1, 0], ["ore_iron", 1, 1, 0], ["gem_amethyst", 1, 3, 0], ["meat", 2, 1, 0],
		["trout", 2, 2, 0], ["stew", 3, 2, 0], ["bait", 40, 1, 0], ["fiber", 9, 1, 0], ["resin", 4, 1, 0]]
	for f in fill:
		m.give(f[0], f[1], f[2], f[3])
	m.give("knife", 1, 1, 58, "bag.belt_satchel")
	m.give("seed_wheat", 24, 1, 0)
	m.give("berry", 15, 1, 0)
	m.give("mushroom_glow", 3, 2, 0)
	m.give("ore_coal", 3, 1, 0)
	m.give("hide_deer", 1, 1, 0)
	m.hotbar = [m.find("axe"), m.find("pick"), m.find("rod"), m.find("knife"), m.find("stew"), m.find("seed_wheat"), null, null]
	return m


func _new_id() -> String:
	_next += 1
	return "i%d" % _next


# ------------------------------------------------------------------ queries

func carry_limit() -> int:
	return CARRY_LIMIT


func is_demo() -> bool:
	return not self is VDInvRemote


## Where a dropped item goes when the player points at a bag, not at a cell: an unfinished stack
## of the same batch first, then the first free cell. -1: no place.
func place_for(item_id: String, cid: String) -> int:
	var it := get_item(item_id)
	for o in in_container(cid):
		if o.id != item_id and o.def == it.def and int(o.quality) == int(it.quality) and int(o.count) < stack_max(o):
			return int(o.slot)
	return free_slot(cid)


func def(d: String) -> Array:
	if CATALOG.has(d):
		return CATALOG[d]
	if VDGear.ITEMS.has(d):
		var g: Dictionary = VDGear.ITEMS[d]
		return [g.name, d, &"bags" if VDGear.is_bag(d) else &"armor", int(g.grams), 1, 1, -1, 0]
	return [d, "unknown", &"", 0, 1, 0, -1, 0]


func name_of(it: Dictionary) -> String:
	return String(def(it.def)[0])


func icon_of(it: Dictionary) -> Texture2D:
	return VDUI.icon(String(def(it.def)[1]))


func category(it: Dictionary) -> StringName:
	return def(it.def)[2]


func unit_grams(it: Dictionary) -> int:
	return int(def(it.def)[3])


func stack_max(it: Dictionary) -> int:
	return int(def(it.def)[4])


## Total count of a def the hero carries (all bags).
func count_of(d: String) -> int:
	var n := 0
	for it in items:
		var c := get_container(String(it["in"]))
		if it.def == d and not c.is_empty() and ORDER.has(c.kind):
			n += int(it.count)
	return n


## Removes `n` of a def from the bags (smallest stacks first). Returns how many were removed.
func consume(d: String, n: int) -> int:
	var list := []
	for it in items:
		var c := get_container(String(it["in"]))
		if it.def == d and not c.is_empty() and ORDER.has(c.kind):
			list.append(it)
	list.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return int(a.count) < int(b.count))
	var left := n
	for it in list:
		var k := mini(left, int(it.count))
		it.count = int(it.count) - k
		left -= k
		if int(it.count) <= 0:
			_retire(it.id, "")
		if left <= 0:
			break
	return n - left


func get_item(id: Variant) -> Dictionary:
	if id == null:
		return {}
	for it in items:
		if it.id == id:
			return it
	return {}


func get_container(id: String) -> Dictionary:
	for c in containers:
		if c.id == id:
			return c
	return {}


func find(d: String) -> Variant:
	for it in items:
		if it.def == d:
			return it.id
	return null


## Bag containers worn, in fill order.
func bags() -> Array:
	var out := []
	for c in containers:
		if ORDER.has(c.kind):
			out.append(c)
	out.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return int(ORDER[a.kind]) < int(ORDER[b.kind]))
	return out


func in_container(cid: String) -> Array:
	var out := []
	for it in items:
		if it["in"] == cid:
			out.append(it)
	return out


func at(cid: String, slot: int) -> Dictionary:
	for it in items:
		if it["in"] == cid and int(it.slot) == slot:
			return it
	return {}


func used(cid: String) -> int:
	return in_container(cid).size()


## Grams of everything the hero carries: bag contents, the bags and worn gear.
func carried_grams() -> int:
	var g := 0
	for it in items:
		var c := get_container(String(it["in"]))
		if not c.is_empty() and (ORDER.has(c.kind) or c.kind == &"equipped"):
			g += int(it.count) * unit_grams(it)
	return g


func bag_grams(cid: String) -> int:
	var g := 0
	for it in in_container(cid):
		g += int(it.count) * unit_grams(it)
	return g


## Can this bag hold the item's category? "" when yes, else the reason.
func accepts(c: Dictionary, it: Dictionary) -> String:
	if not ORDER.has(c.kind):
		return ""
	var cat := category(it)
	if cat == &"bags":
		return "Сумку нельзя положить в сумку"
	var acc: Array = c.get("accepts", [])
	if acc.is_empty() or cat in acc:
		return ""
	var names := []
	for a in acc:
		names.append(String(CATEGORY_RU.get(a, a)).to_lower())
	return "«%s» принимает только: %s" % [c.name, ", ".join(names)]


func free_slot(cid: String) -> int:
	var c := get_container(cid)
	for s in int(c.get("slots", 0)):
		if at(cid, s).is_empty():
			return s
	return -1


# ------------------------------------------------------------------ commands (demo)

func equip_bag(bag_def: String, slot: String) -> String:
	var g: Dictionary = VDGear.ITEMS[bag_def]
	var it := {"id": _new_id(), "def": bag_def, "count": 1, "in": "gear", "slot": slot, "quality": 1, "life": 0}
	items.append(it)
	containers.append({"id": bag_def, "kind": g.kind, "item": it.id, "slots": int(g.slots), "max_grams": int(g.max_grams),
		"accepts": g.accepts, "name": g.name})
	return it.id


## Adds count of a def (demo setup and loot): partial stacks first, then free slots in order.
func give(d: String, count: int, quality := 1, life := 0, only_bag := "") -> Dictionary:
	var it := {"id": "", "def": d, "count": count, "in": "", "slot": -1, "quality": quality, "life": life}
	return _store(it, count, only_bag)


func _store(src: Dictionary, count: int, only_bag := "") -> Dictionary:
	var left := count
	var reason := ""
	var per := unit_grams(src)
	var room := CARRY_LIMIT - carried_grams()
	if per > 0 and room < per:
		return {"ok": false, "moved": 0, "reason": "Перегруз: не хватает %.1f кг" % ((per - room) / 1000.0)}
	var carry_cut := per > 0 and room / per < count
	if per > 0:
		left = mini(left, room / per)
	var order := bags()
	order.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		var sa := 0 if not (a.accepts as Array).is_empty() and category(src) in a.accepts else 1
		var sb := 0 if not (b.accepts as Array).is_empty() and category(src) in b.accepts else 1
		return sa < sb if sa != sb else int(ORDER[a.kind]) < int(ORDER[b.kind]))
	var moved := 0
	var by_weight := false
	# 1) partial stacks of the same batch (def + quality)
	for c in order:
		if only_bag != "" and c.id != only_bag:
			continue
		for it in in_container(c.id):
			if left <= 0:
				break
			if it.def == src.def and int(it.quality) == int(src.quality) and int(it.count) < stack_max(it) and stack_max(it) > 1:
				var n := mini(left, stack_max(it) - int(it.count))
				if _bag_room(c, per) < n:
					by_weight = true
				n = mini(n, _bag_room(c, per))
				it.count = int(it.count) + n
				left -= n
				moved += n
	# 2) new slots
	for c in order:
		if only_bag != "" and c.id != only_bag:
			continue
		var why := accepts(c, src)
		if why != "":
			reason = why
			continue
		while left > 0:
			var s := free_slot(c.id)
			if s < 0:
				break
			var n := mini(left, stack_max(src))
			n = mini(n, _bag_room(c, per))
			if n <= 0:
				by_weight = true
				break
			var it := {"id": _new_id(), "def": src.def, "count": n, "in": c.id, "slot": s, "quality": src.quality, "life": src.life}
			items.append(it)
			left -= n
			moved += n
	if moved < count:
		if carry_cut and left == 0:
			reason = "Перегруз: предел %.0f кг" % (CARRY_LIMIT / 1000.0)
		elif by_weight:
			reason = "Сумки не выдержат больше веса"
		elif reason == "":
			reason = "Нет свободных ячеек"
	return {"ok": moved == count, "moved": moved, "reason": reason if moved < count else ""}


func _bag_room(c: Dictionary, per: int) -> int:
	if per <= 0:
		return 1 << 20
	return maxi(0, (int(c.max_grams) - bag_grams(c.id)) / per)


## Move (all or `count` of) an item to a container slot: empty slot -> move, same batch -> merge,
## other item -> swap if both fit. Returns {ok, reason}.
func move(item_id: String, to_cid: String, to_slot: int, count := -1) -> Dictionary:
	var it := get_item(item_id)
	var c := get_container(to_cid)
	if it.is_empty() or c.is_empty():
		return {"ok": false, "reason": "Нет такого места"}
	if to_slot < 0 or to_slot >= int(c.get("slots", 0)):
		return {"ok": false, "reason": "Нет такой ячейки"}
	var why := accepts(c, it)
	if why != "":
		return {"ok": false, "reason": why}
	var n := int(it.count) if count < 0 else clampi(count, 1, int(it.count))
	var target := at(to_cid, to_slot)
	var per := unit_grams(it)
	if target.is_empty():
		if it["in"] != to_cid and _bag_room(c, per) < n:
			return {"ok": false, "reason": "«%s» не выдержит этот вес" % c.name}
		if n < int(it.count):
			var nid := _new_id()   # split: exactly one new ID
			items.append({"id": nid, "def": it.def, "count": n, "in": to_cid, "slot": to_slot, "quality": it.quality, "life": it.life})
			it.count = int(it.count) - n
		else:
			it["in"] = to_cid
			it.slot = to_slot
		return {"ok": true, "reason": ""}
	if target.id == it.id:
		return {"ok": true, "reason": ""}
	if target.def == it.def:
		if int(target.quality) != int(it.quality):
			return {"ok": false, "reason": "Разные партии (качество) не объединяются"}
		var room := stack_max(target) - int(target.count)
		if room <= 0:
			return {"ok": false, "reason": "Стопка заполнена (%d)" % stack_max(target)}
		var k := mini(room, n)
		if it["in"] != to_cid:
			k = mini(k, _bag_room(c, per))
			if k <= 0:
				return {"ok": false, "reason": "«%s» не выдержит этот вес" % c.name}
		target.count = int(target.count) + k
		it.count = int(it.count) - k
		if int(it.count) <= 0:
			_retire(it.id, target.id)
		return {"ok": true, "reason": "" if k == n else "Перенесено %d из %d: стопка заполнена" % [k, n]}
	# swap
	var from_c := get_container(String(it["in"]))
	var why2 := accepts(from_c, target)
	if why2 != "":
		return {"ok": false, "reason": "Обмен невозможен: " + why2}
	var fs := int(it.slot)
	var fc := String(it["in"])
	it["in"] = to_cid
	it.slot = to_slot
	target["in"] = fc
	target.slot = fs
	return {"ok": true, "reason": ""}


## Splits `n` off an item into the first free slot of the same bag: exactly one new ID.
func split(item_id: String, n: int) -> Dictionary:
	var it := get_item(item_id)
	if it.is_empty() or n <= 0 or n >= int(it.count):
		return {"ok": false, "reason": "Нечего делить", "id": ""}
	var s := free_slot(String(it["in"]))
	if s < 0:
		return {"ok": false, "reason": "В этой сумке нет свободной ячейки", "id": ""}
	var nid := _new_id()
	items.append({"id": nid, "def": it.def, "count": n, "in": it["in"], "slot": s, "quality": it.quality, "life": it.life})
	it.count = int(it.count) - n
	return {"ok": true, "reason": "", "id": nid}


## Sorts a bag by category, name, quality; keeps IDs; merges nothing.
func sort_bag(cid: String) -> void:
	var list := in_container(cid)
	list.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		var ka := "%s|%s|%d" % [category(a), name_of(a), 9 - int(a.quality)]
		var kb := "%s|%s|%d" % [category(b), name_of(b), 9 - int(b.quality)]
		return ka < kb)
	for i in list.size():
		list[i].slot = i


## A bag can come off only if it is empty (TASK-013: a full bag needs a full transfer plan).
func can_unequip(bag_cid: String) -> String:
	var n := used(bag_cid)
	return "" if n == 0 else "Сначала переложите содержимое (%d предм.)" % n


func assign_hotbar(index: int, item_id: Variant) -> void:
	for i in hotbar.size():
		if hotbar[i] == item_id:
			hotbar[i] = null
	hotbar[index] = item_id


func _retire(old_id: String, survivor: String) -> void:
	for i in hotbar.size():
		if hotbar[i] == old_id:
			hotbar[i] = survivor if survivor != "" else null   # hotbar follows the surviving ID
	for k in items.size():
		if items[k].id == old_id:
			items.remove_at(k)
			break


# ------------------------------------------------------------------ loot (demo of loot.take)

## A loot source container (corpse, chest, ground) with items; `revealed` = how many of them a
## search / butchering has uncovered so far.
func add_source(cid: String, kind: StringName, title: String, entries: Array) -> void:
	containers.append({"id": cid, "kind": kind, "name": title, "slots": entries.size(), "revision": 1})
	for i in entries.size():
		var e: Array = entries[i]
		items.append({"id": _new_id(), "def": e[0], "count": e[1], "in": cid, "slot": i, "quality": e[2], "life": e[3] if e.size() > 3 else 0, "price_known": e[4] if e.size() > 4 else true})


## mode "one" | "quantity" | "all". Returns {ok, moved, reason}.
func take(item_id: String, mode: String, quantity := 1) -> Dictionary:
	var it := get_item(item_id)
	if it.is_empty():
		return {"ok": false, "moved": 0, "reason": "Предмета уже нет"}
	var want := 1 if mode == "one" else (clampi(quantity, 1, int(it.count)) if mode == "quantity" else int(it.count))
	var r := _store(it, want)
	if int(r.moved) > 0:
		it.count = int(it.count) - int(r.moved)
		if int(it.count) <= 0:
			items.erase(it)
	return r


func take_all(source_cid: String) -> Dictionary:
	var moved := 0
	var reasons := []
	for it in in_container(source_cid):
		var r := take(it.id, "all")
		moved += int(r.moved)
		if String(r.reason) != "" and String(r.reason) not in reasons:
			reasons.append(r.reason)
	return {"ok": reasons.is_empty(), "moved": moved, "reason": "; ".join(reasons)}


## Snapshot in the TASK-013 shape (for docs / Codex).
func snapshot() -> Dictionary:
	return {"schema": 1, "demo": true, "containers": containers.duplicate(true), "items": items.duplicate(true), "hotbar": hotbar.duplicate()}
