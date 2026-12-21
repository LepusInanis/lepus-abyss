class_name VLScatter
extends Node3D
## Deterministic MultiMesh scattering of library assets over one rectangular chunk.
##
##   var s := VLScatter.new()
##   s.size = Vector2(32, 32); s.world_seed = 1234; s.biome = &"forest"
##   s.height_fn = func(x, z): return terrain_height(x, z)       # optional
##   s.mask_fn = func(x, z, id): return 1.0 if not in_water(x, z) else 0.0  # optional
##   s.add_rule(&"tree_pine", 1.2)            # instances per 100 m²
##   s.add_rule(&"grass_tuft", 60.0, {"max_variants": 3})
##   add_child(s); s.build()
##
## One MultiMeshInstance3D per (asset, variant, LOD): visibility ranges switch LODs per chunk,
## so keep chunks around 16-32 m. Density follows VLQuality.density_scale.
## `placements` lists every placed instance (id, variant, transform in chunk space) so the
## game can add collision, harvesting or save-state without re-running the scatter.

## Chunk extent in metres (from the node origin towards +X / +Z).
@export var size := Vector2(32, 32)
@export var world_seed := 0
## Chunk coordinate used to derive per-chunk randomness (the same seed + chunk => same result).
@export var chunk := Vector2i.ZERO
@export var biome: StringName = &"meadow"
## Ignore VLQuality density scaling (e.g. for gameplay-relevant resources such as ores).
@export var fixed_density := false

## Callable(x: float, z: float) -> float : ground height in chunk-local coordinates.
var height_fn: Callable
## Callable(x: float, z: float, id: StringName) -> float : 0..1 placement probability multiplier.
var mask_fn: Callable
## Callable(x: float, z: float) -> Vector3 : ground normal (optional, for slope alignment).
var normal_fn: Callable

var rules: Array[Dictionary] = []
var placements: Array[Dictionary] = []
var _instances: Array[Node] = []


## density: instances per 100 m². opts:
##   scale_min/scale_max (0.85/1.15), max_variants (4, also capped by VLQuality.max_variants),
##   align_to_normal (0..1, default 0 for trees, 0.6 for small plants), min_slope_normal_y (0.6),
##   random_tilt (degrees), y_offset, gameplay (true = not affected by quality density scaling),
##   min_quality (VLQuality.Level; the rule is skipped below it, e.g. pure decoration on LOW).
func add_rule(id: StringName, density: float, opts: Dictionary = {}) -> void:
	if not VisualLibrary.has_asset(id):
		push_error("VLScatter: unknown asset '%s'" % id)
		return
	var r := opts.duplicate()
	r["id"] = id
	r["density"] = density
	rules.append(r)


func clear() -> void:
	for n in _instances:
		if is_instance_valid(n):
			n.queue_free()
	_instances.clear()
	placements.clear()


static func _hash(a: int, b: int, c: int, d: int) -> int:
	var h := 2166136261
	for v in [a, b, c, d]:
		h = ((h ^ (v & 0xffffffff)) * 16777619) & 0xffffffff
		h = (h ^ (h >> 13)) & 0xffffffff
	return h


static func _hf(h: int, salt: int) -> float:
	var x := ((h ^ (salt * 374761393)) * 668265263) & 0xffffffff
	x = (x ^ (x >> 15)) & 0xffffffff
	return float(x & 0xffffff) / float(0x1000000)


func build() -> void:
	clear()
	var q_density: float = 1.0 if fixed_density else float(VLQuality.get_setting("density_scale"))
	for ri in rules.size():
		var r: Dictionary = rules[ri]
		var id: StringName = r.id
		var info := VisualLibrary.get_info(id)
		var gameplay: bool = r.get("gameplay", false)
		if int(r.get("min_quality", 0)) > int(VLQuality.level):
			continue
		var density: float = float(r.density) * (1.0 if gameplay else q_density)
		if density <= 0.0:
			continue
		var cell := sqrt(100.0 / density)
		var nx := maxi(1, int(ceil(size.x / cell)))
		var nz := maxi(1, int(ceil(size.y / cell)))
		var max_variants: int = mini(mini(int(r.get("max_variants", 4)), int(VLQuality.get_setting("max_variants"))), int(info.variants))
		var small: bool = info.category in ["grass", "flower", "mushroom", "plant"]
		var align: float = r.get("align_to_normal", 0.6 if small else 0.0)
		var min_ny: float = r.get("min_slope_normal_y", 0.6)
		var s_min: float = r.get("scale_min", 0.85)
		var s_max: float = r.get("scale_max", 1.15)
		var tilt: float = deg_to_rad(float(r.get("random_tilt", 6.0 if small else 2.0)))
		var y_off: float = r.get("y_offset", 0.0)
		var per_variant: Array = []
		per_variant.resize(max_variants)
		for v in max_variants:
			per_variant[v] = []
		for j in nz:
			for i in nx:
				var h := _hash(world_seed, ri * 7919 + int(String(id).hash() & 0xffff), chunk.x * 100003 + i, chunk.y * 100019 + j)
				var x := (i + _hf(h, 1)) * cell
				var z := (j + _hf(h, 2)) * cell
				if x >= size.x or z >= size.y:
					continue
				var p := 1.0
				if mask_fn.is_valid():
					p = float(mask_fn.call(x, z, id))
				if _hf(h, 3) >= p:
					continue
				var y := 0.0
				if height_fn.is_valid():
					y = float(height_fn.call(x, z))
				var up := Vector3.UP
				if normal_fn.is_valid():
					var n: Vector3 = normal_fn.call(x, z)
					if n.y < min_ny:
						continue
					up = Vector3.UP.lerp(n, align).normalized()
				var yaw := _hf(h, 4) * TAU
				var sc := lerpf(s_min, s_max, _hf(h, 5))
				var basis := Basis(Vector3.UP, yaw)
				if tilt > 0.0:
					basis = Basis(Vector3(_hf(h, 6) - 0.5, 0, _hf(h, 7) - 0.5).normalized(), (_hf(h, 8) - 0.5) * 2.0 * tilt) * basis
				if up != Vector3.UP:
					var axis := Vector3.UP.cross(up)
					if axis.length_squared() > 1e-6:
						basis = Basis(axis.normalized(), Vector3.UP.angle_to(up)) * basis
				var t := Transform3D(basis.scaled(Vector3.ONE * sc), Vector3(x, y + y_off, z))
				var variant := int(_hf(h, 9) * max_variants) % max_variants
				(per_variant[variant] as Array).append(t)
				placements.append({"id": id, "variant": variant, "transform": t})
		for v in max_variants:
			var list: Array = per_variant[v]
			if list.is_empty():
				continue
			_spawn_multimesh(id, v, list, info)


func _spawn_multimesh(id: StringName, variant: int, transforms: Array, info: Dictionary) -> void:
	var dists: Array = info.lod_distances
	var scale: float = VLQuality.get_setting("lod_distance_scale")
	var off := VisualLibrary.lod_camera_offset
	var min_lod := mini(int(VLQuality.get_setting("max_lod")), dists.size() - 1)
	var is_grass: bool = info.category in ["grass", "flower"]
	# chunk-level visibility: measured from the chunk centre, so pad by half the diagonal
	var pad := size.length() * 0.5
	for lod in range(min_lod, dists.size()):
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.mesh = VisualLibrary.get_mesh(id, variant, lod, biome)
		mm.instance_count = transforms.size()
		for k in transforms.size():
			mm.set_instance_transform(k, transforms[k])
		var mmi := MultiMeshInstance3D.new()
		mmi.name = "%s_v%d_lod%d" % [id, variant, lod]
		mmi.multimesh = mm
		mmi.cast_shadow = VisualLibrary.shadow_mode_for(info.shadow, lod)
		var end := float(dists[lod]) * scale
		if is_grass:
			end = minf(end, float(VLQuality.get_setting("grass_distance")))
		mmi.visibility_range_begin = 0.0 if lod == min_lod else float(dists[lod - 1]) * scale + off + pad
		mmi.visibility_range_end = end + off + pad
		mmi.visibility_range_begin_margin = 4.0
		mmi.visibility_range_end_margin = 4.0
		add_child(mmi)
		_instances.append(mmi)


## Total number of placed instances.
func instance_count() -> int:
	return placements.size()
