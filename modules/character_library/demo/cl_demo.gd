extends Node3D
## Character library demo: a small camp by a pond with working villagers, wandering wildlife,
## birds and fish. Independent of the game; uses modules/visual_library/ for trees, rocks and
## props when it is in the project, simple stand-ins otherwise.
##
## Controls: drag (mouse / one finger) = orbit, wheel / pinch = zoom, Space = pause animals,
##           1 / 2 / 3 = quality (character LOD distances x0.6 / x1 / x1.5).
## The wandering below is demo choreography, not game AI.

const VL_PATH := "res://modules/visual_library/core/visual_library.gd"
const POND := Vector3(7.0, 0.0, 4.0)
const POND_R := 3.4
const AREA := 15.0
const CAMP := Vector3(-1.0, 0.0, -2.5)
const CAMP_R := 5.0

var VL: Script = null
var cam: Camera3D
var cam_yaw := 45.0
var cam_size := 15.0
var hud: Label
var wanderers: Array = []   # [CLAnimal, state dict]
var flyers: Array = []      # [CLAnimal, center, radius, speed, phase, height]
var hero: CLCharacter
var hero_t := 0.0
var farmer: CLCharacter
var fisher: CLCharacter
var waver: CLCharacter
var paused := false
var _touches := {}
var _pinch := 0.0
var rng := RandomNumberGenerator.new()


func _ready() -> void:
	rng.seed = 2024
	if ResourceLoader.exists(VL_PATH):
		VL = load(VL_PATH)
	_environment()
	_ground()
	_props()
	_people()
	_wildlife()
	_camera()
	_hud()


# ------------------------------------------------------------------ world

func _environment() -> void:
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color(0.66, 0.80, 0.90)
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.70, 0.74, 0.84)
	env.ambient_light_energy = 0.55
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	var we := WorldEnvironment.new()
	we.environment = env
	add_child(we)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-50, -35, 0)
	sun.light_energy = 1.05
	sun.light_color = Color(1.0, 0.95, 0.86)
	sun.shadow_enabled = true
	sun.directional_shadow_max_distance = 60.0
	add_child(sun)


## Flat meadow with a pond basin (vertex colours: grass, soil path, sand rim, pond bed).
func _ground() -> void:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var n := 48
	var size := AREA * 2.6
	var grass := Color(0.22, 0.34, 0.15)
	var grass2 := Color(0.29, 0.40, 0.17)
	var sand := Color(0.58, 0.50, 0.34)
	var bed := Color(0.20, 0.25, 0.21)
	var soil := Color(0.32, 0.22, 0.14)
	var hfun := func(x: float, z: float) -> float:
		var d := Vector2(x - POND.x, z - POND.z).length() / POND_R
		return -0.9 * (1.0 - smoothstep(0.55, 1.0, d))
	var cfun := func(x: float, z: float) -> Color:
		var d := Vector2(x - POND.x, z - POND.z).length() / POND_R
		var c: Color = grass.lerp(grass2, 0.5 + 0.5 * sin(x * 0.7) * cos(z * 0.6))
		if Vector2(x + 4.0, z + 4.0).length() < 2.8:
			c = soil  # garden
		if d < 1.25:
			c = c.lerp(sand, smoothstep(1.25, 1.0, d))
		if d < 0.9:
			c = sand.lerp(bed, smoothstep(0.9, 0.6, d))
		return c
	for i in n:
		for j in n:
			var x0 := -size * 0.5 + size * i / n
			var z0 := -size * 0.5 + size * j / n
			var x1 := x0 + size / n
			var z1 := z0 + size / n
			var q := [Vector3(x0, 0, z0), Vector3(x1, 0, z0), Vector3(x1, 0, z1), Vector3(x0, 0, z1)]
			for k in 4:
				q[k].y = hfun.call(q[k].x, q[k].z)
			for tri in [[0, 1, 2], [0, 2, 3]]:
				for v in tri:
					st.set_color(cfun.call(q[v].x, q[v].z))
					st.add_vertex(q[v])
	st.generate_normals()
	var mat := StandardMaterial3D.new()
	mat.vertex_color_use_as_albedo = true
	mat.vertex_color_is_srgb = true
	mat.roughness = 0.95
	var mi := MeshInstance3D.new()
	mi.name = "Ground"
	mi.mesh = st.commit()
	mi.material_override = mat
	add_child(mi)
	# water
	var w: Node3D
	if VL:
		w = VL.create(&"water_plane", 0, &"meadow", {"size": POND_R * 2.4, "resolution": 12})
	else:
		w = MeshInstance3D.new()
		var pm := PlaneMesh.new()
		pm.size = Vector2.ONE * POND_R * 2.2
		var wm := StandardMaterial3D.new()
		wm.albedo_color = Color(0.30, 0.55, 0.65, 0.75)
		wm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		pm.material = wm
		(w as MeshInstance3D).mesh = pm
	w.position = POND + Vector3(0, -0.12, 0)
	w.name = "Pond"
	add_child(w)


func _place(id: StringName, pos: Vector3, variant := 0, yaw := 0.0, scl := 1.0) -> Node3D:
	var n: Node3D
	if VL:
		n = VL.create(id, variant, &"meadow")
	else:
		n = _standin(id)
	n.position = pos
	n.rotation.y = yaw
	n.scale = Vector3.ONE * scl
	add_child(n)
	return n


## Minimal stand-ins when the visual library is absent.
func _standin(id: StringName) -> Node3D:
	var root := Node3D.new()
	var s := String(id)
	var mk := func(mesh: Mesh, col: Color, y: float) -> void:
		var mi := MeshInstance3D.new()
		mi.mesh = mesh
		mi.position.y = y
		mi.material_override = CLMaterials.tinted(col)
		root.add_child(mi)
	if s.begins_with("tree"):
		var c := CylinderMesh.new()
		c.top_radius = 0.15
		c.bottom_radius = 0.22
		c.height = 2.0
		mk.call(c, Color(0.45, 0.32, 0.2), 1.0)
		var sp := SphereMesh.new()
		sp.radius = 1.3
		sp.height = 2.4
		mk.call(sp, Color(0.3, 0.55, 0.25), 2.8)
	elif s.begins_with("rock"):
		var sp := SphereMesh.new()
		sp.radius = 0.6
		sp.height = 0.9
		mk.call(sp, Color(0.55, 0.55, 0.58), 0.3)
	else:
		var b := BoxMesh.new()
		b.size = Vector3(0.8, 0.6, 0.6)
		mk.call(b, Color(0.6, 0.45, 0.3), 0.3)
	return root


func _props() -> void:
	var trees := [&"tree_oak", &"tree_pine", &"tree_birch", &"tree_fruit"]
	for i in 26:
		var a := TAU * i / 26.0 + rng.randf_range(-0.1, 0.1)
		var r := rng.randf_range(AREA - 1.0, AREA + 3.0)
		_place(trees[i % 4], Vector3(cos(a) * r, 0, sin(a) * r), i % 3, rng.randf() * TAU)
	_place(&"tree_oak", Vector3(-8.5, 0, -6.0), 1)        # the woodcutter's tree
	_place(&"rock_boulder", Vector3(-10.0, 0, 3.0), 2)     # the miner's rock
	_place(&"rock_small", Vector3(-9.0, 0, 4.4), 1)
	_place(&"campfire", Vector3(-1.0, 0, -1.0))
	_place(&"shelter_lean_to", Vector3(-1.5, 0, -5.5), 0, 0.2)
	_place(&"chest_wood", Vector3(1.6, 0, -4.4), 0, -0.4)
	_place(&"workbench", Vector3(3.5, 0, -3.0), 0, -0.6)
	_place(&"lantern_post", Vector3(2.2, 0, 0.6))
	_place(&"banner_lepus", Vector3(-3.4, 0, -3.2))
	_place(&"log_fallen", Vector3(-2.6, 0, 0.6), 0, 1.2)
	_place(&"stump", Vector3(-6.8, 0, -6.6))
	_place(&"fence_wood", Vector3(-4.0, 0, -7.0), 0, 0.0)
	for i in 8:
		var a := TAU * i / 8.0 + 0.3
		_place(&"reeds", POND + Vector3(cos(a), 0, sin(a)) * (POND_R * 1.02), i % 2)
	for i in 3:
		_place(&"lily_pad", POND + Vector3(rng.randf_range(-1.5, 1.5), -0.1, rng.randf_range(-1.5, 1.5)), i)
	for i in 18:
		var p := Vector3(rng.randf_range(-AREA, AREA), 0, rng.randf_range(-AREA, AREA))
		if p.distance_to(POND) > POND_R + 1.0 and p.length() > 4.0:
			_place([&"flower_patch", &"bush_round", &"grass_tall", &"mushroom_red", &"flower_daisy"][i % 5], p, i % 3)


# ------------------------------------------------------------------ people

func _person(app: Variant, pos: Vector3, face: Vector3, action: StringName) -> CLCharacter:
	var c := CharacterLibrary.create_character(app)
	c.position = pos
	add_child(c)
	c.look_at(Vector3(face.x, pos.y, face.z), Vector3.UP, true)
	if action != &"":
		c.do_action(action)
		c.player.seek(rng.randf() * c.player.current_animation_length, true)
	return c


func _people() -> void:
	hero = CharacterLibrary.create_character(&"traveler")
	hero.auto_locomotion = true
	add_child(hero)
	_person(&"miner", Vector3(-8.6, 0, -4.9), Vector3(-8.5, 0, -6.0), &"chop").tool_tier = 2
	_person(&"miner", Vector3(-8.8, 0, 2.4), Vector3(-10.0, 0, 3.0), &"mine")
	farmer = _person(&"farmer", Vector3(-4.0, 0, -3.6), Vector3(-4.0, 0, -5.0), &"dig")
	_person(CLAppearance.from_seed(11, &"farmer"), Vector3(-5.2, 0, -4.6), Vector3(-6.0, 0, -4.6), &"plant")
	fisher = _person(&"fisher", POND + Vector3(-POND_R - 0.3, 0, -0.4), POND, &"fish_cast")
	fisher.line_target = POND + Vector3(-0.6, -0.12, -0.2)
	_person(CLAppearance.from_seed(3), Vector3(-1.0, 0, 0.6), Vector3(-1.0, 0, -1.0), &"sit")
	_person(&"abyss", Vector3(0.4, 0, -0.6), Vector3(-1.0, 0, -1.0), &"rest")
	_person(CLAppearance.from_seed(8), Vector3(-1.5, 0, -5.4), Vector3(-1.5, 0, -2.0), &"sleep")
	_person(CLAppearance.from_seed(21), Vector3(3.5, 0, -2.2), Vector3(3.5, 0, -3.0), &"build")
	waver = _person(CLAppearance.from_seed(5, &"traveler"), Vector3(1.6, 0, -3.5), Vector3(0, 0, 0), &"")
	_person(CLAppearance.from_seed(14), Vector3(-2.8, 0, -4.2), Vector3(-4.0, 0, -4.2), &"water")
	# a caught fish flopping on the shore next to the fisher
	var caught := CharacterLibrary.create_animal(&"lanternfish", 0)
	caught.position = POND + Vector3(-POND_R - 1.0, 0.05, 0.4)
	add_child(caught)
	caught.play_state(&"flop")


# ------------------------------------------------------------------ wildlife

func _wildlife() -> void:
	var spots := {&"rabbit": 4, &"fox": 2, &"deer": 3, &"wolf": 2, &"boar": 2, &"sparrow": 5, &"robin": 3}
	for s in spots:
		for i in spots[s]:
			var a := CharacterLibrary.create_animal(s, i)
			a.position = Vector3(rng.randf_range(-AREA + 2, AREA - 2), 0, rng.randf_range(-AREA + 2, AREA - 2))
			a.position = _free_spot(a.position)
			a.rotation.y = rng.randf() * TAU
			add_child(a)
			wanderers.append([a, {"timer": rng.randf_range(0.5, 3.0), "target": a.position, "speed": 0.0, "mode": &"idle"}])
	for i in 5:
		var s: StringName = [&"crow", &"gull", &"crow", &"gull", &"sparrow"][i]
		var f := CharacterLibrary.create_animal(s, i)
		add_child(f)
		f.play_state(&"fly")
		flyers.append([f, Vector3(rng.randf_range(-6, 6), 0, rng.randf_range(-6, 6)), rng.randf_range(4.0, 9.0), rng.randf_range(0.25, 0.5) * (1 if i % 2 == 0 else -1), rng.randf() * TAU, rng.randf_range(4.0, 7.0)])
	var s1 := CharacterLibrary.create_fish_school(&"perch", 10, POND_R * 0.55, 0, 1)
	s1.position = POND + Vector3(0, -0.45, 0)
	add_child(s1)
	var s2 := CharacterLibrary.create_fish_school(&"carp", 5, POND_R * 0.4, 1, 2)
	s2.position = POND + Vector3(0.3, -0.6, 0.2)
	add_child(s2)


## Pushes a point out of the pond and the camp (wildlife keeps its distance from people).
func _free_spot(p: Vector3) -> Vector3:
	for zone in [[POND, POND_R + 0.6], [CAMP, CAMP_R]]:
		var c: Vector3 = zone[0]
		var d := Vector3(p.x - c.x, 0, p.z - c.z)
		if d.length() < float(zone[1]):
			p = c + (d.normalized() if d.length() > 0.01 else Vector3.RIGHT) * float(zone[1])
	p.x = clampf(p.x, -AREA + 1, AREA - 1)
	p.z = clampf(p.z, -AREA + 1, AREA - 1)
	return p


## Demo choreography only: pick a point, walk or run there, then graze / idle / nap.
func _update_wanderer(a: CLAnimal, st: Dictionary, delta: float) -> void:
	st.timer -= delta
	var info := a.info
	if st.mode == &"move":
		var to: Vector3 = st.target - a.position
		to.y = 0.0
		if to.length() < 0.2 or st.timer < 0.0:
			st.mode = [&"idle", &"eat", &"eat", &"sleep"][rng.randi() % 4] if info.family == &"quadruped" else [&"idle", &"eat"][rng.randi() % 2]
			st.timer = rng.randf_range(2.0, 6.0) * (2.5 if st.mode == &"sleep" else 1.0)
			a.set_locomotion(0.0)
			a.play_state(st.mode)
			return
		var step := to.normalized() * float(st.speed) * delta
		a.position += step
		a.rotation.y = lerp_angle(a.rotation.y, atan2(to.x, to.z), clampf(delta * 6.0, 0.0, 1.0))
		a.set_locomotion(st.speed)
	elif st.timer < 0.0:
		var r := rng.randf_range(2.0, 7.0)
		var ang := rng.randf() * TAU
		var t: Vector3 = a.position + Vector3(cos(ang), 0, sin(ang)) * r
		t.x = clampf(t.x, -AREA + 1, AREA - 1)
		t.z = clampf(t.z, -AREA + 1, AREA - 1)
		st.target = _free_spot(t)
		var fast := rng.randf() < 0.3
		st.speed = (float(info.run) * 0.8 if fast else float(info.walk)) * a.scale.x
		st.mode = &"move"
		st.timer = r / maxf(float(st.speed), 0.1) + 2.0


func _process(delta: float) -> void:
	if not paused:
		for w in wanderers:
			_update_wanderer(w[0], w[1], delta)
		for f in flyers:
			var a: CLAnimal = f[0]
			f[4] += delta * float(f[3])
			var p: Vector3 = f[1] + Vector3(cos(f[4]), 0, sin(f[4])) * float(f[2])
			p.y = float(f[5]) + 0.6 * sin(f[4] * 2.0)
			var dir := Vector3(-sin(f[4]), 0, cos(f[4])) * signf(f[3])
			a.position = p
			a.rotation.y = atan2(dir.x, dir.z)
			a.rotation.z = -0.35 * signf(f[3])
			a.play_state(&"glide" if fmod(f[4], 4.0) < 1.2 else &"fly", 0.4)
	# hero walks a loop around the camp (auto locomotion animates from the movement)
	hero_t += delta * (0.11 if fmod(hero_t, 6.0) < 3.0 else 0.2)
	var hp := Vector3(cos(hero_t) * 6.5, 0, sin(hero_t) * 4.5 - 1.0)
	var hd := hp - hero.position
	if hd.length() > 0.001:
		hero.rotation.y = atan2(hd.x, hd.z)
	hero.position = hp
	# farmer cycles through the garden tasks, the waver greets now and then
	if farmer.action == &"" or fmod(Time.get_ticks_msec() / 1000.0, 5.0) < delta:
		farmer.do_action([&"dig", &"hoe", &"plant", &"water"][int(Time.get_ticks_msec() / 5000) % 4])
	if waver.current == &"idle" and fmod(Time.get_ticks_msec() / 1000.0, 6.0) < delta:
		waver.do_action(&"wave")
	_update_camera()
	hud.text = "Lepus: Abyss character library demo   %d FPS (measured)   draw calls %d\ndrag: orbit   wheel/pinch: zoom   space: pause animals   1/2/3: LOD distance" % [Engine.get_frames_per_second(), RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME)]


# ------------------------------------------------------------------ camera / input

func _camera() -> void:
	cam = Camera3D.new()
	cam.projection = Camera3D.PROJECTION_ORTHOGONAL
	cam.far = 200.0
	add_child(cam)
	cam.current = true
	CLActor.lod_camera_offset = 40.0   # orthographic camera sits 40 m from its focus
	_update_camera()


func _update_camera() -> void:
	cam.size = cam_size
	var focus := Vector3(-1.0, 0.0, 0.0)
	var dir := Vector3(sin(deg_to_rad(cam_yaw)), 0.0, cos(deg_to_rad(cam_yaw)))
	cam.position = focus + dir * 40.0 * cos(deg_to_rad(35.0)) + Vector3.UP * 40.0 * sin(deg_to_rad(35.0))
	cam.look_at(focus)


func _unhandled_input(e: InputEvent) -> void:
	if e is InputEventMouseMotion and (e.button_mask & MOUSE_BUTTON_MASK_LEFT) and _touches.size() < 2:
		cam_yaw -= e.relative.x * 0.3
	elif e is InputEventMouseButton and e.pressed:
		if e.button_index == MOUSE_BUTTON_WHEEL_UP:
			cam_size = maxf(cam_size * 0.9, 6.0)
		elif e.button_index == MOUSE_BUTTON_WHEEL_DOWN:
			cam_size = minf(cam_size * 1.1, 45.0)
	elif e is InputEventScreenTouch:
		if e.pressed:
			_touches[e.index] = e.position
		else:
			_touches.erase(e.index)
		_pinch = 0.0
	elif e is InputEventScreenDrag:
		_touches[e.index] = e.position
		if _touches.size() == 2:
			var pts: Array = _touches.values()
			var d: float = (pts[0] as Vector2).distance_to(pts[1])
			if _pinch > 0.0:
				cam_size = clampf(cam_size * _pinch / d, 6.0, 45.0)
			_pinch = d
		elif _touches.size() == 1:
			cam_yaw -= e.relative.x * 0.3
	elif e is InputEventKey and e.pressed:
		match e.keycode:
			KEY_SPACE:
				paused = not paused
			KEY_1, KEY_2, KEY_3:
				_set_lod_scale([0.6, 1.0, 1.5][e.keycode - KEY_1])


func _set_lod_scale(k: float) -> void:
	for n in get_children():
		if n is CLActor:
			var a := n as CLActor
			for i in a.lod_meshes.size() - 1:
				var base: float = (CLCharacter.LOD_RANGES[i] if a is CLCharacter else float(a.info.lod_ranges[i]))
				a.lod_meshes[i].visibility_range_end = base * k + CLActor.lod_camera_offset
				a.lod_meshes[i + 1].visibility_range_begin = base * k + CLActor.lod_camera_offset


func _hud() -> void:
	var layer := CanvasLayer.new()
	add_child(layer)
	hud = Label.new()
	hud.position = Vector2(12, 8)
	hud.add_theme_color_override("font_outline_color", Color(0, 0, 0))
	hud.add_theme_constant_override("outline_size", 4)
	layer.add_child(hud)
