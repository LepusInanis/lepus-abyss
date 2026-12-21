class_name ILItemModels
extends RefCounted
## Small 3D models of inventory items that have no model in the other libraries:
## resources, crops, seeds, food, crafting materials and gems.
##
## They are used to bake the icons and can also be dropped into the world as pick-ups.
## Same conventions as the character library: one shared vertex-colour material
## (CLMaterials.body()), origin at the bottom centre, +Y up, real-world size in metres.
## Depends on modules/character_library (CLMeshBuilder, CLMaterials).

const MODELS := [&"wood", &"board", &"fiber", &"radish", &"wheat", &"berry", &"supper", &"stew",
	&"quartz", &"resin", &"bait", &"meat", &"shell",
	&"ore_coal", &"ore_copper", &"ore_iron", &"ore_silver", &"ore_gold", &"seed_radish", &"seed_wheat", &"seed_berry",
	&"gem_amethyst", &"gem_emerald", &"gem_sapphire", &"gem_ruby", &"gem_moonstone", &"gem_abyssite"]

const GEMS := {
	&"gem_amethyst": [Color(0.55, 0.30, 0.85), Color(0.80, 0.62, 1.0)],
	&"gem_emerald": [Color(0.15, 0.62, 0.38), Color(0.55, 0.95, 0.65)],
	&"gem_sapphire": [Color(0.16, 0.34, 0.85), Color(0.50, 0.72, 1.0)],
	&"gem_ruby": [Color(0.78, 0.10, 0.22), Color(1.0, 0.48, 0.52)],
	&"gem_moonstone": [Color(0.72, 0.78, 0.90), Color(0.96, 0.98, 1.0)],
	&"gem_abyssite": [Color(0.20, 0.10, 0.32), Color(0.66, 0.40, 1.0)],
}

const BARK := Color(0.42, 0.29, 0.19)
const WOOD_END := Color(0.88, 0.72, 0.50)
const PLANK := Color(0.86, 0.66, 0.42)
const LEAF := Color(0.36, 0.64, 0.26)

static var _cache := {}


static func has_model(id: StringName) -> bool:
	return MODELS.has(id)


## lod 0 = icon / close-up, lod 1 = pick-up seen from the game camera (fewer sides).
static func get_mesh(id: StringName, lod := 0) -> ArrayMesh:
	lod = clampi(lod, 0, 1)
	var key := "%s|%d" % [id, lod]
	if not _cache.has(key):
		var b := build(id, lod)
		var m := b.commit(CLMaterials.body(), false)
		m.resource_name = "il_item_" + key
		_cache[key] = m
	return _cache[key]


static func create(id: StringName, lod := 0) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.name = String(id)
	mi.mesh = get_mesh(id, lod)
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF if lod > 0 else GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	return mi


static func clear_cache() -> void:
	_cache.clear()


static func build(id: StringName, lod := 0) -> CLMeshBuilder:
	var b := CLMeshBuilder.new(null, hash(["il_item", id, lod]))
	b.shade = 0.05
	var s := 1 if lod == 0 else 0  # detail switch
	match id:
		&"wood":
			_log(b, Vector3(0, 0.055, -0.058), 0.055, 0.17, lod)
			_log(b, Vector3(0.01, 0.055, 0.058), 0.052, 0.16, lod)
			_log(b, Vector3(-0.01, 0.148, 0.0), 0.05, 0.165, lod)
			# a twig with one leaf on the top log
			b.tube(PackedVector3Array([Vector3(0.05, 0.19, 0.0), Vector3(0.08, 0.24, -0.02)]), [0.008, 0.005], [BARK], 4, false, true)
			_leaf(b, Vector3(0.08, 0.24, -0.02), Vector3(0.6, 0.6, -0.5), 0.06, LEAF)
		&"board":
			for i in 2:
				var z := -0.048 + 0.096 * i
				_plank(b, Vector3(0, 0.0175, z), Vector3(0.36, 0.035, 0.088), Basis.IDENTITY, PLANK.darkened(0.06 * i))
			_plank(b, Vector3(0, 0.0525, 0), Vector3(0.34, 0.035, 0.09), Basis(Vector3.UP, deg_to_rad(78.0)), PLANK.lightened(0.06))
		&"fiber":
			_coil(b, lod)
		&"radish":
			_radish(b, lod)
		&"wheat":
			_wheat(b, lod)
		&"berry":
			_berries(b, lod)
		&"supper":
			_supper(b, lod)
		&"stew":
			_stew(b, lod)
		&"quartz":
			_quartz(b, lod)
		&"resin":
			_resin(b, lod)
		&"bait":
			_bait(b, lod)
		&"meat":
			_meat(b, lod)
		&"seed_radish", &"seed_wheat", &"seed_berry":
			_seeds(b, id, lod)
		&"shell":
			_scallop(b, lod)
		&"ore_coal", &"ore_copper", &"ore_iron", &"ore_silver", &"ore_gold":
			_ore(b, id, lod)
		_:
			if GEMS.has(id):
				_gem(b, GEMS[id][0], GEMS[id][1], 1.0, Vector3.ZERO, Basis.IDENTITY, id == &"gem_abyssite")
	return b


# --- parts ---------------------------------------------------------------------------------

static func _rr(n: int, r: float) -> Array:
	var a := []
	a.resize(n)
	a.fill(r)
	return a


static func _ring(c: Vector3, axis: Vector3, r: float, n: int) -> PackedVector3Array:
	var u := axis.cross(Vector3.UP if absf(axis.y) < 0.9 else Vector3.RIGHT).normalized()
	var v := axis.cross(u).normalized()
	var out := PackedVector3Array()
	for i in n:
		var a := TAU * float(i) / n
		out.append(c + (u * cos(a) + v * sin(a)) * r)
	return out


static func _log(b: CLMeshBuilder, c: Vector3, r: float, half: float, lod: int) -> void:
	var sides := 7 if lod == 0 else 5
	var p := PackedVector3Array([c - Vector3(half, 0, 0), c, c + Vector3(half, 0, 0)])
	var bark := BARK.lerp(Color(0.5, 0.36, 0.24), b.rng.randf())
	b.tube(p, [r, r * 1.04, r * 0.98], [bark.darkened(0.1), bark, bark.lightened(0.05)], sides, false, false)
	for sx in [-1.0, 1.0]:
		var e := c + Vector3(half * sx + 0.001 * sx, 0, 0)
		b.flat(_ring(e, Vector3(sx, 0, 0), r * 0.98, sides), WOOD_END)
		if lod == 0:
			b.flat(_ring(e + Vector3(0.002 * sx, 0, 0), Vector3(sx, 0, 0), r * 0.55, sides), WOOD_END.darkened(0.14))
			b.flat(_ring(e + Vector3(0.003 * sx, 0, 0), Vector3(sx, 0, 0), r * 0.16, 5), WOOD_END.darkened(0.3))


static func _leaf(b: CLMeshBuilder, base: Vector3, dir: Vector3, length: float, col: Color) -> void:
	dir = dir.normalized()
	var side := dir.cross(Vector3.UP if absf(dir.y) < 0.9 else Vector3.RIGHT).normalized() * length * 0.32
	var mid := base + dir * length * 0.45
	var tip := base + dir * length
	b.flat(PackedVector3Array([base, mid + side, tip, mid - side]), col, col.darkened(0.2))


static func _plank(b: CLMeshBuilder, c: Vector3, size: Vector3, basis: Basis, col: Color) -> void:
	b.box(c, size, col, basis, col.lightened(0.08))
	# end grain, a little lighter, flush with both ends
	for sx in [-1.0, 1.0]:
		b.box(c + basis * Vector3(size.x * 0.5 * sx, 0, 0), Vector3(0.004, size.y * 0.9, size.z * 0.92), col.lightened(0.18), basis)
	# two dark grain lines on top
	for k in [-0.22, 0.2]:
		b.box(c + basis * Vector3(0, size.y * 0.5 + 0.0008, size.z * k), Vector3(size.x * 0.7, 0.0016, 0.004), col.darkened(0.25), basis)


static func _coil(b: CLMeshBuilder, lod: int) -> void:
	var col := Color(0.80, 0.70, 0.44)
	var tilt := Basis(Vector3.RIGHT, deg_to_rad(-62.0))
	var pts := PackedVector3Array()
	var radii := []
	var cols := []
	var turns := 2.4
	var n := 40 if lod == 0 else 22
	for i in n + 1:
		var t := float(i) / n
		var a := TAU * turns * t
		var rr := 0.085 - 0.012 * sin(t * PI)
		pts.append(Vector3(0, 0.1, 0) + tilt * Vector3(cos(a) * rr, (t - 0.5) * 0.055, sin(a) * rr))
		radii.append(0.017)
		cols.append(col if i % 2 == 0 else col.darkened(0.14))
	# loose end
	var last := pts[pts.size() - 1]
	pts.append(last + Vector3(0.05, -0.05, 0.02))
	pts.append(last + Vector3(0.11, -0.085, 0.0))
	radii.append_array([0.015, 0.012])
	cols.append_array([col, col.lightened(0.1)])
	b.tube(pts, radii, cols, 5 if lod == 0 else 4, true, true)
	# two binding wraps
	for a in [0.4, 3.6]:
		var c := Vector3(0, 0.1, 0) + tilt * Vector3(cos(a) * 0.08, 0, sin(a) * 0.08)
		var axis := tilt * Vector3(-sin(a), 0, cos(a))
		var ring := _ring(c, axis, 0.032, 8)
		ring.append(ring[0])
		b.tube(ring, _rr(ring.size(), 0.006), [Color(0.52, 0.30, 0.20)], 4, false, false)


static func _radish(b: CLMeshBuilder, lod: int) -> void:
	var segs := 10 if lod == 0 else 7
	b.ellipsoid(Vector3(0, 0.075, 0), Vector3(0.058, 0.064, 0.058), segs, 6 if lod == 0 else 4, Color(0.80, 0.20, 0.32), Color(0.96, 0.38, 0.48))
	b.cone(Vector3(0, 0.03, 0), Vector3(0.012, -0.045, 0.006), 0.024, 6, Color(0.98, 0.86, 0.86), Color(0.96, 0.92, 0.9))
	b.tube(PackedVector3Array([Vector3(0, 0.13, 0), Vector3(0, 0.15, 0)]), [0.016, 0.012], [Color(0.45, 0.6, 0.3)], 5, false, false)
	var dirs := [Vector3(0.15, 1, 0.1), Vector3(-0.55, 1, 0.25), Vector3(0.6, 0.9, -0.3), Vector3(-0.2, 0.9, -0.6), Vector3(0.1, 1, 0.65)]
	for i in (dirs.size() if lod == 0 else 3):
		var d: Vector3 = dirs[i]
		var base := Vector3(0, 0.145, 0) + d.normalized() * 0.01
		b.tube(PackedVector3Array([base, base + d.normalized() * 0.05]), [0.004, 0.003], [Color(0.42, 0.58, 0.28)], 3, false, false)
		_leaf(b, base + d.normalized() * 0.04, d, 0.12, LEAF.lerp(Color(0.48, 0.74, 0.30), float(i) / dirs.size()))


static func _wheat(b: CLMeshBuilder, lod: int) -> void:
	var straw := Color(0.86, 0.72, 0.38)
	var ear := Color(0.95, 0.76, 0.32)
	var n := 9 if lod == 0 else 5
	for i in n:
		var a := TAU * float(i) / n + 0.3
		var r_low := 0.035 + 0.01 * b.rng.randf()
		var r_top := 0.05 + 0.025 * b.rng.randf()
		var bottom := Vector3(cos(a) * r_low, 0.0, sin(a) * r_low)
		var waist := Vector3(cos(a) * 0.012, 0.14, sin(a) * 0.012)
		var top := Vector3(cos(a) * r_top, 0.30 + 0.03 * b.rng.randf(), sin(a) * r_top)
		b.tube(PackedVector3Array([bottom, waist, top]), [0.0055, 0.005, 0.004], [straw.darkened(0.12), straw, straw.lightened(0.08)], 3, true, false)
		var d := (top - waist).normalized()
		var eb := Basis(Quaternion(Vector3.UP, d))
		b.ellipsoid(top + d * 0.04, Vector3(0.017, 0.05, 0.017), 6 if lod == 0 else 4, 4 if lod == 0 else 3, ear.darkened(0.1), ear.lightened(0.15), eb)
		if lod == 0:
			b.tube(PackedVector3Array([top + d * 0.085, top + d * 0.14 + Vector3(0.01, 0, 0)]), [0.002, 0.001], [ear.lightened(0.2)], 3, false, false)
	var band := _ring(Vector3(0, 0.14, 0), Vector3.UP, 0.028, 9)
	band.append(band[0])
	b.tube(band, _rr(band.size(), 0.009), [Color(0.62, 0.30, 0.22)], 4, false, false)


static func _berries(b: CLMeshBuilder, lod: int) -> void:
	var red := Color(0.80, 0.12, 0.22)
	var hi := Color(1.0, 0.42, 0.46)
	var spots := [Vector3(0, 0.032, 0), Vector3(0.05, 0.03, 0.02), Vector3(-0.045, 0.03, 0.03), Vector3(0.01, 0.03, -0.05),
		Vector3(-0.03, 0.03, -0.035), Vector3(0.035, 0.03, -0.035), Vector3(0.0, 0.075, 0.005), Vector3(0.03, 0.07, 0.03)]
	_leaf(b, Vector3(0.0, 0.005, 0.0), Vector3(-1, 0.15, 0.6), 0.13, LEAF)
	_leaf(b, Vector3(0.0, 0.005, 0.0), Vector3(0.8, 0.2, 0.7), 0.11, LEAF.darkened(0.1))
	for i in (spots.size() if lod == 0 else 4):
		var p: Vector3 = spots[i]
		var r := 0.03 + 0.004 * b.rng.randf()
		b.ellipsoid(p, Vector3(r, r * 0.95, r), 8 if lod == 0 else 5, 5 if lod == 0 else 3, red.darkened(0.15), hi)
		if lod == 0:
			b.cone(p + Vector3(0, r * 0.85, 0), p + Vector3(0, r * 1.15, 0), r * 0.35, 4, Color(0.25, 0.18, 0.12), Color(0.2, 0.3, 0.15), false)
	b.tube(PackedVector3Array([Vector3(0, 0.1, 0.0), Vector3(0.0, 0.13, -0.02), Vector3(-0.02, 0.15, -0.03)]), [0.004, 0.004, 0.003], [Color(0.35, 0.45, 0.2)], 3, false, false)


static func _bowl(b: CLMeshBuilder, sides: int, wood: Color) -> void:
	var p := PackedVector3Array([Vector3(0, 0, 0), Vector3(0, 0.012, 0), Vector3(0, 0.04, 0), Vector3(0, 0.075, 0)])
	b.tube(p, [0.065, 0.085, 0.118, 0.13], [wood.darkened(0.2), wood.darkened(0.1), wood, wood.lightened(0.08)], sides, true, false)
	var rim := _ring(Vector3(0, 0.075, 0), Vector3.UP, 0.124, sides)
	rim.append(rim[0])
	b.tube(rim, _rr(rim.size(), 0.008), [wood.lightened(0.12)], 4, false, false)


static func _supper(b: CLMeshBuilder, lod: int) -> void:
	var sides := 14 if lod == 0 else 9
	_bowl(b, sides, Color(0.62, 0.42, 0.25))
	b.flat(_ring(Vector3(0, 0.068, 0), Vector3.UP, 0.12, sides), Color(0.96, 0.74, 0.36))
	# fish pieces, a carrot slice, herbs
	for p in [Vector3(0.03, 0.072, 0.02), Vector3(-0.04, 0.072, -0.01), Vector3(0.0, 0.072, -0.05)]:
		b.ellipsoid(p, Vector3(0.024, 0.012, 0.018), 6, 3, Color(0.92, 0.86, 0.80), Color(1.0, 0.96, 0.92))
	b.flat(_ring(Vector3(-0.02, 0.071, 0.05), Vector3.UP, 0.018, 7), Color(0.98, 0.52, 0.18))
	if lod == 0:
		for p in [Vector3(0.06, 0.071, -0.03), Vector3(-0.07, 0.071, 0.03), Vector3(0.05, 0.071, 0.06), Vector3(-0.01, 0.071, 0.0)]:
			_leaf(b, p, Vector3(1, 0.05, 0.4), 0.022, Color(0.30, 0.66, 0.25))
	# wooden spoon resting on the rim
	var spoon := Color(0.80, 0.62, 0.40)
	b.tube(PackedVector3Array([Vector3(-0.02, 0.07, -0.02), Vector3(-0.12, 0.1, -0.09), Vector3(-0.2, 0.125, -0.14)]), [0.009, 0.008, 0.008], [spoon], 5, true, true)
	b.ellipsoid(Vector3(-0.005, 0.072, -0.008), Vector3(0.026, 0.007, 0.02), 7, 3, spoon.darkened(0.1), spoon, Basis(Vector3.UP, deg_to_rad(-35.0)))


static func _stew(b: CLMeshBuilder, lod: int) -> void:
	var iron := Color(0.27, 0.26, 0.30)
	var sides := 14 if lod == 0 else 9
	var p := PackedVector3Array([Vector3(0, 0, 0), Vector3(0, 0.03, 0), Vector3(0, 0.1, 0), Vector3(0, 0.145, 0)])
	b.tube(p, [0.085, 0.12, 0.125, 0.112], [iron.darkened(0.2), iron, iron.lightened(0.05), iron.lightened(0.1)], sides, true, false)
	var rim := _ring(Vector3(0, 0.145, 0), Vector3.UP, 0.112, sides)
	rim.append(rim[0])
	b.tube(rim, _rr(rim.size(), 0.011), [iron.lightened(0.25)], 4, false, false)
	b.flat(_ring(Vector3(0, 0.138, 0), Vector3.UP, 0.108, sides), Color(0.56, 0.30, 0.15))
	for c in [[Vector3(0.03, 0.142, 0.02), Color(0.98, 0.55, 0.2)], [Vector3(-0.04, 0.142, -0.02), Color(0.98, 0.55, 0.2)],
			[Vector3(0.0, 0.143, -0.05), Color(0.62, 0.30, 0.24)], [Vector3(-0.03, 0.143, 0.05), Color(0.62, 0.30, 0.24)], [Vector3(0.05, 0.142, -0.04), Color(0.92, 0.88, 0.80)]]:
		b.box(c[0], Vector3(0.026, 0.016, 0.026), c[1], Basis(Vector3.UP, b.rng.randf() * TAU), (c[1] as Color).lightened(0.15))
	if lod == 0:
		for q in [Vector3(0.06, 0.141, 0.04), Vector3(-0.06, 0.141, 0.0), Vector3(0.01, 0.141, 0.07)]:
			_leaf(b, q, Vector3(0.6, 0.05, -1), 0.02, Color(0.30, 0.66, 0.25))
	# two side handles
	for sx in [-1.0, 1.0]:
		b.tube(PackedVector3Array([Vector3(0.12 * sx, 0.12, -0.025), Vector3(0.158 * sx, 0.125, 0.0), Vector3(0.12 * sx, 0.12, 0.025)]), [0.008, 0.008, 0.008], [iron.lightened(0.15)], 4, true, true)


static func _quartz(b: CLMeshBuilder, lod: int) -> void:
	var rock := Color(0.48, 0.46, 0.50)
	b.ellipsoid(Vector3(0, 0.02, 0), Vector3(0.1, 0.035, 0.08), 7, 3, rock.darkened(0.15), rock, Basis.IDENTITY, [], 0.5)
	var specs := [[Vector3(0.0, 0.02, 0.0), Vector3(0.0, 0, 0.12), 0.034, 0.17], [Vector3(0.045, 0.02, 0.02), Vector3(0.1, 0, -0.55), 0.025, 0.11],
		[Vector3(-0.045, 0.02, -0.01), Vector3(-0.15, 0, 0.6), 0.022, 0.1], [Vector3(0.0, 0.02, 0.045), Vector3(0.55, 0, 0.1), 0.018, 0.07]]
	for i in (specs.size() if lod == 0 else 2):
		var sp: Array = specs[i]
		var basis := Basis.from_euler(sp[1])
		var base: Vector3 = sp[0]
		var r: float = sp[2]
		var h: float = sp[3]
		var top := base + basis * Vector3(0, h, 0)
		b.glow = 0.12
		b.tube(PackedVector3Array([base, top]), [r, r * 0.95], [Color(0.86, 0.80, 0.92), Color(0.97, 0.92, 0.98)], 6, false, false)
		b.cone(top, top + basis * Vector3(0, r * 1.6, 0), r * 0.95, 6, Color(0.97, 0.93, 0.99), Color(1.0, 1.0, 1.0), false)
		b.glow = 0.0


static func _resin(b: CLMeshBuilder, lod: int) -> void:
	var bark := Color(0.40, 0.27, 0.17)
	b.box(Vector3(0, 0.012, 0), Vector3(0.16, 0.024, 0.1), bark, Basis(Vector3.UP, 0.3), bark.lightened(0.1))
	var amber := Color(0.90, 0.50, 0.10)
	var lit := Color(1.0, 0.78, 0.30)
	b.glow = 0.3
	b.ellipsoid(Vector3(0, 0.07, 0), Vector3(0.062, 0.05, 0.062), 10 if lod == 0 else 6, 6 if lod == 0 else 4, amber.darkened(0.15), amber, Basis.IDENTITY, [], 0.7)
	b.cone(Vector3(0, 0.1, 0), Vector3(0.01, 0.165, 0.0), 0.04, 8 if lod == 0 else 5, amber, lit, false)
	b.glow = 0.0
	if lod == 0:
		b.ellipsoid(Vector3(-0.025, 0.1, 0.03), Vector3(0.012, 0.02, 0.008), 5, 3, Color(1.0, 0.95, 0.8), Color(1.0, 1.0, 0.95), Basis(Vector3.FORWARD, 0.5))
		b.ellipsoid(Vector3(0.06, 0.03, 0.02), Vector3(0.018, 0.014, 0.018), 6, 3, amber.darkened(0.1), lit)


static func _bait(b: CLMeshBuilder, lod: int) -> void:
	var tin := Color(0.60, 0.63, 0.68)
	var sides := 12 if lod == 0 else 8
	b.tube(PackedVector3Array([Vector3(0, 0, 0), Vector3(0, 0.05, 0), Vector3(0, 0.1, 0)]), [0.07, 0.071, 0.07], [tin.darkened(0.2), tin, tin.lightened(0.1)], sides, true, false)
	var rim := _ring(Vector3(0, 0.1, 0), Vector3.UP, 0.07, sides)
	rim.append(rim[0])
	b.tube(rim, _rr(rim.size(), 0.006), [tin.lightened(0.25)], 4, false, false)
	b.flat(_ring(Vector3(0, 0.092, 0), Vector3.UP, 0.066, sides), Color(0.30, 0.20, 0.14))
	# a label band
	b.tube(PackedVector3Array([Vector3(0, 0.03, 0), Vector3(0, 0.07, 0)]), [0.0715, 0.0715], [Color(0.55, 0.38, 0.80)], sides, false, false)
	var pink := Color(0.90, 0.52, 0.56)
	var worms := [[Vector3(0.02, 0.09, 0.0), Vector3(0.04, 0.15, 0.02), Vector3(0.09, 0.13, 0.03), Vector3(0.1, 0.08, 0.035)],
		[Vector3(-0.02, 0.09, 0.01), Vector3(-0.04, 0.14, 0.03), Vector3(-0.06, 0.16, 0.0)]]
	for w in (worms if lod == 0 else [worms[0]]):
		var pts := PackedVector3Array(w)
		var radii := []
		var cols := []
		for i in pts.size():
			radii.append(0.013 if i < pts.size() - 1 else 0.01)
			cols.append(pink if i % 2 == 0 else pink.lightened(0.12))
		b.tube(pts, radii, cols, 5, true, true)


static func _meat(b: CLMeshBuilder, lod: int) -> void:
	var meat := Color(0.74, 0.28, 0.22)
	var basis := Basis(Vector3.FORWARD, deg_to_rad(-28.0))
	b.ellipsoid(Vector3(-0.02, 0.07, 0), Vector3(0.1, 0.07, 0.072), 10 if lod == 0 else 7, 6 if lod == 0 else 4, meat.darkened(0.15), meat.lightened(0.12), basis)
	# fat rim on the cut face
	b.ellipsoid(Vector3(-0.1, 0.1, 0), Vector3(0.028, 0.06, 0.064), 8, 4, Color(0.94, 0.82, 0.74), Color(0.98, 0.9, 0.84), basis)
	var bone := Color(0.95, 0.92, 0.84)
	var a := Vector3(0.06, 0.035, 0)
	var e := Vector3(0.16, -0.005, 0) + Vector3(0, 0.03, 0)
	b.tube(PackedVector3Array([a, e]), [0.02, 0.017], [bone.darkened(0.05), bone], 6, false, false)
	for dz in [-0.017, 0.017]:
		b.ellipsoid(e + Vector3(0.012, 0.0, dz), Vector3(0.022, 0.02, 0.02), 6, 4, bone.darkened(0.08), bone)


static func _seeds(b: CLMeshBuilder, id: StringName, lod: int) -> void:
	var sack := Color(0.82, 0.72, 0.52)
	var tie: Color = {&"seed_radish": Color(0.85, 0.25, 0.35), &"seed_wheat": Color(0.95, 0.75, 0.3), &"seed_berry": Color(0.8, 0.12, 0.22)}[id]
	b.ellipsoid(Vector3(0, 0.075, 0), Vector3(0.075, 0.08, 0.068), 10 if lod == 0 else 6, 5 if lod == 0 else 3, sack.darkened(0.12), sack, Basis.IDENTITY, [], 0.75)
	b.tube(PackedVector3Array([Vector3(0, 0.15, 0), Vector3(0, 0.19, 0)]), [0.026, 0.04], [sack.darkened(0.1), sack.lightened(0.05)], 7, false, true)
	var band := _ring(Vector3(0, 0.152, 0), Vector3.UP, 0.028, 8)
	band.append(band[0])
	b.tube(band, _rr(band.size(), 0.007), [tie], 4, false, false)
	# spilled seeds
	var seed_col: Color = {&"seed_radish": Color(0.45, 0.25, 0.18), &"seed_wheat": Color(0.85, 0.68, 0.36), &"seed_berry": Color(0.32, 0.20, 0.14)}[id]
	for p in [Vector3(0.085, 0.006, 0.05), Vector3(0.1, 0.006, 0.02), Vector3(0.07, 0.006, 0.08), Vector3(0.11, 0.006, 0.065)]:
		b.ellipsoid(p, Vector3(0.008, 0.006, 0.012), 5, 3, seed_col.darkened(0.1), seed_col, Basis(Vector3.UP, b.rng.randf() * TAU))
	# a miniature of the crop leaning on the sack
	var keep := b.xform
	b.xform = Transform3D(Basis(Vector3.FORWARD, -0.35).scaled(Vector3.ONE * 0.55), Vector3(-0.07, 0.0, 0.05))
	match id:
		&"seed_radish":
			_radish(b, 1)
		&"seed_wheat":
			_wheat(b, 1)
		&"seed_berry":
			_berries(b, 1)
	b.xform = keep


static func _gem(b: CLMeshBuilder, deep: Color, light: Color, scale: float, c: Vector3, basis: Basis, abyss: bool) -> void:
	var r := 0.07 * scale
	var girdle := c + Vector3(0, 0.07 * scale, 0)
	b.glow = 0.35 if abyss else 0.15
	b.cone(girdle, c, r, 8, deep.lightened(0.1), deep.darkened(0.2), false)
	b.tube(PackedVector3Array([girdle, girdle + Vector3(0, 0.012 * scale, 0)]), [r, r * 0.97], [light.darkened(0.1)], 8, false, false)
	b.cone(girdle + Vector3(0, 0.012 * scale, 0), girdle + Vector3(0, 0.05 * scale, 0), r * 0.97, 8, light, light.lightened(0.3), false)
	b.glow = 0.0


static func _scallop(b: CLMeshBuilder, lod: int) -> void:
	var cream := Color(0.98, 0.84, 0.72)
	var peach := Color(0.95, 0.62, 0.50)
	var n := 9 if lod == 0 else 6
	for i in n:
		var a := deg_to_rad(lerpf(-68.0, 68.0, float(i) / (n - 1)))
		var dir := Vector3(sin(a), 0, cos(a))
		var mid := 1.0 - absf(float(i) / (n - 1) - 0.5) * 0.5
		var basis := Basis(Quaternion(Vector3.BACK, dir)) * Basis(Vector3.RIGHT, deg_to_rad(-10.0 * mid))
		var col := cream if i % 2 == 0 else peach
		b.ellipsoid(dir * 0.06 * mid + Vector3(0, 0.012 + 0.012 * mid, 0), Vector3(0.016, 0.014, 0.062 * mid), 6 if lod == 0 else 4, 3, col.darkened(0.15), col.lightened(0.08), basis)
	for sx in [-1.0, 1.0]:
		b.box(Vector3(0.022 * sx, 0.012, -0.004), Vector3(0.03, 0.016, 0.022), peach, Basis.IDENTITY, cream)


const ORE := {
	&"ore_copper": [Color(0.88, 0.50, 0.26), Color(0.32, 0.72, 0.62)],
	&"ore_iron": [Color(0.66, 0.36, 0.28), Color(0.55, 0.56, 0.60)],
	&"ore_silver": [Color(0.88, 0.90, 0.95), Color(0.70, 0.74, 0.82)],
	&"ore_gold": [Color(1.0, 0.80, 0.26), Color(1.0, 0.92, 0.55)],
}


static func _ore(b: CLMeshBuilder, id: StringName, lod: int) -> void:
	var segs := 7 if lod == 0 else 5
	if id == &"ore_coal":
		var coal := Color(0.13, 0.13, 0.15)
		b.shade = 0.12
		for p in [[Vector3(0, 0.045, 0), Vector3(0.07, 0.05, 0.06)], [Vector3(0.07, 0.03, 0.04), Vector3(0.045, 0.035, 0.04)], [Vector3(-0.06, 0.03, 0.05), Vector3(0.04, 0.03, 0.035)]]:
			b.ellipsoid(p[0], p[1], segs, 3, coal, coal.lightened(0.2), Basis(Vector3.UP, b.rng.randf() * TAU), [], 0.6)
		return
	var rock := Color(0.50, 0.49, 0.53)
	b.shade = 0.09
	b.ellipsoid(Vector3(0, 0.05, 0), Vector3(0.1, 0.06, 0.085), segs, 4, rock.darkened(0.2), rock, Basis(Vector3.UP, 0.4), [], 0.55)
	var cols: Array = ORE[id]
	var spots := [Vector3(0.03, 0.095, 0.02), Vector3(-0.04, 0.09, -0.01), Vector3(0.0, 0.085, -0.05), Vector3(0.06, 0.07, -0.03), Vector3(-0.02, 0.08, 0.05), Vector3(-0.07, 0.06, 0.03)]
	b.glow = 0.15 if id == &"ore_gold" else 0.0
	for i in (spots.size() if lod == 0 else 3):
		var col: Color = cols[0] if i % 3 != 2 else cols[1]
		var r := 0.022 + 0.01 * b.rng.randf()
		b.box(spots[i], Vector3(r, r * 0.8, r * 1.1), col, Basis.from_euler(Vector3(b.rng.randf(), b.rng.randf() * 3.0, b.rng.randf())), col.lightened(0.25))
	b.glow = 0.0
