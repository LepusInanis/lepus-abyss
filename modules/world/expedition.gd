extends Node3D

const Climate := preload("res://modules/art/climate.gd")
var climate: Climate
var weather_mode := 0
const Journey := preload("res://modules/game/journey.gd")
const Landscape := preload("res://modules/world/landscape.gd")
const Island := Journey.Island
const CAMERA := Vector3(12, 14, 12)
var preset := 1
var terrain: Landscape
var chunks: Dictionary[Vector2i, Node3D] = {}
var anchor := Vector2.INF
var coverage := Vector2.ZERO
var pending: Array[Vector2i] = []
var shrunk := {}
var crops := Node3D.new()
var seen_garden := -1
var structures := Node3D.new()
var seen_revision := -1
var ghost: Node3D
var ghost_type := ""
var preview_mat := StandardMaterial3D.new()
var kit := Landscape.Kit.new()
var provider: Object
var game: Journey
var hero: Node3D
var models: Dictionary[String, Node3D] = {}
var camera := Camera3D.new()
var sun: DirectionalLight3D
var sky := Environment.new()
var stride: float = 0
var zoom: float = 10.5
var last_cell := Vector2.INF
var next_light := 0.0
var target := MeshInstance3D.new()

func visual(kind: String, style: float) -> Node3D:
	if provider and provider.has_method("create_visual"):
		var result: Node3D = provider.call("create_visual", kind, style)
		if result:
			return result
	return kit.create_visual(kind, style)

func setup(state: Journey, quality: int) -> void:
	game = state
	add_child(crops)
	add_child(structures)
	preview_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	preview_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	if provider is VLFieldProvider:
		VLQuality.set_level(quality as VLQuality.Level)
		VisualLibrary.lod_camera_offset = CAMERA.length()
	terrain = Landscape.new(game.island, kit)
	terrain.detailed = provider is VLFieldProvider
	var ocean := PlaneMesh.new()
	ocean.size = Vector2(150, 150)
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color("0a618a")
	ocean.material = mat
	var backdrop := MeshInstance3D.new()
	backdrop.mesh = ocean
	backdrop.position.y = -3.5 if terrain.detailed else -0.06
	add_child(backdrop)
	hero = visual("traveler", 0)
	add_child(hero)
	var outline := TorusMesh.new()
	outline.inner_radius = 0.65
	outline.outer_radius = 0.706
	outline.rings = 24
	outline.ring_segments = 6
	var gold := StandardMaterial3D.new()
	gold.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	gold.albedo_color = Color("ffe089")
	outline.material = gold
	target.mesh = outline
	add_child(target)
	if terrain.detailed:
		climate = Climate.new()
		climate.choice = weather_mode
		add_child(climate)
		climate.setup(hero,CAMERA.length(),game.clock)
		sky = climate.atmosphere.environment
		sun = climate.atmosphere.sun
	else:
		var world := WorldEnvironment.new()
		sky.background_mode = Environment.BG_COLOR
		sky.background_color = Color("83bdbf")
		sky.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
		world.environment = sky
		add_child(world)
		sun = DirectionalLight3D.new()
		sun.directional_shadow_max_distance = 42
		add_child(sun)
	set_quality(quality)
	camera.projection = Camera3D.PROJECTION_ORTHOGONAL
	camera.far = 80
	add_child(camera)
	camera.current = true
	camera.position = game.island.point(game.position) + CAMERA
	camera.look_at(camera.position - CAMERA)
	update_view(0.0, false)

func set_quality(level: int) -> void:
	preset = level
	kit.matte.specular_mode = BaseMaterial3D.SPECULAR_DISABLED
	kit.matte.shading_mode = BaseMaterial3D.SHADING_MODE_PER_VERTEX if level == 0 else BaseMaterial3D.SHADING_MODE_PER_PIXEL
	for chunk in chunks.values():
		terrain_shadows(chunk)

	sun.shadow_enabled = level > 0
	sun.directional_shadow_mode = DirectionalLight3D.SHADOW_ORTHOGONAL if level < 2 else DirectionalLight3D.SHADOW_PARALLEL_2_SPLITS

func terrain_shadows(chunk: Node3D) -> void:
	# Keep contact shadows from actors and props. Skip terrain self shadows on mobile presets.
	chunk.get_child(0).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if preset >= 2 else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

func spawn(id: String) -> void:
	var obj := game.island.objects[id]
	var cell := game.island.chunk_at(obj.at)
	if not chunks.has(cell):
		return
	if provider is VLFieldProvider:
		provider.biome = &"forest" if game.island.biome(obj.at) == "Лес" else &"meadow"
	var node := visual(obj.kind, obj.style)
	if obj.kind == "stone" and game.island.find_at(obj.at) == "quartz":
		node.add_child(visual("crystal",0))
	node.position = game.island.point(obj.at)
	if obj.kind != "camp":
		node.rotation.y = obj.style * TAU
		node.scale = Vector3.ONE * (0.85 + 0.3 * obj.style)
	chunks[cell].add_child(node)
	models[id] = node

func remove_model(id: String) -> void:
	shrunk.erase(id)
	if models.has(id):
		models[id].queue_free()
	models.erase(id)

func lighting() -> void:
	if climate:
		climate.sync(game.island,game.position,game.clock)
		return
	var phase := TAU * (game.clock - 0.25)
	var light := smoothstep(-0.16, 0.28, sin(phase))
	var noon := smoothstep(0.08, 0.75, sin(phase))
	sun.rotation_degrees = Vector3(-24 - 32 * noon, -42 + cos(phase) * 60, 0)
	sun.light_energy = lerpf(0.39, 0.48, light)
	var day := Color("ffab73").lerp(Color("fff1d3"), noon)
	sun.light_color = Color("879fea").lerp(day, light)
	sky.ambient_light_color = Color("778bde").lerp(Color("d2eaff"), light)
	sky.ambient_light_energy = lerpf(0.42, 0.49, light)

func update_view(delta: float, moving: bool) -> void:
	stream()
	sync_site()
	sync_garden()
	next_light -= delta
	if next_light <= 0.0 or delta == 0:
		lighting()
		next_light = 0.2
	var pos := game.island.point(game.position)
	if moving:
		stride += delta * 14
	hero.position = pos + Vector3.UP * (absf(sin(stride)) * 0.125 if moving else 0.0)
	hero.rotation.y = atan2(game.direction.x, game.direction.y)
	hero.rotation.z = 0.07 * sin(stride) if moving else 0.0
	camera.size = zoom
	camera.position = pos + CAMERA + Vector3.UP * 0.55
	if delta > 0 and last_cell.distance_squared_to(game.position) < 0.003:
		return
	last_cell = game.position
	for node: Node3D in structures.get_children():
		if node.has_meta("roof"):
			node.visible = game.position.distance_to(Vector2(node.position.x, node.position.z)) > 1.65
		elif node.has_meta("wall"):
			var relative := (Vector2(node.position.x,node.position.z) - game.position).rotated(PI/4)
			node.scale.y = 0.28 if absf(relative.x) < 0.97 and relative.y > 0.2 and relative.y < 2.0 else 1.0
	if climate:
		VLMaterials.set_grass_interactor(pos,0.65)
		var limit := float(VLQuality.get_setting("grass_distance"))
		VLMaterials.set_grass_fade(pos,limit * 0.8,limit)
	var id := game.nearest()
	target.visible = models.has(id)
	if target.visible:
		target.position = models[id].position + Vector3.UP * 0.17
	# Suppress only foliage directly between camera and traveler.
	var next := {}
	for key: String in game.island.nearby(game.position, 4.3):
		var obj := game.island.objects[key]
		if obj.kind == "tree" and models.has(key):
			var offset: Vector2 = (obj.at - game.position).rotated(PI / 4)
			if absf(offset.x) < 1.04 and offset.y > 0.4 and offset.y < 4.0:
				next[key] = true
				if not shrunk.has(key):
					models[key].scale = Vector3.ONE * 0.26
	for key: String in shrunk:
		if models.has(key) and not next.has(key):
			models[key].scale = Vector3.ONE * (0.85 + 0.3 * game.island.objects[key].style)
	shrunk = next

func stream() -> void:
	var rect := get_viewport().get_visible_rect().size
	var view := Vector2(zoom * rect.x / maxf(1,rect.y),zoom)
	var jump := anchor.distance_squared_to(game.position) > 36 or coverage != view
	if jump or anchor.distance_squared_to(game.position) >= 1:
		anchor = game.position
		coverage = view
		pending.clear()
		var radius := view.x * 0.354 + view.y * 0.56 + 6.5
		var origin := game.island.chunk_at(anchor - Vector2.ONE * radius)
		var end := game.island.chunk_at(anchor + Vector2.ONE * radius)
		var bound := game.island.extent
		for x in range(maxi(-bound,origin.x),mini(bound,end.x + 1)):
			for z in range(maxi(-bound,origin.y),mini(bound,end.y + 1)):
				var cell := Vector2i(x,z)
				if not chunks.has(cell):
					pending.append(cell)
		for cell: Vector2i in chunks.keys():
			# A small unload margin prevents churn at the boundary.
			var center := (Vector2(cell) + Vector2.ONE * 0.5) * Island.SIDE
			var d := (anchor - center).abs()
			if maxf(d.x,d.y) > radius + Island.SIDE / 2.0 + 2:
				for id: String in game.island.regions.get(cell,{}):
					models.erase(id)
					shrunk.erase(id)
				var old := chunks[cell]
				remove_child(old)
				old.queue_free()
				chunks.erase(cell)
				seen_revision = -1
				seen_garden = -1
	while not pending.is_empty():
		var cell: Vector2i = pending.pop_front()
		var chunk := terrain.chunk(cell)
		terrain_shadows(chunk)
		chunks[cell] = chunk
		add_child(chunk)
		for id: String in game.island.regions.get(cell,{}):
			spawn(id)
		seen_revision = -1
		seen_garden = -1
		last_cell = Vector2.INF
		if not jump:
			break

func sync_site() -> void:
	if seen_revision == game.site.revision:
		return
	seen_revision = game.site.revision
	for old in structures.get_children():
		structures.remove_child(old)
		old.queue_free()
	if provider is VLFieldProvider:
		provider.biome = &"meadow"
	for part in game.site.parts:
		if not chunks.has(game.island.chunk_at(part.at)):
			continue
		var model := visual("door_open" if part.open else part.kind, 0)
		model.position = game.island.point(part.at)
		model.rotation.y = part.turn * PI/2
		if part.kind == "roof":
			model.set_meta("roof", true)
		if part.kind in ["wall","window","door"]:
			model.set_meta("wall",true)
		structures.add_child(model)
	last_cell = Vector2.INF

func aim(pixel: Vector2) -> Vector2:
	var origin := camera.project_ray_origin(pixel)
	var ray := camera.project_ray_normal(pixel)
	var height := game.island.ground(game.position)
	var p := Vector2.ZERO
	for i in 4:
		var hit := origin + ray * ((height - origin.y) / ray.y)
		p = Vector2(hit.x, hit.z).limit_length(64)
		height = clampf(game.island.ground(p), 0, 8)
	return p

func preview(kind: String, p: Vector2, turn: int, valid: bool) -> void:
	if ghost_type != kind:
		if ghost:
			ghost.queue_free()
		ghost_type = kind
		if kind == "":
			ghost = null
			return
		ghost = kit.create_visual(kind, 0)
		ghost.material_override = preview_mat
		ghost.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		for child in ghost.get_children():
			child.queue_free()
		add_child(ghost)
	if ghost:
		ghost.position = game.island.point(p) + Vector3.UP * 0.06
		ghost.rotation.y = turn * PI / 2
		preview_mat.albedo_color = Color("5cffe2bc") if valid else Color("ff6049c9")

func sync_garden() -> void:
	if seen_garden == game.garden.revision:
		return
	seen_garden = game.garden.revision
	for old in crops.get_children():
		crops.remove_child(old)
		old.queue_free()
	for plot in game.garden.plots:
		if not chunks.has(game.island.chunk_at(plot.at)):
			continue
		var stage := game.garden.stage(plot)
		var key := "plot_%s_%d_%s" % [plot.crop, stage, plot.water > 0.2]
		if not kit.cache.has(key):
			var m := Landscape.Facets.new()
			for row in 3:
				var z := row * 0.3 - 0.3
				m.box(Vector3(0,0.02,z),Vector3(0.92,0.13,0.28),Color("674437" if plot.water > 0.2 else "ac7a48"))
				for col in 3:
					if stage == 0:
						continue
					var p := Vector3(col * 0.28 - 0.28,0.085,z)
					var h := stage * (0.17 if plot.crop == "wheat" else 0.1)
					m.taper(p,p + Vector3.UP * h,Vector2.ONE * 0.07,Vector2.ONE * 0.032,Color("619435"),5)
					var tint := Color("9dd95a")
					if stage == 4:
						tint = Color({"wheat":"ffcc52","radish":"f84559","berry":"9555d2"}[plot.crop])
					m.lump(p + Vector3.UP * h, Vector3(0.1,0.07,0.08),tint,5)
			kit.cache[key] = m.mesh()
		var plant := kit.instance(kit.cache[key])
		plant.position = game.island.point(plot.at)
		crops.add_child(plant)

var fishing_line: MeshInstance3D

func show_line() -> void:
	var m := Landscape.Facets.new()
	var bob := Vector3(game.line.spot.x,0.075,game.line.spot.y)
	var hand := hero.position + Vector3.UP * 0.68
	var tip := hand.lerp(bob,0.44) + Vector3.UP * 1.34
	m.taper(hand,tip,Vector2.ONE * 0.035,Vector2.ONE * 0.022,Color("8f4929"),5)
	m.taper(bob,tip,Vector2.ONE * 0.012,Vector2.ONE * 0.009,Color.WHITE,4)
	m.lump(bob,Vector3(0.11,0.14,0.11),Color("ff4936"))
	fishing_line = kit.instance(m.mesh())
	add_child(fishing_line)

func hide_line() -> void:
	if fishing_line:
		fishing_line.queue_free()
