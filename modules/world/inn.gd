extends Node3D
# A short visit from camp. No island coordinates, buildings or hotbar items are moved.
const ORIGIN := Vector3(144,0,0)
const ENTRY := Vector3(0,0,-4.75)
const SCALE := 1.12
var api := preload("res://architecture/architecture.gd").new()
var walk := preload("res://architecture/walk.gd").new()
var kit := {"id":"tavern","inside":Node3D.new()}
var house := Node3D.new()
var outside: Node3D
var loaded := -1
var facing := Vector2.UP
var spot := Vector3.ZERO
var detail := false
var oven_area := Vector2.ZERO
var oven_reach := 0.0

func setup(quality: int, abyss: bool, clock: float) -> void:
	position = ORIGIN
	detail = quality>0
	var paint := ShaderMaterial.new()
	paint.shader = preload("res://modules/art/c01/paint.gdshader")
	paint.set_shader_parameter("grain",preload("res://modules/art/c01/grain.png"))
	paint.set_shader_parameter("dusk",smoothstep(0.22,0.31,absf(clock-0.5)))
	paint.set_shader_parameter("abyss",1.0 if abyss else 0.0)
	api.shared_material = paint
	add_child(api.create_visual("arch.plaza.far",0))
	add_child(house)
	house.position = Vector3(0,0,-10)
	house.scale = Vector3.ONE*SCALE
	outside = api.create_visual("arch.tavern.far",0)
	house.add_child(outside)
	house.add_child(kit.inside)
	walk.plans = api.catalog.homes
	walk.radius = 0.425
	walk.stature = 2.58
	walk.register("tavern",house)
	walk.position = ENTRY
	for station: Dictionary in walk.plans.tavern.floors[0].stations:
		if station.profession=="cooking":
			oven_area = Vector2(station.anchor[0],station.anchor[2])
			oven_reach = station.radius
	step(Vector2.ZERO,0)

func station(id: String) -> bool:
	if id!="fire" or walk.room!="tavern" or walk.level!=0 or walk.climbing:
		return false
	var p: Vector3 = walk.current.inv*walk.position
	return Vector2(p.x,p.z).distance_to(oven_area)<=oven_reach

func step(axis: Vector2, dt: float) -> void:
	if axis:
		facing = axis.normalized()
	var offset := Vector3(axis.x,0,axis.y)*minf(dt,0.06)*3.35
	var next := walk.position+offset
	if absf(next.x)<6.4 and next.z>-15.5 and next.z< -3.3:
		walk.move(offset)
	else:
		walk.locate()
	var level: int = walk.level if walk.approach else -1
	if loaded!=level:
		api.sync(kit,level,detail,api.shared_material)
		outside.visible = level<0
		loaded = level
	var lift: float = walk.elevation+walk.plans.tavern.base*SCALE if walk.room else 0.04
	spot = ORIGIN+walk.position+Vector3.UP*lift

func hint() -> String:
	if not walk.room:
		return "Войдите в трактир через центральную дверь"
	if walk.climbing:
		return "Идите вдоль лестницы до площадки"
	if walk.level==1:
		return "Второй этаж · вернитесь к лестнице для спуска"
	if station("fire"):
		return "У печи · выберите блюдо из своих продуктов"
	return "Первый этаж · печь у стойки, лестница справа от входа"
