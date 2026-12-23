extends RefCounted
## District XZ is independent of the island return point. Never load geometry from a save.
const District := preload("res://modules/game/district.gd")
const WORK := ["fire","forge","bench","furnace"]
var api := preload("res://architecture/foundation.gd").new()
var walk := preload("res://architecture/walk.gd").new()
var rules := preload("res://modules/game/regions.gd").new()
var views := {}
var transforms := {}
var facing := Vector2.UP
var city: bool

func _init(full: bool=false) -> void:
	city = full
	walk.plans = api.catalog.homes
	walk.radius = 0.425
	walk.stature = 2.58
	rules.zones = api.region_zones()
	var houses: Array = api.district_views() if city else [api.building_view("tavern",Vector3(0,0,-10),0,1.12)]
	for view: Dictionary in houses:
		views[view.id] = view
		register(view.id,view.origin,view.yaw,view.scale)
		rules.stations.append_array(api.region_stations(view))
	if city:
		for stall: Dictionary in api.zones.market:
			register(stall.id,Vector3(stall.position_xz[0],0,stall.position_xz[1]),deg_to_rad(stall.yaw_deg),1)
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
	return {"schema":1,"region":api.zones.id if city else "camp_inn","building":walk.room,
		"floor":walk.level if walk.room else -1,"progress":walk.progress,
		"at":[walk.position.x,walk.position.z],"facing":[facing.x,facing.y]}

static func pair(value: Variant) -> bool:
	if not value is Array or value.size()!=2:
		return false
	for n: Variant in value:
		if not (n is float or n is int) or not is_finite(n) or absf(n)>32:
			return false
	return true

static func restore(data: Variant) -> District:
	if not data is Dictionary or not data.has_all(["schema","region","building","floor","progress","at","facing"]):
		return null
	if not (data.schema is float or data.schema is int) or data.schema!=1 or data.region not in ["camp_inn","tide_square"] or not data.building is String:
		return null
	if not (data.floor is float or data.floor is int) or not pair(data.at) or not pair(data.facing):
		return null
	if data.floor!= -1 and data.floor!=0 and data.floor!=1:
		return null
	if not (data.progress is float or data.progress is int) or not is_finite(data.progress):
		return null
	var state := District.new(data.region=="tide_square")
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
