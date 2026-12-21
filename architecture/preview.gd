extends "res://square.gd"
## Mobile walkthrough and gallery. The original review scene stays available.
const LEVELS := ["LOW", "MEDIUM", "HIGH", "ULTRA"]
const TIMES_RU := ["День", "Вечер", "Ночь"]
const NAMES := {
	"city": "Площадь Прилива",
	"guild": "Гильдия авантюристов",
	"tavern": "Таверна",
	"cottage": "Дом с крыльцом",
	"townhouse": "Городской дом",
	"forge": "Кузница",
	"fishery": "Рыболовная лавка",
	"workshop": "Мастерская",
	"warehouse": "Торговый склад",
	"produce": "Фрукты",
	"apothecary": "Рыба и зелья",
	"gate": "Ворота",
	"watchtower": "Башня",
	"bridge": "Каменный мост",
	"ruins": "Колоннада",
	"dungeon": "Подземелье",
	"fountain": "Фонтан",
	"lamp_post": "Фонарный столб",
	"barrel": "Бочка",
	"crate": "Ящик",
	"anvil": "Наковальня",
	"table": "Стол",
	"hammer": "Молот",
	"lantern": "Фонарь",
	"sign": "Вывеска",
	"plaza": "Мощение",
	"grove": "Дерево",
	"bunting": "Гирлянда"
}
# Columns transform B vertex colours to the C palette. Mixed once per style step.
const MOON_PALETTE := Basis(Vector3(.65, .10, .64), Vector3(-.29, .80, .34), Vector3(.42, .05, .16))
const MOON_LIGHT := [
	[Color("e9e0ff"), .90, Color("98b6fa"), .56],
	[Color("f89bea"), .83, Color("939cea"), .47],
	[Color("ad9eff"), .50, Color("9890e1"), .38],
]
var placements: Array = architecture.zones.buildings
const START := Vector3(0, 0, 3.73)
var ids := NAMES.keys()
var walk := preload("res://walk.gd").new()
var logbook := preload("res://diagnostics.gd").new()
var hud
var pointer := Node3D.new()
var pool_amber := ShaderMaterial.new()
var pool_violet: ShaderMaterial
var room_paint: ShaderMaterial
var indoor := Vector3(0, 45, 9.6)
var outdoor := Vector3(7, 42, 19)
var camera_yaw := 7.
var framing := Vector3.ZERO
var last_level := -1
var camera_config := ConfigFile.new()
var camera_file := "user://architecture_camera.cfg"

var abyss := false
var blend := 0.0
var zoom := 16.0
var saved_pose := Vector3(7, 42, 19)
var marker_y := 0.0
var blockers: Array[Dictionary] = []
var last_tick := 0
var guard_message := ""
var paused := false
var loaded := false
var last_room := ""
var last_approach := ""
var last_focus := Vector3.INF

var busy := false


func _ready():
	if args.has("check") or args.has("bench") or args.has("gallery") or args.has("capture"):
		set_process(false)
		for unused in [town, halos, camera, sun, pointer]:
			unused.free()
		get_tree().change_scene_to_file.call_deferred("res://square.tscn")
		return
	quality = 1
	Engine.max_fps = 60
	setup_renderer()
	pool_amber.shader = preload("res://lamplight.gdshader")
	pool_violet = pool_amber.duplicate()
	pool_violet.set_shader_parameter("tint", Vector3(.46, .18, .95))
	walk.plans = architecture.catalog.homes
	room_paint = paint.duplicate()
	room_paint.set_shader_parameter("bounce", .62)
	if args.has("preview-check"):
		camera_file = "user://c02_camera_test.cfg"
	else:
		read_camera()
	logbook.begin()
	make_cursor()
	hud = preload("res://controls.gd").new()
	hud.app = self
	add_child(hud)
	loaded = true
	select(0)
	apply_quality()
	logbook.record(self, "launch")
	reset_timer()
	if args.has("preview-check"):
		load("res://tests/check.gd").new().run(self)
	elif args.has("screens"):
		await screenshot_test()
	elif args.has("night-run"):
		await load("res://tests/night.gd").new().run(self)


func make_cursor():
	add_child(pointer)
	for i in 2:
		var ring := TorusMesh.new()
		ring.inner_radius = .275 if i == 0 else .295
		ring.outer_radius = .46 if i == 0 else .425
		ring.rings = 24
		ring.ring_segments = 6
		var mesh := MeshInstance3D.new()
		mesh.mesh = ring
		mesh.scale.y = .53
		mesh.position.y = i * .046
		var mat := StandardMaterial3D.new()
		mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		# Keep the marker readable even behind the solid fountain.
		mat.no_depth_test = true
		mat.render_priority = i + 1
		mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		mat.albedo_color = Color("15202e" if i == 0 else "ffd477")
		mesh.material_override = mat
		pointer.add_child(mesh)
	var tip := MeshInstance3D.new()
	var feather := PrismMesh.new()
	feather.size = Vector3(.34, .55, .095)
	tip.mesh = feather
	tip.rotation.x = -PI / 2
	tip.position = Vector3(0, .078, -.063)
	var fill := StandardMaterial3D.new()
	fill.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	fill.no_depth_test = true
	fill.render_priority = 3
	tip.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	fill.albedo_color = Color("fff7cc")
	tip.material_override = fill
	pointer.add_child(tip)


func tile(x: float, z: float, diameter: float, violet := false):
	var pool_mesh := MeshInstance3D.new()
	var plane := PlaneMesh.new()
	plane.size = Vector2.ONE * diameter
	pool_mesh.mesh = plane
	pool_mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	pool_mesh.position = Vector3(x, .051, z)
	pool_mesh.material_override = pool_violet if violet else pool_amber
	halos.add_child(pool_mesh)


func install(id: String, x: float, z: float, yaw := 0., scale_factor := 1., fixed := ""):
	var root = place(id, x, z, yaw, scale_factor, fixed)
	walk.register(id, root)
	return root


func build_city():
	walk.homes.clear()
	walk.posts.clear()
	walk.counters.clear()
	install("plaza", 0, 0)
	for loc in placements:
		install(loc[0], loc[1], loc[2], loc[3], architecture.zones.building_scale)
	install("fountain", 0, 0)
	for stall in architecture.zones.market:
		install(stall.id, stall.position_xz[0], stall.position_xz[1], stall.yaw_deg)
	install("bunting", -5.24, -4.25, -5, .97, "near")
	install("watchtower", 6.7, -17.7, 0, .87, "far")
	for loc in [[-5, 5.4, 18], [5, 5.8, 162], [-3.6, -4.46, 0], [4, -4.85, 180]]:
		var post = install("lamp_post", loc[0], loc[1], loc[2], 1, "near")
		var globe: Vector3 = post.to_global(Vector3(.8, 2.37, .1))
		glow(globe, 2.8)
		tile(globe.x, globe.z, 4.7)
	for loc in [[-7.45, 4], [-5.84, 4.26], [8.72, 4.05], [8.36, .32]]:
		install("barrel", loc[0], loc[1], 0, 1, "near")
	for loc in [[-8.57, 4.47], [-8.09, 5.4], [7.67, 4.45], [8.03, 5.51]]:
		install("crate", loc[0], loc[1], 31, 1, "near")
	for loc in [
		[-17.4, .0],
		[8.15, -13.5],
		[-6.9, -13.7],
		[14, -15],
		[20, -5],
		[-20, -10],
		[15, -18],
		[-2, -19],
		[9, -21],
		[-6, -19],
		[-22, -19],
		[-22, -12],
		[-1, 16],
		[15, 12],
		[-18, 10],
		[19, -11],
		[-17, 15],
		[19, 16],
		[-1, 20],
		[15, 21],
		[-14, 20],
		[-20, 3],
		[22, 4]
	]:
		install("grove", loc[0], loc[1], loc[0] * 41, 1.12, "far")
	glow(Vector3(0, 3.13, .47), 3.85, true)
	tile(0, 0, 7.75, true)
	last_approach = ""
	walk.locate()
	azimuth = saved_pose.x
	pitch = saved_pose.y
	zoom = saved_pose.z
	focus = walk.position + Vector3.UP * 2.32
	camera.size = zoom
	orient()
	step_city(0.0)


func select(index: int):
	if busy:
		return
	busy = true
	if page == 0 and not kits.is_empty():
		saved_pose = outdoor if marker_y > 0. else Vector3(azimuth, pitch, zoom)
	page = posmod(index, ids.size())
	hud.cancel_input()
	last_focus = Vector3.INF
	kits.clear()
	blockers.clear()
	for parent in [town, halos]:
		for child in parent.get_children():
			child.free()
	cut = 0
	gallery_level = 0
	open = false
	distant = false
	pointer.visible = page == 0
	if page == 0:
		build_city()
	else:
		var id: String = ids[page]
		place(id, 0, 0)
		if id != "plaza":
			var ground := MeshInstance3D.new()
			var plane := PlaneMesh.new()
			plane.size = Vector2.ONE * 180
			ground.mesh = plane
			ground.position.y = -2.06 if id == "bridge" else -.038
			var paint_floor := StandardMaterial3D.new()
			paint_floor.albedo_color = Color("487e85") if id == "bridge" else Color("94836c")
			ground.material_override = paint_floor
			town.add_child(ground)
		var box := AABB()
		for obj in kits[0].near.find_children("*", "MeshInstance3D"):
			box = box.merge(obj.global_transform * obj.get_aabb())
		var span := box.size
		var view := maxf(span.y + .48 * span.z, span.x * .74 + span.z * .24) * 1.24
		zoom = 40.0 if id == "plaza" else view
		pose(box.get_center() - Vector3.UP * span.y * .04, zoom, 26, 56 if id == "plaza" else 26)
		update_cut()
	for kit in kits:
		kit.fade = 0.0
		kit.occlusion = 0.
		kit.resident = -1
		if kit.inside:
			kit.fade_mat = cutaway.duplicate()
			kit.shell = kit.far_model.find_children("*", "MeshInstance3D")
			if page == 0:
				# The inexpensive shell is always the caster, independent of visibility and LOD.
				for part in kit.parts:
					part.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
				blockers.append(kit)
	update_lods()
	illuminate()
	hud.refresh()
	logbook.record(self, "view")
	reset_timer()
	busy = false


func update_lods():
	for kit in kits:
		var dist: float = kit.root.position.distance_to(walk.position)
		var limit: float = [6.0, 12.0, 15.0, 18.0][quality]
		var far: bool = dist > limit + (-.7 if kit.far else .7)
		if kit.id == "plaza":
			far = quality == 0 or camera.size > 31.
		if kit.id == "fountain":
			far = quality == 0 and dist > 7
		if page != 0:
			far = distant
		if (
			kit.inside
			and (
				(
					page == 0
					and (
						walk.approach == kit.id
						or kit.get("fade", 0.0) > 0.0
						or kit.get("occlusion", 0.) > 0.
					)
				)
				or (page != 0 and cut > 0)
			)
		):
			far = false
		kit.far = far
		kit.near.visible = not far
		if page == 0 and kit.inside and kit.has("shell"):
			kit.far_model.visible = far or quality >= 2
			for obj in kit.shell:
				obj.cast_shadow = (
					GeometryInstance3D.SHADOW_CASTING_SETTING_ON
					if far
					else GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY
				)
			if kit.inside.visible:
				architecture.sync(kit, kit.resident, quality > 0, room_paint)
		else:
			kit.far_model.visible = far
	last_focus = walk.position


func apply_quality():
	# Keep UI at native resolution. Limit the cost of the 3D buffer on QHD phones.
	var pixels := maxi(1, get_window().size.x * get_window().size.y)
	var ceiling := minf(1, sqrt(2073600.0 / pixels))
	get_viewport().scaling_3d_scale = maxf(.25, ceiling * [.55, .70, .84, 1.0][quality])
	sun.shadow_enabled = quality >= 2
	update_lods()
	illuminate()
	hud.refresh()
	reset_timer()
	logbook.record(self, "quality")


func illuminate():
	var a := mini(int(clock), 1)
	var f := clock - a
	var keys: Array = LIGHT[a]
	var next: Array = LIGHT[a + 1]
	var moon: Array = MOON_LIGHT[a]
	var next_moon: Array = MOON_LIGHT[a + 1]
	sun.light_color = keys[0].lerp(next[0], f).lerp(moon[0].lerp(next_moon[0], f), blend)
	sun.light_energy = lerpf(lerpf(keys[1], next[1], f), lerpf(moon[1], next_moon[1], f), blend)
	env.ambient_light_color = keys[2].lerp(next[2], f).lerp(moon[2].lerp(next_moon[2], f), blend)
	env.ambient_light_energy = lerpf(lerpf(keys[3], next[3], f), lerpf(moon[3], next_moon[3], f), blend)
	sun.rotation_degrees = Vector3(lerpf(keys[4], next[4], f), lerpf(keys[5], next[5], f), 0)
	var dusk := minf(clock * .79, 1.0)
	halos.visible = dusk > .001 and quality > 0
	halo.set_shader_parameter("tint", Vector3(1., .42, .08).lerp(Vector3(.16, .82, 1.), blend))
	pool_amber.set_shader_parameter("tint", Vector3(1., .42, .08).lerp(Vector3(.14, .66, 1.), blend))
	halo.set_shader_parameter("strength", dusk)
	amethyst.set_shader_parameter("strength", dusk * blend)
	pool_amber.set_shader_parameter("strength", dusk * .42)
	pool_violet.set_shader_parameter("strength", dusk * blend * .38)
	var materials: Array = [paint, cutaway]
	materials.append(room_paint)
	for kit in kits:
		if kit.has("fade_mat"):
			materials.append(kit.fade_mat)
	var palette := Basis(
		Vector3.RIGHT.lerp(MOON_PALETTE.x, blend),
		Vector3.UP.lerp(MOON_PALETTE.y, blend),
		Vector3.BACK.lerp(MOON_PALETTE.z, blend)
	)
	for mat in materials:
		mat.set_shader_parameter("palette", palette)
		mat.set_shader_parameter("dusk", dusk)
		mat.set_shader_parameter("abyss", blend)


func read_camera():
	if camera_config.load(camera_file) == OK:
		indoor = camera_config.get_value("camera", "indoor", indoor)
		outdoor = camera_config.get_value("camera", "outdoor", outdoor)
	saved_pose = outdoor


func save_camera():
	if page != 0:
		return
	if not walk.approach.is_empty():
		indoor = Vector3(wrapf(azimuth - outdoor.x, -180., 180.), pitch, zoom)
	else:
		outdoor = Vector3(azimuth, pitch, zoom)
	camera_config.set_value("camera", "outdoor", outdoor)
	camera_config.set_value("camera", "indoor", indoor)
	camera_config.save(camera_file)


func step_city(dt: float):
	var axis: Vector2 = hud.axis()
	var movement := Vector3(axis.x, 0, axis.y).rotated(Vector3.UP, deg_to_rad(camera_yaw))
	if movement.length_squared() > .001:
		walk.move(movement * dt * (2.65 if walk.room != "" else 4.7))
		pointer.rotation.y = atan2(-movement.x, -movement.z)
	var entering := not walk.approach.is_empty()
	if last_approach != walk.approach:
		if entering:
			if last_approach == "":
				outdoor = Vector3(azimuth, pitch, zoom)
			azimuth = outdoor.x + indoor.x
			pitch = indoor.y
			zoom = indoor.z
		else:
			azimuth = outdoor.x
			pitch = outdoor.y
			zoom = outdoor.z
	if last_room != walk.room or last_approach != walk.approach or last_level != walk.level:
		last_room = walk.room
		last_approach = walk.approach
		last_level = walk.level
		update_lods()
		hud.refresh()
		logbook.record(self, "threshold")
	if walk.position.distance_squared_to(last_focus) > .25:
		update_lods()
	marker_y = move_toward(marker_y, float(entering), dt * 2.7)
	var mix_value := smoothstep(0., 1., marker_y)
	var outside := outdoor if entering or marker_y > 0 else Vector3(azimuth, pitch, zoom)
	var inside := (
		Vector3(azimuth, pitch, zoom) if entering else Vector3(outdoor.x + indoor.x, indoor.y, indoor.z)
	)
	var pose_now := outside.lerp(inside, mix_value)
	camera_yaw = pose_now.x
	pointer.position = walk.position + Vector3.UP * ((.32 if entering else .087) + walk.elevation)
	focus = (
		walk.position + Vector3.UP * (lerpf(minf(3.5, outside.z * .19), 1.12, mix_value) + walk.elevation)
	)
	if entering or marker_y > 0:
		if entering:
			for house in walk.homes:
				if house.id == walk.approach:
					var center: Vector3 = house.inv.affine_inverse().origin
					framing = (center - walk.position).limit_length(minf(2., inside.z * .186))
					break
		focus += framing * mix_value
	# Keep the orthographic camera outside the entire architectural envelope.
	var boom := Vector3.BACK.rotated(Vector3.RIGHT, -deg_to_rad(pose_now.y)).rotated(
		Vector3.UP, deg_to_rad(camera_yaw)
	)
	camera.position = focus + boom * 64.
	camera.look_at(focus)
	camera.size = pose_now.z
	if not walk.room.is_empty():
		hud.guide_exit()


func fade_city(dt: float):
	var eye := pointer.position + Vector3.UP * .54
	for kit in blockers:
		var own: bool = walk.approach == kit.id
		var old: float = kit.fade
		kit.fade = move_toward(old, float(own), dt * 4.)
		var floor_id := walk.level if own else (0 if kit.fade > 0 else -1)
		var changed: bool = floor_id != kit.resident
		if changed:
			architecture.sync(kit, floor_id, quality > 0, room_paint)
			kit.resident = floor_id
		# Only exterior shells can enter the short alpha pass. Never apply it to room meshes.
		var plan: Dictionary = walk.plans[kit.id]
		var inv: Transform3D = kit.root.global_transform.affine_inverse()
		var h := 9.8 if plan.floors.size() > 1 else 6.1
		var bounds := (
			AABB(Vector3(-plan.width / 2., 0, -plan.depth / 2.), Vector3(plan.width, h, plan.depth))
			. grow(.31)
		)
		var covers: bool = not own and bounds.intersects_segment(inv * eye, inv * camera.position) != null
		if not own and not walk.room.is_empty():
			# A neighbour's eaves may cover a corner even when the centre line is clear.
			var wide := bounds.grow(1.55)
			var middle: Vector3 = (
				walk.current.inv.affine_inverse().origin + Vector3.UP * (walk.elevation + .75)
			)
			var shift := camera.position - focus
			for edge in [-1., 1.]:
				var origin: Vector3 = middle + camera.global_basis.x * edge * walk.current.half.x * .84
				if wide.intersects_segment(inv * origin, inv * (origin + shift)) != null:
					covers = true
					break
		var previous: float = kit.occlusion
		kit.occlusion = move_toward(previous, float(own or covers), dt * 4.)
		if previous != kit.occlusion or old != kit.fade or changed:
			kit.fade_mat.set_shader_parameter("cut", kit.occlusion)
			for obj in kit.parts:
				var base_wall: bool = floor_id == 1 and "_Roof" not in obj.name
				obj.visible = base_wall or kit.occlusion < 1.
				obj.material_override = kit.fade_mat if kit.occlusion > 0. and not base_wall else paint
			if old > 0. and kit.fade == 0. or (previous > 0. and kit.occlusion == 0.):
				update_lods()
			if kit.far and kit.occlusion > 0.:
				update_lods()


func camera_state() -> Dictionary:
	return architecture.camera_hint(
		walk.room,
		walk.level,
		pointer.position - Vector3.UP * .08,
		camera_yaw,
		-camera.rotation_degrees.x,
		camera.size
	)


func reset_timer():
	last_tick = Time.get_ticks_usec()
	logbook.reset()


func _process(delta):
	if not loaded or paused:
		return
	var now := Time.get_ticks_usec()
	var elapsed: float = (now - last_tick) / 1000.0
	last_tick = now
	advance_view(delta)
	if logbook.tick(self, elapsed):
		hud.refresh()
		if logbook.low_seconds >= 2.8 and quality > 0 and not hud.dialog.visible:
			guard()


func advance_view(delta: float):
	var dt := minf(delta, .1)
	if clock != target or blend != float(abyss):
		clock = move_toward(clock, target, dt / 1.1)
		blend = move_toward(blend, float(abyss), dt * 1.5)
		illuminate()
	if page == 0:
		step_city(dt)
		fade_city(dt)
	elif cut != float(open):
		cut = move_toward(cut, float(open), dt * 2.8)
		update_cut()


func guard():
	logbook.record(self, "slow_frame_fallback")
	quality = 0
	guard_message = "Защита FPS · LOW"
	apply_quality()


func _notification(what):
	if not loaded:
		return
	if what == NOTIFICATION_APPLICATION_PAUSED or what == NOTIFICATION_APPLICATION_FOCUS_OUT:
		save_camera()
		paused = true
		hud.cancel_input()
		logbook.record(self, "paused")
	elif what == NOTIFICATION_APPLICATION_RESUMED or what == NOTIFICATION_APPLICATION_FOCUS_IN:
		paused = false
		reset_timer()
	elif what == NOTIFICATION_WM_GO_BACK_REQUEST:
		if hud.dialog.visible:
			hud.dialog.hide()
		elif page != 0:
			select(0)
		else:
			get_tree().quit()


func _unhandled_input(event):
	if loaded:
		hud.handle(event)


func screenshot_test():
	set_process(false)
	for id in ["city", "inside", "night", "catalogue", "stats"]:
		if id == "inside":
			walk.position = Vector3(0, 0, -8.43)
			walk.locate()
		if id == "night":
			walk.position = START
			walk.locate()
			quality = 3
			clock = 2
			target = 2
			abyss = true
			blend = 1
			apply_quality()
		if id == "catalogue":
			select(3)
		if id == "stats":
			hud.show_log()
		if page == 0:
			for i in 20:
				step_city(.06)
				fade_city(.06)
		hud.refresh()
		await get_tree().process_frame
		await get_tree().process_frame
		await shot("preview_" + id)
	get_tree().quit()
