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
var close_detail := false
var close_home := ""
var last_sort := Vector2.INF
var curtain:=ShaderMaterial.new()
var blockers:Dictionary={}
var previous_eye:=Vector3.INF
var previous_ray:=Vector3.INF
var exterior := ShaderMaterial.new()
var road:ShaderMaterial
var nocturne:float
var horizon:=MeshInstance3D.new()
# Keep resource references, never detached nodes. Bounded by one house.
var shelf:=""
var front:PackedScene
var storeys:Array[PackedScene]=[]
var change_us:=0
var transitions:=0
func prepare(id:String,level:int)->void:
	if shelf!=id:
		shelf=id
		front=null
		storeys.clear()
	if level<0:
		if not front:front=load(api.visual_path("arch."+id,0))
	elif storeys.size()<=level:
		for i in range(storeys.size(),level+1):
			var floor_data:Dictionary=api.catalog.homes[id].floors[i]
			storeys.append(load(api.base.path_join(api.catalog.modules[floor_data.asset].path)))


func setup(quality: int, abyss: bool, clock: float, visit: District) -> void:
	state = visit
	api = state.api
	walk = state.walk
	position = Vector3(state.center.x,District.Land.QUAY,state.center.y) if walk.open_world else ORIGIN
	detail = quality>0
	close_detail = walk.open_world and quality>=2
	var paint := ShaderMaterial.new()
	paint.shader = preload("res://modules/art/c01/paint.gdshader")
	paint.set_shader_parameter("grain",preload("res://modules/art/c01/grain.png"))
	paint.set_shader_parameter("dusk",smoothstep(0.22,0.31,absf(clock-0.5)))
	paint.set_shader_parameter("abyss",1.0 if abyss else 0.0)
	api.shared_material = paint
	if walk.open_world:
		pave(abyss)
		preload("res://modules/world/rowhouse.gd").place(self,walk.private_lots,paint)
	else:
		add_child(api.create_visual("arch.plaza.far",0))
	curtain.shader=preload("res://modules/world/sight.gdshader")
	exterior.shader = preload("res://modules/world/facade.gdshader")
	for key: String in ["grain","dusk","abyss"]:
		exterior.set_shader_parameter(key,paint.get_shader_parameter(key))
	api.shared_material = exterior
	if state.city:
		add_child(api.create_visual("arch.fountain" if close_detail else "arch.fountain.far",0))
	for id: String in state.transforms:
		var base := Node3D.new()
		base.transform = state.transforms[id]
		add_child(base)
		var suffix := "" if close_detail and not state.views.has(id) else ".far"
		var facade := api.create_visual("arch."+id+suffix,0)
		base.add_child(facade)
		if id in state.views:
			var interior := Node3D.new()
			base.add_child(interior)
			kits[id] = {"id":id,"outside":facade,"distant":facade,"inside":interior}
			if id=="tavern":
				house = base
	api.shared_material = paint
	for id:String in kits:register_occluder(kits[id].distant)
	for child in get_children():
		if child is MeshInstance3D and child.material_override==paint:register_occluder(child)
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
	if offset and state.within(walk.position+offset):
		walk.move(offset)
	var level: int = walk.level if walk.room else -1
	if active!=walk.room or loaded!=level:
		previous_eye=Vector3.INF
		var began:=Time.get_ticks_usec()
		if active and active!=walk.room:
			api.sync(kits[active],-1,detail,api.shared_material)
			kits[active].outside.show()
		active = walk.room
		loaded = level
		if active:
			prepare(active,loaded)
			api.sync(kits[active],loaded,detail,api.shared_material)
			kits[active].outside.hide()
		change_us=Time.get_ticks_usec()-began
		transitions+=1
	if close_detail:
		refresh_front()
	var lift: float = walk.elevation+walk.current.plan.base*walk.current.scale if walk.room else 0.04
	spot = position+walk.position+Vector3.UP*lift

# Retain the complete far silhouette until the replacement is ready. Only one
# near exterior is resident, with spatial hysteresis at crossroads. Interiors
# own their own kit and never display either facade.
func refresh_front() -> void:
	var at := state.point()
	if active:
		last_sort = Vector2.INF
	elif at.distance_squared_to(last_sort)<.16:
		if close_home and shelf==close_home and not storeys:prepare(close_home,0)
		return
	else:
		last_sort = at
	var chosen := ""
	if not active:
		var best := 11.0
		for key: String in kits:
			var centre: Vector3 = state.transforms[key].origin
			var distance := at.distance_to(Vector2(centre.x,centre.z))
			if key == close_home:
				distance -= 1.8
			if distance < best:
				best = distance
				chosen = key
	if chosen == close_home:
		# Warm just the entrance floor on the next visit to the approach.
		if chosen and shelf==chosen and not storeys:prepare(chosen,0)
		return
	var near_front:Node3D
	if chosen:
		var old_paint:=api.shared_material
		api.shared_material=exterior
		prepare(chosen,-1)
		near_front=api.instantiate_visual(front)
		api.shared_material=old_paint
		if not near_front:return
	previous_eye=Vector3.INF
	if close_home:
		var old: Dictionary = kits[close_home]
		blockers.erase(old.outside)
		old.outside.hide()
		old.outside.queue_free()
		old.outside = old.distant
		old.outside.visible = active!=close_home
		close_home = ""
	if chosen:
		var kit: Dictionary = kits[chosen]
		kit.distant.get_parent().add_child(near_front)
		register_occluder(near_front)
		kit.distant.hide()
		kit.outside = near_front
		close_home = chosen

# Broad phase per closed building, narrow pass per obstructing mesh.
# Test the real assembled transforms once, not the lot's ground-plane centre.
func register_occluder(node:Node3D)->void:
	var pieces:=[]
	var whole:=AABB()
	var meshes:=[node] if node is MeshInstance3D else node.find_children("*","MeshInstance3D",true,false)
	for mesh:MeshInstance3D in meshes:
		var box:=mesh.global_transform*mesh.get_aabb()
		whole=box if not pieces else whole.merge(box)
		pieces.append([mesh,box,mesh.cast_shadow,false])
	blockers[node]=[whole.grow(.52),pieces,false]

func screen_walls(feet:Vector3,ray:Vector3)->void:
	if feet==previous_eye and ray.is_equal_approx(previous_ray):return
	previous_eye=feet
	previous_ray=ray
	var chest:=feet+Vector3.UP*.94
	var far:=chest+ray*20.
	var used:=false
	for node:Node3D in blockers:
		var item:Array=blockers[node]
		var overlap:=node.visible and item[0].intersects_segment(chest,far)!=null
		if not overlap and not item[2]:continue
		item[2]=overlap
		for row:Array in item[1]:
			var box:AABB=row[1]
			var cut:=overlap and box.grow(.46 if row[3] else .22).intersects_segment(chest,far)!=null
			if cut:used=true
			if cut==row[3]:continue
			row[3]=cut
			preload("res://modules/world/veil.gd").set_cut(row[0],cut,curtain,row[2])
	if used:
		curtain.set_shader_parameter("subject",chest)
		for key:String in ["grain","dusk","abyss"]:
			curtain.set_shader_parameter(key,exterior.get_shader_parameter(key))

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
	material.set_shader_parameter("distance_field",preload("res://modules/world/lanes.png"))
	road=material
	nocturne=float(abyss)
	plaza.material_override=material
	plaza.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(plaza)
	# Lamps stand on the existing blocked porch strips, away from door channels.
	for id:String in ["tavern","forge","workshop","warehouse","cottage","townhouse"]:
		var lamp:=api.create_visual("arch.lamp_post" if close_detail else "arch.lamp_post.far",0)
		lamp.position=state.transforms[id]*Vector3(-1.68,0,walk.plans[id].depth*.5+1.47)
		add_child(lamp)
	# Beyond streamed shore tiles the ortho camera sees the sky below the
	# waterline at oblique angles. A deep-water skirt has no playable surface.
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
