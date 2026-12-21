class_name OceanLibrary
extends RefCounted
## Public entry point of the Lepus: Abyss ocean library (TASK-ART-005): ocean, islands, reefs,
## sea life, wrecks, boats, ships and harbours.
##
##   var palm := OceanLibrary.create(&"palm", 2, &"tropical")          # Node3D with LODs
##   var mesh := OceanLibrary.get_mesh(&"coral_branch", 1, 0, &"coral")  # shared ArrayMesh
##   var sea := OLOcean.new(); sea.sea = &"tropical"; add_child(sea)     # animated ocean
##
## Every asset can be built in every sea palette (tropical, temperate, arctic, volcanic, coral,
## abyss); `default_sea` is the one it was designed for.

const VERSION := "0.1.0"

## Anchor = where the origin sits:
##   ground    contact at y = 0 (on land or on the seabed);
##   waterline origin on the water surface (boats float there, piles reach down below it);
##   swim      origin at the body centre (fish, jellyfish, turtles; place them anywhere in water).
const ANCHORS := [&"ground", &"waterline", &"swim"]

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
	var r := OceanLibrary._reg
	OLGenIsland.register(r)
	OLGenFlora.register(r)
	OLGenReef.register(r)
	OLGenCreatures.register(r)
	OLGenWrecks.register(r)
	OLGenBoats.register(r)
	OLGenHarbor.register(r)


## gen(b: OLMeshBuilder, pal: OLPalette, lod: int, variant: int, opts: Dictionary)
## lods: end distances of LOD0, LOD1 ... (the last LOD ends at the quality draw distance);
## [] = a single LOD.
static func _reg(id: StringName, category: String, gen: Callable, variants: int, lods: Array, anchor: StringName, sea: StringName, height: float) -> void:
	_reg_data[id] = {"category": category, "gen": gen, "variants": variants, "lods": lods, "anchor": anchor, "sea": sea, "height": height}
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


static func list_seas() -> Array[StringName]:
	return OLPalette.SEAS


static func has_asset(id: StringName) -> bool:
	_ensure()
	return _reg_data.has(id)


## {category, variants, lod_count, anchor, default_sea, height}
static func get_info(id: StringName) -> Dictionary:
	_ensure()
	if not _reg_data.has(id):
		return {}
	var d: Dictionary = _reg_data[id]
	return {"category": d.category, "variants": d.variants, "lod_count": (d.lods as Array).size() + 1, "anchor": d.anchor, "default_sea": d.sea, "height": d.height}


static func lod_count(id: StringName) -> int:
	_ensure()
	return (_reg_data[id].lods as Array).size() + 1


static func seed_for(id: StringName, variant: int, sea: StringName, extra := 0) -> int:
	return hash(["ol", id, variant, sea, extra])


## Stable variant pick for a world cell (deterministic placement helper for the game).
static func pick_variant(id: StringName, world_seed: int, cell: Vector2i) -> int:
	_ensure()
	return absi(hash([world_seed, id, cell.x, cell.y])) % int(_reg_data[id].variants)


# ------------------------------------------------------------------ building

static func build(id: StringName, variant := 0, lod := 0, sea: StringName = &"", opts: Dictionary = {}) -> OLMeshBuilder:
	_ensure()
	if not _reg_data.has(id):
		push_error("OceanLibrary: unknown asset %s" % id)
		return null
	var d: Dictionary = _reg_data[id]
	if sea == &"":
		sea = d.sea
	var b := OLMeshBuilder.new(seed_for(id, variant, sea, opts.get("seed", 0)))
	# LOD must not change the shape: same seed, only fewer segments
	(d.gen as Callable).call(b, OLPalette.preset(sea), clampi(lod, 0, 2), variant % int(d.variants), opts)
	return b


static func _key(id: StringName, variant: int, lod: int, sea: StringName, opts: Dictionary) -> String:
	return "%s|%d|%d|%s|%s" % [id, variant, lod, sea, str(opts) if not opts.is_empty() else ""]


## Cached shared mesh (one surface per material used).
static func get_mesh(id: StringName, variant := 0, lod := 0, sea: StringName = &"", opts: Dictionary = {}) -> ArrayMesh:
	_ensure()
	if sea == &"":
		sea = _reg_data[id].sea
	var key := _key(id, variant, lod, sea, opts)
	if _meshes.has(key):
		_hits += 1
		return _meshes[key]
	_misses += 1
	var b := build(id, variant, lod, sea, opts)
	var m := b.commit()
	m.resource_name = key
	_meshes[key] = m
	if lod == 0:
		_extras[key] = {"lights": b.lights, "emitters": b.emitters, "aabb": b.aabb()}
	return m


## Lights and particle hints of an asset (from its LOD0 build).
static func get_extras(id: StringName, variant := 0, sea: StringName = &"", opts: Dictionary = {}) -> Dictionary:
	_ensure()
	if sea == &"":
		sea = _reg_data[id].sea
	var key := _key(id, variant, 0, sea, opts)
	if not _extras.has(key):
		get_mesh(id, variant, 0, sea, opts)
	return _extras[key]


## A ready node: LOD0..n MeshInstance3D children with visibility ranges (scaled by the quality tier),
## plus budgeted OmniLights and particles when the asset has them. The caller owns the transform.
## opts: any generator option, plus "lights": false / "particles": false / "single_lod": true.
static func create(id: StringName, variant := 0, sea: StringName = &"", opts: Dictionary = {}) -> Node3D:
	_ensure()
	if not _reg_data.has(id):
		push_error("OceanLibrary: unknown asset %s" % id)
		return null
	var d: Dictionary = _reg_data[id]
	if sea == &"":
		sea = d.sea
	var gopts := opts.duplicate()
	for k in ["lights", "particles", "single_lod", "seed_offset"]:
		gopts.erase(k)
	var root := Node3D.new()
	root.name = String(id)
	root.set_meta(&"ol_id", id)
	var lods: Array = d.lods
	var n := 1 if opts.get("single_lod", false) else lods.size() + 1
	var lscale: float = OLQuality.get_setting("lod_scale")
	var begin := 0.0
	for i in n:
		var mi := MeshInstance3D.new()
		mi.name = "LOD%d" % i
		mi.mesh = get_mesh(id, variant, i, sea, gopts)
		if n > 1:
			mi.visibility_range_begin = begin
			# the last LOD reaches the quality draw distance, but big landmarks (lighthouse, ship)
			# whose LOD1 already ends beyond it stay visible a while longer
			var end_d: float = (float(lods[i]) * lscale if i < lods.size() else maxf(float(OLQuality.get_setting("draw_distance")), float(lods[i - 1]) * lscale * 1.5))
			mi.visibility_range_end = end_d + lod_camera_offset
			begin = end_d + lod_camera_offset
		_shadow(mi, d.category, i)
		root.add_child(mi)
	var ex := get_extras(id, variant, sea, gopts)
	if opts.get("lights", true):
		for l in ex.lights:
			root.add_child(OLLightBudget.make_light(l))
	if opts.get("particles", true):
		for e in ex.emitters:
			var p := OLParticles.make(e.kind, e.extent, OLPalette.preset(sea))
			if p:
				p.position = e.pos
				root.add_child(p)
	return root


static func _shadow(mi: MeshInstance3D, category: String, lod: int) -> void:
	# small decor and liquids never cast shadows; big shapes only from LOD0 / LOD1
	var off := category in ["flora", "creature", "shell", "fx"] or lod >= 2
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF if off else GeometryInstance3D.SHADOW_CASTING_SETTING_ON


## Builds meshes ahead of time (e.g. behind a loading screen). Returns the number of meshes built.
static func prewarm(ids: PackedStringArray, sea: StringName = &"", variants := -1) -> int:
	_ensure()
	var n := 0
	for sid in ids:
		var id := StringName(sid)
		var vc: int = _reg_data[id].variants if variants < 0 else mini(variants, _reg_data[id].variants)
		for v in vc:
			for lod in lod_count(id):
				get_mesh(id, v, lod, sea)
				n += 1
	return n


static func cache_stats() -> Dictionary:
	return {"meshes": _meshes.size(), "hits": _hits, "misses": _misses, "materials": OLMaterials.count()}


static func clear_cache() -> void:
	_meshes.clear()
	_extras.clear()
