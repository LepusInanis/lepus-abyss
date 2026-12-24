extends Node3D
## One active district, one visible interior. All room coordinates remain district-local.
const District := preload("res://modules/game/district.gd")
const ORIGIN := Vector3(144,0,0)
const NAMES := {"guild":"Гильдия","tavern":"Трактир","forge":"Кузница","workshop":"Мастерская",
	"fishery":"Рыбный двор","warehouse":"Склад","townhouse":"Особняк","cottage":"Дом"}
var state: District
const Foundation := preload("res://architecture/foundation.gd")
const Walk := preload("res://architecture/walk.gd")
var api: Foundation
var walk: Walk
var kits := {}
var house: Node3D
var loaded := -1
var active := ""
var facing: Vector2:
	get: return state.facing
var spot := Vector3.ZERO
var detail := false
var exterior := ShaderMaterial.new()

func setup(quality: int, abyss: bool, clock: float, visit: District) -> void:
	state = visit
	api = state.api
	walk = state.walk
	position = Vector3(District.Land.CITY.x,District.Land.QUAY,District.Land.CITY.y) if walk.open_world else ORIGIN
	detail = quality>0
	var paint := ShaderMaterial.new()
	paint.shader = preload("res://modules/art/c01/paint.gdshader")
	paint.set_shader_parameter("grain",preload("res://modules/art/c01/grain.png"))
	paint.set_shader_parameter("dusk",smoothstep(0.22,0.31,absf(clock-0.5)))
	paint.set_shader_parameter("abyss",1.0 if abyss else 0.0)
	api.shared_material = paint
	var plaza := api.create_visual("arch.plaza.far",0)
	if walk.open_world:plaza.scale=Vector3(.645,1,.645)
	add_child(plaza)
	exterior.shader = preload("res://modules/world/facade.gdshader")
	for key: String in ["grain","dusk","abyss"]:
		exterior.set_shader_parameter(key,paint.get_shader_parameter(key))
	exterior.set_shader_parameter("radius",1.58)
	exterior.set_shader_parameter("hole",1.0)
	api.shared_material = exterior
	if state.city:
		add_child(api.create_visual("arch.fountain.far",0))
	for id: String in state.transforms:
		var base := Node3D.new()
		base.transform = state.transforms[id]
		add_child(base)
		var facade := api.create_visual("arch."+id+".far",0)
		base.add_child(facade)
		if id in state.views:
			var interior := Node3D.new()
			base.add_child(interior)
			kits[id] = {"id":id,"outside":facade,"inside":interior}
			if id=="tavern":
				house = base
	api.shared_material = paint
	step(Vector2.ZERO,0)

func step(axis: Vector2, dt: float) -> void:
	if axis:
		state.facing = axis.normalized()
	var offset := Vector3(axis.x,0,axis.y)*minf(dt,0.06)*3.35
	if state.within(walk.position+offset):
		walk.move(offset)
	var level: int = walk.level if walk.approach else -1
	if active!=walk.approach or loaded!=level:
		if active and active!=walk.approach:
			api.sync(kits[active],-1,detail,api.shared_material)
			kits[active].outside.show()
		active = walk.approach
		loaded = level
		if active:
			api.sync(kits[active],loaded,detail,api.shared_material)
			kits[active].outside.hide()
	var lift: float = walk.elevation+walk.current.plan.base*walk.current.scale if walk.room else 0.04
	spot = position+walk.position+Vector3.UP*lift
	exterior.set_shader_parameter("observer",spot+Vector3.UP*0.92)

func hint() -> String:
	if not walk.room:
		if active:
			return NAMES[active]+" · вход через дверь"
		return "Площадь Прилива · лавка на западе · выход у фонтана" if state.city else "Войдите в трактир через центральную дверь"
	if walk.climbing:
		return "Идите вдоль лестницы до площадки"
	if walk.level==1:
		return NAMES[active]+" · этаж 2 · спуск по лестнице"
	if state.station("fire"):
		return "У печи · выберите блюдо из своих продуктов"
	if state.can_work():
		return NAMES[active]+" · выберите рецепт"
	return NAMES[active]+" · этаж 1 · выход через дверь"
