extends RefCounted

const Island := preload("res://modules/world/island.gd")
const Site := preload("res://modules/game/settlement.gd")
const Frontier := preload("res://modules/game/frontier_fauna.gd")
const STEP := 0.2
const NEAR := 18.0
# Group order defines persistent IDs. Extend via a save migration.
const GROUPS := [
	["rabbit",3,Vector2(-3,2)],["deer",3,Vector2(-6,-4)],["robin",3,Vector2(2,3)],
	["perch",4,Vector2(6,-5)],["gull",2,Vector2(3,-6)],["fox",1,Vector2(-11,4)],
	["boar",3,Vector2(-4,12)],["wolf",2,Vector2(-19,-12)],["rabbit",3,Vector2(-17,14)],
	["deer",3,Vector2(13,19)],["fox",1,Vector2(18,13)],["boar",2,Vector2(-22,-2)],
	["trout",4,Vector2(13,-9)],["rabbit",3,Vector2(9,-19)],["wolf",2,Vector2(12,-24)]
]
const MODES := ["idle","alert","walk","run","flee","hunt","sleep","eat","drink","forage","water","rest","flock"]
const PREDATORS := ["fox","wolf"]
const AQUATIC := ["trout","perch"]
const BIRDS := ["gull","robin"]

class Creature:
	var id: int
	var kind: String
	var leader: int
	var home: Vector2
	var pos: Vector2
	var dir := Vector2.DOWN
	var speed := 0.0
	var state := "idle"
	var hunger := 0.0
	var thirst := 0.0
	var absent := 0.0
	var alarm := 0.0
	var flight := 0.0
	var health := 3
	var fish := false
	var bird := false
	var radius := 0.2
	var regional := false
	var variant := "common"
	var elite := false
	var retired := false
	var winding := false

	var boss := ""
	var sequence := 0
	# Sight and position belong to the simulation, not to the render LOD.
	var route:=PackedVector2Array()
	var post:=0
	var anchor:=Vector2.INF
	var last_heading:=Vector2.ZERO
	var search:=0.
	var returning:=false
	var route_age:=0.
	var turn:=Vector2.ZERO
	var chase := 0.0
	var last_seen := Vector2.ZERO
	var watched := false
	var poise := 0.0
	var repels := 0
	var misses := 0
	var surge := 0.0

	func witness(hero:Vector2) -> void:
		if not watched:anchor=home if regional else pos
		if watched:
			last_heading=(hero-last_seen).limit_length(.8)
			var retreat := last_heading.dot(pos.direction_to(hero))
			chase=clampf(chase+clampf(retreat,-.55,.55)-.06,0,1.8)
		watched=true
		search=0.
		returning=false
		last_seen=hero

	func forget() -> void:
		watched=false
		last_heading=Vector2.ZERO
		search=0.
		chase=0
		misses=0
		repels=0
		poise=0
		surge=0
	var braced := false
	var instance := false
	var silenced := false
	var relic := ""
	const HP := {"rabbit":3,"fox":7,"deer":13,"boar":29,"wolf":22,"bandit":26,"ooze":12,"borer":18,"revenant":26,"sentinel":42,"elder":28}
	func max_health() -> int:
		if boss in ["mine","crypt"]:return 72 if boss=="mine" else 82
		return HP.get(kind,Frontier.ROLES.get(kind,{}).get("hp",3))+(9 if elite else 0)

	func old_cap() -> int:
		return int(Frontier.ROLES.get(kind,{}).get("hp",3))+(2 if elite else 0)

	func reach() -> float:
		if boss:return 4.3
		if kind=="boar":return 3.9
		return Frontier.ROLES.get(kind,{}).get("reach",1.55)

	func windup() -> float:
		return Frontier.ROLES.get(kind,{}).get("delay",.8)

	func damage() -> int:
		return int(Frontier.ROLES.get(kind,{}).get("damage",{"wolf":19,"boar":26,"deer":12}.get(kind,12)))+(5 if elite else 0)+(6 if boss else 0)

	func qualifier() -> String:
		if boss:return {"mine":"Бурильщик · ","crypt":"Смотритель · "}.get(boss,"Владыка · ")
		if elite:
			return "Элитный "
		return {"albino":"Белый ","unique":"Лунный ","regional":"Горный "}.get(variant,"")

	# Canonical precision keeps threshold decisions stable across JSON parsers.
	func normalize() -> void:
		hunger = snappedf(hunger,0.000001)
		thirst = snappedf(thirst,0.000001)
		alarm = snappedf(alarm,0.000001)
		absent = snappedf(absent,0.000001)
		flight = snappedf(flight,0.000001)
		speed = snappedf(speed,0.000001)

var last_step:=Vector2.INF
var quiet:=false
var noise:=0.
var plans:=0
var underworld:=false
var expanded := false
var nightfall := false
var world: Island
var animals: Array[Creature] = []
var shores: Array[Vector2] = []
var ticks := 0
var elapsed := 0.0
var aggression := 0
var near_count := 0
var far_count := 0

var perks := {}
var journal:=preload("res://modules/game/field_schools.gd").new()

func _init(source: Island, cavern:bool=false) -> void:
	world = source
	underworld=cavern
	if cavern:return
	var groups := GROUPS
	if world.version>=3:
		var predator := "wolf" if world.sample(0,0,510)<0.5 else "boar"
		var bird := "gull" if world.sample(1,0,510)<0.5 else "robin"
		var fish := "trout" if world.sample(2,0,510)<0.5 else "perch"
		groups = [["rabbit",2,Vector2(-10,6)],["deer",2,Vector2(-18,-12)],
			[bird,1,Vector2(16,6)],[fish,1,Vector2(12,-5)],["fox",1,Vector2(19,15)],
			[predator,1,Vector2(0,27)]]
		if world.start_point.distance_to(groups.back()[2])<20:
			groups.back()[2] = Vector2(-18,-20)
	if world.version>=5:
		# Use the same habitat search and tutorial exclusion as the founder
		# groups. Older worlds keep their exact population and row offsets.
		groups.append_array([["rabbit",2,Vector2(-23,4)],["robin",2,Vector2(5,12)],
			["deer",2,Vector2(-13,19)],["fox",1,Vector2(6,-19)]])
	for group in groups:
		var first := animals.size()
		var center: Vector2 = group[2]
		if world.version == 1 and center.length() > 15:
			center *= 0.6
		for i in group[1]:
			var a := Creature.new()
			a.kind = group[0]
			a.id = animals.size()
			a.health = a.max_health()
			a.leader = first
			a.bird = a.kind in BIRDS
			a.fish = a.kind in AQUATIC
			if a.kind in ["deer","wolf","boar"]:
				a.radius = 0.34
			a.home = habitat(a,center)
			if i == 0:
				center = a.home
			a.pos = a.home
			a.hunger = world.sample(a.id,3,101)*0.72
			a.thirst = world.sample(a.id,4,101)*0.75
			a.dir = Vector2.RIGHT.rotated(world.sample(a.id,5,101)*TAU)
			a.normalize()
			animals.append(a)

func open_frontier() -> void:
	if expanded:
		return
	expanded = true
	for slot: Array in Frontier.sites(world):
		var a := Creature.new()
		a.id = animals.size()
		a.leader = a.id
		a.regional = true
		a.kind = slot[0]
		a.home = slot[1]
		a.pos = a.home
		a.variant = slot[2]
		a.elite = slot[3]
		a.health = a.max_health()
		a.radius = .35 if a.kind in Frontier.ROLES or a.kind=="deer" else .21
		animals.append(a)

# 5x5 ring. On a continuous approach every reused slot has been outside
# combat AND rendering distance for >40 metres. Never compact the array.
const RangeSites:=preload("res://modules/game/range_sites.gd")
var range_start:=-1
var range_center:=RangeSites.UNSET
var territories:Dictionary[int,int]={}
var recoveries:Dictionary[int,Array]={}

func stream_range(cell:Vector2i,site:Site=null)->void:
	if cell==range_center:return
	range_center=cell
	if range_start<0:
		range_start=animals.size()
		for offset in RangeSites.COUNT:animals.append(Creature.new())
	for key:int in recoveries.keys():
		if recoveries[key][0]<=ticks:recoveries.erase(key)
	for x in range(cell.x-2,cell.x+3):
		for z in range(cell.y-2,cell.y+3):
			var tile:=Vector2i(x,z)
			for i in 2:
				var id:=range_start+RangeSites.slot(tile,i)
				var key:=RangeSites.key(tile,i)
				if territories.get(id,-1)==key:continue
				var old:=animals[id]
				if territories.has(id) and not old.retired and (old.absent>0 or old.health<old.max_health()):
					# Wounds heal off screen. Death uses the original respawn
					# interval, so crossing a sector cannot reset a hunt.
					var wait:=ceili(old.absent/STEP) if old.absent>0 else 300
					recoveries[territories[id]]=[ticks+wait,0 if old.absent>0 else old.health]
				territories[id]=key
				var a:=Creature.new()
				animals[id]=a
				a.id=id
				a.leader=id
				a.regional=true
				var found:=RangeSites.find(world,tile,i,animals,range_start)
				if not found:
					a.retired=true
					a.absent=180
					continue
				a.kind=found[0]
				a.pos=found[1]
				a.home=a.pos
				a.elite=found[2]
				a.health=a.max_health()
				a.radius=.35 if a.kind in Frontier.ROLES or a.kind=="deer" else .21
				if recoveries.has(key):
					var row:=recoveries[key]
					if row[1]==0:a.absent=(row[0]-ticks)*STEP
					else:a.health=mini(a.health,row[1])
					recoveries.erase(key)
				if site and site.blocked(a.home,a.radius):a.absent=maxf(5.,a.absent)

func restore_range(data:Dictionary)->bool:
	var info:Variant=data.get("range")
	if world.version<7 or not expanded or not info is Array or info.size()!=3 or not info[2] is Array:return false
	for i in 2:
		if not bounded(info[i],-51,25) or info[i]!=floorf(info[i]):return false
	var cell:=Vector2i(info[0],info[1])
	if not RangeSites.LAND.BOUNDS.grow(65).intersects(Rect2(Vector2(cell)*RangeSites.SIZE,Vector2.ONE*RangeSites.SIZE)):return false
	stream_range(cell)
	for r:Variant in info[2]:
		if not r is Array or r.size()!=3:return false
		for i in 3:
			if not bounded(r[i],0,[32768,ticks+900,100][i]) or r[i]!=floorf(r[i]):return false
		var key:=int(r[0])
		if recoveries.has(key) or territories.values().has(key) or r[1]<=ticks:return false
		recoveries[key]=[int(r[1]),int(r[2])]
	return true

func allowed(a: Creature, p: Vector2, site: Site = null) -> bool:
	if a.instance:
		return p.distance_squared_to(a.home)<(64. if a.boss else 215.) and world.clear_at(p,a.radius)
	if a.regional:
		return p.distance_squared_to(a.home)<144 and not world.land.protected(p) and world.clear_at(p,a.radius) and (site==null or not site.blocked(p,a.radius))
	if absf(p.x) >= world.extent*Island.SIDE:
		return false
	if absf(p.y) >= world.extent*Island.SIDE:
		return false
	if a.fish:
		return world.ground(p) < -0.22
	return world.clear_at(p,a.radius) and (site == null or not site.blocked(p,a.radius))

func habitat(a: Creature, center: Vector2) -> Vector2:
	var best := Vector2(12,-5) if a.fish else Vector2.ZERO
	var score := INF
	for i in 40:
		var angle := world.sample(a.id,i,310)*TAU
		var p := center + Vector2.RIGHT.rotated(angle)*(0.5+0.21*i)
		if world.version>=3:
			var zone := 15.0 if a.kind in ["wolf","boar"] else (7.5 if world.prepared else 4.0)
			if p.distance_to(world.start_point)<zone:
				continue
		if not allowed(a,p) or p.length() < 2.6:
			continue
		var value := p.distance_to(center)
		for other in animals:
			if p.distance_squared_to(other.home) < 1.2:
				value += 6
		if a.kind in ["boar","fox","wolf"] and world.biome(p) != "Лес":
			value += 4
		if a.kind == "gull" and world.ground(p)>0.5:
			value += 4
		if value < score:
			best = p
			score = value
			if score < 1.2:
				break
	if world.version>=3 and score==INF:
		# Keep the safe radius even if the entire home area was unsuitable.
		for i in 480:
			var p := Vector2.RIGHT.rotated(world.sample(a.id,i,358)*TAU)*(8.0+float(i%28))
			if p.distance_to(world.start_point)>=15 and allowed(a,p):
				return p
	return best

func water_source(p: Vector2) -> Vector2:
	if shores.is_empty():
		# Sample the coast and the inland bay only on the first thirsty animal.
		for i in 32:
			var ray := Vector2.RIGHT.rotated(i*TAU/32)
			var outer := (38 if world.version>=2 else 18) + 6
			for j in 18:
				var q := ray*(outer-0.5*j)
				if world.clear_at(q,0.35):
					shores.append(q)
					break
			for j in 16:
				var q := Vector2(12,-5)+ray*(6+0.4*j)
				if world.clear_at(q,0.35):
					shores.append(q)
					break
	var best := p
	var distance := INF
	for q in shores:
		if q.distance_squared_to(p)<distance:
			best = q
			distance = q.distance_squared_to(p)
	return best

func advance(delta: float, clock: float, hero: Vector2, site: Site) -> void:
	if not underworld:
		# The generated port can be well east of the mainland and either
		# north or south of the island. Warm the adjacent coast at the
		# outer quay only, never on a city start or inside a building.
		var bounds:=RangeSites.LAND.BOUNDS
		var mainland:=bounds.grow(13).has_point(hero)
		var harbour:=world.version>=7 and world.land.PATROL.has_point(hero) and not world.land.PORT.grow(-1.75).has_point(hero)
		if (mainland or harbour) and not expanded:open_frontier()
		if world.version>=7 and (mainland or harbour):
			var focus:=hero if mainland else hero.clamp(bounds.position,bounds.end)
			stream_range(RangeSites.position(focus),site)
	nightfall = clock<.23 or clock>.79
	elapsed += delta
	while elapsed >= STEP:
		elapsed -= STEP
		ticks += 1
		plans=0
		# Measure actual displacement between simulation ticks. Discard
		# teleports (entrance, fast travel) instead of hearing them as a run.
		var step:=hero.distance_to(last_step)
		noise=clampf((step-.37)*3.9,0,1) if step<2.1 else 0.
		quiet=step>.005 and step<.375
		last_step=hero
		near_count = 0
		far_count = 0
		for a in animals:
			if a.retired:
				continue
			if a.absent > 0:
				if a.absent<=STEP and a.regional and (a.home.distance_to(hero)<22 or (site and site.blocked(a.home,a.radius))):continue
				a.absent = maxf(0,a.absent-STEP)
				a.normalize()
				if a.absent == 0:
					a.pos = a.home
					a.health = a.max_health()
					a.thirst = 0.1
					a.hunger = 0.1
					a.alarm = 0
					halt(a,"idle")
				continue
			var near := a.pos.distance_squared_to(hero) <= NEAR*NEAR
			if near:
				near_count += 1
			elif (a.id+ticks)%10 == 0:
				far_count += 1
			else:
				continue
			if a.regional and not near and not a.instance:
				# Keep unloaded territories quiet. Timers still run without
				# generating terrain, resource chunks or distant actors.
				a.alarm = maxf(0,a.alarm-STEP*10)
				if not a.alarm and a.watched:
					a.forget()
					a.returning=true
				halt(a,"idle")
			elif a.regional and a.kind in Frontier.ROLES:
				patrol(a,hero,site)
			else:
				think(a,STEP if near else STEP*10,clock,hero,site,near)
			a.normalize()

func halt(a: Creature, state: String) -> void:
	a.state = state
	a.speed = 0

func hostile(a: Creature, hero: Vector2, mode: int) -> bool:
	if not mode or world.land.protected(hero) or world.land.protected(a.pos):
		return false
	if a.instance:return a.alarm>0 or (mode==2 and notices(a,hero))
	if a.watched and a.alarm>0 and not a.regional and a.kind in ["boar","wolf"]:return true
	if a.kind=="deer":return a.alarm>0 and a.pos.distance_to(hero)<1.55
	if a.regional and (a.kind in Frontier.ROLES or a.elite):
		if a.kind in ["crane","marmot"]:return false
		if a.kind in ["revenant","lynx","moth"] and not nightfall and not a.alarm:
			return false
		var radius: float = Frontier.ROLES.get(a.kind,{}).get("range",3.6)
		radius=journal.awareness(a,perks,self,radius)
		return a.alarm>0 or (mode==2 and a.pos.distance_squared_to(hero)<radius*radius)
	if not a.kind in ["boar","wolf"]:
		return false
	var awareness:=journal.awareness(a,perks,self,4. if perks.has("caution") else 5.)
	return a.alarm>0 or (mode==2 and a.pos.distance_squared_to(hero)<awareness*awareness)

const VISION:=.49 # 121° forward
func sight(a:Creature)->float:
	return 7. if a.boss else (6.45 if a.elite else 5.85)

func notices(a:Creature,hero:Vector2)->bool:
	var delta:=hero-a.pos
	var reach:=sight(a)
	if delta.length_squared()>reach*reach:return false
	var hearing:=1.26+noise*(3.28 if not perks.has("steps") else 2.48)
	return delta.length_squared()<=hearing*hearing or a.dir.dot(delta.normalized())>=VISION

func passage(origin:Vector2,goal:Vector2,site:Site=null,radius:=.04)->bool:
	var n:=ceili(origin.distance_to(goal)/.19)
	for i in range(1,n):
		var mid:=origin.lerp(goal,float(i)/n)
		if not world.clear_at(mid,radius) or (site and site.blocked(mid,radius)):return false
	return true

# Seek with short, bounded plans. In a vault floor cells are the walk graph
# (including stairs). Outside use local half-metre cells around a real
# obstruction, never route long-distance or create regions to simulate AI.
func detour(a:Creature,goal:Vector2,site:Site)->Vector2:
	if a.route_age>0. and a.turn.distance_to(a.pos)>.27 and passage(a.pos,a.turn,site,a.radius):
		a.route_age-=STEP
		return a.turn-a.pos
	var vault:=a.instance
	if plans>=(3 if vault else 1):return Vector2.ZERO
	plans+=1
	var spacing:=1. if vault else .6
	var origin:=world.room_base+Vector2(.5,.5) if vault else a.pos
	var start:=Vector2i(((a.pos-origin)/spacing).round())
	var finish:=Vector2i(((goal-origin)/spacing).round())
	var queue:Array[Vector2i]=[start]
	var parent:={start:start}
	var best:=start
	var left:=start.distance_squared_to(finish)
	for index in (376 if vault else 55):
		if index>=queue.size():break
		var cell:=queue[index]
		if cell.distance_squared_to(finish)<left:
			best=cell
			left=best.distance_squared_to(finish)
		if left==0:break
		for delta:Vector2i in [Vector2i.LEFT,Vector2i.RIGHT,Vector2i.UP,Vector2i.DOWN]:
			var next:=cell+delta
			if next in parent:continue
			if vault:
				if next not in world.room_floor:continue
			elif not allowed(a,origin+Vector2(next)*spacing,site):continue
			parent[next]=cell
			queue.append(next)
	while best!=start:
		var point:=origin+Vector2(best)*spacing
		if passage(a.pos,point,site,a.radius):
			a.turn=point
			a.route_age=.47
			return point-a.pos
		best=parent[best]
	return Vector2.ZERO

func follow(a:Creature,goal:Vector2,speed:float,state:String,site:Site)->void:
	var path:=goal-a.pos
	if not passage(a.pos,goal,site,a.radius):path=detour(a,goal,site)
	if path.length_squared()<.015:
		halt(a,"alert" if a.alarm>0 else "idle")
		return
	move_to(a,path,minf(path.length()/STEP,speed),state,STEP,site)

# Only the first witness can warn ONE neighbour in earshot. A neighbour
# receives the reported position, not a pointer to the hero.
func signal_watch(a:Creature,hero:Vector2,site:Site)->void:
	if a.boss or (not a.instance and a.kind not in ["wolf","hyena","bandit"]):return
	var nearest:Creature
	var limit:=7.4*7.4
	for mate in animals:
		if mate==a or mate.boss or mate.absent or mate.alarm or mate.retired or mate.winding:continue
		if not a.instance and mate.kind!=a.kind:continue
		var r:=a.pos.distance_squared_to(mate.pos)
		if r>=limit or not passage(a.pos,mate.pos,site):continue
		nearest=mate
		limit=r
	if nearest:
		nearest.witness(hero)
		nearest.alarm=3.6

# Return 0 for normal behaviour, 1 for visual contact, 2 if search or
# return movement has consumed this tick. Memory is limited in time and
# by the territory, even against a visible target.
func track(a:Creature,hero:Vector2,site:Site)->int:
	var radius:=7. if a.boss else (14. if a.instance else (11.5 if a.regional else 13.))
	var enabled:=aggression>0 and not world.land.protected(hero) and not world.land.protected(a.pos)
	var post:=a.anchor if a.watched and not a.regional else (a.home if a.regional else a.pos)
	var range_ok:=hero.distance_squared_to(post)<radius*radius
	if enabled and range_ok and hostile(a,hero,aggression) and a.pos.distance_squared_to(hero)<121. and passage(a.pos,hero,site):
		if not a.watched and aggression==2:signal_watch(a,hero,site)
		a.witness(hero)
		a.alarm=6.4 if a.instance else (4.4 if a.kind in ["wolf","bandit","hyena"] else 2.6)
		return 1
	if a.watched and a.alarm>0 and enabled and range_ok:
		a.search+=STEP
		# Check the last observed corner, not the current player coordinates.
		var goal:=a.last_seen
		if a.search<1.6:
			var predicted:=goal+a.last_heading*1.35
			if allowed(a,predicted,site):goal=predicted
		if goal.distance_to(a.pos)>.4:
			follow(a,goal,2.38 if a.instance else 3.14,"hunt",site)
		else:
			a.dir=a.dir.rotated(.57).normalized()
			halt(a,"alert")
		return 2
	if a.watched:
		a.alarm=0.
		a.returning=true
		a.forget()
	if a.returning:
		if a.pos.distance_to(post if not a.anchor.is_finite() else a.anchor)<.49:a.returning=false
		else:
			follow(a,post if not a.anchor.is_finite() else a.anchor,1.56,"walk",site)
			return 2
	return 0

func sentry(a:Creature,site:Site)->void:
	if a.route.is_empty():
		# Avoid cumulative float32 drift during a long sentry watch.
		# Save validation expects a unit direction on every room entry.
		a.dir=a.dir.rotated(.063).normalized()
		halt(a,"idle")
		return
	var goal:=a.route[a.post]
	if a.pos.distance_to(goal)<.28:
		a.post=(a.post+1)%a.route.size()
		goal=a.route[a.post]
	follow(a,goal,.92,"walk",site)

const SHY:=["crane","heron","marmot","marten","ibex"]
const RIVALS:=["lynx","hyena","wolf","gale"]
func neighbour_action(a:Creature,site:Site,phase:int)->bool:
	if a.instance or a.boss or a.kind not in SHY and a.kind not in RIVALS:return false
	if a.state not in ["hunt","flee","flock"] and phase%4!=0:return false
	var nearest:Creature
	var best:=24.
	var prey:=a.kind in SHY
	for b in animals:
		if b==a or b.absent or b.retired or b.instance:continue
		if prey and b.kind not in RIVALS or not prey and b.kind not in SHY:continue
		var distance:=a.pos.distance_squared_to(b.pos)
		if distance<best and a.home.distance_squared_to(b.pos)<64:
			best=distance
			nearest=b
	if not nearest or not site.reachable(a.pos,nearest.pos):return false
	var heading:=a.pos.direction_to(nearest.pos)
	if prey:
		if best>14.5:return false
		var away:=-heading
		if a.pos.distance_squared_to(a.home)>18.:away=away.rotated(1.48 if a.id%2 else -1.48)
		move_to(a,away,2.4 if a.kind=="marmot" else 3.1,"flee",STEP,site)
	elif a.kind=="lynx" and not nightfall:return false
	elif best<2.8:
		# A dive or feint scatters the flock. No remote kill off screen.
		a.dir=heading if heading else a.dir
		halt(a,"alert")
	else:
		var side:=.45 if a.kind=="hyena" else -.21
		move_to(a,heading.rotated(side),1.75,"hunt",STEP,site)
	return true


func patrol(a: Creature, hero: Vector2, site: Site) -> void:
	a.alarm = maxf(0,a.alarm-STEP)
	var offset := hero-a.pos
	var dist := offset.length()
	var phase := ticks+a.id*13
	var role: Dictionary = Frontier.ROLES[a.kind]
	var style:String=role.get("style","")
	a.braced = (a.kind=="bandit" or style=="brace") and dist<2.5 and (phase%15<4 or a.surge>0) and not a.winding
	if a.winding:
		if a.watched and a.pos.distance_squared_to(hero)<81. and passage(a.pos,hero,site):a.witness(hero)
		halt(a,"alert")
		return
	var pursuit:=track(a,hero,site)
	if pursuit==2:return
	if not pursuit:
		a.forget()
		if a.instance:
			sentry(a,site)
		elif style=="flee" and dist<4:
			move_to(a,-offset,role.speed,"flee",STEP,site)
		elif a.kind in ["lynx","moth","revenant"] and not nightfall:
			halt(a,"sleep")
		elif site and world.version>=7 and neighbour_action(a,site,phase):
			return
		elif a.kind=="elder" and dist<2.2:
			move_to(a,-offset,.85,"walk",STEP,site)
		elif style and not a.boss and phase%54<32:
			move_to(a,a.home+Vector2.RIGHT.rotated(phase/12.0)*1.76-a.pos,.74,"walk",STEP,site)
		elif a.kind in ["elder","bandit"] and phase%44<25:
			move_to(a,a.home+Vector2.RIGHT.rotated(phase/20.0)*2.7-a.pos,.82,"walk",STEP,site)
		elif a.pos.distance_to(a.home)>1.8:
			move_to(a,a.home-a.pos,.85,"walk",STEP,site)
		else:
			halt(a,"idle")
		return
	if dist>0.001:
		a.dir = offset.normalized()
	if a.instance and dist>1.5 and not passage(a.pos,hero,site,a.radius):
		follow(a,hero,maxf(1.7,role.speed),"hunt",site)
	elif a.kind=="bandit" and (a.chase>.5 or a.misses) and dist>1.3:
		move_to(a,offset.rotated(.21 if a.id%2 else -.21),3.7,"hunt",STEP,site)
	elif a.kind=="bandit" and a.braced:
		move_to(a,offset.rotated(1.34 if a.id%2 else -1.34),2.1,"walk",STEP,site)
	elif style=="pack" and dist<3.2 and a.id%2 and phase%8<4:
		move_to(a,offset.rotated(1.29),2.7,"hunt",STEP,site)
	elif style=="pike" and dist<1.38 and phase%12<8:
		move_to(a,-offset,1.6,"walk",STEP,site)
	elif style=="swerve" and phase%15<5:
		move_to(a,offset.orthogonal(),1.7,"walk",STEP,site)
	elif a.kind=="bandit" and a.health*3<a.max_health() and phase%21<7:
		move_to(a,-offset,1.88,"flee",STEP,site)
	elif dist<=a.reach()*.87:
		halt(a,"alert")
	elif a.kind=="ooze" and phase%6<3:
		halt(a,"idle")
	elif a.kind=="sentinel" and hero.distance_to(a.home)>5.5:
		move_to(a,a.home-a.pos,1.0,"walk",STEP,site)
	else:
		if (a.kind=="bandit" or style in ["flank","pack"]) and dist>1.92:
			offset = offset.rotated(.61 if a.id%2 else -.61)
		var speed: float = role.speed
		if a.kind=="borer" and phase%10<6:
			speed = .63
		if a.instance and not a.boss and dist>3 and (a.misses or a.chase>.5):
			speed=maxf(speed,2.53 if style in ["brace","sweep"] else 3.16)
		move_to(a,offset,speed,"hunt",STEP,site)

func think(a: Creature, dt: float, clock: float, hero: Vector2, site: Site, near: bool) -> void:
	a.hunger = minf(1,a.hunger+dt/135)
	a.thirst = minf(1,a.thirst+dt/165) if not a.fish else 0
	a.alarm = maxf(0,a.alarm-dt)
	var night := clock<0.23 or clock>0.79
	var predator := a.kind in PREDATORS
	var flight_distance := flight_limit(a)
	var danger := hero
	var flee := a.alarm>0 or a.pos.distance_to(hero)<flight_distance
	var prey: Creature
	if near and not flee and not a.fish:
		var closest := 6.0
		for other in animals:
			if other == a or other.absent>0:
				continue
			var d := a.pos.distance_to(other.pos)
			if not predator and other.kind in PREDATORS and d < 4.0:
				flee = true
				danger = other.pos
				break
			if predator and a.hunger>0.54 and d < closest and (other.kind=="rabbit" or (a.kind=="wolf" and other.kind=="deer")):
				prey = other
				closest = d
	var phase := ticks + a.id*37
	if a.winding:
		if a.watched and a.pos.distance_squared_to(hero)<81. and passage(a.pos,hero,site):a.witness(hero)
		halt(a,"alert")
	elif near and a.kind in ["wolf","boar"] and track(a,hero,site)==2:
		return
	elif (a.kind not in ["wolf","boar"] and hostile(a,hero,aggression)) or (near and a.watched and a.alarm>0):
		var path:=hero-a.pos
		if a.kind=="wolf":
			var closing:=a.chase>.45 or a.misses>0
			var flank:=a.id!=a.leader and a.leader>=0 and a.leader<animals.size() and not animals[a.leader].absent and animals[a.leader].pos.distance_squared_to(hero)<21
			if flank and path.length()<3.35:
				# Spend the leader's wind-up circling behind the prey.
				path=path.rotated((1.36 if path.length()<1.74 else .81)*(1 if a.id%2 else -1))
				move_to(a,path,3.56,"hunt",dt,site)
			elif path.length()>.92:
				move_to(a,path,4.35 if closing else 3.14,"hunt",dt,site)
			else:
				a.dir=path.normalized() if path else a.dir
				halt(a,"alert")
		elif path.length()>1.15:
			move_to(a,path,2.3,"hunt",dt,site)
		else:
			a.dir = a.pos.direction_to(hero) if a.pos!=hero else a.dir
			halt(a,"alert")
	elif flee:
		move_to(a,a.pos-danger,3.4 if a.bird else 2.65,"flee",dt,site)
	elif prey:
		if a.pos.distance_to(prey.pos)<0.85:
			prey.absent = 110
			a.hunger = 0
			halt(a,"eat")
		else:
			move_to(a,prey.pos-a.pos,3.15,"hunt",dt,site)
	elif night != predator and not a.fish and a.thirst<0.94 and a.hunger<0.94:
		halt(a,"sleep")
	elif a.thirst>0.65 or (a.state=="drink" and a.thirst>0.1):
		if a.regional or world.ground(a.pos)<0.48:
			a.thirst = maxf(0,a.thirst-dt*0.3)
			halt(a,"drink")
		else:
			move_to(a,water_source(a.pos)-a.pos,1.2,"water",dt,site)
	elif a.hunger>0.68 or (a.state=="eat" and a.hunger>0.1):
		# Meadow plants, insects and fish food. Carnivores scavenge if no prey is close.
		var patch := a.home + Vector2.RIGHT.rotated(a.id*2.4)*1.4
		if not allowed(a,patch,site):
			patch = a.home
		if a.pos.distance_to(patch)<1.0:
			a.hunger = maxf(0,a.hunger-dt*0.21)
			halt(a,"eat")
		else:
			move_to(a,patch-a.pos,1.1,"forage",dt,site)
	elif a.leader != a.id and animals[a.leader].absent<=0 and a.pos.distance_to(animals[a.leader].pos)>3.2:
		move_to(a,animals[a.leader].pos-a.pos,1.4,"flock",dt,site)
	elif phase%60<14:
		halt(a,"rest")
	else:
		var aim := Vector2.RIGHT.rotated(world.sample(a.id,phase/16,564)*TAU)
		if a.pos.distance_to(a.home)>5.2:
			aim = a.home-a.pos
		if near:
			for other in animals:
				if other!=a and other.absent<=0 and a.pos.distance_squared_to(other.pos)<0.95:
					aim += (a.pos-other.pos)*3.0
		move_to(a,aim,0.58 if a.fish or a.bird else 0.85,"walk",dt,site)
	a.flight = move_toward(a.flight,1.9 if a.bird and a.state=="flee" else 0.0,dt*2.3)

func move_to(a: Creature, aim: Vector2, speed: float, state: String, dt: float, site: Site) -> void:
	var step := minf(dt*speed,1.0)
	var side := -1 if a.id%2 else 1
	for angle: float in [0.0,0.85,-0.85,1.65,-1.65,PI]:
		var dir := aim.normalized().rotated(angle*side) if not aim.is_zero_approx() else a.dir
		var next := a.pos+dir*step
		if not allowed(a,next,site):
			continue
		if state=="hunt" and crowded(a,next):continue
		if step>0.3 and allowed(a,a.pos,site):
			if not allowed(a,a.pos.lerp(next,0.5),site):
				continue
			if step>0.6 and (not allowed(a,a.pos.lerp(next,0.25),site) or not allowed(a,a.pos.lerp(next,0.75),site)):
				continue
		a.pos = next
		a.dir = dir
		a.speed = step/dt
		a.state = state
		return
	halt(a,"idle")

func crowded(a:Creature,next:Vector2)->bool:
	for b in animals:
		if b==a or b.absent or b.bird or b.fish:continue
		if a.pos.distance_squared_to(b.pos)>3.:continue
		var space:=a.radius+b.radius+.23
		var d:=next.distance_squared_to(b.pos)
		if d<space*space and d<a.pos.distance_squared_to(b.pos):return true
	return false

func encode() -> Dictionary:
	var rows := []
	var trails:=[]
	for a in animals:
		if territories.has(a.id) and a.retired:
			rows.append(null)
			continue
		var row := [a.kind,a.pos.x,a.pos.y,a.dir.x,a.dir.y,a.state,a.speed,a.hunger,a.thirst,a.absent,a.alarm,a.flight,a.health]
		if a.regional:
			row.append_array([a.variant,a.elite,a.retired])
		rows.append(row)
		if a.watched and a.alarm>0 and not a.absent:
			trails.append([a.id,a.last_seen.x,a.last_seen.y,a.search,a.anchor.x,a.anchor.y])
	var data := {"ticks":ticks,"elapsed":elapsed,"rows":rows}
	if trails:data.trails=trails
	if journal.last_position.is_finite():data.notebook=journal.encode()
	if expanded:
		data.frontier = 1
	if range_start>=0:
		var pending:=[]
		for key:int in recoveries:
			var r:=recoveries[key]
			if r[0]>ticks:pending.append([key,r[0],r[1]])
		data["range"]=[range_center.x,range_center.y,pending]
	return data

static func bounded(v: Variant, lo: float, hi: float) -> bool:
	return (v is float or v is int) and is_finite(v) and v>=lo and v<=hi

func restore(data: Variant, legacy: bool=false) -> bool:
	if not data is Dictionary or not data.get("rows") is Array:
		return false
	if data.has("frontier"):
		if data.frontier!=1:
			return false
		open_frontier()
	if not bounded(data.get("ticks"),0,1e12) or data.ticks!=floorf(data.ticks) or not bounded(data.get("elapsed"),0,STEP):
		return false
	ticks = int(data.ticks)
	elapsed = data.elapsed
	if not journal.restore(data.get("notebook",[]),ticks):return false
	if data.has("range") and not restore_range(data):return false
	if data.rows.size()!=animals.size():return false
	for a in animals:
		var r: Variant = data.rows[a.id]
		if territories.has(a.id) and a.retired:
			if r!=null:return false
			continue
		if not r is Array or r.size()!=(16 if a.regional else 13) or not r[0] is String or r[0]!=a.kind or not r[5] is String or not r[5] in MODES:
			return false
		if a.regional:
			if r[13]!=a.variant or r[14]!=a.elite or not r[15] is bool:
				return false
			a.retired = r[15]
		var limit := 1068 if a.regional else 48
		for i in [1,2,3,4,6,7,8,9,10,11,12]:
			if not bounded(r[i],-limit if i<=4 else 0,[0,limit,limit,1,1,0,5,1,1,180,10,2,a.old_cap() if legacy else a.max_health()][i]):
				return false
		a.pos = Vector2(r[1],r[2])
		a.dir = Vector2(r[3],r[4])
		if not is_equal_approx(a.dir.length(),1.0) or r[12]!=floorf(r[12]) or r[12]<1:
			return false
		if a.regional:
			if a.pos.distance_squared_to(a.home)>144.001 or world.land.protected(a.pos) or world.land.obstruction(a.pos,a.radius):
				return false
			if a.retired and (a.variant!="unique" or r[9]<=0):
				return false
		elif maxf(absf(a.pos.x),absf(a.pos.y))>=world.extent*Island.SIDE:
			return false
		if (a.fish and world.ground(a.pos) >= -0.22) or (not a.fish and world.ground(a.pos)<Island.SHORE):
			return false
		a.state = r[5]
		a.speed = r[6]
		a.hunger = r[7]
		a.thirst = r[8]
		a.absent = r[9]
		a.alarm = r[10]
		a.flight = r[11]
		a.health = maxi(1,roundi(r[12]*a.max_health()/a.old_cap())) if legacy else int(r[12])
		a.normalize()
	if data.has("trails"):
		if not data.trails is Array or data.trails.size()>animals.size():return false
		for row:Variant in data.trails:
			if not row is Array or row.size()!=6 or not bounded(row[0],0,animals.size()-1) or floorf(row[0])!=row[0]:return false
			if not bounded(row[1],-1068,1068) or not bounded(row[2],-1068,1068) or not bounded(row[3],0,10):return false
			var actor:=animals[int(row[0])]
			if actor.watched or not actor.alarm or actor.absent:return false
			actor.witness(Vector2(row[1],row[2]))
			actor.search=row[3]
			if not bounded(row[4],-1068,1068) or not bounded(row[5],-1068,1068):return false
			actor.anchor=Vector2(row[4],row[5])
	return true

func flight_limit(a:Creature)->float:
	var predator:=a.kind in PREDATORS
	var flight_distance := 1.6 if a.fish else (2.7 if predator else 3.4)
	if a.bird and perks.has("birdsong"):
		flight_distance -= 1.5
	elif not a.fish and not predator and not a.bird and perks.has("steps"):
		flight_distance -= 1.2
	if a.kind=="rabbit" and perks.has("burrows"):flight_distance-=1.
	if a.kind=="deer" and perks.has("bough"):flight_distance-=.8
	return flight_distance
