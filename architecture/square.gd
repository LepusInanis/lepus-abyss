extends Node3D
## Standalone art viewer. All geometry comes from the C01 glTF kit.
const ITEMS := [
	"square",
	"cottage",
	"townhouse",
	"guild",
	"forge",
	"tavern",
	"fishery",
	"produce",
	"apothecary",
	"warehouse",
	"workshop",
	"gate",
	"watchtower",
	"bridge",
	"ruins",
	"dungeon",
	"fountain"
]
const TIMES := ["day", "evening", "night"]
const LIGHT := [
	[Color("ffe5c0"), .88, Color("b9ceee"), .52, -49.0, -38.0],
	[Color("ff9455"), 1.05, Color("cc9ed2"), .42, -23.0, -64.0],
	[Color("91aaff"), .46, Color("948cdd"), .34, -56.0, 35.0]
]
var architecture := preload("res://architecture.gd").new()
var halo := ShaderMaterial.new()
var amethyst: ShaderMaterial
var camera := Camera3D.new()
var sun := DirectionalLight3D.new()
var env := Environment.new()
var paint := ShaderMaterial.new()
var cutaway: ShaderMaterial
var args := OS.get_cmdline_user_args()
var town := Node3D.new()
var halos := Node3D.new()
var lights: Array[OmniLight3D] = []
var kits: Array[Dictionary] = []
var clock := 0.0
var target := 0.0
var gallery_level := 0
var cut := 0.0
var open := false
var page := 0
var focus := Vector3.ZERO
var azimuth := 0.0
var pitch := 0.0
var quality := 0 if OS.has_feature("mobile") else 1
var distant := false


func place(id: String, x: float, z: float, yaw := 0.0, scale_factor := 1.0, fixed := ""):
	var node := Node3D.new()
	town.add_child(node)
	node.position = Vector3(x, 0, z)
	node.rotation_degrees.y = yaw
	node.scale *= scale_factor
	var kit := {"root": node, "inside": null, "parts": [], "far": false, "id": id}
	for lod in ["near", "far"] if fixed == "" else [fixed]:
		var model = load("res://models/%s_%s.glb" % [id, lod]).instantiate()
		node.add_child(model)
		kit["far_model" if lod == "far" else "near"] = model
		model.visible = lod == "near" or fixed != ""
		for obj in model.find_children("*", "MeshInstance3D"):
			obj.material_override = paint
			if id == "plaza":
				obj.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			if lod == "near" and architecture.catalog.homes.has(id):
				kit.parts.append(obj)
	if fixed == "" and architecture.catalog.homes.has(id):
		kit.inside = Node3D.new()
		node.add_child(kit.inside)
		kit.inside.hide()
	if fixed == "":
		kits.append(kit)
	return node


func pool(x: float, y: float, z: float, violet := false):
	var light := OmniLight3D.new()
	light.position = Vector3(x, y, z)
	light.light_color = Color("ae71ff") if violet else Color("ff9038")
	light.omni_range = 5.9 if violet else 6.8
	light.omni_attenuation = 1.33
	light.light_energy = 0
	light.shadow_enabled = false
	town.add_child(light)
	lights.append(light)


func glow(point: Vector3, radius: float, violet := false):
	var sprite := MeshInstance3D.new()
	var quad := QuadMesh.new()
	quad.size = Vector2.ONE * radius
	sprite.mesh = quad
	sprite.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	sprite.position = point
	sprite.material_override = amethyst if violet else halo
	halos.add_child(sprite)


func square():
	place("plaza", 0, 0)
	place("guild", -.8, -10.15)
	place("tavern", -11, -4.05, 46)
	place("forge", 9.16, -6.1, -39)
	place("fishery", 15.3, 3.41, -60)
	place("cottage", -14, 6, 84)
	place("watchtower", 6, -16, 0, .89, "far")
	place("townhouse", -10, -15, 18, 1, "far")
	place("fountain", 0, 0)
	place("produce", -6.6, 2.71, 24)
	place("apothecary", 6.62, 2.74, -33)
	place("bunting", -5.24, -3.79, -5, .97, "near")
	for loc in [[-5, 5.4, 18], [5, 5.8, 162], [-3.6, -3.86, 0], [4, -4, 180]]:
		var post = place("lamp_post", loc[0], loc[1], loc[2], 1, "near")
		glow(post.to_global(Vector3(.8, 2.37, .12)), 2.99)
	for loc in [[-7.6, 4.47], [-5.53, 4.16], [8.75, 4.03], [8.36, .32]]:
		place("barrel", loc[0], loc[1], 0, 1, "near")
	for loc in [[-8.57, 4.47], [-8.09, 5.4], [7.67, 4.45], [8.03, 5.51]]:
		place("crate", loc[0], loc[1], 31, 1, "near")
	for loc in [
		[-12, 9, 1.09],
		[13.2, 11.2, 1.16],
		[-16, -1, 1.3],
		[5, -10, 1],
		[-6.28, -10, 1.11],
		[11, -13, 1.5],
		[17, -4, 1.3],
		[-17, -12, 1.5],
		[15, -18, 1.71],
		[-2, -19, 1.31],
		[7, -21, 1.41],
		[-6, -19, 1.54],
		[-17, -17, 1.55],
		[-14, -20, 1.56],
		[-21, -13, 1.45],
		[-8, 12, 1],
		[16, 12, 1.2],
		[-18, 10, 1.3],
		[18, -11, 1.44]
	]:
		place("grove", loc[0], loc[1], loc[0] * 42, loc[2], "far" if abs(loc[1]) > 12 else "")
	glow(Vector3(0, 3.51, .51), 4.33, true)
	glow(Vector3(-5.24, 3.84, -3.53), 2.8)
	glow(Vector3(4.42, 3.84, -2.7), 2.8)
	pool(-5.4, 2.4, 4.55)
	pool(5.2, 2.4, 4.81)
	pool(-2.1, 2.1, -5.07)
	pool(0, 3.2, 0, true)
	pose(Vector3(0, 4.95, -3.32), 24.2, 9, 33)


func pose(center: Vector3, size: float, yaw: float, elevation: float):
	focus = center
	camera.size = size
	azimuth = yaw
	pitch = elevation
	orient()


func orient():
	camera.position = (
		focus
		+ (
			Vector3.BACK.rotated(Vector3.RIGHT, -deg_to_rad(pitch)).rotated(Vector3.UP, deg_to_rad(azimuth))
			* 48
		)
	)
	camera.look_at(focus)
	update_lods()


func update_lods():
	for kit in kits:
		# Orthographic projection makes zoom, not camera depth, control screen size.
		var offset: Vector3 = kit.root.position - focus
		var extent := camera.size + offset.length() * .39
		var threshold := 31.0 if quality == 1 else 27.0
		if kit.id == "plaza":
			threshold = 34.0
		if kit.id == "grove":
			threshold = 43.0 if quality == 1 else 16.0
		var use_far: bool = distant or extent > threshold + (-1.0 if kit.far else 1.0)
		if cut > 0 and kit.inside:
			use_far = false
		if not distant:
			kit.far = use_far
		kit.near.visible = not use_far
		kit.far_model.visible = use_far


func exhibit(index: int):
	page = posmod(index, ITEMS.size())
	kits.clear()
	lights.clear()
	for child in halos.get_children():
		child.free()
	for child in town.get_children():
		child.free()
	if page == 0:
		square()
	else:
		var id: String = ITEMS[page]
		place(id, 0, 0)
		var ground := MeshInstance3D.new()
		ground.mesh = PlaneMesh.new()
		ground.mesh.size = Vector2(120, 120)
		ground.position.y = -2.06 if id == "bridge" else -.035
		ground.material_override = StandardMaterial3D.new()
		ground.material_override.albedo_color = Color("487e85") if id == "bridge" else Color("94836c")
		town.add_child(ground)
		var box := AABB()
		for part in kits[0].near.find_children("*", "MeshInstance3D"):
			box = box.merge(part.global_transform * part.get_aabb())
		var span := box.size
		pose(
			box.get_center() - Vector3.UP * span.y * .04,
			maxf(span.y + .46 * span.z, span.x * .86 + span.z * .24) * 1.15,
			26,
			26
		)
		if id == "dungeon":
			pool(0, 2, -.1, true)
		else:
			pool(-1, 2, 3.34)
	update_cut()
	illuminate()


func update_cut():
	cutaway.set_shader_parameter("cut", cut)
	for kit in kits:
		if not kit.inside:
			continue
		architecture.sync(kit, gallery_level if cut > 0 else -1, quality > 0, paint)
		for obj in kit.parts:
			obj.visible = cut < 1
			obj.material_override = cutaway if cut > 0 else paint
	update_lods()


func illuminate():
	var a := mini(int(clock), 1)
	var f := clock - a
	var keys: Array = LIGHT[a]
	var next: Array = LIGHT[a + 1]
	sun.light_color = keys[0].lerp(next[0], f)
	sun.light_energy = lerpf(keys[1], next[1], f)
	env.ambient_light_color = keys[2].lerp(next[2], f)
	env.ambient_light_energy = lerpf(keys[3], next[3], f)
	sun.rotation_degrees = Vector3(lerpf(keys[4], next[4], f), lerpf(keys[5], next[5], f), 0)
	var dusk := minf(clock * .79, 1.0)
	halos.visible = dusk > 0
	halo.set_shader_parameter("strength", dusk * 1.23)
	amethyst.set_shader_parameter("strength", dusk * 1.05)
	for material in [paint, cutaway]:
		material.set_shader_parameter("dusk", dusk)
		material.set_shader_parameter("abyss", minf(clock, 1.0))
	for i in lights.size():
		lights[i].visible = dusk > 0 and (quality == 1 or i > 0 or lights.size() == 1)
		lights[i].light_energy = dusk * 1.84


func setup_renderer():
	paint.shader = preload("res://paint.gdshader")
	paint.set_shader_parameter("grain", load("res://grain.png"))
	cutaway = ShaderMaterial.new()
	cutaway.shader = preload("res://cutaway.gdshader")
	cutaway.set_shader_parameter("grain", load("res://grain.png"))
	halo.shader = preload("res://halo.gdshader")
	amethyst = halo.duplicate()
	amethyst.set_shader_parameter("tint", Vector3(.6, .21, 1.0))
	add_child(halos)
	add_child(town)
	add_child(camera)
	camera.projection = Camera3D.PROJECTION_ORTHOGONAL
	camera.far = 94.0
	camera.environment = env
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color("8cabb0")
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	add_child(sun)
	sun.shadow_enabled = true
	sun.shadow_bias = .026
	sun.shadow_normal_bias = .57
	sun.directional_shadow_mode = DirectionalLight3D.SHADOW_ORTHOGONAL
	sun.directional_shadow_max_distance = 85


func _ready():
	setup_renderer()
	exhibit(0)
	if "capture" in args:
		capture()
	elif "gallery" in args:
		gallery()
	elif "bench" in args:
		run_bench()
	elif "check" in args:
		run_checks()
	elif OS.has_feature("mobile") or "touch" in args:
		touch_bar()


func _process(dt):
	if clock != target:
		clock = move_toward(clock, target, dt / 1.6)
		illuminate()
	if cut != float(open):
		cut = move_toward(cut, float(open), dt * 2.24)
		update_cut()


func _unhandled_input(event):
	if event is InputEventKey and event.pressed and not event.echo:
		match event.keycode:
			KEY_1, KEY_2, KEY_3:
				target = event.keycode - KEY_1
			KEY_R:
				open = not open
			KEY_RIGHT:
				exhibit(page + 1)
			KEY_LEFT:
				exhibit(page - 1)
			KEY_HOME:
				exhibit(0)
			KEY_L:
				distant = not distant
				update_lods()
			KEY_Q:
				quality = 1 - quality
				update_lods()
				illuminate()
	if event is InputEventMouseButton and event.pressed:
		if event.button_index == MOUSE_BUTTON_WHEEL_UP:
			camera.size = maxf(4, camera.size * .9)
		if event.button_index == MOUSE_BUTTON_WHEEL_DOWN:
			camera.size = minf(43, camera.size * 1.11)
		update_lods()
	if event is InputEventMouseMotion and event.button_mask & MOUSE_BUTTON_MASK_LEFT:
		azimuth -= event.relative.x * .34
		pitch = clampf(pitch + event.relative.y * .26, 14, 83)
		orient()


func shot(label: String):
	for i in 4:
		await RenderingServer.frame_post_draw
	var file := ProjectSettings.globalize_path("res://review/" + label + ".jpg")
	var error := get_viewport().get_texture().get_image().save_jpg(file, .95)
	if error != OK:
		push_error("Capture failed for " + file)
		get_tree().quit(1)


func capture():
	quality = 1
	update_lods()
	for t in 3:
		clock = t
		target = t
		illuminate()
		await shot(TIMES[t])
	quality = 0
	update_lods()
	illuminate()
	await shot("night_high")
	get_tree().quit()


func gallery():
	for i in range(1, ITEMS.size()):
		exhibit(i)
		if ITEMS[i] == "dungeon":
			clock = 1.7
			target = clock
			illuminate()
		await shot(ITEMS[i])
		if ITEMS[i] == "dungeon":
			clock = 0
			target = clock
	open = true
	cut = 1
	exhibit(1)
	pose(Vector3(0, 1, 0), 9.7, 16, 55)
	await shot("interior")
	open = false
	cut = 0
	exhibit(3)
	distant = true
	update_lods()
	await shot("guild_lod1")
	distant = false
	update_lods()
	cut = .56
	open = true
	update_cut()
	set_process(false)
	await shot("guild_cut")
	get_tree().quit()


func touch_bar():
	var canvas := CanvasLayer.new()
	add_child(canvas)
	var row := HBoxContainer.new()
	canvas.add_child(row)
	row.position = Vector2(16, 16)
	for label in ["‹", "›", "Площадь", "Свет", "Крыша", "−", "+", "HIGH / ULTRA"]:
		var button := Button.new()
		button.text = label
		button.custom_minimum_size = Vector2(83, 72)
		button.add_theme_font_size_override("font_size", 26)
		row.add_child(button)
		button.pressed.connect(
			func():
				match label:
					"‹":
						exhibit(page - 1)
					"›":
						exhibit(page + 1)
					"Площадь":
						exhibit(0)
					"Свет":
						target = fmod(target + 1, 3)
					"Крыша":
						open = not open
					"−":
						camera.size = minf(43, camera.size * 1.18)
					"+":
						camera.size = maxf(4, camera.size * .85)
					_:
						quality = 1 - quality
						illuminate()
				update_lods()
		)


func run_checks():
	var models := DirAccess.get_files_at("res://models")
	var count := 0
	for file in models:
		if not file.ends_with(".glb"):
			continue
		var obj = load("res://models/" + file).instantiate()
		var parts = obj.find_children("*", "MeshInstance3D")
		assert(not parts.is_empty())
		for part in parts:
			assert(part.mesh.get_surface_count() == 1)
			assert(part.mesh.get_aabb().size.length() > 0)
		count += 1
		obj.free()
	assert(count == 54)
	for i in ITEMS.size():
		exhibit(i)
		distant = true
		update_lods()
		for kit in kits:
			assert(kit.far_model.visible and not kit.near.visible)
		open = true
		_process(.2)
		assert(cut > 0 and cut < 1)
		for kit in kits:
			if kit.inside:
				assert(kit.inside.is_visible_in_tree())
				for part in kit.parts:
					assert(part.material_override == cutaway)
		_process(.4)
		for kit in kits:
			if kit.inside:
				for part in kit.parts:
					assert(not part.visible)
		distant = false
		open = false
		_process(.6)
		for kit in kits:
			if kit.inside:
				assert(not kit.inside.visible)
				for part in kit.parts:
					assert(part.visible and part.material_override == paint)
	exhibit(0)
	var nodes := get_tree().get_node_count()
	for i in 48:
		quality = i % 2
		target = i % 3
		for step in 16:
			_process(.21)
		assert(clock == target)
		assert(lights.filter(func(l): return l.visible).size() <= 3 + quality)
		assert(get_tree().get_node_count() == nodes)
	print("C01 checks passed: 54 GLBs, 17 views, LODs, roof cuts, 48 time/profile changes")
	get_tree().quit()


func run_bench():
	var output := FileAccess.open("res://review/performance.csv", FileAccess.WRITE)
	output.store_line("profile,time,lights,draw_calls,primitives,median_ms,p95_ms,static_MiB,video_MiB")
	print(RenderingServer.get_video_adapter_name(), " ", get_viewport().size)
	for q in [0, 1]:
		quality = q
		update_lods()
		for t in [0, 1, 2]:
			# Render intermediate settings as well as both end points.
			for k in 8:
				clock = lerpf(clock, float(t), 1.0 / (8 - k))
				target = clock
				illuminate()
				await RenderingServer.frame_post_draw
			for warmup in 5:
				await RenderingServer.frame_post_draw
			var samples: Array[float] = []
			var then := Time.get_ticks_usec()
			for i in 30:
				await RenderingServer.frame_post_draw
				var now := Time.get_ticks_usec()
				samples.append((now - then) / 1000.0)
				then = now
			samples.sort()
			var row := (
				"%s,%s,%d,%d,%d,%.2f,%.2f,%.1f,%.1f"
				% [
					["HIGH", "ULTRA"][quality],
					TIMES[t],
					1 + lights.filter(func(l): return l.visible).size(),
					Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME),
					Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME),
					(samples[14] + samples[15]) * .5,
					samples[28],
					Performance.get_monitor(Performance.MEMORY_STATIC) / 1048576.0,
					Performance.get_monitor(Performance.RENDER_VIDEO_MEM_USED) / 1048576.0
				]
			)
			print(row)
			output.store_line(row)
			output.flush()
	output.close()
	get_tree().quit()
