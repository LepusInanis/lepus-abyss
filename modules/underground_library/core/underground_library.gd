class_name UndergroundLibrary
extends RefCounted
## Public entry point of the Lepus: Abyss underground library (TASK-ART-004): caves, crystals,
## fungal forests, lakes, lava, ice, ancient ruins, mines and the Abyss.
##
##   var col := UndergroundLibrary.create(&"crystal_cluster", 2, &"crystal")   # Node3D with LODs
##   var mesh := UndergroundLibrary.get_mesh(&"stalagmite", 1, 0, &"ice")      # shared ArrayMesh
##   var env := ULAtmosphere.environment(&"lava")                              # biome atmosphere
##
## Every asset can be built in every biome palette (a stalagmite is limestone in "stone", ice in
## "ice", basalt in "lava"); `default_biome` is the one it was designed for.

const VERSION := "0.1.0"

## Anchor = where the origin sits: floor (ground contact at y = 0; liquids sit on flat ground too),
## ceiling (attach point at y = 0, hangs down), surface (attach point on a wall, grows along +Z),
## float (hovering; origin on the floor below).
const ANCHORS := [&"floor", &"ceiling", &"surface", &"float"]

## Added to LOD distances; set it to the camera-to-focus distance of an orthographic camera.
static var lod_camera_offset := 0.0

static var _reg_data := {}
static var _order: Array[StringName] = []
static var _meshes := {}
static var _extras := {}
static var _hits := 0
static var _misses := 0


static func _ensure() -> void:
	if not _reg_data.is_empty():
		return
	var r := UndergroundLibrary._reg
	ULGenRocks.register(r)
	ULGenCrystals.register(r)
	ULGenFungi.register(r)
	ULGenLiquids.register(r)
	ULGenRuins.register(r)
	ULGenMine.register(r)
	ULGenAbyss.register(r)


## gen(b: ULMeshBuilder, pal: ULPalette, lod: int, variant: int, opts: Dictionary)
## lods: end distances of LOD0, LOD1 ... (the last LOD ends at the quality draw distance);
## [] = a single LOD.
static func _reg(id: StringName, category: String, gen: Callable, variants: int, lods: Array, anchor: StringName, biome: StringName, height: float) -> void:
	_reg_data[id] = {"category": category, "gen": gen, "variants": variants, "lods": lods, "anchor": anchor, "biome": biome, "height": height}
	_order.append(id)


# ------------------------------------------------------------------ catalogue

static func list_assets(category := "") -> PackedStringArray:
	_ensure()
	var out := PackedStringArray()
	for id in _order:
		if category == "" or _reg_data[id].category == category:
			out.append(String(id))
	return out


static func list_categories() -> PackedStringArray:
	_ensure()
	var out := PackedStringArray()
	for id in _order:
		if not out.has(_reg_data[id].category):
			out.append(_reg_data[id].category)
	return out


static func list_biomes() -> Array[StringName]:
	return ULPalette.BIOMES


static func has_asset(id: StringName) -> bool:
	_ensure()
	return _reg_data.has(id)


## {category, variants, lod_count, anchor, default_biome, height}
static func get_info(id: StringName) -> Dictionary:
	_ensure()
	if not _reg_data.has(id):
		return {}
	var d: Dictionary = _reg_data[id]
	return {"category": d.category, "variants": d.variants, "lod_count": (d.lods as Array).size() + 1, "anchor": d.anchor, "default_biome": d.biome, "height": d.height}


static func lod_count(id: StringName) -> int:
	_ensure()
	return (_reg_data[id].lods as Array).size() + 1


static func seed_for(id: StringName, variant: int, biome: StringName, extra := 0) -> int:
	return hash(["ul", id, variant, biome, extra])


## Stable variant pick for a world cell (deterministic placement helper for the game).
static func pick_variant(id: StringName, world_seed: int, cell: Vector2i) -> int:
	_ensure()
	return absi(hash([world_seed, id, cell.x, cell.y])) % int(_reg_data[id].variants)


# ------------------------------------------------------------------ building

static func build(id: StringName, variant := 0, lod := 0, biome: StringName = &"", opts: Dictionary = {}) -> ULMeshBuilder:
	_ensure()
	if not _reg_data.has(id):
		push_error("UndergroundLibrary: unknown asset %s" % id)
		return null
	var d: Dictionary = _reg_data[id]
	if biome == &"":
		biome = d.biome
	var b := ULMeshBuilder.new(seed_for(id, variant, biome, opts.get("seed", 0)))
	# LOD must not change the shape: same seed, only fewer segments
	(d.gen as Callable).call(b, ULPalette.preset(biome), clampi(lod, 0, 2), variant % int(d.variants), opts)
	return b


static func _key(id: StringName, variant: int, lod: int, biome: StringName, opts: Dictionary) -> String:
	return "%s|%d|%d|%s|%s" % [id, variant, lod, biome, str(opts) if not opts.is_empty() else ""]


## Cached shared mesh (one surface per material used).
static func get_mesh(id: StringName, variant := 0, lod := 0, biome: StringName = &"", opts: Dictionary = {}) -> ArrayMesh:
	_ensure()
	if biome == &"":
		biome = _reg_data[id].biome
	var key := _key(id, variant, lod, biome, opts)
	if _meshes.has(key):
		_hits += 1
		return _meshes[key]
	_misses += 1
	var b := build(id, variant, lod, biome, opts)
	var m := b.commit()
	m.resource_name = key
	_meshes[key] = m
	if lod == 0:
		_extras[key] = {"lights": b.lights, "emitters": b.emitters, "aabb": b.aabb()}
	return m


## Lights and particle hints of an asset (from its LOD0 build).
static func get_extras(id: StringName, variant := 0, biome: StringName = &"", opts: Dictionary = {}) -> Dictionary:
	_ensure()
	if biome == &"":
		biome = _reg_data[id].biome
	var key := _key(id, variant, 0, biome, opts)
	if not _extras.has(key):
		get_mesh(id, variant, 0, biome, opts)
	return _extras[key]


## A ready node: LOD0..n MeshInstance3D children with visibility ranges (scaled by the quality tier),
## plus budgeted OmniLights and particles when the asset has them. The caller owns the transform.
## opts: any generator option, plus "lights": false / "particles": false / "single_lod": true.
static func create(id: StringName, variant := 0, biome: StringName = &"", opts: Dictionary = {}) -> Node3D:
	_ensure()
	if not _reg_data.has(id):
		push_error("UndergroundLibrary: unknown asset %s" % id)
		return null
	var d: Dictionary = _reg_data[id]
	if biome == &"":
		biome = d.biome
	var gopts := opts.duplicate()
	for k in ["lights", "particles", "single_lod", "seed_offset"]:
		gopts.erase(k)
	var root := Node3D.new()
	root.name = String(id)
	root.set_meta(&"ul_id", id)
	var lods: Array = d.lods
	var n := 1 if opts.get("single_lod", false) else lods.size() + 1
	var lscale: float = ULQuality.get_setting("lod_scale")
	var begin := 0.0
	for i in n:
		var mi := MeshInstance3D.new()
		mi.name = "LOD%d" % i
		mi.mesh = get_mesh(id, variant, i, biome, gopts)
		if n > 1:
			mi.visibility_range_begin = begin
			var end_d: float = (float(lods[i]) * lscale if i < lods.size() else float(ULQuality.get_setting("draw_distance")))
			mi.visibility_range_end = end_d + lod_camera_offset
			begin = end_d + lod_camera_offset
		_shadow(mi, d.category, i)
		root.add_child(mi)
	var ex := get_extras(id, variant, biome, gopts)
	if opts.get("lights", true):
		for l in ex.lights:
			root.add_child(ULLightBudget.make_light(l))
	if opts.get("particles", true):
		for e in ex.emitters:
			var p := ULParticles.make(e.kind, e.extent, ULPalette.preset(biome))
			if p:
				p.position = e.pos
				root.add_child(p)
	return root


static func _shadow(mi: MeshInstance3D, category: String, lod: int) -> void:
	# small decor and liquids never cast shadows; big shapes only from LOD0 / LOD1
	var off := category in ["flora", "water", "lava"] or lod >= 2
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF if off else GeometryInstance3D.SHADOW_CASTING_SETTING_ON


## Builds meshes ahead of time (e.g. behind a loading screen). Returns the number of meshes built.
static func prewarm(ids: PackedStringArray, biome: StringName = &"", variants := -1) -> int:
	_ensure()
	var n := 0
	for sid in ids:
		var id := StringName(sid)
		var vc: int = _reg_data[id].variants if variants < 0 else mini(variants, _reg_data[id].variants)
		for v in vc:
			for lod in lod_count(id):
				get_mesh(id, v, lod, biome)
				n += 1
	return n


static func cache_stats() -> Dictionary:
	return {"meshes": _meshes.size(), "hits": _hits, "misses": _misses, "materials": ULMaterials.count()}


static func clear_cache() -> void:
	_meshes.clear()
	_extras.clear()
