class_name VisualLibrary
extends RefCounted
## Public entry point of the Lepus: Abyss visual library.
##
##   var tree := VisualLibrary.create(&"tree_oak", 3, &"forest")   # Node3D with LODs
##   add_child(tree)
##   var mesh := VisualLibrary.get_mesh(&"rock_boulder", 1, 0, &"tundra")  # cached ArrayMesh
##
## Everything is generated procedurally and deterministically: the same asset id, variant,
## LOD, biome and options always produce identical geometry on every platform.

const VERSION := "0.2.0"
const MODULE_DIR := "res://modules/visual_library/"

const GenTrees := preload("res://modules/visual_library/generators/vl_gen_trees.gd")
const GenPlants := preload("res://modules/visual_library/generators/vl_gen_plants.gd")
const GenRocks := preload("res://modules/visual_library/generators/vl_gen_rocks.gd")
const GenNature := preload("res://modules/visual_library/generators/vl_gen_nature.gd")
const GenBuild := preload("res://modules/visual_library/generators/vl_gen_build.gd")
const GenProps := preload("res://modules/visual_library/generators/vl_gen_props.gd")
const FireFX := preload("res://modules/visual_library/nodes/vl_fire_fx.gd")
const FlickerLight := preload("res://modules/visual_library/nodes/vl_flicker_light.gd")

## Default LOD switch distances (metres, before VLQuality.lod_distance_scale).
const LOD_TREE := [30.0, 70.0, 160.0]
const LOD_PLANT := [18.0, 40.0]
const LOD_SMALL := [14.0, 28.0]
const LOD_PROP := [25.0, 60.0]
const LOD_BUILD := [45.0, 120.0]

## Distance between the game camera and the point it looks at (metres). Visibility ranges are
## measured from the camera position, so an isometric camera hovering 40 m away needs every
## LOD distance shifted by that amount. Set it before creating / scattering assets.
static var lod_camera_offset := 0.0

static var _defs: Dictionary = {}
static var _mesh_cache: Dictionary = {}
static var _cache_hits := 0
static var _cache_misses := 0


static func _ensure_registry() -> void:
	if not _defs.is_empty():
		return
	# ---------------------------------------------------------------- trees
	_reg(&"tree_oak", "tree", GenTrees.tree_oak, 8, LOD_TREE, 1.8, 6.0, {"type": "cylinder", "radius": 0.3, "height": 3.0}, "tree")
	_reg(&"tree_fruit", "tree", GenTrees.tree_fruit, 4, LOD_TREE, 1.3, 4.0, {"type": "cylinder", "radius": 0.22, "height": 2.4}, "tree")
	_reg(&"tree_pine", "tree", GenTrees.tree_pine, 8, LOD_TREE, 1.5, 8.0, {"type": "cylinder", "radius": 0.25, "height": 4.0}, "tree")
	_reg(&"tree_birch", "tree", GenTrees.tree_birch, 6, LOD_TREE, 1.2, 6.5, {"type": "cylinder", "radius": 0.16, "height": 4.0}, "tree")
	_reg(&"tree_palm", "tree", GenTrees.tree_palm, 6, LOD_TREE, 1.0, 6.5, {"type": "cylinder", "radius": 0.2, "height": 4.0}, "tree")
	_reg(&"tree_dead", "tree", GenTrees.tree_dead, 6, LOD_TREE, 1.0, 5.0, {"type": "cylinder", "radius": 0.24, "height": 3.5}, "tree")
	_reg(&"tree_abyss", "tree", GenTrees.tree_abyss, 6, LOD_TREE, 1.8, 6.0, {"type": "cylinder", "radius": 0.28, "height": 3.0}, "tree")
	_reg(&"tree_mushroom", "tree", GenTrees.tree_mushroom, 6, LOD_TREE, 1.6, 4.5, {"type": "cylinder", "radius": 0.3, "height": 3.5}, "tree")
	# ---------------------------------------------------------------- plants
	_reg(&"bush_round", "bush", GenPlants.bush_round, 8, LOD_PLANT, 0.9, 1.2, {"type": "sphere", "radius": 0.6}, "prop")
	_reg(&"bush_berry", "bush", GenPlants.bush_berry, 6, LOD_PLANT, 0.8, 1.0, {"type": "sphere", "radius": 0.55}, "prop")
	_reg(&"bush_flowering", "bush", GenPlants.bush_flowering, 6, LOD_PLANT, 0.8, 1.0, {"type": "sphere", "radius": 0.55}, "prop")
	_reg(&"fern", "plant", GenPlants.fern, 6, LOD_PLANT, 0.6, 0.8, {}, "none")
	_reg(&"grass_tuft", "grass", GenPlants.grass_tuft, 8, LOD_SMALL, 0.25, 0.5, {}, "none")
	_reg(&"grass_tall", "grass", GenPlants.grass_tall, 6, LOD_SMALL, 0.3, 1.0, {}, "none")
	_reg(&"grass_dry", "grass", GenPlants.grass_dry, 6, LOD_SMALL, 0.25, 0.5, {}, "none")
	_reg(&"flower_daisy", "flower", GenPlants.flower_daisy, 6, LOD_SMALL, 0.15, 0.4, {}, "none")
	_reg(&"flower_tulip", "flower", GenPlants.flower_tulip, 6, LOD_SMALL, 0.15, 0.45, {}, "none")
	_reg(&"flower_bell", "flower", GenPlants.flower_bell, 6, LOD_SMALL, 0.15, 0.45, {}, "none")
	_reg(&"flower_lunar", "flower", GenPlants.flower_lunar, 6, LOD_SMALL, 0.15, 0.5, {}, "none")
	_reg(&"flower_patch", "flower", GenPlants.flower_patch, 6, LOD_SMALL, 0.4, 0.35, {}, "none")
	_reg(&"mushroom_red", "mushroom", GenPlants.mushroom_red, 6, LOD_SMALL, 0.2, 0.35, {}, "none")
	_reg(&"mushroom_brown", "mushroom", GenPlants.mushroom_brown, 6, LOD_SMALL, 0.3, 0.3, {}, "none")
	_reg(&"mushroom_glow", "mushroom", GenPlants.mushroom_glow, 6, LOD_SMALL, 0.3, 0.35, {}, "none")
	_reg(&"reeds", "plant", GenPlants.reeds, 6, LOD_PLANT, 0.5, 1.5, {}, "none")
	_reg(&"cactus", "plant", GenPlants.cactus, 6, LOD_PROP, 0.5, 2.5, {"type": "cylinder", "radius": 0.3, "height": 2.0}, "prop")
	_reg(&"lily_pad", "plant", GenPlants.lily_pad, 6, LOD_SMALL, 0.5, 0.1, {}, "none")
	# ---------------------------------------------------------------- rocks & ores
	_reg(&"rock_boulder", "rock", GenRocks.rock_boulder, 8, LOD_PROP, 1.0, 1.4, {"type": "sphere", "radius": 0.9}, "prop")
	_reg(&"rock_small", "rock", GenRocks.rock_small, 8, LOD_SMALL, 0.5, 0.3, {}, "none")
	_reg(&"rock_slab", "rock", GenRocks.rock_slab, 6, LOD_PROP, 1.4, 0.8, {"type": "box", "size": Vector3(2.2, 0.7, 1.6)}, "prop")
	_reg(&"rock_spire", "rock", GenRocks.rock_spire, 6, LOD_TREE, 1.0, 4.0, {"type": "cylinder", "radius": 0.7, "height": 3.5}, "tree")
	for ore in ["copper", "iron", "gold", "silver", "coal", "crystal", "abyssite"]:
		_reg(StringName("ore_" + ore), "ore", GenRocks.ore.bind(ore), 6, LOD_PROP, 0.9, 1.1, {"type": "sphere", "radius": 0.75}, "prop")
	_reg(&"crystal_cluster", "rock", GenRocks.crystal_cluster, 6, LOD_PROP, 0.6, 1.2, {"type": "sphere", "radius": 0.5}, "none")
	# ---------------------------------------------------------------- nature props / surfaces
	_reg(&"log_fallen", "deadwood", GenNature.log_fallen, 6, LOD_PROP, 1.6, 0.6, {"type": "capsule_x", "radius": 0.32, "height": 3.0}, "prop")
	_reg(&"stump", "deadwood", GenNature.stump, 6, LOD_PROP, 0.5, 0.6, {"type": "cylinder", "radius": 0.35, "height": 0.5}, "prop")
	_reg(&"branch_pile", "deadwood", GenNature.branch_pile, 6, LOD_SMALL, 0.6, 0.3, {}, "none")
	_reg(&"driftwood", "deadwood", GenNature.driftwood, 6, LOD_PROP, 1.2, 0.4, {}, "prop")
	_reg(&"seashell", "decor", GenNature.seashell, 6, LOD_SMALL, 0.1, 0.05, {}, "none")
	_reg(&"bones", "decor", GenNature.bones, 4, LOD_SMALL, 0.6, 0.3, {}, "none")
	_reg(&"terrain_patch", "surface", GenNature.terrain_patch, 4, [400.0], 16.0, 2.0, {}, "none")
	_reg(&"water_plane", "surface", GenNature.water_plane, 1, [400.0], 16.0, 0.0, {}, "none")
	# ---------------------------------------------------------------- building
	for mat_name in ["wood", "stone"]:
		_reg(StringName("wall_%s" % mat_name), "building", GenBuild.wall.bind(mat_name, "solid"), 4, LOD_BUILD, 1.0, 2.5, {"type": "box", "size": Vector3(2.0, 2.5, 0.2)}, "prop")
		_reg(StringName("wall_%s_window" % mat_name), "building", GenBuild.wall.bind(mat_name, "window"), 4, LOD_BUILD, 1.0, 2.5, {"type": "box", "size": Vector3(2.0, 2.5, 0.2)}, "prop")
		_reg(StringName("wall_%s_door" % mat_name), "building", GenBuild.wall.bind(mat_name, "door"), 4, LOD_BUILD, 1.0, 2.5, {"type": "wall_door"}, "prop")
		_reg(StringName("floor_%s" % mat_name), "building", GenBuild.floor_tile.bind(mat_name), 4, LOD_BUILD, 1.0, 0.2, {"type": "box", "size": Vector3(2.0, 0.2, 2.0)}, "prop")
	_reg(&"roof_thatch", "building", GenBuild.roof.bind("thatch", "slope"), 4, LOD_BUILD, 1.0, 1.2, {"type": "roof"}, "prop")
	_reg(&"roof_shingle", "building", GenBuild.roof.bind("shingle", "slope"), 4, LOD_BUILD, 1.0, 1.2, {"type": "roof"}, "prop")
	_reg(&"roof_shingle_ridge", "building", GenBuild.roof.bind("shingle", "ridge"), 4, LOD_BUILD, 1.0, 1.2, {"type": "roof"}, "prop")
	_reg(&"roof_thatch_ridge", "building", GenBuild.roof.bind("thatch", "ridge"), 4, LOD_BUILD, 1.0, 1.2, {"type": "roof"}, "prop")
	_reg(&"roof_hip_shingle", "building", GenBuild.roof_hip.bind("shingle"), 4, LOD_BUILD, 1.3, 1.4, {"type": "box", "size": Vector3(2.5, 1.0, 2.5)}, "prop")
	_reg(&"roof_hip_thatch", "building", GenBuild.roof_hip.bind("thatch"), 4, LOD_BUILD, 1.3, 1.4, {"type": "box", "size": Vector3(2.5, 1.0, 2.5)}, "prop")
	_reg(&"roof_gable_wood", "building", GenBuild.gable, 4, LOD_BUILD, 1.0, 1.0, {"type": "box", "size": Vector3(2.0, 1.0, 0.2)}, "prop")
	_reg(&"door_wood", "building", GenBuild.door, 4, LOD_PROP, 0.6, 2.0, {"type": "box", "size": Vector3(1.0, 2.0, 0.1)}, "prop")
	_reg(&"window_wood", "building", GenBuild.window, 4, LOD_PROP, 0.5, 0.9, {}, "prop")
	_reg(&"fence_wood", "building", GenBuild.fence, 6, LOD_PROP, 1.0, 1.0, {"type": "box", "size": Vector3(2.0, 1.0, 0.15)}, "prop")
	_reg(&"fence_post", "building", GenBuild.fence_post, 4, LOD_PROP, 0.15, 1.1, {"type": "box", "size": Vector3(0.2, 1.1, 0.2)}, "prop")
	_reg(&"fence_gate", "building", GenBuild.fence_gate, 4, LOD_PROP, 1.0, 1.0, {"type": "box", "size": Vector3(2.0, 1.0, 0.15)}, "prop")
	_reg(&"stairs_wood", "building", GenBuild.stairs, 4, LOD_BUILD, 1.0, 1.25, {"type": "stairs"}, "prop")
	_reg(&"pillar_wood", "building", GenBuild.pillar.bind("wood"), 4, LOD_BUILD, 0.2, 2.5, {"type": "box", "size": Vector3(0.3, 2.5, 0.3)}, "prop")
	_reg(&"pillar_stone", "building", GenBuild.pillar.bind("stone"), 4, LOD_BUILD, 0.25, 2.5, {"type": "box", "size": Vector3(0.45, 2.5, 0.45)}, "prop")
	# ---------------------------------------------------------------- props
	_reg(&"campfire", "prop", GenProps.campfire, 4, LOD_PROP, 0.8, 0.6, {"type": "cylinder", "radius": 0.7, "height": 0.3}, "prop")
	_reg(&"torch", "prop", GenProps.torch, 1, LOD_PROP, 0.1, 1.6, {"type": "cylinder", "radius": 0.06, "height": 1.5}, "none")
	_reg(&"lantern_post", "prop", GenProps.lantern_post, 4, LOD_PROP, 0.2, 2.2, {"type": "cylinder", "radius": 0.1, "height": 2.2}, "prop")
	_reg(&"lantern_hanging", "prop", GenProps.lantern_hanging, 1, LOD_PROP, 0.15, 0.5, {}, "none")
	_reg(&"chest_wood", "prop", GenProps.chest, 4, LOD_PROP, 0.5, 0.7, {"type": "box", "size": Vector3(0.9, 0.6, 0.6)}, "prop")
	_reg(&"workbench", "prop", GenProps.workbench, 4, LOD_PROP, 1.0, 1.1, {"type": "box", "size": Vector3(1.8, 0.95, 0.8)}, "prop")
	_reg(&"shelter_lean_to", "prop", GenProps.shelter, 4, LOD_BUILD, 1.6, 2.0, {"type": "shelter"}, "prop")
	_reg(&"crate", "prop", GenProps.crate, 4, LOD_PROP, 0.4, 0.7, {"type": "box", "size": Vector3(0.7, 0.7, 0.7)}, "prop")
	_reg(&"barrel", "prop", GenProps.barrel, 4, LOD_PROP, 0.35, 0.9, {"type": "cylinder", "radius": 0.35, "height": 0.9}, "prop")
	_reg(&"bedroll", "prop", GenProps.bedroll, 4, LOD_PROP, 0.5, 0.2, {}, "none")
	_reg(&"banner_lepus", "prop", GenProps.banner, 1, LOD_PROP, 0.3, 2.6, {"type": "cylinder", "radius": 0.06, "height": 2.6}, "prop")


static func _reg(id: StringName, category: String, gen: Callable, variants: int, lods: Array, radius: float, height: float, collision: Dictionary, shadow: String) -> void:
	_defs[id] = {
		"id": id, "category": category, "gen": gen, "variants": variants,
		"lod_distances": lods, "radius": radius, "height": height,
		"collision": collision, "shadow": shadow,
	}


# ------------------------------------------------------------------------- queries

static func list_assets(category := "") -> PackedStringArray:
	_ensure_registry()
	var out := PackedStringArray()
	for id in _defs:
		if category == "" or _defs[id].category == category:
			out.append(String(id))
	return out


static func list_categories() -> PackedStringArray:
	_ensure_registry()
	var out := PackedStringArray()
	for id in _defs:
		if not out.has(_defs[id].category):
			out.append(_defs[id].category)
	return out


static func has_asset(id: StringName) -> bool:
	_ensure_registry()
	return _defs.has(id)


## Metadata: category, variants, lod_distances, radius (footprint), height, collision hint, shadow class.
static func get_info(id: StringName) -> Dictionary:
	_ensure_registry()
	if not _defs.has(id):
		push_error("VisualLibrary: unknown asset '%s'" % id)
		return {}
	var d: Dictionary = _defs[id].duplicate()
	d.erase("gen")
	return d


static func lod_count(id: StringName) -> int:
	_ensure_registry()
	return (_defs[id].lod_distances as Array).size() if _defs.has(id) else 0


## Deterministic seed for (asset, variant, extra seed). Stable across platforms and runs.
static func seed_for(id: StringName, variant: int, extra_seed := 0) -> int:
	var h := 2166136261
	var bytes := String(id).to_utf8_buffer()
	for byte in bytes:
		h = ((h ^ byte) * 16777619) & 0xffffffff
	h = ((h ^ (variant & 0xffff)) * 16777619) & 0xffffffff
	h = ((h ^ (extra_seed & 0xffffffff)) * 16777619) & 0xffffffff
	return h


## Deterministic variant choice for world placement (e.g. hash of world seed + cell coords).
static func pick_variant(id: StringName, world_seed: int, cell: Vector2i) -> int:
	_ensure_registry()
	var n: int = _defs[id].variants if _defs.has(id) else 1
	var h := seed_for(id, cell.x * 73856093 ^ cell.y * 19349663, world_seed)
	return h % n


# ------------------------------------------------------------------------- building

static func palette_of(biome: Variant) -> VLPalette:
	if biome is VLPalette:
		return biome
	return VLPalette.preset(StringName(str(biome)))


## Runs the generator and returns the raw builder (uncached; used by tests and tools).
static func build(id: StringName, variant := 0, lod := 0, biome: Variant = &"meadow", opts: Dictionary = {}) -> VLMeshBuilder:
	_ensure_registry()
	var b := VLMeshBuilder.new()
	if not _defs.has(id):
		push_error("VisualLibrary: unknown asset '%s'" % id)
		return b
	var def: Dictionary = _defs[id]
	lod = clampi(lod, 0, (def.lod_distances as Array).size() - 1)
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_for(id, variant, int(opts.get("seed", 0)))
	(def.gen as Callable).call(b, rng, palette_of(biome), lod, opts)
	if def.category == "building" or def.category == "prop":
		b.scale_cover(0.5)  # snow only, no moss on man-made objects
	elif def.category == "ore":
		b.scale_cover(0.5)  # keep nuggets readable: snow yes, moss no
	return b


## Cached mesh for (id, variant, lod, biome, opts). Materials are already assigned per surface.
static func get_mesh(id: StringName, variant := 0, lod := 0, biome: Variant = &"meadow", opts: Dictionary = {}) -> ArrayMesh:
	var pal := palette_of(biome)
	var key := "%s|%d|%d|%s|%s" % [id, variant, lod, pal.biome_id, str(opts) if not opts.is_empty() else ""]
	if _mesh_cache.has(key):
		_cache_hits += 1
		return _mesh_cache[key]
	_cache_misses += 1
	var b := build(id, variant, lod, pal, opts)
	var mesh := b.commit(VLMaterials.materials_for(pal))
	mesh.resource_name = key
	_mesh_cache[key] = mesh
	if not b.parts.is_empty() or not b.attachments.is_empty():
		_mesh_cache[key + "|extra"] = {"parts": _commit_parts(b, pal), "attachments": b.attachments}
	return mesh


static func _commit_parts(b: VLMeshBuilder, pal: VLPalette) -> Dictionary:
	var out := {}
	for pname in b.parts:
		var p: Dictionary = b.parts[pname]
		out[pname] = {"mesh": (p.builder as VLMeshBuilder).commit(VLMaterials.materials_for(pal)), "pivot": p.pivot}
	return out


## Animated parts and FX attachments of a mesh created with get_mesh (may be empty).
static func get_extras(id: StringName, variant := 0, lod := 0, biome: Variant = &"meadow", opts: Dictionary = {}) -> Dictionary:
	get_mesh(id, variant, lod, biome, opts)
	var key := "%s|%d|%d|%s|%s|extra" % [id, variant, lod, palette_of(biome).biome_id, str(opts) if not opts.is_empty() else ""]
	return _mesh_cache.get(key, {})


## Instantiates a ready-to-use Node3D: one MeshInstance3D per LOD (visibility ranges),
## animated parts as child pivots (e.g. "lid", "leaf") and FX (fire, lights).
## opts: any generator options plus
##   "lods": false        -> only LOD0, no visibility ranges
##   "fx": false          -> skip fire / light attachments
static func create(id: StringName, variant := 0, biome: Variant = &"meadow", opts: Dictionary = {}) -> Node3D:
	_ensure_registry()
	var root := Node3D.new()
	root.name = String(id)
	if not _defs.has(id):
		push_error("VisualLibrary: unknown asset '%s'" % id)
		return root
	var def: Dictionary = _defs[id]
	var gen_opts := opts.duplicate()
	var use_lods: bool = gen_opts.get("lods", true)
	var use_fx: bool = gen_opts.get("fx", true)
	gen_opts.erase("lods")
	gen_opts.erase("fx")
	root.set_meta(&"vl_asset", id)
	root.set_meta(&"vl_variant", variant)
	var dists: Array = def.lod_distances
	var scale: float = VLQuality.get_setting("lod_distance_scale")
	var min_lod := mini(int(VLQuality.get_setting("max_lod")), dists.size() - 1) if use_lods else 0
	var count := dists.size() if use_lods else 1
	for lod in range(min_lod, count):
		var mi := MeshInstance3D.new()
		mi.name = "LOD%d" % lod
		mi.mesh = get_mesh(id, variant, lod, biome, gen_opts)
		mi.cast_shadow = shadow_mode_for(def.shadow, lod)
		if use_lods:
			mi.visibility_range_begin = 0.0 if lod == min_lod else float(dists[lod - 1]) * scale + lod_camera_offset
			mi.visibility_range_end = float(dists[lod]) * scale + lod_camera_offset
			mi.visibility_range_begin_margin = 2.0
			mi.visibility_range_end_margin = 2.0
		root.add_child(mi)
	var extras := get_extras(id, variant, 0, biome, gen_opts)
	if extras.has("parts"):
		for pname in extras.parts:
			var p: Dictionary = extras.parts[pname]
			var pivot := Node3D.new()
			pivot.name = String(pname)
			pivot.transform = p.pivot
			var pm := MeshInstance3D.new()
			pm.name = "Mesh"
			pm.mesh = p.mesh
			pm.cast_shadow = shadow_mode_for(def.shadow, 0)
			if use_lods:
				pm.visibility_range_end = float(dists[mini(1, dists.size() - 1)]) * scale + lod_camera_offset
			pivot.add_child(pm)
			root.add_child(pivot)
	if use_fx and extras.has("attachments"):
		for a in extras.attachments:
			_spawn_attachment(root, a, palette_of(biome))
	return root


static func shadow_mode_for(shadow_class: String, lod: int) -> GeometryInstance3D.ShadowCastingSetting:
	match shadow_class:
		"tree":
			return GeometryInstance3D.SHADOW_CASTING_SETTING_ON if VLQuality.get_setting("tree_shadows") else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		"prop":
			return GeometryInstance3D.SHADOW_CASTING_SETTING_ON if VLQuality.get_setting("prop_shadows") and lod == 0 else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		_:
			return GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


static func _spawn_attachment(root: Node3D, a: Dictionary, pal: VLPalette) -> void:
	match a.kind:
		&"fire":
			var fx: Node3D = FireFX.new()
			fx.name = String(a.name)
			fx.transform = a.transform
			fx.size = float(a.data.get("size", 1.0))
			fx.abyss = bool(a.data.get("abyss", pal.biome_id == &"abyss"))
			fx.light_energy = float(a.data.get("light", 1.0))
			root.add_child(fx)
		&"light":
			var l: OmniLight3D = FlickerLight.new()
			l.name = String(a.name)
			l.transform = a.transform
			l.light_color = a.data.get("color", Color(1.0, 0.75, 0.45))
			l.base_energy = float(a.data.get("energy", 1.0))
			l.omni_range = float(a.data.get("range", 5.0))
			l.flicker = float(a.data.get("flicker", 0.15))
			root.add_child(l)
		_:
			var m := Marker3D.new()
			m.name = String(a.name)
			m.transform = a.transform
			root.add_child(m)


## Generates (and caches) meshes ahead of time, e.g. behind a loading screen.
## Returns the number of meshes built.
static func prewarm(ids: PackedStringArray, biome: Variant = &"meadow", variants := -1, lods := -1) -> int:
	_ensure_registry()
	var n := 0
	for sid in ids:
		var id := StringName(sid)
		if not _defs.has(id):
			continue
		var vc: int = _defs[id].variants if variants < 0 else mini(variants, _defs[id].variants)
		var lc: int = (_defs[id].lod_distances as Array).size() if lods < 0 else lods
		for v in vc:
			for l in lc:
				get_mesh(id, v, l, biome)
				n += 1
	return n


static func clear_cache() -> void:
	_mesh_cache.clear()


static func cache_stats() -> Dictionary:
	return {"meshes": _mesh_cache.size(), "hits": _cache_hits, "misses": _cache_misses}


## Collision shape suggestion built from the asset metadata (the game decides whether to use it).
## Returns null for assets without a collision hint (grass, flowers...).
static func make_collision_shape(id: StringName) -> CollisionShape3D:
	_ensure_registry()
	if not _defs.has(id):
		return null
	var c: Dictionary = _defs[id].collision
	if c.is_empty():
		return null
	var cs := CollisionShape3D.new()
	cs.name = "Collision"
	match c.type:
		"cylinder":
			var s := CylinderShape3D.new()
			s.radius = c.radius
			s.height = c.height
			cs.shape = s
			cs.position.y = c.height * 0.5
		"sphere":
			var s := SphereShape3D.new()
			s.radius = c.radius
			cs.shape = s
			cs.position.y = c.radius * 0.6
		"capsule_x":
			var s := CapsuleShape3D.new()
			s.radius = c.radius
			s.height = c.height
			cs.shape = s
			cs.rotation_degrees.z = 90.0
			cs.position.y = c.radius
		"box":
			var s := BoxShape3D.new()
			s.size = c.size
			cs.shape = s
			cs.position.y = (c.size as Vector3).y * 0.5
		_:
			# composite pieces (door walls, roofs, stairs): fall back to a trimesh of LOD0
			var shape := get_mesh(id, 0, 0).create_trimesh_shape()
			cs.shape = shape
	return cs
