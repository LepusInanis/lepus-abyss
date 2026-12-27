extends RefCounted

const Island := preload("res://modules/world/island.gd")
const PIECES := preload("res://modules/game/balance.gd").PIECES
const TILES := ["base", "floor", "roof"]
const EDGES := ["wall", "door", "window", "fence"]
const LOOSE := ["camp", "bench","lab","press", "fire", "chest", "forge", "furnace"]
const INTERACTION_RANGE := 2.45
const LIMIT := 256
const SPAN := 3 # hops from the first supported roof. Two metres per bay.
var parts: Array[Dictionary] = []
var revision := 0
var geology:RefCounted
var wall_area:=extent(Island.Land.WALLS)
var walls:=Island.Land.WALLS:
	set(value):
		walls=value
		wall_area=extent(value)

static func extent(rows:Array)->Rect2:
	var bounds:=Rect2()
	if rows:
		bounds=rows[0]
		for box:Rect2 in rows:bounds=bounds.merge(box)
	return bounds

static func align(kind: String, p: Vector2, turn: int, free: bool) -> Vector2:
	if kind in LOOSE:
		return p if free else p.round()
	var offset := Vector2.ZERO
	if kind in EDGES:
		offset = Vector2.DOWN if turn % 2 == 0 else Vector2.RIGHT
	return (p - offset).snapped(Vector2(2, 2)) + offset

static func half(kind: String, turn: int) -> Vector2:
	if kind=="post":
		return Vector2.ONE*0.14
	var r := Vector2(0.96, 0.09) if kind in EDGES else Vector2(0.46, 0.34)
	if kind == "camp":
		r = Vector2.ONE*0.98
	if kind in ["bench","lab","forge"]:
		r = Vector2(0.61, 0.39)
	if kind in TILES:
		r = Vector2.ONE * 0.97
	return r if turn % 2 == 0 else Vector2(r.y, r.x)

static func overlaps(p: Vector2, a: Vector2, q: Vector2, b: Vector2) -> bool:
	var d := (p - q).abs() - a - b
	return d.x < -0.001 and d.y < -0.001

func blocked(p: Vector2, radius: float) -> bool:
	for part in parts:
		if part.kind in TILES or part.open:
			continue
		if overlaps(p, Vector2.ONE * radius, part.at, half(part.kind, part.turn)):
			return true
	return false

# Same test for the prompt and the final transfer. Ignore the target door
# itself, never a closed door between the player and a different object.
func reachable(p: Vector2, q: Vector2, target: int=-1) -> bool:
	# Use the actual ruin perimeter, even on a coast east of the old landmark.
	if geology and not geology.passage(p,q):return false
	if wall_area.intersects(Rect2(p,q-p).abs(),true):
		for box:Rect2 in walls:
			if AABB(Vector3(box.position.x,-1,box.position.y),Vector3(box.size.x,2,box.size.y)).intersects_segment(Vector3(p.x,0,p.y),Vector3(q.x,0,q.y))!=null:return false
	for i in parts.size():
		var wall := parts[i]
		if i==target or wall.kind not in EDGES or wall.open:
			continue
		if p.distance_squared_to(wall.at)>pow(p.distance_to(q)+1.1,2):
			continue
		var extent := half(wall.kind,wall.turn)
		if AABB(Vector3(wall.at.x-extent.x,-1,wall.at.y-extent.y),Vector3(2*extent.x,2,2*extent.y)).intersects_segment(Vector3(p.x,0,p.y),Vector3(q.x,0,q.y))!=null:
			return false
	return true

func closest(p: Vector2, kinds: Array, distance: float = INTERACTION_RANGE) -> int:
	var index := -1
	for i in parts.size():
		var part := parts[i]
		if not part.kind in kinds:
			continue
		var d := p.distance_to(part.at)
		if d <= distance and (not (part.kind in ["bench","lab","fire","chest","forge","furnace","door"]) or reachable(p,part.at,i)):
			distance = d
			index = i
	return index

func snap(kind: String, p: Vector2, turn: int, free: bool) -> Vector2:
	var point := align(kind,p,turn,free)
	if kind in ["wall","door","window"]:
		var distance := 1.55
		var axis := Vector2.DOWN if turn%2==0 else Vector2.RIGHT
		for part in parts:
			if part.kind!="base":
				continue
			for edge: Vector2 in [part.at+axis,part.at-axis]:
				if edge.distance_to(p)<distance:
					distance = edge.distance_to(p)
					point = edge
	return point

# Recompute a multi-source wave for previews, demolition and deserialization.
# No section can lend strength until it is connected to a grounded support.
func supported(extra: Variant=null, exclude: int=-1) -> bool:
	var roof := {}
	var decks := {}
	var roots := {}
	for i in parts.size():
		if i==exclude:
			continue
		var piece := parts[i]
		var p: Vector2 = piece.at
		match piece.kind:
			"floor","base": decks[p] = true
			"roof": roof[p] = true
			"post": roots[p] = true
			"wall","door","window":
				var n := Vector2.DOWN if piece.turn%2==0 else Vector2.RIGHT
				roots[p+n] = true
				roots[p-n] = true
	if extra!=null:
		roof[extra] = true
	var layer: Array[Vector2] = []
	for p: Vector2 in roof:
		if not decks.has(p):
			return false
		if roots.has(p):
			layer.append(p)
	for p in layer:
		roof.erase(p)
	for i in SPAN:
		if roof.is_empty() or layer.is_empty():
			break
		var next: Array[Vector2] = []
		for p in layer:
			for dir: Vector2 in [Vector2.RIGHT,Vector2.LEFT,Vector2.UP,Vector2.DOWN]:
				var q := p+dir*2
				if roof.erase(q):
					next.append(q)
		layer = next
	return roof.is_empty()

func problem(island: Island, hero: Vector2, kind: String, p: Vector2, turn: int, loading: bool = false, reach: float = 4.5) -> String:
	if not loading and (island.land.protected(p) or p.distance_to(island.land.RUIN)<12):
		return "Строительство в охраняемой зоне и руинах запрещено"
	if not loading and island.version>=6:
		for door:Vector2 in island.land.doors.values():
			if p.distance_to(door)<3.5:return "Оставьте свободный проход к входу"
	if parts.size() >= LIMIT:
		return "Достигнут предел построек"
	if not loading and hero.distance_to(p) > reach:
		return "Подойдите ближе"
	var r := half(kind, turn)
	if not loading and not kind in TILES and overlaps(p, r, hero, Vector2.ONE * 0.3):
		return "Отойдите от места строительства"
	if not loading and kind in ["wall","door","window"] and closest(p,["base"],1.01)<0:
		return "Поставьте у края фундамента"
	if not loading and kind in ["roof","post"] and closest(p,["base","floor"],0.01)<0:
		return "Положите пол или фундамент"
	if not loading and kind=="roof" and not supported(p):
		return "Начните от стены или стойки · до %d секций по ребру"%SPAN
	for axis: Vector2 in [Vector2.ONE, -Vector2.ONE, Vector2(1,-1), Vector2(-1,1), Vector2.ZERO]:
		var h := island.ground(p + axis * r)
		if h < 0.13 or absf(h - island.ground(p)) > 0.19:
			return "Нужна ровная сухая земля"
	for id in island.nearby(p, 2.0):
		var o := island.objects[id]
		if overlaps(p, r, o.at, Vector2.ONE * Island.RADII[o.kind]):
			return "Мешает объект мира"
	for part in parts:
		if not overlaps(p, r, part.at, half(part.kind, part.turn)):
			continue
		if kind in TILES or part.kind in TILES:
			if kind != part.kind:
				continue
		elif kind in EDGES and part.kind in EDGES and turn % 2 != part.turn % 2:
			continue
		return "Здесь уже занято"
	return ""

func add(kind: String, p: Vector2, turn: int) -> void:
	parts.append({"kind":kind, "at":p, "turn":turn, "open":false, "stock":{}, "fuel":0.0, "lit":false})
	revision += 1

func place(island: Island, hero: Vector2, bag: Dictionary, kind: String, p: Vector2, turn: int, reach: float = 4.5, quote: Dictionary={}) -> String:
	if not PIECES.has(kind) or turn < 0 or turn > 3 or p != align(kind, p, turn, true):
		return "Неверная привязка"
	var reason := problem(island, hero, kind, p, turn, false, reach)
	if reason != "":
		return reason
	var cost: Dictionary = quote if quote else PIECES[kind][1]
	for key: String in cost:
		if bag.get(key, 0) < cost[key]:
			return "Не хватает материалов"
	for key: String in cost:
		bag[key] -= cost[key]
	add(kind, p, turn)
	return ""

func dismantle(index: int, bag: Dictionary, capacity: Callable=Callable()) -> String:
	if index < 0 or index >= parts.size():
		return "Выберите постройку"
	var part := parts[index]
	if part.kind in ["base","floor"] and closest(part.at,["post"],0.01)>=0:
		return "Сначала снимите стойку"
	if part.kind=="base" and closest(part.at,["wall","door","window"],1.01)>=0:
		return "Сначала снимите стены"
	if part.lit:
		return "Сначала потушите огонь"
	if part.stock or part.get("box",{}):
		return "Сначала освободите сундук"
	if part.kind in ["post","roof","wall","door","window","floor","base"] and not supported(null,index):
		return "Крыша потеряет опору · добавьте стойку или снимите дальние секции"
	var cost: Dictionary = PIECES[part.kind][1]
	var left := maxi(1, int((cost.get("wood", 0) + cost.get("stone", 0)) / 2.0))
	var returned := bag.duplicate()
	for key: String in cost:
		var amount := mini(left, cost[key])
		if cost.size() > 1 or cost[key] > 1:
			returned[key] = returned.get(key,0)+amount
		left -= amount
	if capacity.is_valid():
		var reason: String = capacity.call(returned)
		if reason:
			return reason
	bag.merge(returned,true)
	parts.remove_at(index)
	revision += 1
	return ""

func toggle(index: int, hero: Vector2) -> bool:
	var part := parts[index]
	if part.kind != "door" or (part.open and overlaps(hero, Vector2.ONE * 0.3, part.at, half("door", part.turn))):
		return false
	part.open = not part.open
	revision += 1
	return true

func transfer(index: int, bag: Dictionary, item: String, deposit: bool) -> bool:
	var part := parts[index]
	if part.kind != "chest" or part.has("box") or not item in ["wood", "stone"]:
		return false
	var source: Dictionary = bag if deposit else part.stock
	var dest: Dictionary = part.stock if deposit else bag
	if source.get(item, 0) <= 0:
		return false
	dest[item] = dest.get(item, 0) + 1
	source[item] -= 1
	if not deposit and source[item] == 0:
		source.erase(item)
	return true

func encode() -> Array:
	var data := []
	for part in parts:
		var row := [part.kind, part.at.x, part.at.y, part.turn, part.open, part.stock]
		if part.has("box"):
			row.append(part.box)
		if part.kind=="fire":
			row.append_array([part.fuel,part.lit])
		data.append(row)
	return data

func restore(data: Variant, island: Island, hero: Vector2) -> bool:
	if not data is Array or data.size() > LIMIT:
		return false
	for row: Variant in data:
		if not row is Array or row.size() not in [6,7,8] or not row[0] is String or not PIECES.has(row[0]):
			return false
		for i in [1, 2, 3]:
			if not row[i] is float or not is_finite(row[i]) or absf(row[i]) > 1068:
				return false
		var p := Vector2(row[1], row[2])
		var turn := int(row[3])
		if turn < 0 or turn > 3 or turn != row[3] or p != align(row[0], p, turn, true):
			return false
		if not row[4] is bool or (row[4] and row[0] != "door") or not row[5] is Dictionary:
			return false
		if problem(island, hero, row[0], p, turn, true) != "":
			return false
		add(row[0], p, turn)
		parts.back().open = row[4]
		if row.size()==7:
			const Parcel := preload("res://modules/game/parcel.gd")
			if row[0]!="chest" or not row[6] is Dictionary or row[6].size()>Parcel.SLOTS:
				return false
			var box := {}
			for addr: String in row[6]:
				var packet := Parcel.decode(row[6][addr])
				if not Parcel.valid_box(addr) or not packet:
					return false
				box[addr] = packet
			parts.back().box = box
		if row.size()==8:
			if row[0]!="fire" or not row[7] is bool or not row[6] is float or not is_finite(row[6]):
				return false
			if row[6]<0 or row[6]>preload("res://modules/game/balance.gd").FUEL_MAX or (row[7] and row[6]==0):
				return false
			parts.back().fuel = row[6]
			parts.back().lit = row[7]
		for key: String in row[5]:
			var count: Variant = row[5][key]
			if row[0] != "chest" or not key in ["wood","stone"] or not count is float or count < 1 or count > 100000 or count != floorf(count):
				return false
			parts.back().stock[key] = int(count)
	for piece in parts:
		if piece.kind=="post" and closest(piece.at,["floor","base"],0.01)<0:
			return false
	return supported() and not blocked(hero, 0.29)
