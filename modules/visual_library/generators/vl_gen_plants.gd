class_name VLGenPlants
extends RefCounted
## Bushes, ferns, grass, flowers, mushrooms, reeds, cactus, lily pads.
## Same generator signature as VLGenTrees. Origin = ground contact point.
## Small plants are designed for MultiMesh scattering (one surface each where possible).

const T := preload("res://modules/visual_library/generators/vl_gen_trees.gd")


static func _li(lod: int, values: Array) -> int:
	return int(values[mini(lod, values.size() - 1)])


# --------------------------------------------------------------------------- bushes

static func bush_round(b: VLMeshBuilder, rng: RandomNumberGenerator, pal: VLPalette, lod: int, opts: Dictionary) -> void:
	var s := lerpf(0.7, 1.3, T._size(rng, opts))
	_bush_body(b, rng, pal, lod, s, [&"leaf_a", &"leaf_b", &"leaf_c"])


static func _bush_body(b: VLMeshBuilder, rng: RandomNumberGenerator, pal: VLPalette, lod: int, s: float, keys: Array) -> Vector3:
	b.wind_height = 1.4 * s
	b.wind_curve = 1.0
	b.surface(&"foliage")
	b.flutter = 0.4
	var center := Vector3(0, 0.45 * s, 0)
	var count := _li(lod, [5, 3])
	for i in count:
		var a := TAU * float(i) / count + rng.randf_range(-0.3, 0.3)
		var d := rng.randf_range(0.25, 0.42) * s if i > 0 else 0.0
		var r := rng.randf_range(0.38, 0.5) * s * (1.25 if i == 0 else 1.0)
		var pos := Vector3(cos(a) * d, r * 0.75, sin(a) * d)
		T.canopy_blob(b, rng, pal, pos, center - Vector3(0, 0.2 * s, 0), r, 1, 0.82, keys)
	return center


static func bush_berry(b: VLMeshBuilder, rng: RandomNumberGenerator, pal: VLPalette, lod: int, opts: Dictionary) -> void:
	var s := lerpf(0.65, 1.1, T._size(rng, opts))
	_bush_body(b, rng, pal, lod, s, [&"leaf_a", &"leaf_a", &"leaf_b"])
	if lod > 0:
		return
	b.surface(&"glow" if pal.biome_id == &"abyss" else &"prop")
	b.cover = 0.0
	var berry := pal.c(&"accent_glow") if pal.biome_id == &"abyss" else pal.c(&"berry")
	for i in 14:
		var dir := Vector3(rng.randf_range(-1, 1), rng.randf_range(-0.1, 1.0), rng.randf_range(-1, 1)).normalized()
		var pos := Vector3(0, 0.42 * s, 0) + Vector3(dir.x * 0.62, dir.y * 0.42, dir.z * 0.62) * s
		b.blob(pos, Vector3.ONE * 0.055, 0, berry.darkened(0.2), berry.lightened(0.2), null, 0.0, true)
	b.cover = 1.0


static func bush_flowering(b: VLMeshBuilder, rng: RandomNumberGenerator, pal: VLPalette, lod: int, opts: Dictionary) -> void:
	var s := lerpf(0.65, 1.1, T._size(rng, opts))
	_bush_body(b, rng, pal, lod, s, [&"leaf_a", &"leaf_b", &"leaf_b"])
	b.surface(&"leaf")
	b.cover = 0.0
	var key: StringName = [&"flower_1", &"flower_3", &"flower_4", &"flower_2"][rng.randi() % 4]
	var col := pal.c(key)
	var n := _li(lod, [14, 7])
	for i in n:
		var dir := Vector3(rng.randf_range(-1, 1), rng.randf_range(0.1, 1.0), rng.randf_range(-1, 1)).normalized()
		var pos := Vector3(0, 0.42 * s, 0) + Vector3(dir.x * 0.6, dir.y * 0.45, dir.z * 0.6) * s
		_flower_head(b, rng, pos, dir, 0.08, 5, col, pal.c(&"flower_center"), 1)
	b.cover = 1.0


static func fern(b: VLMeshBuilder, rng: RandomNumberGenerator, pal: VLPalette, lod: int, opts: Dictionary) -> void:
	var s := lerpf(0.6, 1.2, T._size(rng, opts))
	b.wind_height = 0.9 * s
	b.wind_curve = 1.0
	b.surface(&"leaf")
	b.flutter = 0.6
	var fronds := _li(lod, [9, 5])
	for i in fronds:
		var a := TAU * float(i) / fronds + rng.randf_range(-0.2, 0.2)
		var dir := Vector3(cos(a), 0, sin(a))
		var length := rng.randf_range(0.6, 0.85) * s
		var side := dir.cross(Vector3.UP).normalized()
		var c0 := pal.cj(&"leaf_a", rng).darkened(0.1)
		var c1 := pal.cj(&"leaf_c", rng)
		var segs := _li(lod, [5, 3])
		var prev := PackedInt32Array()
		for k in segs + 1:
			var t := float(k) / segs
			var center := dir * length * t + Vector3(0, (sin(t * PI * 0.75) * 0.55 - t * t * 0.25) * length, 0)
			var w := 0.16 * s * sin(clampf(t, 0.0, 1.0) * PI) * (1.0 - t * 0.3) + 0.005
			var col := c0.lerp(c1, t)
			var ic := b.vertex(center + Vector3(0, 0.02, 0), Vector3.UP, col.lightened(0.05))
			var il := b.vertex(center - side * w, Vector3.UP, col)
			var ir := b.vertex(center + side * w, Vector3.UP, col)
			if prev.size() > 0:
				b.tri_idx(prev[0], il, prev[1])
				b.tri_idx(prev[0], ic, il)
				b.tri_idx(prev[0], ir, ic)
				b.tri_idx(prev[0], prev[2], ir)
			prev = PackedInt32Array([ic, il, ir])


# --------------------------------------------------------------------------- grass

static func _grass(b: VLMeshBuilder, rng: RandomNumberGenerator, pal: VLPalette, blades: int, h_min: float, h_max: float, spread: float, c_root: Color, c_tip: Color, width := 0.05) -> void:
	b.surface(&"grass")
	b.wind_height = h_max
	b.wind_curve = 1.5
	b.flutter = 0.5
	for i in blades:
		var a := rng.randf() * TAU
		var r := sqrt(rng.randf()) * spread
		var base := Vector3(cos(a) * r, 0, sin(a) * r)
		var h := rng.randf_range(h_min, h_max)
		var lean_dir := Vector3(cos(a), 0, sin(a)) * rng.randf_range(0.15, 0.45) + Vector3(rng.randf_range(-0.15, 0.15), 0, rng.randf_range(-0.15, 0.15))
		var side := Vector3(-sin(a + 1.2), 0, cos(a + 1.2)).normalized()
		var tip := PaletteJitter.j(c_tip, rng, 0.03, 0.08, 0.1)
		b.blade(base, Vector3.UP, side, width * rng.randf_range(0.8, 1.2), h, lean_dir * h, 2, c_root, tip)


## Tiny static helper so grass tips can jitter without a palette key.
class PaletteJitter:
	static func j(c: Color, rng: RandomNumberGenerator, h: float, s: float, v: float) -> Color:
		return VLPalette.jitter(c, rng, h, s, v)


static func grass_tuft(b: VLMeshBuilder, rng: RandomNumberGenerator, pal: VLPalette, lod: int, opts: Dictionary) -> void:
	var s := lerpf(0.7, 1.25, T._size(rng, opts))
	_grass(b, rng, pal, _li(lod, [9, 5]), 0.24 * s, 0.52 * s, 0.15 * s, pal.c(&"grass_root"), pal.c(&"grass_tip"), 0.06)


static func grass_tall(b: VLMeshBuilder, rng: RandomNumberGenerator, pal: VLPalette, lod: int, opts: Dictionary) -> void:
	var s := lerpf(0.8, 1.25, T._size(rng, opts))
	var tip := pal.c(&"grass_tip").lerp(pal.c(&"grass_dry"), 0.3)
	_grass(b, rng, pal, _li(lod, [11, 6]), 0.55 * s, 0.95 * s, 0.18 * s, pal.c(&"grass_root"), tip, 0.055)
	if lod == 0:
		# seed heads
		for i in 3:
			var a := rng.randf() * TAU
			var base := Vector3(cos(a), 0, sin(a)) * rng.randf_range(0.0, 0.12)
			var top := base + Vector3(rng.randf_range(-0.1, 0.1), rng.randf_range(0.85, 1.1) * s, rng.randf_range(-0.1, 0.1))
			b.blade(base, Vector3.UP, Vector3.RIGHT, 0.015, top.y, Vector3(top.x - base.x, 0, top.z - base.z), 2, pal.c(&"grass_root"), tip, false)
			b.blade(top - Vector3(0, 0.02, 0), Vector3.UP, Vector3.RIGHT.rotated(Vector3.UP, a), 0.05, 0.16, Vector3.ZERO, 1, pal.c(&"grass_dry"), pal.c(&"grass_dry").lightened(0.2), true)


static func grass_dry(b: VLMeshBuilder, rng: RandomNumberGenerator, pal: VLPalette, lod: int, opts: Dictionary) -> void:
	var s := lerpf(0.7, 1.2, T._size(rng, opts))
	_grass(b, rng, pal, _li(lod, [8, 4]), 0.18 * s, 0.4 * s, 0.14 * s, pal.c(&"grass_dry").darkened(0.25), pal.c(&"grass_dry").lightened(0.1))


# --------------------------------------------------------------------------- flowers

static func _stem(b: VLMeshBuilder, rng: RandomNumberGenerator, pal: VLPalette, height: float, lod: int) -> Vector3:
	b.surface(&"grass")
	b.wind_height = height
	b.wind_curve = 1.3
	b.flutter = 0.3
	var lean := Vector3(rng.randf_range(-0.08, 0.08), 0, rng.randf_range(-0.08, 0.08))
	var c0 := pal.c(&"grass_root")
	var c1 := pal.c(&"leaf_b")
	b.blade(Vector3.ZERO, Vector3.UP, Vector3.RIGHT, 0.022, height, lean, 2, c0, c1, false)
	b.blade(Vector3.ZERO, Vector3.UP, Vector3.FORWARD, 0.022, height, lean, 2, c0, c1, false)
	if lod == 0:
		for i in 2:
			var a := rng.randf() * TAU
			var d := Vector3(cos(a), 0, sin(a))
			b.blade(Vector3.ZERO, (Vector3.UP + d * 0.8).normalized(), d.cross(Vector3.UP).normalized(), 0.06, height * 0.45, d * 0.06, 2, c0, c1)
	return Vector3(lean.x, height, lean.z)


## Fan of petals around `dir` (cup shape). Uses the current surface.
static func _flower_head(b: VLMeshBuilder, rng: RandomNumberGenerator, center: Vector3, dir: Vector3, radius: float, petals: int, col: Color, center_col: Color, lod: int, cup := 0.25) -> void:
	dir = dir.normalized()
	var side := dir.cross(Vector3.FORWARD if absf(dir.dot(Vector3.FORWARD)) < 0.9 else Vector3.RIGHT).normalized()
	var fwd := dir.cross(side).normalized()
	var off := rng.randf() * TAU
	for i in petals:
		var a := off + TAU * float(i) / petals
		var a0 := a - PI / petals * 0.8
		var a1 := a + PI / petals * 0.8
		var tip := center + (side * cos(a) + fwd * sin(a)) * radius + dir * radius * cup
		var l := center + (side * cos(a0) + fwd * sin(a0)) * radius * 0.55 + dir * radius * cup * 0.4
		var r := center + (side * cos(a1) + fwd * sin(a1)) * radius * 0.55 + dir * radius * cup * 0.4
		var i0 := b.vertex(center, dir, col.darkened(0.15))
		var i1 := b.vertex(l, dir, col)
		var i2 := b.vertex(tip, dir, col.lightened(0.1))
		var i3 := b.vertex(r, dir, col)
		b.tri_idx(i0, i1, i2)
		b.tri_idx(i0, i2, i3)
	if lod == 0:
		b.blob(center + dir * radius * 0.12, Vector3.ONE * radius * 0.32, 0, center_col.darkened(0.2), center_col, null, 0.0, true)


static func flower_daisy(b: VLMeshBuilder, rng: RandomNumberGenerator, pal: VLPalette, lod: int, opts: Dictionary) -> void:
	var h := rng.randf_range(0.22, 0.4)
	var top := _stem(b, rng, pal, h, lod)
	_flower_head(b, rng, top, Vector3(rng.randf_range(-0.3, 0.3), 1, rng.randf_range(-0.3, 0.3)), 0.11, _li(lod, [8, 5]), pal.c(&"flower_1"), pal.c(&"flower_center"), lod, 0.1)


static func flower_tulip(b: VLMeshBuilder, rng: RandomNumberGenerator, pal: VLPalette, lod: int, opts: Dictionary) -> void:
	var h := rng.randf_range(0.28, 0.45)
	var top := _stem(b, rng, pal, h, lod)
	var key: StringName = [&"flower_3", &"flower_2", &"flower_4"][rng.randi() % 3]
	var col := pal.cj(key, rng, 0.02, 0.05, 0.05)
	# closed cup: petals pointing up
	_flower_head(b, rng, top - Vector3(0, 0.02, 0), Vector3.UP, 0.08, _li(lod, [6, 4]), col, col, 1, 1.5)


static func flower_bell(b: VLMeshBuilder, rng: RandomNumberGenerator, pal: VLPalette, lod: int, opts: Dictionary) -> void:
	var h := rng.randf_range(0.3, 0.45)
	var top := _stem(b, rng, pal, h, lod)
	var col := pal.cj(&"flower_4", rng, 0.02, 0.05, 0.05)
	var bells := _li(lod, [3, 2])
	for i in bells:
		var a := rng.randf() * TAU
		var p := top + Vector3(cos(a) * 0.05, -0.04 - i * 0.05, sin(a) * 0.05)
		_flower_head(b, rng, p, Vector3(cos(a) * 0.4, -1, sin(a) * 0.4), 0.06, 5, col, col.lightened(0.3), 1, 1.4)


## Lepus moon flower: white petals, violet glowing heart. Night-time landmark.
static func flower_lunar(b: VLMeshBuilder, rng: RandomNumberGenerator, pal: VLPalette, lod: int, opts: Dictionary) -> void:
	var h := rng.randf_range(0.3, 0.5)
	var top := _stem(b, rng, pal, h, lod)
	var dir := Vector3(rng.randf_range(-0.2, 0.2), 1, rng.randf_range(-0.2, 0.2))
	_flower_head(b, rng, top, dir, 0.14, _li(lod, [6, 4]), VLPalette.LEPUS_BONE, VLPalette.LEPUS_VIOLET, 1, 0.45)
	b.surface(&"glow")
	b.cover = 0.0
	b.blob(top + Vector3(0, 0.02, 0), Vector3.ONE * 0.035, 0, VLPalette.LEPUS_VIOLET_GLOW, VLPalette.LEPUS_BONE, null, 0.0, true)
	b.cover = 1.0


## Low patch of tiny mixed wild flowers - cheapest flower filler for meadows.
static func flower_patch(b: VLMeshBuilder, rng: RandomNumberGenerator, pal: VLPalette, lod: int, opts: Dictionary) -> void:
	_grass(b, rng, pal, _li(lod, [5, 3]), 0.1, 0.22, 0.25, pal.c(&"grass_root"), pal.c(&"grass_tip"))
	var keys := [&"flower_1", &"flower_2", &"flower_3", &"flower_4"]
	var main_key: StringName = keys[rng.randi() % keys.size()]
	var n := _li(lod, [7, 4])
	for i in n:
		var a := rng.randf() * TAU
		var r := sqrt(rng.randf()) * 0.28
		var h := rng.randf_range(0.1, 0.2)
		var base := Vector3(cos(a) * r, 0, sin(a) * r)
		var key: StringName = main_key if rng.randf() < 0.7 else keys[rng.randi() % keys.size()]
		b.blade(base, Vector3.UP, Vector3.RIGHT.rotated(Vector3.UP, a), 0.015, h, Vector3.ZERO, 1, pal.c(&"grass_root"), pal.c(&"leaf_b"), false)
		_flower_head(b, rng, base + Vector3(0, h, 0), Vector3.UP, 0.06, 5, pal.cj(key, rng, 0.02, 0.05, 0.05), pal.c(&"flower_center"), 1, 0.15)


# --------------------------------------------------------------------------- mushrooms

static func _mushroom(b: VLMeshBuilder, rng: RandomNumberGenerator, pos: Vector3, height: float, cap_r: float, cap_col: Color, stem_col: Color, spots: Color, lod: int, glow := false) -> void:
	b.surface(&"prop")
	b.cover = 0.0
	var lean := Vector3(rng.randf_range(-0.2, 0.2), 1, rng.randf_range(-0.2, 0.2)).normalized()
	var top := pos + lean * height
	b.cylinder(pos, top, cap_r * 0.32, cap_r * 0.24, _li(lod, [6, 4]), stem_col.darkened(0.1), stem_col, false)
	b.surface(&"glow" if glow else &"prop")
	b.blob(top, Vector3(cap_r, cap_r * 0.62, cap_r), _li(lod, [1, 0]), cap_col.darkened(0.25), cap_col.lightened(0.1), rng, 0.05, false, top - Vector3(0, cap_r, 0), 0.4)
	b.surface(&"prop")
	b.disc(top - Vector3(0, 0.005, 0), Vector3.DOWN, cap_r * 0.95, _li(lod, [8, 5]), stem_col.darkened(0.3), stem_col.darkened(0.1))
	if lod == 0 and spots.a > 0.0:
		for i in 5:
			var a := rng.randf() * TAU
			var rr := rng.randf_range(0.2, 0.7) * cap_r
			var y := cap_r * 0.62 * sqrt(maxf(0.0, 1.0 - rr * rr / (cap_r * cap_r)))
			b.blob(top + Vector3(cos(a) * rr, y, sin(a) * rr), Vector3(0.2, 0.08, 0.2) * cap_r, 0, spots, spots, null, 0.0, true)
	b.cover = 1.0


static func mushroom_red(b: VLMeshBuilder, rng: RandomNumberGenerator, pal: VLPalette, lod: int, opts: Dictionary) -> void:
	var s := lerpf(0.7, 1.3, T._size(rng, opts))
	_mushroom(b, rng, Vector3.ZERO, 0.2 * s, 0.13 * s, pal.cj(&"mushroom_cap", rng, 0.01, 0.05, 0.05), pal.c(&"mushroom_stem"), pal.c(&"bone"), lod)
	if rng.randf() < 0.6:
		_mushroom(b, rng, Vector3(0.12, 0, 0.06) * s, 0.1 * s, 0.07 * s, pal.c(&"mushroom_cap"), pal.c(&"mushroom_stem"), pal.c(&"bone"), lod)


static func mushroom_brown(b: VLMeshBuilder, rng: RandomNumberGenerator, pal: VLPalette, lod: int, opts: Dictionary) -> void:
	var s := lerpf(0.7, 1.3, T._size(rng, opts))
	var n := _li(lod, [4, 3])
	for i in n:
		var a := rng.randf() * TAU
		var r := rng.randf_range(0.0, 0.14) * s
		var h := rng.randf_range(0.08, 0.2) * s
		_mushroom(b, rng, Vector3(cos(a) * r, 0, sin(a) * r), h, h * rng.randf_range(0.45, 0.65), pal.cj(&"mushroom_cap_b", rng), pal.c(&"mushroom_stem"), Color(0, 0, 0, 0), lod)


static func mushroom_glow(b: VLMeshBuilder, rng: RandomNumberGenerator, pal: VLPalette, lod: int, opts: Dictionary) -> void:
	var s := lerpf(0.7, 1.3, T._size(rng, opts))
	var n := _li(lod, [4, 2])
	for i in n:
		var a := rng.randf() * TAU
		var r := rng.randf_range(0.0, 0.12) * s
		var h := rng.randf_range(0.1, 0.24) * s
		var col := pal.c(&"accent_glow").lerp(Color(0.45, 0.95, 0.9), rng.randf() * 0.35)
		_mushroom(b, rng, Vector3(cos(a) * r, 0, sin(a) * r), h, h * 0.5, col, pal.c(&"bone"), Color(0, 0, 0, 0), lod, true)


# --------------------------------------------------------------------------- water & dry plants

static func reeds(b: VLMeshBuilder, rng: RandomNumberGenerator, pal: VLPalette, lod: int, opts: Dictionary) -> void:
	var s := lerpf(0.8, 1.2, T._size(rng, opts))
	_grass(b, rng, pal, _li(lod, [10, 6]), 0.8 * s, 1.4 * s, 0.25 * s, pal.c(&"reed").darkened(0.3), pal.c(&"reed").lightened(0.1), 0.06)
	var heads := _li(lod, [4, 2])
	for i in heads:
		var a := rng.randf() * TAU
		var base := Vector3(cos(a), 0, sin(a)) * rng.randf_range(0.0, 0.2) * s
		var h := rng.randf_range(1.1, 1.5) * s
		var lean := Vector3(rng.randf_range(-0.1, 0.1), 0, rng.randf_range(-0.1, 0.1))
		b.blade(base, Vector3.UP, Vector3.RIGHT.rotated(Vector3.UP, a), 0.02, h, lean, 2, pal.c(&"reed").darkened(0.2), pal.c(&"reed"), false)
		var top := base + Vector3(lean.x, h, lean.z)
		b.blob(top - Vector3(0, 0.08, 0), Vector3(0.035, 0.11, 0.035), 0, pal.c(&"cattail").darkened(0.2), pal.c(&"cattail"), null, 0.0, false)


static func cactus(b: VLMeshBuilder, rng: RandomNumberGenerator, pal: VLPalette, lod: int, opts: Dictionary) -> void:
	var s := lerpf(0.7, 1.3, T._size(rng, opts))
	b.surface(&"prop")
	b.cover = 0.0
	var h := 2.0 * s
	var r := 0.22 * s
	var c0 := pal.cj(&"cactus", rng).darkened(0.15)
	var c1 := pal.c(&"cactus").lightened(0.1)
	var sides := _li(lod, [10, 6])
	_ribbed(b, Vector3.ZERO, Vector3(0, h, 0), r, sides, c0, c1)
	var arms := rng.randi_range(1, 3)
	for i in arms:
		var a := rng.randf() * TAU
		var d := Vector3(cos(a), 0, sin(a))
		var y := rng.randf_range(0.35, 0.6) * h
		var p0 := Vector3(0, y, 0)
		var p1 := p0 + d * rng.randf_range(0.35, 0.5) * s
		var p2 := p1 + Vector3(0, rng.randf_range(0.4, 0.7) * s, 0)
		var path := PackedVector3Array([p0, p1 - d * 0.05, p1 + Vector3(0, 0.12, 0), p2])
		var rr := r * 0.62
		b.tube(path, PackedFloat32Array([rr, rr, rr, rr * 0.85]), PackedColorArray([c0, c0, c1, c1]), _li(lod, [8, 5]), false, true)
	if lod == 0 and rng.randf() < 0.6:
		b.surface(&"leaf")
		_flower_head(b, rng, Vector3(0, h + 0.02, 0), Vector3.UP, 0.09, 6, pal.c(&"flower_3"), pal.c(&"flower_center"), 0, 0.5)
	b.cover = 1.0


## Vertical cylinder with alternating rib radii (cactus / pillars).
static func _ribbed(b: VLMeshBuilder, base: Vector3, top: Vector3, r: float, sides: int, c0: Color, c1: Color) -> void:
	var path := PackedVector3Array([base, base.lerp(top, 0.85), top])
	var rings: Array = []
	for i in 3:
		var ring := PackedVector3Array()
		var rad := r * (1.0 if i < 2 else 0.55)
		for k in sides:
			var a := TAU * k / sides
			var rib := 1.0 if k % 2 == 0 else 0.82
			ring.append(path[i] + Vector3(cos(a), 0, sin(a)) * rad * rib)
		rings.append(ring)
	for i in 2:
		var r0: PackedVector3Array = rings[i]
		var r1: PackedVector3Array = rings[i + 1]
		for k in sides:
			var k2 := (k + 1) % sides
			b.quad(r0[k], r1[k], r1[k2], r0[k2], c0.lerp(c1, i * 0.5), c0.lerp(c1, (i + 1) * 0.5))
	b.disc(top, Vector3.UP, r * 0.55, sides, c1.lightened(0.1), c1)


static func lily_pad(b: VLMeshBuilder, rng: RandomNumberGenerator, pal: VLPalette, lod: int, opts: Dictionary) -> void:
	b.surface(&"leaf")
	b.cover = 0.0
	b.sway = 0.15
	b.flutter = 0.2
	var n := rng.randi_range(2, 4) if lod == 0 else 2
	for i in n:
		var a := rng.randf() * TAU
		var pos := Vector3(cos(a), 0, sin(a)) * rng.randf_range(0.0, 0.4) + Vector3(0, 0.02 + i * 0.003, 0)
		var r := rng.randf_range(0.18, 0.32)
		var col := pal.cj(&"leaf_b", rng)
		b.disc(pos, Vector3.UP, r, _li(lod, [12, 7]), col.lightened(0.1), col.darkened(0.12), rng, 0.04, rng.randf() * TAU, TAU * 0.9)
	if lod == 0 and rng.randf() < 0.5:
		_flower_head(b, rng, Vector3(0.05, 0.05, 0.05), Vector3.UP, 0.08, 7, pal.c(&"flower_1").lerp(Color(1.0, 0.7, 0.85), 0.4), pal.c(&"flower_center"), 0, 0.6)
	b.cover = 1.0
