extends SceneTree
## Headless test suite of the underground library.
##   godot --headless --path <project> --script res://modules/underground_library/tests/ul_test_runner.gd
## Exit code 0 = all checks passed. Prints a summary line "UL TESTS: <n> checks, <f> failures".

const TRI_BUDGET_L0 := 2000      ## per asset, LOD0, variant max
const TRI_BUDGET_L2 := 450
var checks := 0
var failures := 0
var _frames := 0
var _demo: Node


func check(ok: bool, msg: String) -> void:
	checks += 1
	if not ok:
		failures += 1
		printerr("FAIL: ", msg)


func _initialize() -> void:
	var t0 := Time.get_ticks_msec()
	_test_registry()
	_test_assets()
	_test_biomes()
	_test_palettes_materials()
	_test_quality()
	_test_atmosphere()
	_test_particles()
	_test_chamber()
	print("static tests done in %d ms" % (Time.get_ticks_msec() - t0))
	_test_nodes()


func _process(_d: float) -> bool:
	_frames += 1
	if _frames == 3:
		_test_nodes_after_frame()
		_demo = load("res://modules/underground_library/demo/ul_demo.tscn").instantiate()
		get_root().add_child(_demo)
	if _frames == 8:
		_test_demo()
		print("UL TESTS: %d checks, %d failures" % [checks, failures])
		quit(1 if failures > 0 else 0)
	return false


# ------------------------------------------------------------------------------------------

func _test_registry() -> void:
	var ids := UndergroundLibrary.list_assets()
	check(ids.size() >= 85, "at least 85 assets (%d)" % ids.size())
	var cats := UndergroundLibrary.list_categories()
	for c in ["rock", "crystal", "mineral", "flora", "water", "lava", "ice", "ruins", "mechanism", "mine", "abyss", "artifact"]:
		check(c in cats, "category %s present" % c)
	var seen := {}
	for id in ids:
		check(not seen.has(id), "unique id %s" % id)
		seen[id] = true
		var info := UndergroundLibrary.get_info(id)
		check(info.anchor in UndergroundLibrary.ANCHORS, "%s anchor valid" % id)
		check(int(info.variants) >= 1, "%s variants >= 1" % id)
		check(int(info.lod_count) == 3, "%s has 3 LODs" % id)
		check(info.default_biome in ULPalette.BIOMES, "%s default biome valid" % id)
		check(float(info.height) > 0.0, "%s nominal height > 0" % id)
	check(UndergroundLibrary.get_info(&"no_such_asset").is_empty(), "unknown asset -> empty info")
	check(not UndergroundLibrary.has_asset(&"no_such_asset"), "has_asset false for unknown")
	# variant picking is deterministic and in range
	var v1 := UndergroundLibrary.pick_variant(&"stalagmite", 42, Vector2i(3, 7))
	check(v1 == UndergroundLibrary.pick_variant(&"stalagmite", 42, Vector2i(3, 7)), "pick_variant deterministic")
	check(v1 >= 0 and v1 < 4, "pick_variant in range")


func _test_assets() -> void:
	for id in UndergroundLibrary.list_assets():
		var info := UndergroundLibrary.get_info(id)
		var fps := {}
		for v in int(info.variants):
			var prev := 1 << 30
			for lod in 3:
				var b := UndergroundLibrary.build(id, v, lod)
				var tris := b.triangle_count()
				check(tris > 0, "%s v%d L%d not empty" % [id, v, lod])
				check(tris <= prev, "%s v%d LOD%d <= LOD%d (%d > %d)" % [id, v, lod, lod - 1, tris, prev])
				prev = tris
				if lod == 0:
					check(tris <= TRI_BUDGET_L0, "%s v%d L0 budget (%d)" % [id, v, tris])
					fps[b.fingerprint()] = true
					check(b.fingerprint() == UndergroundLibrary.build(id, v, 0).fingerprint(), "%s v%d deterministic" % [id, v])
					_check_anchor(id, info.anchor, b, v)
					for s in b.surfaces():
						check(s in ULMaterials.SURFACES, "%s uses known surface %s" % [id, s])
				if lod == 2:
					check(tris <= TRI_BUDGET_L2, "%s v%d L2 budget (%d)" % [id, v, tris])
		if int(info.variants) > 1:
			check(fps.size() == int(info.variants), "%s variants differ (%d/%d)" % [id, fps.size(), info.variants])


func _check_anchor(id: StringName, anchor: StringName, b: ULMeshBuilder, v: int) -> void:
	var lo := b.min_y()
	var hi := b.max_y()
	match anchor:
		&"floor":
			check(lo <= 0.1 and lo >= -0.3, "%s v%d stands on the floor (min_y %.2f)" % [id, v, lo])
		&"ceiling":
			check(hi <= 0.25 and hi >= -0.1, "%s v%d hangs from y=0 (max_y %.2f)" % [id, v, hi])
			check(lo < -0.2, "%s v%d hangs down" % [id, v])
		&"float":
			check(lo > 0.0, "%s v%d floats above the ground (min_y %.2f)" % [id, v, lo])
		&"surface":
			var bb := b.aabb()
			check(bb.grow(0.35).has_point(Vector3.ZERO), "%s v%d attaches at its origin" % [id, v])


func _test_biomes() -> void:
	# every asset builds in every biome (LOD0, variant 0) and biome changes the colours
	for id in UndergroundLibrary.list_assets():
		var fp := {}
		for biome in ULPalette.BIOMES:
			var b := UndergroundLibrary.build(id, 0, 0, biome)
			check(b.triangle_count() > 0, "%s builds in %s" % [id, biome])
			fp[b.fingerprint()] = true
		check(fp.size() >= 2, "%s reacts to the biome palette" % id)


func _test_palettes_materials() -> void:
	check(ULPalette.BIOMES.size() == 9, "9 biomes")
	for biome in ULPalette.BIOMES:
		var p := ULPalette.preset(biome)
		check(p != null and p.name == biome, "preset %s" % biome)
		for k in ULPalette.KEYS:
			check(p.get(k) != null, "%s.%s set" % [biome, k])
		check(p.fog_density > 0.0 and p.fog_density < 0.06, "%s fog density sane" % biome)
		check(p.ambient_energy >= 0.5, "%s ambient bright enough for small screens" % biome)
	# distinct identities: no two biomes share the signature glow + floor colours
	var sig := {}
	for biome in ULPalette.BIOMES:
		var p := ULPalette.preset(biome)
		sig[[p.glow.to_html(), p.floor_col.to_html(), p.background.to_html()]] = true
	check(sig.size() == 9, "each biome has its own palette signature")
	check(ULMaterials.SURFACES.size() == 6, "6 shared surfaces")
	for s in ULMaterials.SURFACES:
		var m := ULMaterials.get_material(s)
		check(m != null and m.shader != null, "material %s loads" % s)
		check(m == ULMaterials.get_material(s), "material %s is shared" % s)
	var mesh := UndergroundLibrary.get_mesh(&"crystal_giant", 0, 0)
	check(mesh == UndergroundLibrary.get_mesh(&"crystal_giant", 0, 0), "mesh cache returns the same mesh")
	for i in mesh.get_surface_count():
		var nm := StringName(mesh.surface_get_name(i))
		check(mesh.surface_get_material(i) == ULMaterials.get_material(nm), "crystal_giant surface %s uses the shared material" % nm)
	check(ULMaterials.count() <= 6, "no more than 6 materials in use (%d)" % ULMaterials.count())


func _test_quality() -> void:
	var calls := [0]
	var cb := func(_l: int) -> void: calls[0] += 1
	ULQuality.listen(cb)
	var prev_lights := -1
	for l in 4:
		ULQuality.set_level(l)
		check(ULQuality.level == l, "quality level %d set" % l)
		var ml: int = ULQuality.get_setting("max_lights")
		check(ml > prev_lights, "max_lights grows with quality")
		prev_lights = ml
	check(calls[0] == 4, "quality listeners called (%d)" % calls[0])
	ULQuality.unlisten(cb)
	ULQuality.set_level(ULQuality.LOW)
	check(float(ULMaterials.get_material(&"solid").get_shader_parameter("pulse")) == 0.0, "LOW disables glow pulse")
	check(float(ULMaterials.get_material(&"foliage").get_shader_parameter("sway")) == 0.0, "LOW disables sway")
	ULQuality.set_level(ULQuality.HIGH)
	check(float(ULMaterials.get_material(&"foliage").get_shader_parameter("sway")) > 0.0, "HIGH restores sway")
	for k in ULQuality.SETTINGS:
		check((ULQuality.SETTINGS[k] as Array).size() == 4, "setting %s has 4 tiers" % k)


func _test_atmosphere() -> void:
	ULQuality.set_level(ULQuality.LOW)
	var e := ULAtmosphere.environment(&"lava")
	check(not e.glow_enabled, "LOW: no glow")
	check(e.fog_enabled and is_equal_approx(e.fog_density, ULPalette.preset(&"lava").fog_density), "fog density from palette")
	check(e.fog_mode == Environment.FOG_MODE_EXPONENTIAL, "exponential fog")
	ULQuality.set_level(ULQuality.HIGH)
	e = ULAtmosphere.environment(&"crystal")
	check(e.glow_enabled, "HIGH: glow on")
	ULAtmosphere.blend_into(e, &"crystal", &"lava", 0.5)
	var mid := ULPalette.preset(&"crystal").ambient.lerp(ULPalette.preset(&"lava").ambient, 0.5)
	check(e.ambient_light_color.is_equal_approx(mid), "blend_into mixes ambient")
	var n := ULAtmosphere.make(&"ice")
	check(n.get_child_count() == 2, "make(): environment + fill light")
	n.free()


func _test_particles() -> void:
	ULQuality.set_level(ULQuality.LOW)
	check(ULParticles.make(&"ember", Vector3.ONE, ULPalette.preset(&"lava")) == null, "LOW: no particles")
	ULQuality.set_level(ULQuality.HIGH)
	for k in ULParticles.KINDS:
		var p := ULParticles.make(k, Vector3.ONE, ULPalette.preset(&"stone"))
		check(p != null and p.amount > 0, "particles %s" % k)
		if p:
			p.free()


func _test_chamber() -> void:
	var a := ULChamber.wall_mesh(&"stone", Vector2(16, 14), 1, [])
	var b := ULChamber.wall_mesh(&"stone", Vector2(16, 14), 1, [0.0, PI])
	check(a.get_surface_count() > 0, "chamber walls built")
	var ta := 0
	var tb := 0
	for i in a.get_surface_count():
		ta += a.surface_get_array_len(i)
	for i in b.get_surface_count():
		tb += b.surface_get_array_len(i)
	check(tb < ta, "openings remove wall segments")
	var f := ULChamber.floor_mesh(&"ruins", Vector2(10, 10), 3)
	check(f.get_surface_count() == 1, "chamber floor is one surface")
	var aabb := f.get_aabb()
	check(aabb.size.y < 0.2, "chamber floor is nearly flat (%.2f)" % aabb.size.y)
	var room := ULChamber.create(&"ice", Vector2(12, 10), 2, [PI * 0.5])
	check(room.get_node_or_null("Floor") != null and room.get_node_or_null("Walls") != null, "chamber node has Floor and Walls")
	room.free()


var _scatter_low: ULScatter
var _scatter_high: ULScatter
var _budget: ULLightBudget
var _lights_root: Node3D


func _test_nodes() -> void:
	ULQuality.set_level(ULQuality.HIGH)
	var n := UndergroundLibrary.create(&"mushroom_giant", 0, &"fungal")
	var lods := 0
	var last_end := 0.0
	for c in n.get_children():
		if c is MeshInstance3D:
			lods += 1
			check(c.visibility_range_end > last_end, "LOD ranges ascend")
			last_end = c.visibility_range_end
	check(lods == 3, "create(): 3 LOD meshes (%d)" % lods)
	check(n.get_children().filter(func(c): return c is OmniLight3D).size() == UndergroundLibrary.get_extras(&"mushroom_giant", 0, &"fungal").lights.size(), "create(): lights from extras")
	check(n.get_children().filter(func(c): return c is CPUParticles3D).size() >= 1, "create(): spore particles on HIGH")
	n.free()
	var single := UndergroundLibrary.create(&"boulder", 1, &"", {"single_lod": 1})
	check(single.get_children().filter(func(c): return c is MeshInstance3D).size() == 1, "single_lod option")
	single.free()
	var nl := UndergroundLibrary.create(&"brazier", 0, &"ruins", {"lights": false, "particles": false})
	check(nl.get_children().filter(func(c): return c is OmniLight3D or c is CPUParticles3D).is_empty(), "lights/particles can be disabled")
	nl.free()
	# scatter at two densities
	ULQuality.set_level(ULQuality.LOW)
	_scatter_low = ULScatter.new().setup(&"glow_moss", &"fungal", 40, Vector2(10, 10), 5)
	get_root().add_child(_scatter_low)
	ULQuality.set_level(ULQuality.HIGH)
	_scatter_high = ULScatter.new().setup(&"glow_moss", &"fungal", 40, Vector2(10, 10), 5)
	get_root().add_child(_scatter_high)
	# light budget with 20 lights
	_lights_root = Node3D.new()
	get_root().add_child(_lights_root)
	for i in 20:
		var l := ULLightBudget.make_light({"pos": Vector3(i * 2.0, 1, 0), "color": Color.WHITE, "energy": 1.0, "range": 4.0, "priority": i % 3})
		_lights_root.add_child(l)
	_budget = ULLightBudget.new()
	get_root().add_child(_budget)


func _test_nodes_after_frame() -> void:
	# the LOW scatter was rebuilt at HIGH by its quality listener; compare with explicit levels
	ULQuality.set_level(ULQuality.LOW)
	var low := _scatter_low.instance_count()
	ULQuality.set_level(ULQuality.ULTRA)
	var ultra := _scatter_high.instance_count()
	check(low > 0 and ultra > low, "scatter density follows quality (%d < %d)" % [low, ultra])
	check(_scatter_low.get_child_count() >= 1, "scatter makes MultiMeshInstance3D children")
	var mmi: MultiMeshInstance3D = _scatter_high.get_child(0)
	check(mmi.multimesh.use_colors, "scatter uses instance colours (Compatibility)")
	ULQuality.set_level(ULQuality.MEDIUM)
	var active := _budget.refresh()
	check(active == 4, "light budget MEDIUM = 4 active (%d)" % active)
	ULQuality.set_level(ULQuality.LOW)
	check(_budget.refresh() == 2, "light budget LOW = 2 active")
	ULQuality.set_level(ULQuality.HIGH)
	_scatter_low.queue_free()
	_scatter_high.queue_free()
	_lights_root.queue_free()
	_budget.queue_free()


func _test_demo() -> void:
	check(_demo != null, "demo scene instantiates")
	var zones := 0
	for c in _demo.get_children():
		if c is Node3D and c.get_node_or_null("ULChamber_" + c.name.to_lower()) != null:
			zones += 1
	check(zones == 9, "demo has 9 zones (%d)" % zones)
	_demo.go_to_zone(4, true)
	_demo.budget.refresh()
	check(_demo.zone == 4, "demo zone switch")
	check(_demo.budget.active_count() <= int(ULQuality.get_setting("max_lights")), "demo respects the light budget")
	var stats := UndergroundLibrary.cache_stats()
	check(int(stats.materials) <= 6, "demo uses <= 6 shared materials")
