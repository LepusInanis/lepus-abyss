class_name VLGenNature
extends RefCounted
## Dead wood, small natural decor and ground / water surface meshes.

const T := preload("res://modules/visual_library/generators/vl_gen_trees.gd")
const P := preload("res://modules/visual_library/generators/vl_gen_plants.gd")


static func _li(lod: int, values: Array) -> int:
	return int(values[mini(lod, values.size() - 1)])


## Cut wood end: light disc with a darker bark rim and a ring.
static func _wood_end(b: VLMeshBuilder, pal: VLPalette, center: Vector3, normal: Vector3, r: float, sides: int) -> void:
	var cover := b.cover
	b.cover = 0.0
	b.disc(center, normal, r, sides, pal.c(&"wood_light"), pal.c(&"wood").darkened(0.1))
	b.disc(center + normal.normalized() * 0.004, normal, r * 0.45, sides, pal.c(&"wood_light").lightened(0.06), pal.c(&"wood_light").darkened(0.12))
	b.cover = cover


static func log_fallen(b: VLMeshBuilder, rng: RandomNumberGenerator, pal: VLPalette, lod: int, opts: Dictionary) -> void:
	var s := lerpf(0.7, 1.3, T._size(rng, opts))
	b.surface(&"prop")
	var length := rng.randf_range(2.2, 3.4) * s
	var r := rng.randf_range(0.22, 0.32) * s
	var sides := _li(lod, [8, 5])
	var segs := _li(lod, [4, 2])
	var path := PackedVector3Array()
	var radii := PackedFloat32Array()
	var cols := PackedColorArray()
	var bend := rng.randf_range(-0.15, 0.15)
	for i in segs + 1:
		var t := float(i) / segs
		path.append(Vector3(lerpf(-length * 0.5, length * 0.5, t), r * 0.85, sin(t * PI) * bend))
		radii.append(r * lerpf(1.08, 0.88, t))
		cols.append(pal.cj(&"bark", rng, 0.01, 0.04, 0.06))
	b.tube(path, radii, cols, sides, false, false, rng, 0.04)
	_wood_end(b, pal, path[0], path[0] - path[1], radii[0], sides)
	_wood_end(b, pal, path[segs], path[segs] - path[segs - 1], radii[segs], sides)
	if lod == 0:
		for i in rng.randi_range(1, 3):
			var t := rng.randf_range(0.2, 0.8)
			var p := path[0].lerp(path[segs], t)
			var a := rng.randf_range(-0.8, 0.8)
			var dir := Vector3(rng.randf_range(-0.4, 0.4), cos(a), sin(a)).normalized()
			T.branch(b, rng, p, dir, rng.randf_range(0.3, 0.6) * s, r * 0.3, 4, pal.c(&"bark"), pal.c(&"bark_dark"))
		if rng.randf() < 0.6:
			for i in 3:
				var t := rng.randf_range(0.25, 0.75)
				var side := 1.0 if rng.randf() < 0.5 else -1.0
				var p := path[0].lerp(path[segs], t) + Vector3(0, r * 0.2, side * r * 0.95)
				_shelf_fungus(b, pal, p, Vector3(0, 0, side), 0.09 * s * rng.randf_range(0.8, 1.3))


static func _shelf_fungus(b: VLMeshBuilder, pal: VLPalette, pos: Vector3, out: Vector3, r: float) -> void:
	var cover := b.cover
	b.cover = 0.0
	var col := pal.c(&"mushroom_cap_b")
	b.blob(pos + out * r * 0.4, Vector3(r, r * 0.3, r) , 0, col.darkened(0.2), col.lightened(0.15), null, 0.0, true)
	b.cover = cover


static func stump(b: VLMeshBuilder, rng: RandomNumberGenerator, pal: VLPalette, lod: int, opts: Dictionary) -> void:
	var s := lerpf(0.7, 1.4, T._size(rng, opts))
	b.surface(&"prop")
	var r := rng.randf_range(0.26, 0.36) * s
	var h := rng.randf_range(0.3, 0.55) * s
	var sides := _li(lod, [9, 6])
	var path := PackedVector3Array([Vector3(0, -0.05, 0), Vector3(0, 0.12 * s, 0), Vector3(0, h, 0)])
	b.tube(path, PackedFloat32Array([r * 1.45, r * 1.08, r]), PackedColorArray([pal.c(&"bark_dark"), pal.c(&"bark"), pal.cj(&"bark", rng)]), sides, false, false, rng, 0.06)
	# slanted, slightly broken top
	var tilt := Vector3(rng.randf_range(-0.12, 0.12), 1, rng.randf_range(-0.12, 0.12)).normalized()
	_wood_end(b, pal, Vector3(0, h, 0), tilt, r * 0.98, sides)
	if lod == 0:
		for i in 4:
			var a := TAU * i / 4.0 + rng.randf_range(-0.3, 0.3)
			var d := Vector3(cos(a), 0, sin(a))
			b.tube(PackedVector3Array([d * r * 0.7 + Vector3(0, 0.12 * s, 0), d * r * 1.5 + Vector3(0, 0.02, 0), d * r * 2.1 + Vector3(0, -0.04, 0)]), PackedFloat32Array([r * 0.32, r * 0.2, 0.0]), PackedColorArray([pal.c(&"bark"), pal.c(&"bark_dark"), pal.c(&"bark_dark")]), 4, false, false)
		if rng.randf() < 0.5:
			b.surface(&"prop")
			P._mushroom(b, rng, Vector3(r * 1.2, 0, r * 0.4), 0.1, 0.07, pal.c(&"mushroom_cap"), pal.c(&"mushroom_stem"), pal.c(&"bone"), 0)


static func branch_pile(b: VLMeshBuilder, rng: RandomNumberGenerator, pal: VLPalette, lod: int, opts: Dictionary) -> void:
	b.surface(&"prop")
	var n := _li(lod, [6, 3])
	for i in n:
		var a := rng.randf() * TAU
		var l := rng.randf_range(0.4, 0.9)
		var c := Vector3(rng.randf_range(-0.15, 0.15), 0.04 + i * 0.025, rng.randf_range(-0.15, 0.15))
		var d := Vector3(cos(a), rng.randf_range(-0.05, 0.1), sin(a))
		var p0 := c - d * l * 0.5
		var p1 := c + d * l * 0.5
		b.tube(PackedVector3Array([p0, p0.lerp(p1, 0.5) + Vector3(0, 0.02, 0), p1]), PackedFloat32Array([0.035, 0.03, 0.02]), PackedColorArray([pal.c(&"bark"), pal.c(&"bark"), pal.c(&"bark_dark")]), 4, true, true)


static func driftwood(b: VLMeshBuilder, rng: RandomNumberGenerator, pal: VLPalette, lod: int, opts: Dictionary) -> void:
	var s := lerpf(0.7, 1.3, T._size(rng, opts))
	b.surface(&"prop")
	b.cover = 0.3
	var c0 := pal.c(&"wood_light").lerp(pal.c(&"rock_light"), 0.5)
	var c1 := c0.darkened(0.15)
	var segs := _li(lod, [5, 3])
	var path := PackedVector3Array()
	var radii := PackedFloat32Array()
	var cols := PackedColorArray()
	var length := 1.8 * s
	for i in segs + 1:
		var t := float(i) / segs
		path.append(Vector3(lerpf(-length * 0.5, length * 0.5, t), 0.12 * s + sin(t * 5.0) * 0.04, sin(t * 7.0 + rng.randf()) * 0.12))
		radii.append(lerpf(0.13, 0.05, t) * s)
		cols.append(c0 if i % 2 == 0 else c1)
	b.tube(path, radii, cols, _li(lod, [6, 4]), true, true, rng, 0.15)
	if lod == 0:
		T.branch(b, rng, path[1], Vector3(0.3, 0.5, 0.8).normalized(), 0.5 * s, 0.05 * s, 4, c0, c1)
	b.cover = 1.0


static func seashell(b: VLMeshBuilder, rng: RandomNumberGenerator, pal: VLPalette, lod: int, opts: Dictionary) -> void:
	b.surface(&"prop")
	b.cover = 0.0
	var col := pal.c(&"bone").lerp(Color(1.0, 0.78, 0.7), rng.randf_range(0.1, 0.6))
	var r := rng.randf_range(0.05, 0.09)
	var ribs := _li(lod, [7, 5])
	var center := Vector3(0, 0.01, 0)
	for i in ribs:
		var a0 := PI * float(i) / ribs
		var a1 := PI * float(i + 1) / ribs
		var p0 := center + Vector3(cos(a0) * r, 0.0, -sin(a0) * r)
		var p1 := center + Vector3(cos(a1) * r, 0.0, -sin(a1) * r)
		var mid := (p0 + p1) * 0.5 + Vector3(0, r * 0.35, 0)
		b.tri(center, mid, p0, col.darkened(0.1), col.lightened(0.1), col)
		b.tri(center, p1, mid, col.darkened(0.1), col, col.lightened(0.1))
	b.cover = 1.0


static func bones(b: VLMeshBuilder, rng: RandomNumberGenerator, pal: VLPalette, lod: int, opts: Dictionary) -> void:
	b.surface(&"prop")
	b.cover = 0.2
	var bone := pal.c(&"bone").darkened(0.1)
	var n := _li(lod, [3, 2])
	for i in n:
		var a := rng.randf() * TAU
		var c := Vector3(rng.randf_range(-0.25, 0.25), 0.03, rng.randf_range(-0.25, 0.25))
		var d := Vector3(cos(a), 0, sin(a)) * rng.randf_range(0.15, 0.3)
		b.cylinder(c - d, c + d, 0.025, 0.025, 4, bone, bone, true, true)
		b.blob(c - d, Vector3.ONE * 0.04, 0, bone, bone, null, 0.0, true)
		b.blob(c + d, Vector3.ONE * 0.04, 0, bone, bone, null, 0.0, true)
	if lod == 0:
		b.blob(Vector3(0.1, 0.08, -0.1), Vector3(0.11, 0.09, 0.13), 1, bone.darkened(0.1), bone, rng, 0.05, true)
	b.cover = 1.0


# --------------------------------------------------------------------------- surfaces

## Example terrain tile (16 x 16 m) for previews. Real worlds should call `heightfield()`
## with their own height / splat functions.
static func terrain_patch(b: VLMeshBuilder, rng: RandomNumberGenerator, pal: VLPalette, lod: int, opts: Dictionary) -> void:
	var noise := FastNoiseLite.new()
	noise.seed = rng.randi()
	noise.frequency = 0.06
	var size: float = opts.get("size", 16.0)
	var res := int(opts.get("resolution", 32))
	var amp: float = opts.get("height", 1.6)
	var hf := func(x: float, z: float) -> float: return noise.get_noise_2d(x, z) * amp
	var sf := func(x: float, z: float, y: float) -> Color:
		var n := noise.get_noise_2d(x * 3.1 + 40.0, z * 3.1)
		return Color(clampf(n * 2.0, 0.0, 1.0), clampf(-y * 1.5, 0.0, 1.0), 0.0, 0.0)
	heightfield(b, Vector2(size, size), Vector2i(res, res), hf, sf, Vector3(-size * 0.5, 0, -size * 0.5))


## Generic heightfield writer (surface "terrain"). height_fn(x, z) -> float in world units,
## splat_fn(x, z, y) -> Color(soil, sand, stone, snow). Optional abyss_fn(x, z) -> 0..1
## (6th layer, stored in UV2.x). Smooth normals.
static func heightfield(b: VLMeshBuilder, size: Vector2, res: Vector2i, height_fn: Callable, splat_fn: Callable, origin := Vector3.ZERO, abyss_fn: Callable = Callable()) -> void:
	b.surface(&"terrain")
	var w := res.x + 1
	var h := res.y + 1
	var heights := PackedFloat32Array()
	heights.resize(w * h)
	var step := Vector2(size.x / res.x, size.y / res.y)
	for j in h:
		for i in w:
			heights[j * w + i] = height_fn.call(origin.x + i * step.x, origin.z + j * step.y)
	var first := -1
	for j in h:
		for i in w:
			var x := origin.x + i * step.x
			var z := origin.z + j * step.y
			var y := heights[j * w + i]
			var hl := heights[j * w + maxi(i - 1, 0)]
			var hr := heights[j * w + mini(i + 1, w - 1)]
			var hd := heights[maxi(j - 1, 0) * w + i]
			var hu := heights[mini(j + 1, h - 1) * w + i]
			var n := Vector3(hl - hr, 2.0 * step.x, hd - hu).normalized()
			var c: Color = splat_fn.call(x, z, y)
			var saved := b.cover
			b.cover = c.a
			b.sway = float(abyss_fn.call(x, z)) if abyss_fn.is_valid() else 0.0
			var idx := b.vertex(Vector3(x, origin.y + y, z), n, c, Vector2(x, z))
			b.cover = saved
			b.sway = 0.0
			if first < 0:
				first = idx
	for j in res.y:
		for i in res.x:
			var a := first + j * w + i
			var bb := a + 1
			var c := a + w
			var d := c + 1
			# counter-clockwise from above (+Y): a(x0,z0) -> c(x0,z1) -> d(x1,z1)
			b.tri_idx(a, c, d)
			b.tri_idx(a, d, bb)


static func water_plane(b: VLMeshBuilder, rng: RandomNumberGenerator, pal: VLPalette, lod: int, opts: Dictionary) -> void:
	b.surface(&"water")
	b.cover = 1.0
	var size: float = opts.get("size", 16.0)
	var res := int(opts.get("resolution", 16))
	var step := size / res
	var first := -1
	for j in res + 1:
		for i in res + 1:
			var idx := b.vertex(Vector3(-size * 0.5 + i * step, 0, -size * 0.5 + j * step), Vector3.UP, Color(1, 1, 1))
			if first < 0:
				first = idx
	for j in res:
		for i in res:
			var a := first + j * (res + 1) + i
			var c := a + res + 1
			b.tri_idx(a, c, c + 1)
			b.tri_idx(a, c + 1, a + 1)
