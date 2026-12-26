extends RefCounted
## Convert building-local stairs without altering the floor plan, stair
## scale or doorway. The game stores the resulting position in world metres.
const Land := preload("res://modules/world/frontier.gd")
const District := preload("res://modules/game/district.gd")
const WORK := ["fire","forge","bench","furnace"]
var api := preload("res://architecture/foundation.gd").new()
var walk := preload("res://architecture/walk.gd").new()
var rules := preload("res://modules/game/regions.gd").new()
var views := {}
var transforms := {}
var facing := Vector2.UP
var city: bool
var center:=Land.CITY
const Quayside:=preload("res://modules/game/quayside.gd")
var streets:=Quayside.new()

func bind(geo:RefCounted)->void:
	center=geo.CITY
	if geo.modern:
		walk.private_lots=Quayside.lots()
		streets.setup(self)

func _init(full: bool=false, coast: bool=false) -> void:
	walk.open_world = coast
	city = full
	walk.plans = api.catalog.homes
	walk.radius = 0.425
	walk.stature = 2.58
	rules.zones = api.region_zones()
	var houses: Array = api.district_views() if city else [api.building_view("tavern",Vector3(0,0,-10),0,1.12)]
	for view: Dictionary in houses:
		if coast:view.origin *= 1.52
		views[view.id] = view
		register(view.id,view.origin,view.yaw,view.scale)
		rules.stations.append_array(api.region_stations(view))
	if city:
		for stall: Dictionary in api.zones.market:
			register(stall.id,Vector3(stall.position_xz[0],0,stall.position_xz[1])*(1.42 if coast else 1.0),deg_to_rad(stall.yaw_deg),1)
	else:
		walk.position = Vector3(0,0,-4.75)
	walk.locate()

func register(id: String, origin: Vector3, yaw: float, scale: float) -> void:
	var proxy := Node3D.new()
	proxy.transform = Transform3D(Basis(Vector3.UP,yaw).scaled(Vector3.ONE*scale),origin)
	transforms[id] = proxy.transform
	walk.register(id,proxy)
	proxy.free()

func within(p: Vector3) -> bool:
	return city or (absf(p.x)<6.4 and p.z> -15.5 and p.z< -3.3)

func point() -> Vector2:
	return Vector2(walk.position.x,walk.position.z)

func station(id: String) -> bool:
	return not walk.room.is_empty() and not walk.climbing and rules.at_station(id,point(),walk.level,walk.room)

func nearest_station() -> Dictionary:
	var result := {}
	var distance := INF
	if not walk.room or walk.climbing:
		return result
	for entry in rules.stations:
		if entry.kind not in WORK or entry.building!=walk.room or entry.floor!=walk.level:
			continue
		var d := point().distance_to(entry.at)
		if d<=entry.radius and d<distance:
			distance = d
			result = entry
	return result

func outside_gate()->bool:
	return not walk.room and not walk.climbing and (not city or point().distance_to(Vector2(0,3.73))<2.6)

func stall()->Vector2:
	var p:Vector3=transforms.produce.origin
	return Vector2(p.x,p.z)

func at_stall()->bool:
	return city and not walk.room and not walk.climbing and point().distance_to(stall())<=2.65

func selected_workplace() -> String:
	return nearest_station().get("kind","")

func can_work() -> bool:
	for kind: String in WORK:
		if station(kind):
			return true
	return false

func workplaces() -> Array[String]:
	var result: Array[String] = []
	for kind: String in WORK:
		if station(kind):
			result.append(kind)
	return result

func encode() -> Dictionary:
	return {"schema":2 if walk.open_world else 1,"region":api.zones.id if city else "camp_inn","building":walk.room,
		"floor":walk.level if walk.room else -1,"progress":walk.progress,
		"at":[walk.position.x,walk.position.z],"facing":[facing.x,facing.y]}

static func pair(value: Variant) -> bool:
	if not value is Array or value.size()!=2:
		return false
	for n: Variant in value:
		if not (n is float or n is int) or not is_finite(n) or absf(n)>34:
			return false
	return true

static func restore(data: Variant) -> District:
	if not data is Dictionary or not data.has_all(["schema","region","building","floor","progress","at","facing"]):
		return null
	if not (data.schema is float or data.schema is int) or (data.schema!=1 and data.schema!=2) or data.region not in ["camp_inn","tide_square"] or not data.building is String:
		return null
	if not (data.floor is float or data.floor is int) or not pair(data.at) or not pair(data.facing):
		return null
	if data.floor!= -1 and data.floor!=0 and data.floor!=1:
		return null
	if not (data.progress is float or data.progress is int) or not is_finite(data.progress):
		return null
	var state := District.new(data.region=="tide_square",data.schema==2)
	state.facing = Vector2(data.facing[0],data.facing[1])
	if not state.facing.is_normalized():
		return null
	var w := state.walk
	w.position = Vector3(data.at[0],0,data.at[1])
	w.locate()
	if not state.within(w.position) or w.room!=data.building:
		return null
	# A landing shares XZ with the floor below. On the flight, XZ determines height.
	if w.room and not w.climbing and data.floor==1:
		var view: Dictionary = state.views[w.room]
		if view.floors.size()<2:
			return null
		w.level = 1
		w.progress = 1
		w.elevation = (view.floors[1].elevation-view.floors[0].elevation)*view.scale
	if (w.level if w.room else -1)!=data.floor or not is_equal_approx(w.progress,data.progress) or w.blocked(w.position):
		return null
	return state

func align(p: Vector2) -> void:
	var local := p-center
	if local.length_squared()>54*54 and not walk.approach:
		return
	var at := Vector3(local.x,0,local.y)
	if walk.position!=at:
		walk.position=at
		walk.locate()

func blocks(p: Vector2) -> bool:
	var local := p-center
	return walk.blocked(Vector3(local.x,0,local.y))

func migrate(source: District) -> bool:
	if source.walk.open_world:
		return source.city and source.walk.room!=""
	var next := source.encode()
	next.schema=2
	next.region=api.zones.id
	var at := source.walk.position
	if source.walk.room:
		var id := source.walk.room
		at = transforms[id]*(source.transforms[id].affine_inverse()*at)
		# Keep the facing relative to the doorway of very early camp inns.
		var axis: Vector3 = transforms[id].basis * (source.transforms[id].basis.inverse()*Vector3(source.facing.x,0,source.facing.y))
		next.facing=[axis.x,axis.z]
	elif source.city:
		# Translate streets relative to the square, except the two counters.
		if source.at_stall():
			at += transforms.produce.origin-source.transforms.produce.origin
		else:
			at *= 1.42
	else:
		at = transforms.tavern*Vector3(0,0,6.8)
	var w := Vector2(at.x,at.z)
	if not source.walk.room and (blocks(w+Land.CITY) or not Land.PORT.grow(-1).has_point(w+Land.CITY)):
		# Find the nearest free street, never the inside of a house.
		for i in 3000:
			var p := w+Vector2.RIGHT.rotated(i*2.39996)*sqrt(i)*.21
			if not Land.PORT.grow(-1.1).has_point(p+Land.CITY) or blocks(p+Land.CITY):continue
			align(p+Land.CITY)
			if not walk.room:
				w=p
				break
	next.at=[w.x,w.y]
	var mapped := restore(next)
	if not mapped:return false
	walk=mapped.walk
	facing=mapped.facing
	return true

# A transient prompt for the visible passer only. Workers and stalls
# take priority over a street conversation. No actor state enters the save.
var voices:={}
func street_prompt(g:RefCounted)->Dictionary:
	for i:int in voices:
		var at:Vector2=voices[i]
		if not g.loot_reachable(g.position,at):continue
		var row:Array=Quayside.ROUTES[i]
		return {"id":str(i),"kind":"news","key":"news/"+str(i),"title":row[0]+" · "+row[1],
			"at":g.island.point(at)+Vector3.UP*2.35}
	return {}

func news(g:RefCounted,i:int)->String:
	if not voices.has(i):return ""
	var row:Array=Quayside.ROUTES[i]
	var prefix:String=row[0]+" · "
	var visit:=streets.sample(i,g.clock)
	if not visit:return ""
	if i==20:
		if g.contracts.state("lantern")==g.contracts.DONE:return prefix+"Огонь держится даже при порывах. Спасибо за смену!"
		if g.contracts.state("lantern")==g.contracts.ACCEPTED:
			if g.contracts.ready(g,"lantern"):return prefix+"Теперь отнесите отчёт Сай в гильдию."
			return prefix+g.contracts.instructions("lantern")
		return prefix+"Я несу в гильдию журнал фонарей. Если стекло чернеет от копоти, укоротите фитиль."
	if i==21:return prefix+("До рассвета развожу зерно. Когда созреет редис, загляните к Майе." if visit.task=="out" else "Если под рукой вода и семена, грядка прокормит всю дорогу.")
	if i==22:
		if g.contracts.state("survey")==g.contracts.DONE:return prefix+"Оттиск у Сай. Ещё одно кольцо камней внесено в атлас."
		if g.contracts.state("survey")==g.contracts.ACCEPTED:return prefix+"Грань столба указывает направление. Одна засечка — десять шагов."
		return prefix+"В горах ищите сухие гроты под каменным козырьком. Они укроют от ливня."
	if i==23:return prefix+("На складе пересчёт тюков. Торгует Майя, ищите вывеску." if visit.task=="home" else "Руду узнаете по прожилкам. В высоких горах обычного камня больше.")
	if i in [0,1,2,15]:
		return prefix+"К тракту идите через западные ворота, потом на "+("юг" if g.island.land.CITY.y<0 else "север")+"."
	if i in [3,8,10,19]:return prefix+"За фонтаном к северу гильдия. Доска слева, выплаты у Сай."
	if i in [4,7,9,11]:return prefix+"Входите там, где есть вывеска. Дверь на засове? Это частный дом."
	if i in [5,16]:return prefix+"Удочка и снасти у Рена. Рыбный двор восточнее площади."
	for a in g.ecology.animals:
		if a.regional and a.kind in ["deer","fox","rabbit"] and not a.retired:
			g.discover(a.kind,"rumour",a.home)
			return prefix+"Знаю места со следами. Загляните в раздел животных на карте."
	return prefix+"Симу ищите к югу от западных ворот. Она шьёт для путников."
