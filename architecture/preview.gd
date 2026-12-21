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
const HOUSE_SCALE := 1.12
# Columns transform B vertex colours to the C palette. Mixed once per style step.
const MOON_PALETTE := Basis(Vector3(.65, .10, .64), Vector3(-.29, .80, .34), Vector3(.42, .05, .16))
const MOON_LIGHT := [
	[Color("e9e0ff"), .90, Color("98b6fa"), .56],
	[Color("f89bea"), .83, Color("939cea"), .47],
	[Color("ad9eff"), .50, Color("9890e1"), .38],
]
const PLACEMENT := [
	["guild", 0, -11.45, 0],
	["tavern", -12.14, -5.96, 52],
	["forge", 10.74, -7.18, -39],
	["fishery", 15.45, 4.87, -80],
	["cottage", -13.53, 5.36, 80],
	["townhouse", -9.2, 14.4, 151],
	["warehouse", 7.45, 16.25, -162],
	["workshop", -15.6, -17.8, 0]
]
const START := Vector3(0, 0, 3.73)
var ids := NAMES.keys()
var walk := preload("res://walk.gd").new()
var logbook := preload("res://diagnostics.gd").new()
var hud
var pointer := Node3D.new()
var pool_amber := ShaderMaterial.new()
var pool_violet: ShaderMaterial
var aperture := ShaderMaterial.new()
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
	aperture.shader = preload("res://passage.gdshader")
	aperture.set_shader_parameter("grain", load("res://grain.png"))
	aperture.set_shader_parameter("hole", 1.0)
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
	for loc in PLACEMENT:
		install(loc[0], loc[1], loc[2], loc[3], HOUSE_SCALE)
	install("fountain", 0, 0)
	install("produce", -6.5, 2.3, 24)
	install("apothecary", 6.7, 2.94, -28)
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
		[-6.75, -12],
		[14, -15],
		[20, -5],
		[-18, -9],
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
		saved_pose = Vector3(azimuth, pitch, zoom)
	page = posmod(index, ids.size())
	hud.cancel_input()
	last_focus = Vector3.INF
	kits.clear()
	blockers.clear()
	for parent in [town, halos]:
		for child in parent.get_children():
			child.free()
	cut = 0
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
	if page == 0:
		for obj in town.find_children("*", "MeshInstance3D", true, false):
			# Structural masonry and water must never be perforated by the
			# camera aperture. The player cannot enter the fountain.
			if "plaza_" in obj.name or "fountain_" in obj.name:
				continue
			blockers.append({"mesh": obj, "bounds": (obj.global_transform * obj.get_aabb()).grow(2.9)})
	for kit in kits:
		kit.fade = 0.0
		if kit.inside:
			kit.fade_mat = cutaway.duplicate()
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
				(page == 0 and (walk.approach == kit.id or kit.get("fade", 0.0) > 0.0))
				or (page != 0 and cut > 0)
			)
		):
			far = false
		kit.far = far
		kit.near.visible = not far
		# Closed buildings across the square reuse LOD 1 for the shadow map.
		# Keep full detail when approaching, including during the roof transition.
		var proxy: bool = (
			page == 0
			and quality >= 2
			and not far
			and kit.inside != null
			and dist > 10.
			and walk.approach != kit.id
			and kit.get("fade", 0.) == 0.
		)
		if proxy != kit.get("proxy", false):
			kit.proxy = proxy
			for mesh in kit.near.find_children("*", "MeshInstance3D"):
				mesh.cast_shadow = (
					GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
					if proxy
					else GeometryInstance3D.SHADOW_CASTING_SETTING_ON
				)
			for mesh in kit.far_model.find_children("*", "MeshInstance3D"):
				mesh.cast_shadow = (
					GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY
					if proxy
					else GeometryInstance3D.SHADOW_CASTING_SETTING_ON
				)
		kit.far_model.visible = far or proxy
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
	materials.append(aperture)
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


func step_city(dt: float):
	var axis: Vector2 = hud.axis()
	var movement := Vector3(axis.x, 0, axis.y).rotated(Vector3.UP, deg_to_rad(azimuth))
	if movement.length_squared() > .001:
		walk.move(movement * dt * (2.65 if walk.room != "" else 4.7))
		pointer.rotation.y = atan2(-movement.x, -movement.z)
	if last_room != walk.room or last_approach != walk.approach:
		last_room = walk.room
		last_approach = walk.approach
		update_lods()
		hud.refresh()
		logbook.record(self, "threshold")
	if walk.position.distance_squared_to(last_focus) > .25:
		update_lods()
	var entering := not walk.approach.is_empty()
	pointer.position = walk.position + Vector3.UP * (.305 if entering else .087)
	focus = walk.position + Vector3.UP * lerpf(minf(3.5, zoom * .19), .62, marker_y)
	var angle := lerpf(pitch, maxf(pitch, 56), marker_y)
	var boom := Vector3.BACK.rotated(Vector3.RIGHT, -deg_to_rad(angle)).rotated(
		Vector3.UP, deg_to_rad(azimuth)
	)
	camera.position = focus + boom * 48
	camera.look_at(focus)
	camera.size = lerpf(zoom, minf(zoom, 9.4 * HOUSE_SCALE), marker_y)
	marker_y = move_toward(marker_y, float(entering), dt * 2.35)
	if not walk.room.is_empty():
		hud.guide_exit()


func fade_city(dt: float):
	var eye: Vector3 = pointer.position + Vector3.UP * .05
	aperture.set_shader_parameter("observer", eye)
	aperture.set_shader_parameter("radius", maxf(1.36, camera.size * .124))
	for kit in kits:
		if not kit.inside:
			continue
		var old: float = kit.fade
		var amount := move_toward(old, float(walk.approach == kit.id), dt * 2.8)
		if old != amount:
			kit.fade = amount
			kit.fade_mat.set_shader_parameter("cut", amount)
			kit.inside.visible = amount > 0
			if amount == 0:
				update_lods()
			for obj in kit.parts:
				obj.visible = amount < 1
				obj.material_override = kit.fade_mat if amount > 0 else paint
	# Apply the same screen-space aperture to any visible mesh on the view ray.
	# World-space depth keeps the room floor and objects behind the cursor intact.
	for item in blockers:
		var obj: MeshInstance3D = item.mesh
		if (
			not obj.is_visible_in_tree()
			or (obj.material_override != paint and obj.material_override != aperture)
		):
			continue
		var obstructs: bool = item.bounds.intersects_segment(eye, camera.position) != null
		var material: ShaderMaterial = aperture if obstructs else paint
		if obj.material_override != material:
			obj.material_override = material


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
