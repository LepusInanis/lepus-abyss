class_name VLFieldProvider
extends RefCounted
## Adapter between the visual library and the game's visual-provider contract
## (game branch, docs/ARCHITECTURE.md):
##
##     create_visual(kind: String, style: float) -> Node3D
##
##   * every call returns a NEW Node3D without a parent (meshes and materials are shared, read-only);
##   * 1 unit = 1 m, Y up, ground contact at (0, 0, 0), front faces +Z;
##   * style in [0, 1] picks the variant (8 buckets, like the built-in FieldKit);
##   * no collisions, no global settings changes, no per-frame scripts on static objects
##     (only "camp" / "fire" carry the animated fire node);
##   * returns null for kinds the library does not draw (e.g. "traveler"), so the game falls back
##     to its own FieldKit.
##
## Usage on the game side (one line, before the world is built):
##     expedition.provider = preload("res://modules/visual_library/integration/vl_field_provider.gd").new()

## Contract sizes "before scaling" (game docs/ARCHITECTURE.md).
const TREE_HEIGHT := 3.8
const STONE_DIAMETER := 1.2
const CAMP_DIAMETER := 2.0
## Game building grid: wall posts reach ~2.05 m, roofs start at ~1.93 m, floors are thin tiles.
const WALL_HEIGHT := 2.05
const ROOF_EAVE_Y := 2.0
const FLOOR_TOP := {"base": 0.05, "floor": 0.08}
## Largest footprint (x, z) a piece may use; bigger library models are scaled down uniformly.
const FOOTPRINT := {"bench": Vector2(1.3, 0.85), "chest": Vector2(0.95, 0.7), "fire": Vector2(1.0, 1.0), "crystal": Vector2(0.7, 0.7)}

const KINDS := ["tree", "stone", "camp", "wall", "door", "door_open", "window", "fence", "base", "floor", "roof", "chest", "bench", "fire", "crystal"]

## Biome palette used for every model (see VLPalette.list_presets()).
var biome: StringName = &"meadow"
## Tree species cycled by style bucket.
var tree_species: Array[StringName] = [&"tree_oak", &"tree_pine", &"tree_birch", &"tree_fruit"]
## "wood" or "stone" walls, "shingle" or "thatch" roofs.
var wall_material := "wood"
var roof_material := "shingle"
## false = only the finest LOD, no visibility ranges (useful for close perspective cameras).
var use_lods := true



static func supports(kind: String) -> bool:
	return kind in KINDS


func create_visual(kind: String, style: float) -> Node3D:
	var bucket := mini(int(clampf(style, 0.0, 1.0) * 8.0), 7)
	match kind:
		"tree":
			var id := tree_species[bucket % tree_species.size()]
			return _wrap(kind, _asset(id, bucket), TREE_HEIGHT / maxf(_aabb(id, bucket).end.y, 0.01))
		"stone":
			var a := _aabb(&"rock_boulder", bucket)
			return _wrap(kind, _asset(&"rock_boulder", bucket), STONE_DIAMETER / maxf(maxf(a.size.x, a.size.z), 0.01))
		"camp":
			return _camp(bucket)
		"wall", "door", "door_open", "window":
			var suffix: String = {"wall": "", "door": "_door", "door_open": "_door", "window": "_window"}[kind]
			var id := StringName("wall_" + wall_material + suffix)
			var node := _asset(id, bucket, {"height": WALL_HEIGHT})
			if kind == "door_open":
				var leaf := node.get_node_or_null("door") as Node3D
				if leaf:
					leaf.rotate_y(deg_to_rad(100.0))  # swings inwards (-Z)
			return _wrap(kind, node)
		"fence":
			return _wrap(kind, _asset(&"fence_wood", bucket))
		"base", "floor":
			var id: StringName = &"floor_stone" if kind == "base" else &"floor_wood"
			return _wrap(kind, _asset(id, bucket), 1.0, FLOOR_TOP[kind] - _aabb(id, bucket).end.y)
		"roof":
			return _wrap(kind, _asset(StringName("roof_hip_" + roof_material), bucket), 1.0, ROOF_EAVE_Y)
		"chest", "bench", "fire", "crystal":
			var id: StringName = {"chest": &"chest_wood", "bench": &"workbench", "fire": &"campfire", "crystal": &"crystal_cluster"}[kind]
			var a := _aabb(id, bucket)
			var fp: Vector2 = FOOTPRINT[kind]
			var s := minf(1.0, minf(fp.x / maxf(a.size.x, 0.01), fp.y / maxf(a.size.z, 0.01)))
			return _wrap(kind, _asset(id, bucket), s)
	return null


# --------------------------------------------------------------------------- helpers

func _asset(id: StringName, bucket: int, opts: Dictionary = {}) -> Node3D:
	var variants: int = VisualLibrary.get_info(id).variants
	var o := opts.duplicate()
	if not use_lods:
		o["lods"] = false
	return VisualLibrary.create(id, bucket % variants, biome, o)


func _aabb(id: StringName, bucket: int, opts: Dictionary = {}) -> AABB:
	var variants: int = VisualLibrary.get_info(id).variants
	return VisualLibrary.get_mesh(id, bucket % variants, 0, biome, opts).get_aabb()


## The returned root keeps an identity transform: position, rotation and scale belong to the game.
## Contract normalisation lives on the child.
func _wrap(kind: String, model: Node3D, scale := 1.0, y := 0.0) -> Node3D:
	var root := Node3D.new()
	root.name = "vl_" + kind
	root.set_meta(&"vl_kind", kind)
	model.scale = Vector3.ONE * scale
	model.position.y = y
	root.add_child(model)
	return root


## Lean-to shelter with a campfire in front, scaled as a group to CAMP_DIAMETER and centred.
func _camp(bucket: int) -> Node3D:
	var group := Node3D.new()
	group.name = "camp"
	var shelter := _asset(&"shelter_lean_to", bucket)
	shelter.position = Vector3(-0.35, 0, -0.55)
	group.add_child(shelter)
	var fire := _asset(&"campfire", bucket)
	fire.position = Vector3(1.05, 0, 1.45)
	group.add_child(fire)
	var a := _aabb(&"shelter_lean_to", bucket)
	a.position += shelter.position
	var f := _aabb(&"campfire", bucket)
	f.position += fire.position
	a = a.merge(f)
	var s := CAMP_DIAMETER / maxf(a.size.x, a.size.z)
	var c := a.get_center()
	shelter.position -= Vector3(c.x, 0, c.z)
	fire.position -= Vector3(c.x, 0, c.z)
	return _wrap("camp", group, s)
