extends SceneTree
## Headless test-suite for the visual library.
##   godot --headless --path <project> --script res://modules/visual_library/tests/vl_test_runner.gd
## Exit code 0 = all checks passed. Prints a triangle budget table (LOD0 / LOD1 / LOD2).
##
## Checks per asset (variants 0..2, every LOD, two biomes):
##   * generator produces geometry and commits to a valid ArrayMesh with materials
##   * determinism: identical fingerprint on repeated builds; different variants differ
##   * LOD monotonicity: triangles(lod n+1) <= triangles(lod n)
##   * triangle budget per category (LOD0)
##   * bounding box sanity (no NaN, height within 3x the declared height)

const BUDGET := {
	"tree": 1800, "bush": 700, "plant": 700, "grass": 60, "flower": 200, "mushroom": 450,
	"rock": 450, "ore": 800, "deadwood": 700, "decor": 300, "surface": 4000, "building": 1600, "prop": 1800,
}

var failures: PackedStringArray = []
var checks := 0


func _initialize() -> void:
	var t0 := Time.get_ticks_msec()
	var ids := VisualLibrary.list_assets()
	print("VisualLibrary %s - %d assets, %d categories" % [VisualLibrary.VERSION, ids.size(), VisualLibrary.list_categories().size()])
	print("%-22s %-9s %7s %7s %7s  %s" % ["asset", "category", "LOD0", "LOD1", "LOD2", "ms(LOD0)"])
	for sid in ids:
		_test_asset(StringName(sid))
	_test_palettes()
	_test_create_nodes()
	_test_materials()
	var dt := Time.get_ticks_msec() - t0
	print("----")
	print("checks: %d, failures: %d, time: %d ms" % [checks, failures.size(), dt])
	for f in failures:
		printerr("FAIL: " + f)
	quit(0 if failures.is_empty() else 1)


func _check(cond: bool, msg: String) -> void:
	checks += 1
	if not cond:
		failures.append(msg)


func _test_asset(id: StringName) -> void:
	var info := VisualLibrary.get_info(id)
	var lods := VisualLibrary.lod_count(id)
	var tris := []
	var ms := 0.0
	for lod in lods:
		var worst := 0
		for v in mini(3, int(info.variants)):
			for biome in [&"meadow", &"tundra"]:
				var t := Time.get_ticks_usec()
				var b1 := VisualLibrary.build(id, v, lod, biome)
				if lod == 0 and v == 0 and biome == &"meadow":
					ms = (Time.get_ticks_usec() - t) / 1000.0
				var b2 := VisualLibrary.build(id, v, lod, biome)
				_check(not b1.is_empty(), "%s v%d lod%d %s: empty geometry" % [id, v, lod, biome])
				_check(b1.fingerprint() == b2.fingerprint(), "%s v%d lod%d: non-deterministic" % [id, v, lod])
				worst = maxi(worst, b1.triangle_count())
				if v == 0 and biome == &"meadow":
					var mesh := b1.commit(VLMaterials.materials_for(VLPalette.preset(biome)))
					_check(mesh.get_surface_count() > 0, "%s lod%d: no surfaces" % [id, lod])
					for si in mesh.get_surface_count():
						_check(mesh.surface_get_material(si) != null, "%s lod%d surface %s: no material" % [id, lod, mesh.surface_get_name(si)])
					var aabb := mesh.get_aabb()
					_check(not (is_nan(aabb.size.x) or is_nan(aabb.size.y) or is_nan(aabb.size.z)), "%s lod%d: NaN AABB" % [id, lod])
					var h: float = info.height
					if h > 0.05:
						_check(aabb.end.y <= h * 3.0 + 0.5, "%s lod%d: too tall (%.2f > 3x %.2f)" % [id, lod, aabb.end.y, h])
		tris.append(worst)
	if int(info.variants) > 1:
		var a := VisualLibrary.build(id, 0, 0).fingerprint()
		var c := VisualLibrary.build(id, 1, 0).fingerprint()
		_check(a != c or info.category == "surface", "%s: variants 0 and 1 are identical" % id)
	for i in range(1, tris.size()):
		_check(tris[i] <= tris[i - 1], "%s: LOD%d has more triangles (%d) than LOD%d (%d)" % [id, i, tris[i], i - 1, tris[i - 1]])
	var budget: int = BUDGET.get(info.category, 1500)
	_check(tris[0] <= budget, "%s: LOD0 %d tris over %s budget %d" % [id, tris[0], info.category, budget])
	var cols := []
	for i in 3:
		cols.append(str(tris[i]) if i < tris.size() else "-")
	print("%-22s %-9s %7s %7s %7s  %.1f" % [id, info.category, cols[0], cols[1], cols[2], ms])


func _test_palettes() -> void:
	for p in VLPalette.list_presets():
		var pal := VLPalette.preset(StringName(p))
		_check(pal.biome_id == StringName(p), "palette %s: wrong id" % p)
		for k in VLPalette.BASE:
			var c := pal.c(k)
			_check(c != Color.MAGENTA, "palette %s: key %s missing" % [p, k])


func _test_create_nodes() -> void:
	var root := Node3D.new()
	get_root().add_child(root)
	for id in [&"tree_oak", &"campfire", &"chest_wood", &"wall_wood_door", &"lantern_post", &"fence_gate"]:
		var n := VisualLibrary.create(id, 1, &"meadow")
		root.add_child(n)
		_check(n.get_child_count() > 0, "create(%s): no children" % id)
		var lod0 := n.get_node_or_null("LOD0") as MeshInstance3D
		_check(lod0 != null or VLQuality.get_setting("max_lod") > 0, "create(%s): missing LOD0" % id)
	_check(root.get_node("chest_wood/lid") != null, "chest: missing lid part")
	_check(root.get_node("wall_wood_door/door") != null, "wall_wood_door: missing door part")
	_check(root.get_node("campfire/Fire") != null, "campfire: missing Fire attachment")
	_check(root.get_node("lantern_post/Light") != null, "lantern_post: missing Light attachment")
	_check(root.get_node("fence_gate/gate") != null, "fence_gate: missing gate part")
	# cache behaviour
	var m1 := VisualLibrary.get_mesh(&"rock_boulder", 2, 0, &"forest")
	var m2 := VisualLibrary.get_mesh(&"rock_boulder", 2, 0, &"forest")
	_check(m1 == m2, "mesh cache: same key returned different meshes")
	var cs := VisualLibrary.make_collision_shape(&"tree_oak")
	_check(cs != null and cs.shape is CylinderShape3D, "collision hint for tree_oak")
	if cs:
		cs.free()
	_check(VisualLibrary.make_collision_shape(&"grass_tuft") == null, "grass must not have collision")
	root.queue_free()


func _test_materials() -> void:
	VLMaterials.set_wind(Vector3(1, 0, 1), 2.0)
	VLMaterials.set_wetness(0.5)
	VLMaterials.set_snow(0.3)
	var m := VLMaterials.get_material(&"foliage", VLPalette.preset(&"meadow")) as ShaderMaterial
	_check(is_equal_approx(float(m.get_shader_parameter(&"wind_strength")), 0.24), "wind not applied to foliage")
	var p := VLMaterials.get_material(&"prop", VLPalette.preset(&"meadow")) as ShaderMaterial
	_check(is_equal_approx(float(p.get_shader_parameter(&"wetness")), 0.5), "wetness not applied to props")
	VLMaterials.set_wind(Vector3(1, 0, 0.3), 1.0)
	VLMaterials.set_wetness(0.0)
	VLMaterials.set_snow(0.0)
	for k in [&"prop", &"metal", &"glass", &"foliage", &"leaf", &"grass", &"glow", &"fire", &"water", &"terrain"]:
		var mat := VLMaterials.get_material(k) as ShaderMaterial
		_check(mat != null and mat.shader != null, "material %s has no shader" % k)
	_check(VLMaterials.noise_texture().get_width() == 256, "noise texture size")
