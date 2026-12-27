extends Node3D

var created_frame := Engine.get_frames_drawn()
var log_event := Callable()

const Climate := preload("res://modules/art/climate.gd")
var climate: Climate
var weather_mode := 0
var safe_day := false
const Journey := preload("res://modules/game/journey.gd")
const Landscape := preload("res://modules/world/landscape.gd")
const Island := Journey.Island
const Depth := preload("res://modules/world/view_depth.gd")
const CAMERA := Vector3(12, 14, 12) * (Depth.EYE / sqrt(484.0))
# G01.2 lighting and particle budget stays at High on mobile. Geometry,
# ground detail and decorative plants can use Ultra independently.
var preset := 1
var detail_tier := 1
var terrain: Landscape
var chunks: Dictionary[Vector2i, Node3D] = {}
var moving_anchor := Vector2.INF
var drawn_axis := Vector3.ZERO
var drawn_size := 0.
var field_busy := false
var loaded_cells := 0
var retired_cells := 0
var peak_queue := 0
var stream_usec := 0
var tree_changes := 0
var light_anchor := Vector2.INF
var local_lights: Array[OmniLight3D] = []
var anchor := Vector2.INF
var coverage := Vector2.ZERO
var sight:=Vector2.ZERO
var streamed_pitch:=0.
var last_center:=Vector3.INF
var pending: Array[Vector2i] = []
var occlusion := preload("res://modules/art/occlusion.gd").new()
const Wildlife := preload("res://modules/world/wildlife.gd")
var wildlife := Wildlife.new()
var residents := preload("res://modules/world/residents.gd").new()
var crops := Node3D.new()
var seen_garden := -1
var structures := Node3D.new()
var visible_parts: Dictionary[Array, Node3D] = {}
var visible_plots: Dictionary[Vector2, MeshInstance3D] = {}
var seen_revision := -1
var ghost: Node3D
var ghost_type := ""
var preview_mat := StandardMaterial3D.new()
var kit := Landscape.Kit.new()
var provider: Object
var game: Journey
var hero: Node3D
const Traveler := preload("res://modules/art/traveler.gd")
var traveler := Traveler.new()
var use_studio := true
var models: Dictionary[String, Node3D] = {}
var camera := Camera3D.new()
var sun: DirectionalLight3D
var sky := Environment.new()
var stride: float = 0
var views := [Vector3(0,39.5212,10.5),Vector3(0,39.5212,9)]
var roofs := {}
var indoor := false
var floor_height := 0.0
var style_mode := 0
var pigments: ShaderMaterial
var profile: Vector3:
	get: return views[int(indoor)]
var yaw: float:
	get: return deg_to_rad(profile.x)
var zoom: float:
	get: return profile.z
	set(value):
		var pose:=profile
		pose.z=value
		views.fill(pose)
var focus := Vector3.INF
var camera_offset := CAMERA

# Cut at construction seams. Keep the opaque geometry in the shadow pass,
# and restore the original mode when the player walks out or turns away.
var panels:Dictionary={}
func panel_visibility(pos:Vector3)->void:
	var head:=pos+Vector3.UP*1.15
	var behind:=head+camera.basis.z*9.
	for center:Vector2 in panels:
		var row:Array=panels[center]
		var hide_tile:=false
		if center.distance_squared_to(game.position)<45:
			var bounds:=AABB(game.island.point(center)+Vector3(-1,2.1,-1),Vector3(2,.97,2))
			hide_tile=bounds.intersects_segment(head,behind)!=null or (game.position/2).round()*2==center
		if row[0]==hide_tile:continue
		row[0]=hide_tile
		for node:GeometryInstance3D in row[1]:
			node.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY if hide_tile else row[1][node]

func follow(pos: Vector3, dt: float, region_inside: int=-1) -> void:
	var inside := roofs.has((game.position/2).round()*2) if region_inside<0 else bool(region_inside)
	if indoor!=inside:
		views[int(inside)] = profile
		indoor = inside
		occlusion.set_inside(indoor)
	var goal := pos+Vector3.UP*(0.55+floor_height)
	var t := 1.0 if dt<=0 or focus.distance_squared_to(goal)>9 else 1.0-exp(-18*dt)
	focus = goal if t>=1 else focus.lerp(goal,t)
	var pitch := deg_to_rad(profile.y)
	var target_offset := Vector3(sin(PI/4+yaw)*cos(pitch),sin(pitch),cos(PI/4+yaw)*cos(pitch))*Depth.EYE
	# slerp has no well-defined axis at the last fraction of a degree.
	if t>=1 or camera_offset.distance_squared_to(target_offset)<.000001:
		camera_offset = target_offset
	elif camera_offset.cross(target_offset).length_squared()<.05:
		camera_offset = camera_offset.lerp(target_offset,t)
	else:
		camera_offset = camera_offset.slerp(target_offset,t)
	camera.position = focus+camera_offset
	camera.look_at(focus)
	camera.size = lerpf(camera.size,zoom,t)
	if panels:panel_visibility(pos)

func light_budget() -> int:
	var limit := int(VLQuality.get_setting("max_lights"))
	return mini(limit,VDLightBudget.cap_for(preset,true)) if VDQuality.is_mobile() else limit

func active_style() -> String:
	if safe_day:
		return "B"
	return "C" if style_mode==1 or (style_mode==2 and (game.clock<0.25 or game.clock>=0.75)) else "B"

var last_cell := Vector2.INF
var next_light := 0.0
var target := MeshInstance3D.new()

func visual(kind: String, style: float) -> Node3D:
	if kind=="forge" and provider is VLFieldProvider:
		var model: Node3D = preload("res://architecture/models/anvil_far.glb").instantiate()
		model.scale = Vector3.ONE*0.88
		if not pigments:
			pigments = ShaderMaterial.new()
			pigments.shader = preload("res://modules/art/c01/paint.gdshader")
			pigments.set_shader_parameter("grain",preload("res://modules/art/c01/grain.png"))
		for part: MeshInstance3D in model.find_children("*","MeshInstance3D",true,false):
			part.material_override = pigments
		return model
	if kind in ["post","camp","cold_fire","forge","furnace","lab","press"]:
		return kit.create_visual(kind,style)
	if provider and provider.has_method("create_visual"):
		var result: Node3D = provider.call("create_visual", kind, style)
		if result:
			return result
	return kit.create_visual(kind, style)

var backdrop := MeshInstance3D.new()

var hollows := preload("res://modules/world/hollows.gd").new()

func setup(state: Journey, quality: int, detail: int = -1) -> void:
	game = state
	detail_tier = detail if detail>=0 else quality
	if VDQuality.is_mobile():
		quality = mini(quality,VDQuality.HIGH)
	add_child(crops)
	add_child(structures)
	preview_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	preview_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	if provider is VLFieldProvider:
		if int(VLQuality.level)!=quality:
			VLQuality.set_level(quality as VLQuality.Level)
		VisualLibrary.lod_camera_offset = CAMERA.length()
	terrain = Landscape.new(game.island, kit)
	terrain.detail_tier = detail_tier
	terrain.detailed = provider is VLFieldProvider
	var ocean := PlaneMesh.new()
	ocean.size = Vector2(150, 150)
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color("0a618a")
	if terrain.detailed:
		ocean.subdivide_width = 96
		ocean.subdivide_depth = 96
	else:
		ocean.material = mat
	backdrop.mesh = terrain.sea_mesh(ocean) if terrain.detailed else ocean
	backdrop.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	backdrop.position.y = 0.0 if terrain.detailed else -0.06
	add_child(backdrop)
	backdrop.visible=not game.depths.active
	add_child(hollows)
	hollows.setup(game)
	CLActor.lod_camera_offset = CAMERA.length()
	WLWeapon.lod_camera_offset = CAMERA.length()
	preset = quality
	wildlife.level = quality
	wildlife.log_event = log_event
	wildlife.surface = quality==0 or not terrain.detailed
	add_child(wildlife)
	replace_hero(game.look)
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
	if terrain.detailed and not game.depths.active:
		climate = Climate.new()
		climate.choice = weather_mode
		add_child(climate)
		climate.setup(hero,quality,detail_tier)
		sky = climate.atmosphere.env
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
	camera.far = Depth.EXTRA + [58.0,68.0,80.0,94.0][detail_tier]
	add_child(camera)
	camera.current = true
	camera.position = game.island.point(game.position) + CAMERA
	camera.look_at(camera.position - CAMERA)
	update_view(0.0, false)

func replace_hero(look: Array) -> void:
	if log_event.is_valid():
		log_event.call("hero","build")
	if hero:
		remove_child(hero)
		hero.queue_free()
	if provider is CLFieldProvider or provider is CLProvider:
		provider.hero_appearance = Traveler.appearance(look)
		provider.draw_fishing_line = true
		provider.cancel_host_motion = false
	hero = null
	if use_studio:
		var shape := game.identity.appearance if game.identity.appearance else Traveler.Rig.Studio.legacy(look)
		var px := Traveler.Rig.pixels(get_viewport(),zoom,shape)
		hero = traveler.field(shape,game.cargo.worn,game.identity.style,Traveler.Rig.detail(px,-1,preset),game.hand)
	if not hero and game.identity.appearance:
		var avatar := VDHero.new()
		avatar.look = game.identity.appearance.duplicate()
		avatar.wear(game.cargo.worn.values())
		var holder := CLHeroRoot.new()
		holder.setup(avatar,avatar.get_height(),false)
		hero = holder
	elif not hero:
		hero = visual("traveler",0)
	hero.position = game.island.point(game.position)
	add_child(hero)
	if hero is CLHeroRoot:
		traveler.bind(hero)
		if not game.identity.appearance:
			traveler.fit_legacy(game.cargo.worn.values())
	if climate:
		climate.weather.follow = hero

func _process(delta: float) -> void:
	if game:
		impacts.advance(delta)
		traveler.tick(delta,game.line.held)

func set_quality(level: int) -> void:
	preset = level
	wildlife.level = level
	wildlife.detail = detail_tier
	kit.matte.specular_mode = BaseMaterial3D.SPECULAR_DISABLED
	kit.matte.shading_mode = BaseMaterial3D.SHADING_MODE_PER_VERTEX if level == 0 else BaseMaterial3D.SHADING_MODE_PER_PIXEL
	for chunk in chunks.values():
		terrain_shadows(chunk)

	# VDQuality owns the shadow-enable decision, including diagnostic overrides.
	VDQuality.apply(null,sun,level)
	light_anchor = Vector2.INF
	sun.directional_shadow_max_distance = Depth.EXTRA + [0.0,23.0,36.0,42.0][level] if level else 0.0
	# Keep the cascade seam relative to the player.
	if level>=2:sun.directional_shadow_split_1=(Depth.EXTRA+0.1*(sun.directional_shadow_max_distance-Depth.EXTRA))/sun.directional_shadow_max_distance
	sun.directional_shadow_mode = DirectionalLight3D.SHADOW_ORTHOGONAL if level < 2 else DirectionalLight3D.SHADOW_PARALLEL_2_SPLITS

func terrain_shadows(chunk: Node3D) -> void:
	# Keep contact shadows from actors and props. Skip terrain self shadows on mobile presets.
	chunk.get_child(0).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if preset >= 2 else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

var canopy: Dictionary = {}
var blend_shaders := {}
var masked: Dictionary[String, MeshInstance3D] = {}

# Mesh LOD is independent of the mobile light budget. Both surfaces
# switch together. Never replace the owner Node3D or a pending strike.
static func tree_tier(quality:int,distance:float,prev:int=-1) -> int:
	if quality==0:return 2
	var close:float=[0.,0.,8.,11.][quality]
	if quality>=2 and distance<close+(1.6 if prev==0 else 0.):return 0
	var far:float=[0.,10.,13.,15.][quality]
	return 1 if distance<far+(1.8 if prev==1 else 0.) else 2

func field_resource(obj: Dictionary) -> Node3D:
	var zone := terrain.zone(obj.at)
	var tree: bool = obj.kind=="tree"
	# Species/age were tied to yield. That discarded both veteran
	# silhouettes and made every large forest tree the same species.
	var variant:=0
	var kind:=&"boulder"
	if tree:
		var x:=floori(obj.at.x)
		var z:=floori(obj.at.y)
		kind=VDZone.pick_tree(zone,game.island.sample(x,z,2661))
		var roll:=int(game.island.sample(x,z,2662)*16)
		variant=VDTrees.pick_variant(roll)
		if obj.style>.73 and not variant:variant=4
	var mesh := MeshInstance3D.new()
	var lod: int = climate.atmosphere.preset.lod
	if tree:
		if obj.get("resource","")=="ash":kind=&"ash"
		lod=tree_tier(detail_tier,game.position.distance_to(obj.at))
	if log_event.is_valid():
		log_event.call("lod",("tree/" if tree else "stone/")+str(lod))
	mesh.mesh = VDZone.mesh(zone,kind,variant,lod) if tree else terrain.strata.boulder(zone,int(obj.style*12)%12,lod)
	# Every tree uses the shared opaque material until it crosses the
	# camera-to-player corridor. Only nearby occluders enter the alpha pass.
	var holder := Node3D.new()
	holder.add_child(mesh)
	if tree:
		# Include the maximum wind displacement on the colour and shadow
		# instances even when their rest bounds only graze the frustum.
		mesh.extra_cull_margin = .16
		holder.set_meta("tree_render",[zone,kind,variant,lod])
	return holder

func fade_tree(id: String) -> void:
	var mesh := models[id].get_child(0) as MeshInstance3D
	for i in mesh.mesh.get_surface_count():
		if mesh.material_override==kit.matte:
			mesh.material_override = null
		var base := mesh.mesh.surface_get_material(i) as ShaderMaterial
		if not base:
			base = VDMaterials.get_set(&"B").lit
		if not canopy.has(base):
			var copy := base.duplicate() as ShaderMaterial
			if not blend_shaders.has(base.shader):
				var shader := Shader.new()
				shader.code = "#define FIELD_BLEND\n"+base.shader.code
				blend_shaders[base.shader] = shader
			copy.shader = blend_shaders[base.shader]
			copy.render_priority = -1 if i==0 else 0
			copy.set_shader_parameter("use_custom_fade",false)
			canopy[base] = copy
		mesh.set_surface_override_material(i,canopy[base])
	mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var shade:=mesh.get_node_or_null("WindShadow") as MeshInstance3D
	if not shade:
		shade=MeshInstance3D.new()
		shade.name="WindShadow"
		mesh.add_child(shade)
	shade.show()
	shade.mesh = mesh.mesh
	shade.extra_cull_margin = mesh.extra_cull_margin
	shade.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY
	masked[id] = shade

func clear_fade(id: String) -> void:
	var shade := masked[id]
	masked.erase(id)
	if not is_instance_valid(shade):
		return
	var mesh := shade.get_parent() as MeshInstance3D
	shade.hide()
	mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	if not climate:
		mesh.material_override = kit.matte
	for i in mesh.mesh.get_surface_count():
		mesh.set_surface_override_material(i,null)

var previous_hero := Vector3.INF
var previous_axis := Vector3.ZERO
var previous_mask := Vector4.ZERO

func cutaway(pos: Vector3) -> void:
	if not camera.is_inside_tree() or camera.size<=0.0:
		return
	var size := get_viewport().get_visible_rect().size
	if size.x<=0 or size.y<=0:
		return
	var center := pos+Vector3.UP*0.88
	var at := camera.unproject_position(center)/size
	var capsule := Vector4(at.x,at.y,1.0/camera.size,-camera.to_local(center).z)
	var axis := camera.basis.z
	# Avoid a broad-phase allocation every frame while the camera rests.
	if pos==previous_hero and axis.is_equal_approx(previous_axis) and capsule.is_equal_approx(previous_mask):
		return
	previous_hero = pos
	previous_axis = axis
	previous_mask = capsule
	var near: Array[String] = []
	# A tilted sightline can pass through foliage rooted much further
	# away than a fixed horizontal query. Project the rotated local box
	# onto all three camera axes. Reject scenery wholly behind the hero.
	# Only actual, nearer fragments in the soft capsule will then fade.
	var horizontal := camera.basis.x
	var vertical := camera.basis.y
	var flat := Vector3(axis.x,0,axis.z).normalized()
	for id: String in models:
		var model := models[id]
		var offset := model.position - center
		if not model.visible or absf(horizontal.dot(offset)) > 9.0:
			continue
		if not model.has_meta("tree_render"):
			if climate or not game.island.objects.has(id) or game.island.objects[id].kind != "tree" or not game.size_of(id):
				continue
		if not model.get_child_count() or not model.get_child(0) is MeshInstance3D:
			continue
		var mesh := model.get_child(0) as MeshInstance3D
		var bounds := mesh.get_aabb()
		var mid := model.transform * bounds.get_center() - center
		var half := bounds.size * .5
		var project := model.basis.transposed()
		var margin := mesh.extra_cull_margin + (.28 if id in masked else .03)
		if absf(horizontal.dot(mid)) > (project * horizontal).abs().dot(half) + 1.38 + margin:
			continue
		if absf(vertical.dot(mid)) > (project * vertical).abs().dot(half) + 2.22 + margin:
			continue
		# The horizontal axis also separates boxes whose raised crown
		# is high in the frame and whose roots sit behind the hero.
		if flat.dot(mid) + (project * flat).abs().dot(half) < -2.22 * axis.y - margin:
			continue
		if axis.dot(mid) + (project * axis).abs().dot(half) < .06 - margin:
			continue
		near.append(id)
		if not id in masked:
			fade_tree(id)
	for id in masked.keys():
		if id not in near:
			clear_fade(id)
	for copy: ShaderMaterial in canopy.values():
		copy.set_shader_parameter("vd_hole",capsule)

func spawn(id: String) -> void:
	var obj := game.island.objects[id]
	var cell := game.island.chunk_at(obj.at)
	if not chunks.has(cell):
		return
	if provider is VLFieldProvider:
		provider.biome = &"forest" if game.island.biome(obj.at) == "Лес" else &"meadow"
	var loose: bool = obj.kind!="camp" and game.size_of(id)==0
	var node: Node3D
	if climate and not loose and obj.kind in ["tree","stone"]:
		node = field_resource(obj)
	else:
		node = visual(obj.kind, obj.style)
	if not climate and not loose and obj.kind=="tree" and node is MeshInstance3D:
		var tree := node as MeshInstance3D
		node = Node3D.new()
		node.add_child(tree)
	if loose and obj.kind=="tree":
		node.free()
		node = Node3D.new()
		var mat := StandardMaterial3D.new()
		mat.albedo_color = Color("be7e42")
		for i in 3:
			var twig := MeshInstance3D.new()
			var mesh := CylinderMesh.new()
			mesh.radial_segments = 6
			mesh.height = 0.82
			mesh.top_radius = 0.065
			mesh.bottom_radius = 0.085
			mesh.material = mat
			twig.mesh = mesh
			twig.rotation = Vector3(PI/2,0.26*i,0)
			twig.position = Vector3(0.11*i-0.11,0.09+i*0.05,0)
			node.add_child(twig)
	if not loose and obj.kind == "stone" and game.island.find_at(obj.at) == "quartz":
		node.add_child(visual("crystal",0))
	if obj.has("resource") and not (climate and obj.resource=="ash"):terrain.mark_material(node,obj.resource)
	node.position = game.island.point(obj.at)
	if obj.kind != "camp":
		node.rotation.y = obj.style * TAU
		node.scale = Vector3.ONE * ((0.49 if obj.kind=="stone" else 1.0) if loose else (0.85 + 0.3 * obj.style))
	if not loose and obj.kind in ["camp","stone"]:
		occlusion.bind(node)
	chunks[cell].add_child(node)
	models[id] = node
	previous_hero = Vector3.INF
	if climate and obj.kind == "camp":
		register_lights(node)

var impacts := preload("res://modules/art/strike.gd").new()

var isolation := 0
var probe := "normal"
var stream_after := 0

func set_probe(mode: String) -> void:
	probe=mode
	wildlife.pin_lod=mode=="lod"
	stream_after=Time.get_ticks_msec()+10000 if mode=="stream" else 0
	previous_hero=Vector3.INF
	if mode=="crown":
		for id in masked.keys():
			clear_fade(id)


func contact_point(id: String, tree: bool, aim: Vector2) -> Vector2:
	if not models.has(id):
		return Vector2.INF
	var model := models[id]
	var lip := Vector2(.21,.91) if tree else Vector2(.51,.47)
	if tree and model.has_meta("tree_render"):
		var spec: Array = model.get_meta("tree_render")
		lip.x = VDTrees.stem_radius(spec[1],spec[2]) * .91
	if not tree and climate and not aim.is_zero_approx():
		var toward := model.basis.inverse()*Vector3(-aim.x,0,-aim.y)
		var above := -1.0
		for part in model.get_children():
			if part is MeshInstance3D:
				var hit := Landscape.Strata.strike_face(part.mesh,toward.normalized())
				if hit.is_finite() and hit.y>above:
					above = hit.y
					lip = Vector2(hit.dot(toward.normalized()),hit.y)
	lip *= model.scale.x
	return Vector2(maxf(.05,aim.length()-lip.x),model.position.y+lip.y-game.island.deck(game.position))

func strike_resource(id: String, tree: bool, aim: Vector2, finished: bool, mark: Vector2 = Vector2.INF) -> void:
	if not models.has(id):
		return
	var model := models[id]
	var dir := Vector3(aim.x,0,aim.y).normalized() if not aim.is_zero_approx() else Vector3.FORWARD
	if not mark.is_finite():
		mark = contact_point(id,tree,aim)
	var spot := Vector3(game.position.x,game.island.deck(game.position),game.position.y)+dir*mark.x+Vector3.UP*mark.y
	if isolation!=3:
		impacts.contact(self,model,spot,dir,tree,preset,finished)
	if finished:
		remove_model(id)

const CUT_HEIGHT := .14

func spawn_stump(chunk: Node3D, record: Vector3) -> void:
	if not climate:
		return
	var at := Vector2(record.x,record.z)
	var cut := MeshInstance3D.new()
	cut.mesh = VDZone.mesh(terrain.zone(at),&"stump",0,1)
	var width := .58 + record.y * .52
	cut.scale = Vector3(width, CUT_HEIGHT / .42, width)
	cut.position = game.island.point(at)
	cut.rotation.y = TAU * record.y
	cut.name = "Cut"
	chunk.add_child(cut)

func remove_model(id: String) -> void:
	# A shadow proxy is a child of the canopy. Retire both in one render
	# boundary without material swaps, direct free or delayed callbacks.
	masked.erase(id)
	if models.has(id):
		var model := models[id]
		if model.has_meta("tree_render"):
			var cell := game.island.chunk_at(Vector2(model.position.x,model.position.z))
			if game.island.stumps.get(cell,{}).has(id):
				spawn_stump(model.get_parent(), game.island.stumps[cell][id])
		model.hide()
		model.queue_free()
		models.erase(id)
		if log_event.is_valid():
			log_event.call("deposit","retire")

func register_lights(model: Node3D) -> void:
	for lamp: OmniLight3D in model.find_children("*","OmniLight3D",true,false):
		local_lights.append(lamp)
	light_anchor = Vector2.INF

func budget_lights() -> void:
	light_anchor = anchor
	var focus := game.island.point(anchor)
	for i in range(local_lights.size()-1,-1,-1):
		if not is_instance_valid(local_lights[i]) or not local_lights[i].is_inside_tree():
			local_lights.remove_at(i)
	local_lights.sort_custom(func(a: OmniLight3D,b: OmniLight3D) -> bool:
		return a.global_position.distance_squared_to(focus) < b.global_position.distance_squared_to(focus))
	var limit := light_budget()
	for i in local_lights.size():
		var lamp := local_lights[i]
		var active := i < limit and lamp.global_position.distance_squared_to(focus) < 324
		lamp.visible = active
		lamp.set_process(active)
		var fire := lamp.get_parent() as VLFireFX
		if fire and fire.embers:
			fire.embers.emitting = active

func preheat(trace: Callable) -> void:
	var warm := VDShaderWarmup.new()
	add_child(warm)
	warm.target_trace = trace
	var policy := climate.atmosphere.preset.duplicate()
	policy.scale = get_viewport().scaling_3d_scale
	policy.msaa = 0
	policy.omni = light_budget()
	await warm.run(self,sun,sky,VDShaderWarmup.play_states(policy))
	warm.queue_free()

const Inn:=preload("res://modules/world/inn.gd")
var port: Inn

func cover_paving(on:bool)->void:
	for node:Node3D in chunks.values():
		if node.has_meta("quay_base"):node.get_child(0).visible=not on

func coastal_view(pos: Vector3) -> Vector3:
	var d:Vector2=(game.position-game.island.land.CITY).abs()
	var near:=maxf(d.x,d.y)
	# The port is a 68m square. Expand the on-ramp for shallow, wide views.
	# The guild ridge rises 16m, well above the near edge of the
	# ground footprint. Keep its silhouette even through a fast orbit.
	var frame:=get_viewport().get_visible_rect().size
	var pitch:=deg_to_rad(profile.y)
	var reach:=Vector2(zoom*.5*frame.x/maxf(1.,frame.y),zoom*.5/sin(pitch)+16./tan(pitch))
	var approach:=maxf(61.,36.+reach.length())
	if near>maxf(approach+9.,94.) and port:
		port.hide()
		port.queue_free()
		port=null
		cover_paving(false)
	if near<=approach and not port:
		port=Inn.new()
		add_child(port)
		port.setup(detail_tier,active_style()=="C",.5 if safe_day else game.clock,game.town)
		cover_paving(game.town.walk.open_world)
	if port and (near<=34 or port.active):
		port.step(Vector2.ZERO,0)
		if near<=34:return port.spot
	return pos

func lighting() -> void:
	if game.depths.active:
		var amber:=game.depths.active in ["mine","roost","amber"]
		sun.rotation_degrees=Vector3(-56,-31,0)
		sun.light_color=Color("ffd9ae" if amber else "becffe")
		sun.light_energy=1.08
		sky.ambient_light_color=Color("d0b1ab" if amber else "93b2d0")
		sky.ambient_light_energy=.57
		sky.background_color=Color({"roost":"9a8591","amber":"331b24","tide":"174554"}.get(game.depths.active,"201923" if amber else "111726"))
		return
	var clock := 0.5 if safe_day else game.clock
	var dusk := smoothstep(0.20,0.31,absf(clock-0.5))
	var abyss := 1.0 if active_style()=="C" else 0.0
	if port:
		for paint:ShaderMaterial in [port.api.shared_material,port.exterior,port.curtain]:
			paint.set_shader_parameter("dusk",dusk)
			paint.set_shader_parameter("abyss",abyss)
	if pigments:
		pigments.set_shader_parameter("dusk",dusk)
		pigments.set_shader_parameter("abyss",abyss)
	if climate:
		climate.sync(game.island,game.position,clock,abyss,dusk)
		for base: ShaderMaterial in canopy:
			for param in ["tint","saturation","rim","backlight"]:
				if base.get_shader_parameter(param)!=null:
					canopy[base].set_shader_parameter(param,base.get_shader_parameter(param))
		return
	# Simple models still share the G01.2 palette. No second light rig.
	var light := VDStyle.look_light(&"B",abyss,dusk)
	var angles: Vector2 = light.sun_angle
	sun.rotation_degrees = Vector3(angles.x,angles.y,0)
	sun.light_energy = light.sun_energy
	sun.light_color = VDStyle.lc(light.sun)
	sky.ambient_light_color = VDStyle.lc(light.ambient)
	sky.ambient_light_energy = light.ambient_energy
	sky.background_color = VDStyle.lc(light.bg)

var drop_meshes := {}
var bundles := {}
const Parcels:=preload("res://modules/art/parcels.gd")

var loot_anchor := Vector2.INF
var loot_count := -1
var loot_serial := -1

func sync_loot() -> void:
	var loot := game.encounter.loot
	if loot_count==loot.sources.size() and loot_serial==loot.serial and loot_anchor.distance_squared_to(game.position)<4:
		return
	loot_count = loot.sources.size()
	loot_serial = loot.serial
	loot_anchor = game.position
	for id: String in bundles.keys():
		if isolation==2 or not id in loot.sources or loot_anchor.distance_to(loot.sources[id].at)>18:
			if log_event.is_valid():
				log_event.call("loot","release/"+id)
			bundles[id].hide()
			bundles[id].queue_free()
			bundles.erase(id)
	if isolation==2:
		return
	for id: String in loot.sources:
		var drop: Dictionary = loot.sources[id]
		if id in bundles or loot_anchor.distance_to(drop.at)>18:
			continue
		if log_event.is_valid():
			log_event.call("loot","create/"+id)
		if drop.has("parcel"):
			var item: String = drop.parcel.id
			var prop := Traveler.Rig.Studio.create_weapon(&"skinning_knife" if item=="dagger" else StringName(item),2)
			if prop:
				Traveler.Rig.Tiers.fit(prop,item,drop.parcel.get("grade",-1))
				prop.rotation.x = PI*.5
				prop.rotation.y = .45
				prop.position = game.island.point(drop.at)+Vector3.UP*.13
				add_child(prop)
				bundles[id] = prop
				continue
		if drop.has("body"):
			var data := {"species":drop.species,"variant":drop.body.variant,"combat_rank":"elite" if drop.body.elite else "normal","clip":"sleep","phase":.65}
			var body := wildlife.fauna.create(data,2,"corpse/"+id,0)
			if body:
				var player := body.find_child("AnimationPlayer",true,false) as AnimationPlayer
				player.pause()
				body.position = game.island.point(drop.at)
				body.rotation.y = float(id.to_int()%7)
				add_child(body)
				bundles[id] = body
				continue
		var node := MeshInstance3D.new()
		var shape:=Parcels.kind(drop.items)
		if not drop_meshes.has(shape):drop_meshes[shape]=Parcels.build(shape)
		node.mesh=drop_meshes[shape]
		node.rotation.y=float(id.to_int()%17)*.91
		node.position = Vector3(drop.at.x,game.island.deck(drop.at)+.025,drop.at.y)
		if climate and shape in ["wood","ash"]:
			var cell := game.island.chunk_at(drop.at)
			for cut: Vector3 in game.island.stumps.get(cell,{}).values():
				if drop.at.distance_squared_to(Vector2(cut.x,cut.z)) < .01:
					node.position.y += CUT_HEIGHT
					break
		add_child(node)
		bundles[id] = node

var update_usec:=0
var npc_usec:=0
func update_view(delta: float, moving: bool) -> void:
	var start_us:=Time.get_ticks_usec()
	stream_usec=0
	npc_usec=0
	draw_field(delta,moving)
	update_usec=Time.get_ticks_usec()-start_us

func draw_field(delta:float,moving:bool)->void:
	# The isolation window never suppresses initial load, a teleport
	# or a walk beyond the loaded margin. Simulation is unaffected.
	if not stream_after or Time.get_ticks_msec()>=stream_after or anchor.distance_squared_to(game.position)>9:
		stream()
	hollows.sync(game)
	sync_loot()
	if climate and (seen_revision != game.site.revision or seen_garden != game.garden.revision):
		clear_plants()
	if not game.depths.active:
		sync_site()
		sync_garden()
	wildlife.sync(game.ecology,game.position,delta)
	if light_anchor != anchor and (climate or not local_lights.is_empty()):
		budget_lights()
	next_light -= delta
	if next_light <= 0.0 or delta == 0:
		if not game.depths.active and not game.town.walk.room:terrain.update_glass(game.contracts)
		lighting()
		next_light = 0.2
	var pos := game.island.point(game.position)
	pos.y=game.island.deck(game.position)
	game.town.align(game.position)
	if not game.depths.active:
		pos=coastal_view(pos)
		var before_people:=Time.get_ticks_usec()
		residents.sync(self,game,delta)
		npc_usec=Time.get_ticks_usec()-before_people
	if hero is CLHeroRoot or traveler.rig:
		traveler.move(pos,game.direction,delta,moving)
		traveler.hold(game.hand,game.workshop.grade(game.hand))
	else:
		if moving:
			stride += delta * 14
		hero.position = pos + Vector3.UP * (absf(sin(stride)) * 0.125 if moving else 0.0)
		hero.rotation.y = atan2(game.direction.x, game.direction.y)
		hero.rotation.z = 0.07 * sin(stride) if moving else 0.0
	follow(pos,delta,1 if port and port.loaded>=0 else -1)
	if port and not game.depths.active:
		port.screen_walls(pos,camera.basis.z)
	if terrain.gate_parts and not game.depths.active:terrain.gate_view(pos,camera.basis.z)
	if not game.depths.active and (covered_quay or port):quay_visibility()
	if climate:refresh_field()
	if probe!="crown":
		cutaway(pos)
	var old_lod: int = traveler.rig.lod if traveler.rig else -1
	traveler.detail(camera,preset)
	if traveler.rig and old_lod!=traveler.rig.lod and log_event.is_valid():
		log_event.call("lod","hero/"+str(traveler.rig.lod))
	if delta > 0 and last_cell.distance_squared_to(game.position) < 0.003:
		return
	last_cell = game.position
	if climate:
		VLMaterials.set_grass_interactor(pos,0.65)
		var limit := terrain.grass_distance()
		VLMaterials.set_grass_fade(pos,limit * 0.8,limit)
	var id := game.nearest()
	target.visible = not ghost and models.has(id) and game.hand in ["axe","pick","fists"] and (not game.guide.protected_intro() or game.guide.step in ["pickup","gravel","chop","mine"])
	if target.visible:
		target.position = models[id].position + Vector3.UP * 0.17

# Fully opaque 68 m quay. Only cull the water and terrain when the actual
# orthographic footprint (including rotation, camera lag and floor height)
# fits inside it. The shore, passing roofs and shadows remain visible.
var covered_quay:=false
func quay_visibility()->void:
	var covered:=port!=null and game.town.walk.open_world
	if covered:
		var frame:=get_viewport().get_visible_rect().size
		var axis:=camera.basis.z
		var ground:=game.island.land.PORT.grow(-1.5)
		for corner:Vector2 in [Vector2.ZERO,Vector2(frame.x,0),frame,Vector2(0,frame.y)]:
			var start:=camera.project_ray_origin(corner)
			var p:=start-axis*((start.y-Inn.District.Land.QUAY)/maxf(.01,axis.y))
			if not ground.has_point(Vector2(p.x,p.z)):
				covered=false
				break
	# Outside, opaque paving can obscure the entire deep-water skirt too.
	# Keep trees, shore cells and distant shadow casters until actually inside.
	if port:port.horizon.visible=not covered
	covered=covered and port.loaded>=0
	if covered==covered_quay:return
	if log_event.is_valid():log_event.call("visibility","roofed-quay" if covered else "shore")
	covered_quay=covered
	backdrop.visible=not covered
	for node:Node3D in chunks.values():node.visible=not covered

func stream() -> void:
	if game.depths.active:return
	var started:=Time.get_ticks_usec()
	var rect := get_viewport().get_visible_rect().size
	var view := Vector2(zoom * rect.x / maxf(1,rect.y),zoom)
	# Only discontinuous transfers require full coverage immediately.
	# A continuous pinch changes the queue, never the per-frame budget.
	var moved:=anchor.distance_squared_to(game.position)
	var jump:=moved>36.
	var heading:=Vector2(sin(PI/4+yaw),cos(PI/4+yaw))
	var pitch:=deg_to_rad(profile.y)
	var grazing:=Vector2(view.x*.5,view.y*.5/sin(pitch)+7.5/tan(pitch)).length()>=29.5
	if jump or moved>=1. or coverage.distance_squared_to(view)>.16 or absf(profile.y-streamed_pitch)>1.5 or (grazing and heading.dot(sight)<.99):
		streamed_pitch=profile.y
		sight=heading
		var lead:=Vector2.ZERO if jump else anchor.direction_to(game.position)*3.0
		anchor = game.position
		coverage = view
		pending.clear()
		var chosen:=Depth.plan(game.island,anchor,view,pitch,sight,lead,chunks)
		if not terrain.detailed:
			backdrop.position.x = roundf(anchor.x/12)*12
			backdrop.position.z = roundf(anchor.y/12)*12
		for cell:Vector2i in chosen:
			if not chunks.has(cell):pending.append(cell)
		peak_queue=maxi(peak_queue,pending.size())
		for cell:Vector2i in chunks.keys():
			if not chosen.has(cell):
				for id: String in game.island.regions.get(cell,{}):
					models.erase(id)
				var old := chunks[cell]
				for id: String in old.get_meta("deposits",[]):
					models.erase(id)
					# The shadow proxy belongs to the departing tree. A new
					# instance of the same resource must not reuse that proxy.
					masked.erase(id)
				if log_event.is_valid():
					log_event.call("terrain","unload")
				remove_child(old)
				old.queue_free()
				chunks.erase(cell)
				retired_cells+=1
				seen_revision = -1
				seen_garden = -1
	while not pending.is_empty():
		var cell: Vector2i = pending.pop_front()
		game.island.ensure_region(cell)
		if log_event.is_valid():
			log_event.call("terrain","load")
		var chunk := terrain.chunk(cell)
		chunk.set_meta("deposits",game.island.regions.get(cell,{}).keys())
		terrain_shadows(chunk)
		chunks[cell] = chunk
		chunk.visible=not covered_quay
		if port and game.town.walk.open_world and chunk.has_meta("quay_base"):chunk.get_child(0).hide()
		loaded_cells+=1
		add_child(chunk)
		for id: String in game.island.regions.get(cell,{}):
			spawn(id)
		for cut: Vector3 in game.island.stumps.get(cell,{}).values():
			spawn_stump(chunk,cut)
		seen_revision = -1
		seen_garden = -1
		last_cell = Vector2.INF
		if not jump:
			break
	stream_usec=Time.get_ticks_usec()-started

func refresh_field() -> void:
	# The old PI/4 ground test culled on-screen crowns after camera turns.
	# Use the current orthographic axes and project a canopy/shadow margin.
	if not field_busy and last_center.distance_squared_to(focus)<.16 and last_cell!=Vector2.INF and moving_anchor==anchor and drawn_axis.is_equal_approx(camera.basis.z) and is_equal_approx(drawn_size,camera.size):
		return
	last_center=focus
	drawn_axis=camera.basis.z
	drawn_size=camera.size
	moving_anchor=anchor
	field_busy=false
	var view:=get_viewport().get_visible_rect().size
	var span:=camera.size*Vector2(view.x/maxf(1.,view.y),1.)*.5
	var updates:=0
	for id in models:
		var model:=models[id]
		var offset:=model.position-focus
		var tree:=model.has_meta("tree_render")
		if not tree:
			model.visible=absf(camera.basis.x.dot(offset))<span.x+3. and absf(camera.basis.y.dot(offset))<span.y+3.
			continue
		var draw:=model.get_child(0) as MeshInstance3D
		var volume:=model.transform*draw.get_aabb()
		var half:=volume.size*.5
		var mid:=volume.get_center()-focus
		var edge:=Vector2(absf(camera.basis.x.dot(mid))-camera.basis.x.abs().dot(half),
			absf(camera.basis.y.dot(mid))-camera.basis.y.abs().dot(half))-span
		# Wind padding, then a reserve for offscreen shadow casters.
		var gap:=maxf(edge.x,edge.y)
		model.visible=gap<(6.8 if model.visible else 5.2)
		if not model.visible or probe=="lod":continue
		var spec:Array=model.get_meta("tree_render")
		var range_m:=Vector2(offset.x,offset.z).length()
		var lod:=tree_tier(detail_tier,range_m,spec[3])
		# Keep branches and cast shadow stable throughout a pan. Promote
		# just before the silhouette enters the frame and retire only offscreen.
		# A more detailed mesh remains valid until retirement. The draw
		# window is strictly bounded, so spinning across a screen edge
		# never alternates two different canopy envelopes in memory.
		lod=mini(lod,spec[3])
		if gap<2.8 and detail_tier>0:
			lod=mini(lod,mini(spec[3],1))
			if detail_tier==3 and range_m<14.:lod=0
		if lod==spec[3]:continue
		if updates>=2:
			field_busy=true
			continue
		var mesh:=model.get_child(0) as MeshInstance3D
		mesh.mesh=VDZone.mesh(spec[0],spec[1],spec[2],lod)
		if masked.has(id):masked[id].mesh=mesh.mesh
		spec[3]=lod
		updates+=1
		tree_changes+=1
		previous_hero=Vector3.INF
		if log_event.is_valid():log_event.call("lod","tree/"+str(lod))

func clear_plants() -> void:
	# Regenerate only the batches whose footprints actually changed.
	var footprints: Array[Rect2] = []
	for part in game.site.parts:
		if part.kind == "roof":
			continue
		var half := Journey.Settlement.half(part.kind,part.turn) + Vector2.ONE * 0.18
		footprints.append(Rect2(part.at - half,half * 2))
	for plot in game.garden.plots:
		footprints.append(Rect2(plot.at - Vector2.ONE * 0.65,Vector2.ONE * 1.3))
	for chunk in chunks.values():
		if not chunk.has_meta("plants"):continue
		var batch := chunk.get_meta("plants") as VLScatter
		if not batch:continue
		var region := Rect2(Vector2(batch.position.x,batch.position.z),batch.size)
		var nearby: Array[Rect2] = []
		for rect in footprints:
			if rect.intersects(region):
				nearby.append(rect)
		var old: Array[Rect2] = batch.get_meta("clearings")
		if old != nearby:
			old.assign(nearby)
			batch.build()

func sync_site() -> void:
	if seen_revision == game.site.revision:
		return
	seen_revision = game.site.revision
	light_anchor = Vector2.INF
	roofs.clear()
	for tile: Array in panels.values():
		if tile[0]:
			for piece:GeometryInstance3D in tile[1]:piece.cast_shadow=tile[1][piece]
	panels.clear()
	# A terrain boundary may change the visible set without changing the
	# settlement. Keep every unchanged mesh, light and particle emitter alive.
	var next: Dictionary[Array, Node3D] = {}
	if provider is VLFieldProvider:
		provider.biome = &"meadow"
	for part in game.site.parts:
		if not chunks.has(game.island.chunk_at(part.at)):
			continue
		if part.kind=="roof":
			roofs[part.at] = true
		var shape: String = "door_open" if part.open else part.kind
		if shape=="fire" and not part.lit:
			shape = "cold_fire"
		var key := [part.at, part.turn, shape]
		if visible_parts.has(key):
			next[key] = visible_parts[key]
			visible_parts.erase(key)
			continue
		var model := visual(shape, 0)
		model.position = game.island.point(part.at)
		model.rotation.y = part.turn * PI/2
		if part.kind in ["wall","window","door","fence","bench","chest","forge","furnace","lab","press"]:
			occlusion.bind(model,false,true)
		structures.add_child(model)
		next[key] = model
		if shape == "fire":
			register_lights(model)
	for old in visible_parts.values():
		structures.remove_child(old)
		old.queue_free()
	visible_parts = next
	for key:Array in next:
		if key[2]!="roof":continue
		var tile:Node3D=next[key]
		var meshes:=tile.find_children("*","GeometryInstance3D",true,false)
		if tile is GeometryInstance3D:meshes.append(tile)
		var modes:={}
		for piece:GeometryInstance3D in meshes:modes[piece]=piece.cast_shadow
		panels[key[0]]=[false,modes]
	last_cell = Vector2.INF

func aim(pixel: Vector2) -> Vector2:
	var origin := camera.project_ray_origin(pixel)
	var ray := camera.project_ray_normal(pixel)
	var height := game.island.ground(game.position)
	var p := Vector2.ZERO
	for i in 4:
		var hit := origin + ray * ((height - origin.y) / ray.y)
		p = Vector2(hit.x, hit.z)
		height = clampf(game.island.ground(p), 0, 8)
	return p

func tint_preview(node: Node) -> void:
	if node is MeshInstance3D:
		node.material_override = preview_mat
		node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	for child in node.get_children():
		if child is VLFireFX or child is Light3D or child is GPUParticles3D:
			child.free()
		else:
			tint_preview(child)

func preview(kind: String, p: Vector2, turn: int, valid: bool) -> void:
	if kind:
		target.hide()
	if ghost_type != kind:
		if ghost:
			ghost.queue_free()
		ghost_type = kind
		if kind == "":
			ghost = null
			return
		ghost = visual("cold_fire" if kind=="fire" else kind, 0)
		tint_preview(ghost)
		add_child(ghost)
	if ghost:
		ghost.position = game.island.point(p) + Vector3.UP * 0.06
		ghost.rotation.y = turn * PI / 2
		preview_mat.albedo_color = Color("53f488b5") if valid else Color("ff6049c9")

func sync_garden() -> void:
	if seen_garden == game.garden.revision:
		return
	seen_garden = game.garden.revision
	var next: Dictionary[Vector2, MeshInstance3D] = {}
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
		var plant := visible_plots.get(plot.at) as MeshInstance3D
		if plant:
			visible_plots.erase(plot.at)
			if plant.mesh != kit.cache[key]:
				plant.mesh = kit.cache[key]
		else:
			plant = kit.instance(kit.cache[key])
			plant.position = game.island.point(plot.at)
			crops.add_child(plant)
		next[plot.at] = plant
	for old in visible_plots.values():
		crops.remove_child(old)
		old.queue_free()
	visible_plots = next

var fishing_line: MeshInstance3D

func show_line(grade: int) -> void:
	if hero is CLHeroRoot or traveler.rig:
		traveler.cast(game.line.spot,grade)
		return
	var m := Landscape.Facets.new()
	var bob := Vector3(game.line.spot.x,0.075,game.line.spot.y)
	var hand := hero.position + Vector3.UP * 0.68
	var tip := hand.lerp(bob,0.44) + Vector3.UP * 1.34
	m.taper(hand,tip,Vector2.ONE * 0.035,Vector2.ONE * 0.022,Color("8f4929"),5)
	m.taper(bob,tip,Vector2.ONE * 0.012,Vector2.ONE * 0.009,Color.WHITE,4)
	m.lump(bob,Vector3(0.11,0.14,0.11),Color("ff4936"))
	fishing_line = kit.instance(m.mesh())
	add_child(fishing_line)

func track_float() -> Vector2:
	var p := game.line.float_point()
	var lift := 0.65*sin(PI*minf(1.0,game.line.elapsed/0.56))
	var bob := Vector3(p.x,0.075+lift,p.y)
	if traveler.fishing:
		traveler.target = bob
		if not traveler.rig:
			traveler.actor.line_target = bob
	return camera.unproject_position(bob)

func hide_line() -> void:
	traveler.stop()
	if fishing_line:
		fishing_line.queue_free()
