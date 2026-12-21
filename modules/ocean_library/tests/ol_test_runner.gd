extends SceneTree
## Headless test suite of the ocean library.
##   godot --headless --path <project> --script res://modules/ocean_library/tests/ol_test_runner.gd
## Exit code 0 = all checks passed. Prints a summary line "OL TESTS: <n> checks, <f> failures".

const TRI_BUDGET_L0 := 2000      ## per asset, LOD0, any variant (terrain: TERRAIN_BUDGET_L0)
const TRI_BUDGET_L2 := 450
const TERRAIN_BUDGET_L0 := 9000
## Creatures keep their natural colours and amphorae their clay in every sea.
const SEA_NEUTRAL_CATEGORIES := ["creature"]
const SEA_NEUTRAL_IDS := [&"amphora"]
var checks := 0
var failures := 0
var _frames := 0
var _demo: Node
var _ocean: OLOcean
var _floater: OLFloater
var _scatter_low: OLScatter
var _scatter_high: OLScatter
var _budget: OLLightBudget
var _lights_root: Node3D
var _school: OLSchool
var _rays: OLLightRays


func check(ok: bool, msg: String) -> void:
	checks += 1
	if not ok:
		failures += 1
		printerr("FAIL: ", msg)


func _initialize() -> void:
	var t0 := Time.get_ticks_msec()
	_test_registry()
	_test_assets()
	_test_seas()
	_test_palettes_materials()
	_test_quality()
	_test_island()
	_test_ocean_static()
	_test_particles()
	print("static tests done in %d ms" % (Time.get_ticks_msec() - t0))
	_test_nodes()


func _process(_d: float) -> bool:
	_frames += 1
	if _frames == 3:
		_test_nodes_after_frame()
		_test_ocean_node()
		_test_atmosphere()
	if _frames == 30:
		_test_floater()
		_demo = load("res://modules/ocean_library/demo/ol_demo.tscn").instantiate()
		get_root().add_child(_demo)
	if _frames == 36:
		_test_demo()
		print("OL TESTS: %d checks, %d failures" % [checks, failures])
		quit(1 if failures > 0 else 0)
	return false


# ------------------------------------------------------------------------------------------

func _test_registry() -> void:
	var ids := OceanLibrary.list_assets()
	check(ids.size() >= 75, "at least 75 assets (%d)" % ids.size())
	var cats := OceanLibrary.list_categories()
	for c in ["terrain", "rock", "shore", "flora", "coral", "shell", "creature", "wreck", "ruin", "treasure", "artifact", "boat", "harbor", "fx"]:
		check(c in cats, "category %s present" % c)
	var seen := {}
	for id in ids:
		check(not seen.has(id), "unique id %s" % id)
		seen[id] = true
		var info := OceanLibrary.get_info(id)
		check(info.anchor in OceanLibrary.ANCHORS, "%s anchor valid" % id)
		check(int(info.variants) >= 1, "%s variants >= 1" % id)
		check(int(info.lod_count) == (1 if info.category == "fx" else 3), "%s LOD count (%d)" % [id, info.lod_count])
		check(info.default_sea in OLPalette.SEAS, "%s default sea valid" % id)
		check(float(info.height) >= 0.0, "%s nominal height >= 0" % id)
		check(OceanLibrary.has_asset(id), "has_asset %s" % id)
	check(OceanLibrary.get_info(&"no_such_asset").is_empty(), "unknown asset -> empty info")
	check(not OceanLibrary.has_asset(&"no_such_asset"), "has_asset false for unknown")
	var v1 := OceanLibrary.pick_variant(&"palm", 42, Vector2i(3, 7))
	check(v1 == OceanLibrary.pick_variant(&"palm", 42, Vector2i(3, 7)), "pick_variant deterministic")
	check(v1 >= 0 and v1 < 4, "pick_variant in range")
	check(OceanLibrary.seed_for(&"palm", 1, &"tropical") != OceanLibrary.seed_for(&"palm", 2, &"tropical"), "seed_for differs per variant")


func _test_assets() -> void:
	for id in OceanLibrary.list_assets():
		var info := OceanLibrary.get_info(id)
		var nlod: int = info.lod_count
		var fps := {}
		var terrain: bool = info.category == "terrain"
		for v in int(info.variants):
			var prev := 1 << 30
			for lod in nlod:
				var b := OceanLibrary.build(id, v, lod)
				var tris := b.triangle_count()
				check(tris > 0, "%s v%d L%d not empty" % [id, v, lod])
				check(tris <= prev, "%s v%d LOD%d <= LOD%d (%d > %d)" % [id, v, lod, lod - 1, tris, prev])
				prev = tris
				if lod == 0:
					check(tris <= (TERRAIN_BUDGET_L0 if terrain else TRI_BUDGET_L0), "%s v%d L0 budget (%d)" % [id, v, tris])
					fps[b.fingerprint()] = true
					check(b.fingerprint() == OceanLibrary.build(id, v, 0).fingerprint(), "%s v%d deterministic" % [id, v])
					if not terrain and info.category != "fx":   # fx (beam) is placed by its owner
						_check_anchor(id, info.anchor, b, v)
					elif terrain:
						_check_anchor(id, info.anchor, b, v)
					for s in b.surfaces():
						check(s in OLMaterials.SURFACES, "%s uses known surface %s" % [id, s])
					_check_uv2(id, b, v)
				if lod == 2:
					check(tris <= TRI_BUDGET_L2, "%s v%d L2 budget (%d)" % [id, v, tris])
		if int(info.variants) > 1:
			check(fps.size() == int(info.variants), "%s variants differ (%d/%d)" % [id, fps.size(), info.variants])


func _check_anchor(id: StringName, anchor: StringName, b: OLMeshBuilder, v: int) -> void:
	var lo := b.min_y()
	var hi := b.max_y()
	match anchor:
		&"ground":
			check(lo <= 0.12 and lo >= -0.7, "%s v%d stands on the ground (min_y %.2f)" % [id, v, lo])
		&"waterline":
			check(lo < 0.0 and hi > 0.0, "%s v%d crosses the waterline (%.2f..%.2f)" % [id, v, lo, hi])
		&"swim":
			var bb := b.aabb()
			check(bb.grow(0.05).has_point(Vector3.ZERO), "%s v%d origin inside the body" % [id, v])
			check(absf(bb.get_center().y) < bb.size.y * 0.5, "%s v%d centred vertically" % [id, v])


## Animated surfaces carry UV2 weights; static ones do not need them.
func _check_uv2(id: StringName, b: OLMeshBuilder, v: int) -> void:
	var mesh := b.commit()
	for i in mesh.get_surface_count():
		var nm := StringName(mesh.surface_get_name(i))
		var arr := mesh.surface_get_arrays(i)
		var uv2: PackedVector2Array = arr[Mesh.ARRAY_TEX_UV2]
		check(uv2.size() == (arr[Mesh.ARRAY_VERTEX] as PackedVector3Array).size(), "%s v%d %s has UV2 per vertex" % [id, v, nm])
		if nm in [&"foliage", &"creature", &"cloth"] and v == 0:
			var mx := 0.0
			for w in uv2:
				mx = maxf(mx, absf(w.x) + absf(w.y))
			# creatures with rigid bodies (crab) may be fully static; plants and cloth must move
			if nm != &"creature":
				check(mx > 0.0, "%s %s has animation weights" % [id, nm])


func _test_seas() -> void:
	# every asset builds in every sea (LOD1, variant 0) and the sea changes the colours
	for id in OceanLibrary.list_assets():
		var info := OceanLibrary.get_info(id)
		var fp := {}
		for sea in OLPalette.SEAS:
			var b := OceanLibrary.build(id, 0, mini(1, int(info.lod_count) - 1), sea)
			check(b.triangle_count() > 0, "%s builds in %s" % [id, sea])
			fp[b.fingerprint()] = true
		if not (info.category in SEA_NEUTRAL_CATEGORIES) and not (id in SEA_NEUTRAL_IDS):
			check(fp.size() >= 2, "%s reacts to the sea palette" % id)


func _test_palettes_materials() -> void:
	check(OLPalette.SEAS.size() == 6, "6 seas")
	var sig := {}
	for sea in OLPalette.SEAS:
		var p := OLPalette.preset(sea)
		check(p != null and p.name == sea, "preset %s" % sea)
		for k in OLPalette.KEYS:
			check(p.get(k) != null, "%s.%s set" % [sea, k])
		check(p.fog_density > 0.0 and p.fog_density < 0.05, "%s fog density sane" % sea)
		check(p.underwater_density > 0.0 and p.underwater_density < 0.2, "%s underwater density sane" % sea)
		check(p.ambient_energy >= 0.5, "%s ambient bright enough for small screens" % sea)
		check(p.water_shallow.get_luminance() > p.water_deep.get_luminance() and p.water_deep.get_luminance() > p.water_abyss.get_luminance(), "%s water darkens with depth" % sea)
		sig[[p.water_shallow.to_html(), p.sky_top.to_html(), p.sand.to_html()]] = true
	check(sig.size() == 6, "each sea has its own palette signature")
	check(OLMaterials.SURFACES.size() == 6, "6 shared asset surfaces")
	for s in OLMaterials.SURFACES:
		var m := OLMaterials.get_material(s)
		check(m != null and m.shader != null, "material %s loads" % s)
		check(m == OLMaterials.get_material(s), "material %s is shared" % s)
	check(OLMaterials.ocean_material() != null and OLMaterials.ocean_material() == OLMaterials.ocean_material(), "ocean material shared")
	var mesh := OceanLibrary.get_mesh(&"sailing_ship", 0, 0)
	check(mesh == OceanLibrary.get_mesh(&"sailing_ship", 0, 0), "mesh cache returns the same mesh")
	for i in mesh.get_surface_count():
		var nm := StringName(mesh.surface_get_name(i))
		check(mesh.surface_get_material(i) == OLMaterials.get_material(nm), "sailing_ship surface %s uses the shared material" % nm)
	check(OLMaterials.count() <= 7, "no more than 7 materials in use (%d)" % OLMaterials.count())
	OLMaterials.set_sea(OLPalette.preset(&"abyss"), 2.0)
	check(is_equal_approx(float(OLMaterials.get_material(&"solid").get_shader_parameter("water_level")), 2.0), "set_sea: water level reaches the materials")
	check((OLMaterials.get_material(&"foliage").get_shader_parameter("uw_color") as Color).is_equal_approx(OLPalette.preset(&"abyss").underwater), "set_sea: underwater colour reaches the materials")
	OLMaterials.set_sea(OLPalette.preset(&"tropical"), 0.0)


func _test_quality() -> void:
	var calls := [0]
	var cb := func(_l: int) -> void: calls[0] += 1
	OLQuality.listen(cb)
	var prev_lights := -1
	var prev_step := 1e9
	for l in 4:
		OLQuality.set_level(l)
		check(OLQuality.level == l, "quality level %d set" % l)
		var ml: int = OLQuality.get_setting("max_lights")
		check(ml > prev_lights, "max_lights grows with quality")
		prev_lights = ml
		var st: float = OLQuality.get_setting("ocean_step")
		check(st < prev_step, "ocean grid gets finer with quality")
		prev_step = st
		check(int(OLMaterials.ocean_material().get_shader_parameter("wave_count")) == int(OLQuality.get_setting("waves")), "ocean wave count follows quality (L%d)" % l)
	check(calls[0] == 4, "quality listeners called (%d)" % calls[0])
	OLQuality.unlisten(cb)
	OLQuality.set_level(OLQuality.LOW)
	check(float(OLMaterials.get_material(&"foliage").get_shader_parameter("sway")) == 0.0, "LOW disables sway")
	check(float(OLMaterials.get_material(&"solid").get_shader_parameter("caustics")) == 0.0, "LOW disables caustics")
	check(not bool(OLQuality.get_setting("rays")), "LOW: no light rays")
	OLQuality.set_level(OLQuality.HIGH)
	check(float(OLMaterials.get_material(&"foliage").get_shader_parameter("sway")) > 0.0, "HIGH restores sway")
	check(float(OLMaterials.get_material(&"solid").get_shader_parameter("caustics")) > 0.0, "HIGH caustics on")
	for k in OLQuality.SETTINGS:
		check((OLQuality.SETTINGS[k] as Array).size() == 4, "setting %s has 4 tiers" % k)
	check(OLQuality.detect_default() in [OLQuality.LOW, OLQuality.MEDIUM, OLQuality.HIGH], "detect_default returns a tier")


func _test_island() -> void:
	for kind in 4:
		var h0 := OLGenIsland.height(0, 0, kind, 28.0)
		check(h0 == OLGenIsland.height(0, 0, kind, 28.0), "island height deterministic (kind %d)" % kind)
		check(OLGenIsland.height(28.0 * 1.9, 0, kind, 28.0) < -15.0, "island kind %d is deep far out" % kind)
		check(OLGenIsland.height(28.0 * 1.9, 0, kind, 28.0, 0) == OLGenIsland.height(28.0 * 1.9, 0, kind, 28.0, 0), "height pure")
		if kind == 2:
			check(h0 < 0.0, "atoll has a lagoon in the middle (%.2f)" % h0)
			var rim := -INF
			for r in range(14, 30):
				rim = maxf(rim, OLGenIsland.height(float(r), 0, kind, 28.0))
			check(rim > 0.0, "atoll rim rises above water (%.2f)" % rim)
		else:
			check(h0 > 3.0, "island kind %d rises above water (%.2f)" % [kind, h0])
		var pts := OLGenIsland.land_points(kind, 28.0, 0, 12, 0.5, 6.0)
		for p in pts:
			check(p.y >= 0.5 and p.y <= 6.0, "land point inside the height band")
			check(is_equal_approx(p.y, OLGenIsland.height(p.x, p.z, kind, 28.0)), "land point lies on the terrain")
		check(OLGenIsland.land_points(kind, 28.0, 0, 12, 0.5, 6.0) == pts, "land points deterministic")
		check(OLGenIsland.land_points(kind, 28.0, 0, 12, 0.5, 6.0, 0.45, 9) != pts or pts.is_empty(), "pick_seed draws other spots")
	check(is_equal_approx(OLGenIsland.depth(10, 4, Vector3(2, 0, 1), 0, 28.0), -OLGenIsland.height(8, 3, 0, 28.0)), "depth() = -height at the island origin")
	# the island mesh matches height(): compare a few vertices of LOD0
	var b := OceanLibrary.build(&"island", 0, 0, &"tropical", {"radius": 20.0, "seed": 3})
	var arr := b.commit().surface_get_arrays(0)
	var verts: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
	var bad := 0
	for i in range(0, verts.size(), 97):
		var p := verts[i]
		if absf(p.y - OLGenIsland.height(p.x, p.z, 0, 20.0, 3)) > 0.01:
			bad += 1
	check(bad == 0, "island mesh follows OLGenIsland.height (%d off)" % bad)


func _test_ocean_static() -> void:
	var ax := OLOcean.axis_coords(100.0, 2.0, 1600.0)
	var mono := true
	for i in range(1, ax.size()):
		if ax[i] <= ax[i - 1]:
			mono = false
	check(mono, "ocean axis strictly increasing")
	check(absf(ax[0] + ax[ax.size() - 1]) < 0.001, "ocean axis symmetric")
	check(ax[ax.size() - 1] >= 1600.0, "ocean reaches the horizon")
	check(ax.size() < 140, "ocean axis stays small (%d)" % ax.size())
	var tris := []
	for l in 4:
		OLQuality.set_level(l)
		var m := OLOcean.build_mesh(float(OLQuality.get_setting("ocean_size")), float(OLQuality.get_setting("ocean_step")))
		check(m.get_surface_count() == 1, "ocean is one surface (L%d)" % l)
		tris.append(m.surface_get_array_index_len(0) / 3)
	check(tris[0] < tris[1] and tris[1] < tris[2] and tris[2] < tris[3], "ocean triangles grow with quality %s" % str(tris))
	check(tris[0] < 12000, "LOW ocean under 12k triangles (%d)" % tris[0])
	OLQuality.set_level(OLQuality.HIGH)


func _test_particles() -> void:
	OLQuality.set_level(OLQuality.LOW)
	check(OLParticles.make(&"spray", Vector3.ONE, OLPalette.preset(&"temperate")) == null, "LOW: no particles")
	OLQuality.set_level(OLQuality.HIGH)
	for k in OLParticles.KINDS:
		var p := OLParticles.make(k, Vector3.ONE, OLPalette.preset(&"tropical"))
		check(p != null and p.amount > 0, "particles %s" % k)
		if p:
			p.free()


func _test_nodes() -> void:
	OLQuality.set_level(OLQuality.HIGH)
	var n := OceanLibrary.create(&"lighthouse", 0, &"temperate")
	var lods := 0
	var last_end := 0.0
	for c in n.get_children():
		if c is MeshInstance3D:
			lods += 1
			check(c.visibility_range_end > last_end, "LOD ranges ascend")
			last_end = c.visibility_range_end
	check(lods == 3, "create(): 3 LOD meshes (%d)" % lods)
	check(last_end >= 200.0 * 1.0 * 1.5 - 0.01, "landmark LOD2 stays visible past the draw distance (%.0f)" % last_end)
	check(n.get_children().filter(func(c): return c is OmniLight3D).size() == OceanLibrary.get_extras(&"lighthouse", 0, &"temperate").lights.size(), "create(): lights from extras")
	n.free()
	var single := OceanLibrary.create(&"palm", 1, &"", {"single_lod": 1})
	check(single.get_children().filter(func(c): return c is MeshInstance3D).size() == 1, "single_lod option")
	single.free()
	var nl := OceanLibrary.create(&"treasure_pile", 0, &"tropical", {"lights": false, "particles": false})
	check(nl.get_children().filter(func(c): return c is OmniLight3D or c is CPUParticles3D).is_empty(), "lights/particles can be disabled")
	nl.free()
	var wp := OceanLibrary.create(&"sunken_chest", 1, &"tropical")
	check(wp.get_children().filter(func(c): return c is CPUParticles3D).size() >= 1, "create(): sparkle particles on HIGH")
	wp.free()
	check(OceanLibrary.create(&"no_such_asset") == null, "create() unknown -> null")
	# scatter at two densities
	OLQuality.set_level(OLQuality.LOW)
	_scatter_low = OLScatter.new().setup(&"seagrass", &"tropical", 40, Vector2(10, 10), 5)
	get_root().add_child(_scatter_low)
	OLQuality.set_level(OLQuality.HIGH)
	_scatter_high = OLScatter.new().setup(&"seagrass", &"tropical", 40, Vector2(10, 10), 5)
	get_root().add_child(_scatter_high)
	# light budget with 20 lights
	_lights_root = Node3D.new()
	get_root().add_child(_lights_root)
	for i in 20:
		var l := OLLightBudget.make_light({"pos": Vector3(i * 2.0, 1, 0), "color": Color.WHITE, "energy": 1.0, "range": 4.0, "priority": i % 3})
		_lights_root.add_child(l)
	_budget = OLLightBudget.new()
	get_root().add_child(_budget)
	_school = OLSchool.new()
	_school.species = &"reef_fish"
	_school.count = 20
	get_root().add_child(_school)
	_rays = OLLightRays.new()
	get_root().add_child(_rays)
	# ocean node + floater
	_ocean = OLOcean.new()
	_ocean.sea = &"temperate"
	_ocean.weather = &"storm"
	get_root().add_child(_ocean)
	_floater = OLFloater.new()
	_floater.ocean = _ocean
	_floater.position = Vector3(3, 0, 5)
	get_root().add_child(_floater)


func _test_ocean_node() -> void:
	var o := _ocean
	check(o.mesh_instance != null and o.mesh_instance.mesh != null, "ocean builds its surface mesh")
	check(o.mesh_instance.material_override == OLMaterials.ocean_material(), "ocean uses the shared ocean material")
	check(o.triangle_count() > 0, "ocean triangle count")
	# CPU waves: storm is rougher than calm, waves are periodic in time and space
	o.time = 3.0
	var storm := _wave_range(o)
	o.weather = &"calm"
	var calm := _wave_range(o)
	check(storm > calm * 3.0 and calm > 0.0, "storm waves higher than calm (%.2f vs %.2f)" % [storm, calm])
	var s := o.sample(4.0, -7.0)
	check(absf((s.normal as Vector3).length() - 1.0) < 0.001 and (s.normal as Vector3).y > 0.5, "wave normal is unit and points up")
	check(is_equal_approx(o.height_at(4.0, -7.0), float(s.height)), "height_at == sample().height")
	check(float(OLMaterials.ocean_material().get_shader_parameter("amplitude")) == float(OLOcean.WEATHER[&"calm"].amplitude), "weather sets the shader amplitude")
	# depth map: round trip through the sqrt-encoded R8 texture
	o.weather = &"breezy"
	o.set_depth_function(func(x: float, z: float) -> float: return clampf(x * 0.5, 0.0, 30.0), Rect2(0, -10, 60, 20), 64)
	var ok := true
	for x in [3.0, 10.0, 25.0, 50.0]:
		if absf(o.depth_at(x, 0.0) - clampf(x * 0.5, 0.0, 30.0)) > 0.6:
			ok = false
	check(ok, "depth map round trip within 0.6 m")
	check(is_equal_approx(o.depth_at(500.0, 0.0), o.default_depth), "outside the depth map = default depth")
	check(bool(OLMaterials.ocean_material().get_shader_parameter("use_depth_map")), "depth map enabled in the shader")
	# shallow water damps the waves (shader and CPU mirror use the same rule)
	var shallow := 0.0
	var deep := 0.0
	for i in 24:
		o.time = i * 0.37
		shallow = maxf(shallow, absf(o.height_at(1.0, 0.0)))
		deep = maxf(deep, absf(o.height_at(200.0, 0.0)))
	check(shallow < deep * 0.6, "waves smaller in shallow water (%.2f vs %.2f)" % [shallow, deep])
	o.surface_alpha = 0.2
	check(is_equal_approx(float(OLMaterials.ocean_material().get_shader_parameter("surface_alpha")), 0.2), "surface_alpha reaches the shader")
	o.surface_alpha = 1.0
	o.weather = &"storm"


func _wave_range(o: OLOcean) -> float:
	var lo := INF
	var hi := -INF
	for i in 40:
		var h := o.height_at(i * 3.1, i * 1.7)
		lo = minf(lo, h)
		hi = maxf(hi, h)
	return hi - lo


func _test_atmosphere() -> void:
	var a := OLAtmosphere.new()
	a.sea = &"tropical"
	a.weather = &"calm"
	get_root().add_child(a)
	var env := a.environment
	check(env != null and a.sun != null and a.world_env != null, "atmosphere builds environment + sun")
	check(env.fog_mode == Environment.FOG_MODE_EXPONENTIAL, "exponential fog")
	check(env.background_mode == Environment.BG_SKY, "above water: procedural sky")
	var sun_calm := a.sun.light_energy
	check(is_equal_approx(env.fog_density, OLPalette.preset(&"tropical").fog_density * a.fog_scale), "fog density from palette * fog_scale")
	a.weather = &"storm"
	a.apply()
	check(a.sun.light_energy < sun_calm * 0.6, "storm dims the sun")
	check(env.fog_density > OLPalette.preset(&"tropical").fog_density * a.fog_scale, "storm thickens the fog")
	a.underwater = true
	a.apply()
	check(env.background_mode == Environment.BG_COLOR, "under water: flat background")
	check(env.fog_enabled, "under water: fog always on")
	check(not a.sun.shadow_enabled, "under water: no sun shadows")
	a.underwater = false
	a.weather = &"calm"
	a.blend_to(&"abyss", 0.5)
	a.apply()
	var mid := OLPalette.preset(&"tropical").ambient.lerp(OLPalette.preset(&"abyss").ambient, 0.5)
	check(env.ambient_light_color.is_equal_approx(mid), "blend_to mixes the ambient colour")
	OLQuality.set_level(OLQuality.LOW)
	a.apply()
	check(not env.glow_enabled and not a.sun.shadow_enabled, "LOW: no glow, no sun shadows")
	OLQuality.set_level(OLQuality.HIGH)
	a.apply()
	check(env.glow_enabled and env.glow_blend_mode == Environment.GLOW_BLEND_MODE_ADDITIVE, "HIGH: additive glow")
	a.queue_free()


func _test_nodes_after_frame() -> void:
	OLQuality.set_level(OLQuality.LOW)
	var low := _scatter_low.instance_count()
	var school_low := _school.multimesh.instance_count
	check(not _rays.visible, "LOW hides light rays")
	OLQuality.set_level(OLQuality.ULTRA)
	var ultra := _scatter_high.instance_count()
	check(low > 0 and ultra > low, "scatter density follows quality (%d < %d)" % [low, ultra])
	check(_school.multimesh.instance_count > school_low, "school size follows quality")
	check(_school.multimesh.use_colors, "school uses instance colours (Compatibility)")
	check(_rays.visible, "ULTRA shows light rays")
	_rays.enabled = false
	check(not _rays.visible, "light rays can be switched off")
	var mmi: MultiMeshInstance3D = _scatter_high.get_child(0)
	check(mmi.multimesh.use_colors, "scatter uses instance colours (Compatibility)")
	# explicit points thin out with density too
	var pts := PackedVector3Array()
	for i in 30:
		pts.append(Vector3(i, 0, 0))
	var sp := OLScatter.new().setup(&"shell", &"tropical", 0, Vector2.ONE, 1)
	sp.points = pts
	get_root().add_child(sp)
	OLQuality.set_level(OLQuality.LOW)
	var sp_low := sp.instance_count()
	OLQuality.set_level(OLQuality.HIGH)
	check(sp_low < sp.instance_count() and sp.instance_count() == 30, "explicit scatter points follow density (%d < %d)" % [sp_low, sp.instance_count()])
	sp.queue_free()
	OLQuality.set_level(OLQuality.MEDIUM)
	check(_budget.refresh() == 4, "light budget MEDIUM = 4 active")
	OLQuality.set_level(OLQuality.LOW)
	check(_budget.refresh() == 2, "light budget LOW = 2 active")
	OLQuality.set_level(OLQuality.HIGH)
	_scatter_low.queue_free()
	_scatter_high.queue_free()
	_lights_root.queue_free()
	_budget.queue_free()
	_school.queue_free()
	_rays.queue_free()


func _test_floater() -> void:
	# after ~25 frames the floater has settled on the wave surface
	var h := _ocean.height_at(_floater.global_position.x, _floater.global_position.z)
	check(absf(_floater.global_position.y - h) < 1.2, "floater follows the waves (%.2f vs %.2f)" % [_floater.global_position.y, h])
	check(_floater.global_basis.y.y > 0.5, "floater stays upright")
	_floater.queue_free()
	_ocean.queue_free()


func _test_demo() -> void:
	check(_demo != null, "demo scene instantiates")
	check(_demo.ZONES.size() == 8, "demo has 8 territories")
	var seas := {}
	for z in _demo.ZONES:
		seas[z.sea] = true
	check(seas.size() >= 5, "demo shows at least 5 seas (%d)" % seas.size())
	check(_demo._zone_root.size() == 8, "demo built 8 territory roots")
	_demo.go_to_zone(3, true)
	check(_demo.zone == 3 and _demo._zone_root[3].visible and not _demo._zone_root[0].visible, "demo zone switch shows one territory")
	_demo.set_dive(true)
	check(_demo.atm.underwater and _demo.ocean.surface_alpha < 0.5, "demo dive view")
	_demo.set_dive(false)
	_demo.set_poi(0)
	check(_demo.poi == 0 and _demo._zoom < 1.0, "demo close-up spot")
	_demo.go_to_zone(4, true)
	check(_demo.ocean.weather == &"storm", "storm territory sets storm weather")
	_demo._cycle_weather()
	check(_demo.ocean.weather == &"calm", "weather cycles")
	_demo.budget.refresh()
	check(_demo.budget.active_count() <= int(OLQuality.get_setting("max_lights")), "demo respects the light budget")
	check(OLMaterials.count() <= 7, "demo uses <= 7 shared materials (%d)" % OLMaterials.count())
