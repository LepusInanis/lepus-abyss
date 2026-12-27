extends RefCounted
## World metres. Region zero keeps its original seed, resources and shoreline.
# A sheltered port built out into formerly unwalkable water. The old arch
# remains on the west road, so no legacy foundations or veins are displaced.
const CITY := Vector2(-14,-83)
const PORT := Rect2(-48,-117,68,68)
const PATROL := Rect2(-57,-120,80,73)
const WEST := Vector2(-48,-83)
const JUNCTION := Vector2(-54,0)
const TURN := Vector2(-54,-83)
const QUAY := .32
const GATE := Vector2(-96,0)
const RUIN := Vector2(-161,-26)
const LAKE := Vector2(-102,14)
const GUARD := Rect2(-108,-11,24,22)
const MIN_CELL := Vector2i(-89,-42)
const MAX_CELL := Vector2i(-5,41)
const WALLS := [Rect2(-169,-34,16,0.8),Rect2(-169,-34,0.8,16),Rect2(-153.8,-34,0.8,16),
	Rect2(-169,-18.8,6.6,0.8),Rect2(-159.6,-18.8,6.6,0.8)]
const MINES := {Vector2(-65,-3):"ore",Vector2(-68,-4):"ore",Vector2(-65,3):"copper_ore",
	Vector2(-77,3):"ash",Vector2(-161,-30):"moonstone",Vector2(-166,-29):"ore"}
const NAMES := ["Остров","Переправа","Долина Прилива","Ясеневый бор","Медные кряжи","Седые высоты","Озёрный край","Руины маяка"]
const BOUNDS := Rect2(-1068,-504,1008,1008)
static func region(p: Vector2) -> int:
	if PATROL.has_point(p): return 2
	if p.x> -48: return 0
	if p.x> -60: return 1
	if RUIN.distance_to(p)<11: return 7
	if p.y< -145: return 5
	if p.y>160: return 6
	if p.x< -480 or p.y< -46: return 4
	if p.x< -123 or p.y>50: return 3
	return 2

static func bridge(p: Vector2) -> bool:
	if absf(p.x+54)<1.32 and p.y>= -84.32 and p.y<=0:return true
	if p.x>= -63 and p.x<= -46 and absf(p.y+83)<1.32:return true
	return p.x<= -16 and p.x>= -64 and absf(p.y)<1.28

static func road(p: Vector2) -> float:
	return absf(p.y-1.25*sin((p.x+96)*0.16)) if p.x< -64 and p.x> -130 else INF

static func protected(p: Vector2) -> bool:
	return GUARD.has_point(p) or PATROL.has_point(p)

static func obstruction(p: Vector2, radius: float) -> bool:
	if PATROL.has_point(p):
		var local := (p-CITY).abs()
		if absf(local.y-33.5)<.45+radius and local.x<34:return true
		if absf(local.x-33.5)<.45+radius and local.y<34:
			return p.x>CITY.x or local.y>1.19-radius
		return absf(p.x-WEST.x)<.84+radius and absf(local.y-2)<.88+radius
	if p.distance_squared_to(RUIN)<170:
		for wall: Rect2 in WALLS:
			if wall.grow(radius).has_point(p): return true
	return absf(p.x-GATE.x)<0.84+radius and absf(absf(p.y)-2)<0.88+radius

static func height(w: RefCounted,p: Vector2) -> float:
	if not BOUNDS.has_point(p): return -3
	var coast := minf(minf(-60-p.x,p.x+1068),504-absf(p.y))
	var water := p.distance_to(LAKE)-6.5
	var lake_factor := smoothstep(90,210,p.y)
	var n: float = w.noise(p/38,606)
	var s: float = w.noise(p/9,607)
	var hills := maxf(smoothstep(410,560,-p.x),smoothstep(70,190,-p.y))
	var relief := 0.38 + 1.5*n+s*0.39+6*hills*smoothstep(0.32,0.88,n)
	var ponds: float = w.noise(p/54,608)
	relief -= smoothstep(0.62-0.24*lake_factor,0.93-0.26*lake_factor,ponds)*4.6*smoothstep(130,180,p.length())
	relief = lerpf(0.58,relief,smoothstep(1.1,4,road(p)))
	relief = lerpf(1.35,relief,smoothstep(10,17,RUIN.distance_to(p)))
	relief = lerpf(0.59,relief,smoothstep(6,10,p.distance_to(GATE)))
	return minf(relief,minf((coast+3.5*(s-0.5))*0.33,water*0.32))

static func deposits(w: RefCounted,cell: Vector2i) -> Array:
	var entries := []
	var resolved:RefCounted=w.land
	for p: Vector2 in resolved.MINES:
		if w.chunk_at(p)==cell: entries.append([p,resolved.MINES[p],0.6])
	var origin := Vector2(cell)*12
	var biome:int = resolved.region(origin+Vector2(6,6))
	var vein: float = w.sample(cell.x,cell.y,630)
	var places := 7 if biome==3 else 4
	# Only new worlds. Geology/woodland is correlated across adjacent
	# sectors. Leave prospectors a chance in the gaps, keep guaranteed mines.
	var cluster:=.5
	if w.version>=4:
		cluster=w.noise(origin/28,668)
		if biome in [4,5]:cluster=w.noise(origin/21,669)
		places=ceili(places*lerpf(.21,1.0,smoothstep(.32,.8,cluster)))
		# Natural clearings between productive belts. Keep starter windfall
		# and the guaranteed veins outside this distribution entirely.
		if w.version>=5 and cluster<.29 and biome in [3,4,5]:
			places=0
	if w.version>=7 and biome in [4,5]:
		# Sparse scree in bare cols, productive pockets on wooded ledges.
		places=0 if cluster<.19 else maxi(places,2)
	for i in places:
		var p := origin+Vector2(1.55,1.55)+8.9*Vector2(w.sample(cell.x,cell.y,610+i),w.sample(cell.x,cell.y,620+i))
		if resolved.road(p)<2.1 or resolved.spur(p)<1.65 or resolved.bridge(p) or resolved.protected(p) or p.distance_to(resolved.RUIN)<12 or p.x> -63 or w.ground(p)<0.34:continue
		if p.x> -85 and absf(p.y)<7:continue
		var clear:=true
		for e:Array in entries:
			if p.distance_to(e[0])<3.0:clear=false
		if not clear:continue
		var roll:float=w.sample(cell.x,cell.y,i+648)
		var rock := biome in [4,5] or (vein<0.19 and biome!=3)
		if w.version>=4 and biome==2:rock=w.noise(p/19,670)>.65
		if w.version>=7 and biome in [4,5]:
			if roll>.69:continue
			var height:float=w.ground(p)
			var sheltered:=1.0-smoothstep(3.2,6.6,height)
			var woods:=smoothstep(.19,.76,w.noise(p/26,2394))
			var item:="stone"
			if w.sample(cell.x,cell.y,i+2380)<sheltered*(.21+.53*woods):
				item="ash" if biome==4 and vein>.78 else "wood"
			elif vein<.017 and biome==5 and i==0:
				item="moonstone"
			elif w.sample(cell.x,cell.y,i+2370)<.09+.49*smoothstep(.57,.84,cluster):
				item="copper_ore" if biome==4 else "ore"
			entries.append([p,item,.31+w.sample(cell.x,cell.y,640+i)*.68])
			continue
		if roll>(0.89 if biome==3 else 0.55):continue
		var item := "wood"
		if rock:
			item = "copper_ore" if biome==4 else "ore"
			if vein<0.025 and biome==5: item="moonstone"
			elif roll>0.37:item="stone"
		elif biome==3 and vein>0.5:
			item="ash"
		entries.append([p,item,0.31+w.sample(cell.x,cell.y,640+i)*0.68])
	# Keep three pieces of windfall on the sheltered verge, not on the
	# walkable centreline. Append last so IDs of mines stay stable.
	if w.version>=4 and cell.x in [-6,-7] and cell.y in [-1,0]:
		for x:float in [-68.,-75.,-82.]:
			var verge:Vector2=resolved.verge[roundi((-68.-x)/7)] if w.version>=6 else Vector2(x,1.25*sin((x+96)*.16)+1.42)
			if w.chunk_at(verge)==cell: entries.append([verge,"wood",.08])
	return entries

static func valid_cell(cell: Vector2i) -> bool:
	return cell.x>=MIN_CELL.x and cell.x<=MAX_CELL.x and cell.y>=MIN_CELL.y and cell.y<=MAX_CELL.y
