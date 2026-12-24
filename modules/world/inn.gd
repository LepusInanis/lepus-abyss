extends Node3D
## One active district, one visible interior. All room coordinates remain district-local.
const District := preload("res://modules/game/district.gd")
const ORIGIN := Vector3(144,0,0)
const NAMES := {"guild":"Гильдия","tavern":"Трактир","forge":"Кузница","workshop":"Мастерская",
	"fishery":"Рыбный двор","warehouse":"Склад","townhouse":"Дом травника","cottage":"Дом портной"}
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
var road:ShaderMaterial
var nocturne:float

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
	if walk.open_world:
		pave(abyss)
	else:
		add_child(api.create_visual("arch.plaza.far",0))
	exterior.shader = preload("res://modules/world/facade.gdshader")
	for key: String in ["grain","dusk","abyss"]:
		exterior.set_shader_parameter(key,paint.get_shader_parameter(key))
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
	if road:
		var style:float=exterior.get_shader_parameter("abyss")
		if style!=nocturne:
			road.set_shader_parameter("abyss",style)
			nocturne=style
	if axis:
		state.facing = axis.normalized()
	var offset := Vector3(axis.x,0,axis.y)*minf(dt,0.06)*3.35
	if state.within(walk.position+offset):
		walk.move(offset)
	var level: int = walk.level if walk.room else -1
	if active!=walk.room or loaded!=level:
		if active and active!=walk.room:
			api.sync(kits[active],-1,detail,api.shared_material)
			kits[active].outside.show()
		active = walk.room
		loaded = level
		if active:
			api.sync(kits[active],loaded,detail,api.shared_material)
			kits[active].outside.hide()
	var lift: float = walk.elevation+walk.current.plan.base*walk.current.scale if walk.room else 0.04
	spot = position+walk.position+Vector3.UP*lift

func hint() -> String:
	if not walk.room:
		if walk.approach:
			return NAMES[walk.approach]+" · вход через дверь"
		return "Площадь Прилива · гильдия на севере" if state.city else "Войдите в трактир через центральную дверь"
	if walk.climbing:
		return "Идите вдоль лестницы до площадки"
	if walk.level==1:
		return NAMES[active]+" · этаж 2 · спуск по лестнице"
	if state.station("fire"):
		return "У печи · выберите блюдо из своих продуктов"
	if state.can_work():
		return NAMES[active]+" · выберите рецепт"
	return NAMES[active]+" · этаж 1 · выход через дверь"

func pave(abyss: bool) -> void:
	var plaza:=MeshInstance3D.new()
	var mesh:=PlaneMesh.new()
	mesh.size=District.Land.PORT.size
	plaza.mesh=mesh
	var material:=ShaderMaterial.new()
	material.shader=preload("res://modules/world/quay.gdshader")
	material.set_shader_parameter("abyss",float(abyss))
	road=material
	nocturne=float(abyss)
	plaza.material_override=material
	plaza.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(plaza)
	# Lamps stand on the existing blocked porch strips, away from door channels.
	for id:String in ["tavern","forge","workshop","warehouse","cottage","townhouse"]:
		var lamp:=api.create_visual("arch.lamp_post.far",0)
		lamp.position=state.transforms[id]*Vector3(-1.68,0,walk.plans[id].depth*.5+1.47)
		add_child(lamp)
	# Beyond streamed shore tiles the ortho camera sees the sky below the
	# waterline at oblique angles. A deep-water skirt has no playable surface.
	var horizon:=MeshInstance3D.new()
	var plane:=PlaneMesh.new()
	plane.size=Vector2(240,240)
	var data:=plane.get_mesh_arrays()
	var deep:=PackedVector2Array()
	deep.resize(data[Mesh.ARRAY_VERTEX].size())
	deep.fill(Vector2(1,12))
	data[Mesh.ARRAY_TEX_UV]=deep
	var water:=ArrayMesh.new()
	water.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,data)
	horizon.mesh=water
	horizon.material_override=VDMaterials.get_set(&"B").water
	horizon.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	horizon.position.y=-District.Land.QUAY-.43
	add_child(horizon)
