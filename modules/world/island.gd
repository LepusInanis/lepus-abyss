extends RefCounted

# Retain generator 1 for existing islands. Samples depend only on global coordinates, seed and stream.
const VERSION := 7
const Coast:=preload("res://modules/world/coast.gd")
var land:Coast
const LIMITS := {"tree":155,"stone":49}
const MIN_SPACE := 2.55
var town: RefCounted
var room_floor := {}
var room_base:=Vector2.ZERO
var landmarks := {}
var flags: Array[Vector2] = []
var prepared := false
var start_point := Vector2.ZERO
var planned := false
var version: int
var extent: int
var regions: Dictionary[Vector2i, Dictionary] = {}
const SIDE := 12
const FIRST := -2
const END := 2
const SHORE := 0.12
const RADII := {"tree": 0.34, "stone": 0.44, "camp": 0.68}
var key: String
var salt: int
var buckets: Dictionary[Vector2i, Dictionary] = {}
var heights: Dictionary[Vector2i, float] = {}
var objects: Dictionary[String, Dictionary] = {}

func _init(world_key: String, generation: int = VERSION, clearing: bool=false) -> void:
	prepared = generation>=3 and clearing
	version = generation
	extent = END if version == 1 else 4
	key = world_key
	salt = 17
	for byte in key.to_utf8_buffer():
		salt = (salt * 131 + byte) & 0x7fffffff

	land=preload("res://modules/world/coast.gd").new(self)

func sample(x: int, z: int, stream: int) -> float:
	var h := (salt + x * 73856093 + z * 19349663 + stream * 83492791) & 0x7fffffff
	h = ((h ^ (h >> 16)) * 73244475) & 0x7fffffff
	h = ((h ^ (h >> 16)) * 73244475) & 0x7fffffff
	return float(h ^ (h >> 16)) / 2147483648.0

func noise(p: Vector2, stream: int) -> float:
	var base := Vector2i(p.floor())
	var t := p - p.floor()
	t = t * t * (Vector2.ONE * 3.0 - t * 2.0)
	var a := lerpf(sample(base.x, base.y, stream), sample(base.x + 1, base.y, stream), t.x)
	var b := lerpf(sample(base.x, base.y + 1, stream), sample(base.x + 1, base.y + 1, stream), t.x)
	return lerpf(a, b, t.y)

func vertex(cell: Vector2i) -> float:
	if heights.has(cell):
		return heights[cell]
	var p := Vector2(cell)
	if absf(p.y)>=48 and p.x>= -50:
		var local := (p-land.CITY).abs()
		var edge := maxf(local.x,local.y)
		if edge<=35:
			heights[cell] = land.QUAY if edge<=34 else -.78
			return heights[cell]
	if p.x < -48:
		heights[cell] = snappedf(land.height(self,p),0.001)
		return heights[cell]
	var d := p.length()
	var coast := 18.0 + noise(p / 6.0, 1) * 5.0 - d
	var inlet := p.distance_to(Vector2(12, -5)) - 8.0 + (noise(p / 4.0, 2) - 0.5) * 2.5
	var ridge := noise(p / 7.0, 3) * 1.9 + noise(p / 3.0, 4) * 0.5
	if version >= 2:
		coast += 20.0
		var highland := smoothstep(11, 26, d) * smoothstep(0.4,0.78,noise(p / 14,18))
		ridge = ridge * (0.38 + highland) + 3.6 * highland
	var h := minf(minf(coast, inlet) * 0.32, 0.46 + ridge * smoothstep(2, 14, d))
	if prepared:
		h = lerpf(0.54,h,smoothstep(5.0,7.0,d))
	elif version<3:
		h = lerpf(0.54, h, smoothstep(2.5, 5.0, d))
	heights[cell] = snappedf(h, 0.001)
	return heights[cell]

# Same diagonal as the rendered mesh, including at negative coordinates.
func ground(p: Vector2) -> float:
	if p.x>400:
		var tile:Variant=room_floor.get(Vector2i((p-room_base).floor()),true)
		if tile is int:
			var local:=p.x-floorf(p.x)
			var progress:=absi(tile)-1+(local if tile>0 else 1.-local)
			return .54+.12*minf(8,1+floorf(progress*2))
		return .54
	var cell := Vector2i(p.floor())
	var t := p - p.floor()
	var a := vertex(cell)
	var b := vertex(cell + Vector2i.RIGHT)
	var c := vertex(cell + Vector2i.ONE)
	var d := vertex(cell + Vector2i.DOWN)
	if t.x > t.y:
		return a + (b - a) * t.x + (c - b) * t.y
	return a + (d - a) * t.y + (c - d) * t.x

func point(p: Vector2) -> Vector3:
	return Vector3(p.x, ground(p), p.y)

func generate_chunk(chunk: Vector2i) -> void:
	if version>=3:
		plan_regions()
		return
	var start := chunk * SIDE
	for x in range(start.x, start.x + SIDE, 2):
		for z in range(start.y, start.y + SIDE, 2):
			var p := Vector2(x + 0.5 + sample(x, z, 5), z + 0.5 + sample(x, z, 6))
			var kind := "tree" if sample(x, z, 7) < 0.68 else "stone"
			if x == -2 and z == -2:
				p = Vector2(-1.65, -0.65)
				kind = "tree"
			elif x == 0 and z == -2:
				p = Vector2(1.05, -1.6)
				kind = "stone"
			elif p.length() < 3.2 or ground(p) < 0.37 or sample(x, z, 8) > 0.59:
				continue
			if version == 2 and p.length() > 5.5:
				match biome(p):
					"Горы": kind = "stone"
					"Лес": kind = "tree"
					"Луг":
						if sample(x,z,16) < 0.52:
							continue
			insert("%d,%d" % [x, z], kind, p, sample(x, z, 9))

# Plan the finite island once in seed order. Streaming reads the same spatial
# index regardless of the camera route. Legacy islands retain their original IDs.
func plan_regions() -> void:
	if planned:
		return
	planned = true
	if prepared:
		insert("twig-a","tree",Vector2(-1.65,-0.65),0.05)
		insert("gravel","stone",Vector2(1.1,-1.7),0.06)
		insert("twig-b","tree",Vector2(2.9,0.4),0.1)
		insert("oak","tree",Vector2(-4.4,1.0),0.55)
		insert("boulder","stone",Vector2(0.2,-4.5),0.51)
	var counts := {"tree":0,"stone":0}
	for i in 2900:
		var p := Vector2(sample(i,0,410)-0.5,sample(i,1,411)-0.5)*84
		if version>=6 and p.x< -16 and absf(p.y)<1.9:continue
		if p.length_squared()>1722 or (prepared and p.length()<8):
			continue
		var h := ground(p)
		if h<0.35:
			continue
		var forest := noise(p/10,412)
		var ridge := noise(p/8,413)
		var rich := noise(p/5,414)>0.83
		var stone := h>2.35 or ridge>0.69 or sample(i,2,419)<0.09
		var kind := "stone" if stone else "tree"
		var density := (0.53 if ridge>0.64 or h>2.35 else 0.12) if stone else lerpf(0.038,0.73,smoothstep(0.37,0.7,forest))
		# Keep the curated tutorial deposits and sparse loose material for
		# starting without a tool. Use broad forest and scree masks elsewhere.
		if version>=4:
			if not rich and sample(i,1,422)>.67 and sample(i,3,416)>=.18:continue
			if counts[kind]>=(102 if kind=="tree" else 33):continue
		if counts[kind]>=LIMITS[kind] or (not rich and sample(i,2,415)>density):
			continue
		if regions.get(chunk_at(p),{}).size()>=11:
			continue
		var around := 0
		var valid := true
		for id: String in nearby(p,5.5):
			var d := p.distance_squared_to(objects[id].at)
			if d<MIN_SPACE*MIN_SPACE:
				valid = false
				break
			around += int(d<30.25)
		if not valid or around>=(8 if rich else 5):
			continue
		var style := sample(i,3,416)
		insert("r%d"%i,kind,p,maxf(0.76,style) if rich else style)
		counts[kind] += 1
	if not prepared:
		var best := -INF
		for i in 150:
			var p := Vector2.RIGHT.rotated(sample(i,4,417)*TAU)*lerpf(6,30,sample(i,4,418))
			if not clear_at(p,1.4) or ground(p)<0.42:
				continue
			var score := 0.0
			for id: String in nearby(p,12):
				var obj := objects[id]
				if obj.kind=="tree" and obj.style<0.18:
					score = maxf(score,12.0-p.distance_to(obj.at))
			if score>best:
				start_point = p
				best = score
			if score>=5:
				break

func populate() -> void:
	if version>=3:
		plan_regions()
		return
	for x in range(-extent, extent):
		for z in range(-extent, extent):
			generate_chunk(Vector2i(x, z))

func clear_at(p: Vector2, radius: float, over_water: bool = false) -> bool:
	if p.x>400:
		for corner:Vector2 in [Vector2(-1,-1),Vector2(1,1),Vector2(1,-1),Vector2(-1,1)]:
			if not room_floor.has(Vector2i((p-room_base+corner*radius).floor())):return false
		return true
	if town and land.PORT.has_point(p) and town.blocks(p):
		return false
	# Fish can be observed through the surface. Keep solid objects and structures.
	if land.obstruction(p,radius) or (not over_water and deck(p)<SHORE):
		return false
	for id in nearby(p, radius + 0.7):
		var obj := objects[id]
		var center: Vector2 = obj.at
		var limit: float = RADII[obj.kind] + radius
		if p.distance_squared_to(center) < limit * limit:
			return false
	return true

func bucket(p: Vector2) -> Vector2i:
	return Vector2i((p / 5.0).floor())

func insert(id: String, kind: String, p: Vector2, style: float) -> void:
	var cell := bucket(p)
	if not buckets.has(cell):
		buckets[cell] = {}
	buckets[cell][id] = true
	objects[id] = {"kind": kind, "at": p, "style": style}
	var region := chunk_at(p)
	if not regions.has(region):
		regions[region] = {}
	regions[region][id] = true


# Rebuild shallow cuts from the existing removal ledger. Island entries
# are finite. Mainland descriptors live only with their simulation cells.
# They are scenery and never enter resource, collision or save indexes.
const WoodSize := preload("res://modules/game/balance.gd")
var stumps: Dictionary[Vector2i, Dictionary] = {}

func remember_cut(id: String, at: Vector2, style: float) -> void:
	if not WoodSize.size_of(id, style):
		return
	var cell := chunk_at(at)
	if not stumps.has(cell):
		stumps[cell] = {}
	stumps[cell][id] = Vector3(at.x, style, at.y)

func erase(id: String) -> bool:
	if not resolve_resource(id):return false
	if objects[id].kind == "tree":
		remember_cut(id, objects[id].at, objects[id].style)
	if id.begins_with("w"):depleted[id]=true
	return unindex(id)

func unindex(id: String) -> bool:
	if not objects.has(id):
		return false
	regions[chunk_at(objects[id].at)].erase(id)
	var cell:=bucket(objects[id].at)
	buckets[cell].erase(id)
	if buckets[cell].is_empty():buckets.erase(cell)
	return objects.erase(id)

func nearby(p: Vector2, radius: float) -> Array:
	if p.x-radius < -48:
		var a:=chunk_at(p-Vector2.ONE*radius)
		var b:=chunk_at(p+Vector2.ONE*radius)
		for x in range(a.x,b.x+1):
			for z in range(a.y,b.y+1):ensure_region(Vector2i(x,z))
	var first := bucket(p - Vector2.ONE * radius)
	var last := bucket(p + Vector2.ONE * radius)
	var ids := []
	for x in range(first.x, last.x + 1):
		for z in range(first.y, last.y + 1):
			var cell := Vector2i(x, z)
			if buckets.has(cell):
				ids.append_array(buckets[cell].keys())
	return ids

func chunk_at(p: Vector2) -> Vector2i:
	return Vector2i((p / SIDE).floor())

func biome(p: Vector2) -> String:
	var h := ground(p)
	if h < 0.5:
		return "Побережье"
	if p.x< -60:
		if land.region(p)==3:return "Лес"
		if land.region(p) in [4,5]:return "Горы"
	if h > 2.4:
		return "Горы"
	return "Лес" if noise(p / 9.0,21) > 0.55 else "Луг"

func find_at(p: Vector2) -> String:
	if version == 1 or p.length() < 5.5:
		return ""
	var roll := sample(floori(p.x),floori(p.y),77)
	match biome(p):
		"Горы": return "quartz" if roll < 0.16 else ""
		"Лес": return "resin" if roll < 0.19 else ""
		"Побережье": return "shell"
		_: return "fiber" if roll < 0.13 else ""

# One weather decision shared by the presentation and the survival simulation.
func forecast(p: Vector2, clock: float, override_mode: int) -> int:
	if override_mode:
		return override_mode
	var roll := sample(int(clock*8),0,234)
	if roll<0.27:
		return 3 if biome(p)=="Горы" else 2
	return 4 if roll<0.39 else 1

const Land := preload("res://modules/world/frontier.gd")
var distant := {}
var depleted := {}
var focus := Vector2i.MAX
var discoveries := {}
func resource_id(cell: Vector2i,index:int) -> String:
	return "w%d:%d:%d"%[cell.x,cell.y,index]

func ensure_region(cell:Vector2i) -> void:
	if distant.has(cell) or not Land.valid_cell(cell):return
	var ids:Array[String]=[]
	var list:=land.deposits(self,cell)
	for i in list.size():
		var id:=resource_id(cell,i)
		var row:Array=list[i]
		if id in depleted:
			if row[1] in ["wood","ash"]:
				remember_cut(id,row[0],row[2])
			continue
		insert(id,"tree" if row[1] in ["wood","ash"] else "stone",row[0],row[2])
		objects[id].resource=row[1]
		ids.append(id)
	distant[cell]=ids

func resolve_resource(id:String) -> bool:
	if id.begins_with("w") and id.length()<20 and id.count(":")==2:
		var cell:=Vector2i(id.substr(1).get_slice(":",0).to_int(),id.get_slice(":",1).to_int())
		if not Land.valid_cell(cell):return false
		ensure_region(cell)
	return id in objects

func prune(center: Vector2i) -> void:
	for c:Vector2i in distant.keys():
		if maxi(absi(c.x-center.x),absi(c.y-center.y))>4:
			for id:String in distant[c]:
				if objects.has(id):unindex(id)
			distant.erase(c)
			stumps.erase(c)
			if regions.get(c,{}).is_empty():regions.erase(c)
	if heights.size()>18000:heights.clear()

func stream_around(p:Vector2) -> void:
	if p.x>400:return
	var cell:=chunk_at(p)
	if cell==focus:return
	focus=cell
	prune(cell)
	if cell.x<= -3:
		for x in range(cell.x-2,cell.x+3):
			for z in range(cell.y-2,cell.y+3):ensure_region(Vector2i(x,z))
	discoveries[str(land.region(p))]=true

func deck(p:Vector2) -> float:
	var h:=ground(p)
	if land.bridge(p) and h<0.32:return 0.32
	return h
