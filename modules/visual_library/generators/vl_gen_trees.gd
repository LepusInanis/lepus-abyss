class_name VLGenTrees
extends RefCounted
## Tree generators. Signature of every generator:
##   static func x(b: VLMeshBuilder, rng: RandomNumberGenerator, pal: VLPalette, lod: int, opts: Dictionary) -> void
## Origin = centre of the trunk base on the ground, +Y up, 1 unit = 1 metre.
## opts.size (0..1) overrides the random size class (0 = sapling-ish, 1 = huge).


static func _size(rng: RandomNumberGenerator, opts: Dictionary) -> float:
	var s: float = opts.get("size", -1.0)
	if s < 0.0:
		s = rng.randf()
	return s


## Curved trunk path from the ground to `height`.
static func trunk_path(rng: RandomNumberGenerator, height: float, segments: int, lean: float, curve: float) -> PackedVector3Array:
	var path := PackedVector3Array()
	var dir := Vector2(rng.randf_range(-1, 1), rng.randf_range(-1, 1)).normalized() * lean
	var bend := Vector2(rng.randf_range(-1, 1), rng.randf_range(-1, 1)).normalized() * curve
	for i in segments + 1:
		var t := float(i) / segments
		var off := dir * t + bend * sin(t * PI) * 0.5
		path.append(Vector3(off.x, t * height, off.y))
	return path


static func _radii(count: int, r0: float, r1: float, flare := 1.35) -> PackedFloat32Array:
	var r := PackedFloat32Array()
	for i in count:
		var t := float(i) / (count - 1)
		var v := lerpf(r0, r1, pow(t, 0.8))
		if i == 0:
			v *= flare
		r.append(v)
	return r


static func _cols(count: int, c0: Color, c1: Color) -> PackedColorArray:
	var c := PackedColorArray()
	for i in count:
		c.append(c0.lerp(c1, float(i) / maxf(1.0, count - 1)))
	return c


## A branch from `start` heading along `dir`; returns its end point.
static func branch(b: VLMeshBuilder, rng: RandomNumberGenerator, start: Vector3, dir: Vector3, length: float, r0: float, sides: int, c0: Color, c1: Color, droop := 0.0) -> Vector3:
	var p := PackedVector3Array()
	var segs := 3
	for i in segs + 1:
		var t := float(i) / segs
		var pt := start + dir * length * t
		pt.y -= droop * t * t * length
		pt += Vector3(rng.randf_range(-1, 1), rng.randf_range(-0.5, 0.5), rng.randf_range(-1, 1)) * length * 0.06 * t
		p.append(pt)
	b.tube(p, _radii(segs + 1, r0, r0 * 0.35, 1.0), _cols(segs + 1, c0, c1), sides, false, true)
	return p[segs]


## Soft cloud canopy: blobs whose normals bend away from the canopy centre.
static func canopy_blob(b: VLMeshBuilder, rng: RandomNumberGenerator, pal: VLPalette, center: Vector3, canopy_center: Vector3, radius: float, subdiv: int, squash := 0.85, keys := [&"leaf_a", &"leaf_b", &"leaf_c"]) -> void:
	var c_bot := pal.cj(keys[0], rng).darkened(0.18)
	var c_top := pal.cj(keys[2], rng, 0.015, 0.05, 0.05).lerp(pal.c(keys[1]), 0.5)
	var r := Vector3(radius, radius * squash, radius) * rng.randf_range(0.92, 1.08)
	b.blob(center, r, subdiv, c_bot, c_top, rng, 0.12, false, canopy_center, 0.55)


# --------------------------------------------------------------------------- broadleaf

static func tree_oak(b: VLMeshBuilder, rng: RandomNumberGenerator, pal: VLPalette, lod: int, opts: Dictionary) -> void:
	var s := lerpf(0.75, 1.35, _size(rng, opts))
	var h := 4.6 * s
	var trunk_h := h * rng.randf_range(0.5, 0.6)
	b.wind_height = h
	b.flutter = 0.0
	var sides: int = [7, 5, 4][lod]
	var segs: int = [4, 3, 2][lod]
	b.surface(&"prop")
	var bark := pal.cj(&"bark", rng)
	var bark_d := pal.c(&"bark_dark")
	var path := trunk_path(rng, trunk_h, segs, 0.25 * s, 0.3 * s)
	var r0 := 0.26 * s
	b.tube(path, _radii(path.size(), r0, r0 * 0.55, 1.45), _cols(path.size(), bark_d, bark), sides, false, true, rng, 0.05)
	var top := path[path.size() - 1]
	var canopy_c := top + Vector3(0, h * 0.18, 0)
	var ends: Array[Vector3] = []
	if lod < 2:
		# root flares
		if lod == 0:
			for i in 4:
				var a := TAU * (float(i) + rng.randf_range(-0.2, 0.2)) / 4.0
				var d := Vector3(cos(a), 0, sin(a))
				b.tube(PackedVector3Array([d * r0 * 0.4 + Vector3(0, r0 * 1.4, 0), d * r0 * 1.6 + Vector3(0, 0.02, 0), d * r0 * 2.4 + Vector3(0, -0.05, 0)]), PackedFloat32Array([r0 * 0.45, r0 * 0.3, 0.0]), _cols(3, bark, bark_d), 4, false, false)
		var nb := rng.randi_range(3, 5) if lod == 0 else 3
		for i in nb:
			var a := TAU * (float(i) / nb) + rng.randf_range(-0.4, 0.4)
			var start_t := rng.randf_range(0.55, 0.9)
			var start := path[0].lerp(top, start_t)
			start.y = trunk_h * start_t
			var dir := Vector3(cos(a), rng.randf_range(0.6, 1.1), sin(a)).normalized()
			ends.append(branch(b, rng, start, dir, h * rng.randf_range(0.22, 0.32), r0 * 0.42, maxi(sides - 2, 3), bark, bark.lightened(0.05)))
	b.surface(&"foliage")
	b.flutter = 0.35
	var main_r := 1.55 * s
	canopy_blob(b, rng, pal, canopy_c, canopy_c, main_r, [2, 1, 1][lod], 0.82)
	if lod < 2:
		for e in ends:
			var r := main_r * rng.randf_range(0.6, 0.8)
			var cpos := e + Vector3(0, r * 0.25, 0)
			cpos = canopy_c + (cpos - canopy_c).limit_length(main_r * 1.05)
			canopy_blob(b, rng, pal, cpos, canopy_c, r, 1, 0.8)
		if lod == 0:
			# small top tuft for a rounder silhouette
			canopy_blob(b, rng, pal, canopy_c + Vector3(rng.randf_range(-0.3, 0.3), main_r * 0.6, rng.randf_range(-0.3, 0.3)), canopy_c, main_r * 0.62, 1, 0.85)
	else:
		canopy_blob(b, rng, pal, canopy_c + Vector3(main_r * 0.5, -main_r * 0.2, 0), canopy_c, main_r * 0.7, 0, 0.8)
		canopy_blob(b, rng, pal, canopy_c + Vector3(-main_r * 0.45, -main_r * 0.15, main_r * 0.3), canopy_c, main_r * 0.7, 0, 0.8)
	if bool(opts.get("fruit", false)) and lod < 2:
		b.surface(&"prop")
		b.cover = 0.0
		for i in 9:
			var dir := Vector3(rng.randf_range(-1, 1), rng.randf_range(-0.6, 0.4), rng.randf_range(-1, 1)).normalized()
			var pos := canopy_c + dir * main_r * 0.86
			b.blob(pos, Vector3.ONE * 0.11 * s, 0, pal.cj(&"fruit", rng).darkened(0.1), pal.c(&"fruit").lightened(0.15), null, 0.0, false)
		b.cover = 1.0


## Fruit tree variant of the oak (smaller, with fruit dots).
static func tree_fruit(b: VLMeshBuilder, rng: RandomNumberGenerator, pal: VLPalette, lod: int, opts: Dictionary) -> void:
	var o := opts.duplicate()
	o["size"] = lerpf(0.0, 0.45, _size(rng, opts))
	o["fruit"] = true
	tree_oak(b, rng, pal, lod, o)


# --------------------------------------------------------------------------- conifer

static func tree_pine(b: VLMeshBuilder, rng: RandomNumberGenerator, pal: VLPalette, lod: int, opts: Dictionary) -> void:
	var s := lerpf(0.7, 1.45, _size(rng, opts))
	var h := 6.0 * s
	b.wind_height = h
	b.surface(&"prop")
	var bark := pal.cj(&"bark", rng)
	var r0 := 0.2 * s
	b.cylinder(Vector3.ZERO, Vector3(0, h * 0.85, 0), r0 * 1.2, r0 * 0.3, [6, 5, 4][lod], pal.c(&"bark_dark"), bark, false)
	b.surface(&"foliage")
	b.flutter = 0.15
	var tiers: int = [5, 4, 2][lod] + (1 if s > 1.1 and lod == 0 else 0)
	var points: int = [10, 8, 6][lod]
	var base_y := h * 0.18
	var c_dark := pal.cj(&"conifer_a", rng)
	var c_light := pal.cj(&"conifer_b", rng)
	for t in tiers:
		var f := float(t) / tiers
		var y0 := lerpf(base_y, h * 0.78, f)
		var tier_h := (h - base_y) / tiers * 1.3
		var radius := lerpf(1.6, 0.5, f) * s * rng.randf_range(0.92, 1.06)
		cone_tier(b, rng, Vector3(0, y0, 0), radius, tier_h, points, c_dark.lerp(c_light, f * 0.5), c_light.lerp(pal.c(&"leaf_c"), 0.15 + f * 0.2), rng.randf() * TAU)
	# top spike
	cone_tier(b, rng, Vector3(0, h * 0.84, 0), 0.32 * s, h * 0.2, 5, c_light, c_light.lightened(0.1), 0.0)


## Jagged conifer cone tier (flat shaded, closed underside).
static func cone_tier(b: VLMeshBuilder, rng: RandomNumberGenerator, base: Vector3, radius: float, height: float, points: int, c_rim: Color, c_top: Color, rot: float) -> void:
	var apex := base + Vector3(0, height, 0)
	var under := base + Vector3(0, height * 0.22, 0)
	var rim: Array[Vector3] = []
	for i in points:
		var a := rot + TAU * float(i) / points
		var outer := (i % 2) == 0
		var r := radius * (1.0 if outer else 0.72) * rng.randf_range(0.92, 1.08)
		var droop := height * (0.22 if outer else 0.04)
		rim.append(base + Vector3(cos(a) * r, -droop, sin(a) * r))
	for i in points:
		var p0 := rim[i]
		var p1 := rim[(i + 1) % points]
		b.tri(p0, apex, p1, c_rim, c_top, c_rim)
		b.tri(p0, p1, under, c_rim.darkened(0.35), c_rim.darkened(0.35), c_rim.darkened(0.5))


# --------------------------------------------------------------------------- birch (Lepus white / black bark)

static func tree_birch(b: VLMeshBuilder, rng: RandomNumberGenerator, pal: VLPalette, lod: int, opts: Dictionary) -> void:
	var s := lerpf(0.7, 1.3, _size(rng, opts))
	var h := 5.6 * s
	b.wind_height = h
	b.surface(&"prop")
	var white := pal.c(&"bone").darkened(0.04)
	var ink := pal.c(&"ink").lightened(0.12)
	var segs: int = [7, 4, 2][lod]
	var sides: int = [6, 5, 4][lod]
	var path := trunk_path(rng, h * 0.8, segs, 0.35 * s, 0.25 * s)
	var r0 := 0.14 * s
	# hand-built tube so each quad can carry its own bark mark colour
	var radii := _radii(path.size(), r0, r0 * 0.5, 1.3)
	for i in path.size() - 1:
		for k in sides:
			var a0 := TAU * float(k) / sides
			var a1 := TAU * float(k + 1) / sides
			var mark := rng.randf() < (0.22 if i > 0 else 0.55)
			var col := ink if mark else white.lerp(pal.c(&"bark"), rng.randf() * 0.12)
			var p00 := path[i] + Vector3(cos(a0), 0, sin(a0)) * radii[i]
			var p01 := path[i] + Vector3(cos(a1), 0, sin(a1)) * radii[i]
			var p10 := path[i + 1] + Vector3(cos(a0), 0, sin(a0)) * radii[i + 1]
			var p11 := path[i + 1] + Vector3(cos(a1), 0, sin(a1)) * radii[i + 1]
			var n0 := Vector3(cos(a0), 0, sin(a0))
			var n1 := Vector3(cos(a1), 0, sin(a1))
			var i0 := b.vertex(p00, n0, col)
			var i1 := b.vertex(p01, n1, col)
			var i2 := b.vertex(p11, n1, col)
			var i3 := b.vertex(p10, n0, col)
			# (a increases clockwise from above -> flip)
			b.tri_idx(i0, i2, i1)
			b.tri_idx(i0, i3, i2)
	var top := path[path.size() - 1]
	b.surface(&"foliage")
	b.flutter = 0.6
	var clusters: int = [6, 4, 2][lod]
	var cc := top + Vector3(0, -h * 0.12, 0)
	for i in clusters:
		var f := float(i) / maxf(1.0, clusters - 1)
		var y := lerpf(h * 0.45, h * 0.92, f)
		var a := rng.randf() * TAU
		var off := Vector3(cos(a), 0, sin(a)) * rng.randf_range(0.25, 0.6) * s * (1.0 - f * 0.5)
		var pos := path[0].lerp(top, y / (h * 0.8)) + off
		pos.y = y
		canopy_blob(b, rng, pal, pos, cc, lerpf(1.0, 0.65, f) * s, 1 if lod < 2 else 0, 1.1, [&"leaf_a", &"birch_leaf", &"leaf_c"])


# --------------------------------------------------------------------------- palm

static func tree_palm(b: VLMeshBuilder, rng: RandomNumberGenerator, pal: VLPalette, lod: int, opts: Dictionary) -> void:
	var s := lerpf(0.75, 1.3, _size(rng, opts))
	var h := 5.2 * s
	b.wind_height = h
	b.surface(&"prop")
	var segs: int = [8, 5, 3][lod]
	var lean_dir := Vector3(rng.randf_range(-1, 1), 0, rng.randf_range(-1, 1)).normalized()
	var path := PackedVector3Array()
	var radii := PackedFloat32Array()
	var cols := PackedColorArray()
	var c_a := pal.cj(&"wood", rng).darkened(0.05)
	var c_b := pal.c(&"bark")
	for i in segs + 1:
		var t := float(i) / segs
		path.append(lean_dir * (t * t) * h * 0.35 + Vector3(0, t * h, 0))
		radii.append(lerpf(0.2, 0.13, t) * s * (1.25 if i == 0 else (1.06 if i % 2 == 0 else 1.0)))
		cols.append(c_a if i % 2 == 0 else c_b)
	b.tube(path, radii, cols, [6, 5, 4][lod], false, true)
	var top := path[segs]
	# coconuts
	if lod < 2:
		b.cover = 0.0
		for i in 3:
			var a := TAU * i / 3.0 + rng.randf()
			b.blob(top + Vector3(cos(a) * 0.16 * s, -0.12 * s, sin(a) * 0.16 * s), Vector3.ONE * 0.12 * s, 0, pal.c(&"wood_dark"), pal.c(&"wood"), null, 0.0, true)
		b.cover = 1.0
	b.surface(&"leaf")
	b.flutter = 0.5
	var fronds: int = [8, 6, 5][lod]
	for i in fronds:
		var a := TAU * float(i) / fronds + rng.randf_range(-0.2, 0.2)
		palm_frond(b, rng, pal, top, Vector3(cos(a), 0, sin(a)), 2.3 * s * rng.randf_range(0.85, 1.1), 0.36 * s, [6, 4, 3][lod])


static func palm_frond(b: VLMeshBuilder, rng: RandomNumberGenerator, pal: VLPalette, origin: Vector3, dir: Vector3, length: float, width: float, segs: int) -> void:
	var side := dir.cross(Vector3.UP).normalized()
	var c0 := pal.cj(&"leaf_a", rng)
	var c1 := pal.cj(&"leaf_c", rng)
	var lift := rng.randf_range(0.3, 0.6)
	var prev_c := -1
	var prev_l := -1
	var prev_r := -1
	for k in segs + 1:
		var t := float(k) / segs
		var center := origin + dir * length * t + Vector3(0, (lift * t - t * t * 1.1) * length * 0.55, 0)
		var w := width * sin(clampf(t * 1.15, 0.0, 1.0) * PI) * (1.0 if k < segs else 0.0) + 0.02
		var fold := Vector3(0, w * 0.35, 0)
		var col := c0.lerp(c1, t)
		var nrm := Vector3.UP
		var ic := b.vertex(center + fold * 0.2, nrm, col.lightened(0.08))
		var il := b.vertex(center - side * w - fold, nrm, col)
		var ir := b.vertex(center + side * w - fold, nrm, col)
		if prev_c >= 0:
			b.tri_idx(prev_c, il, prev_l)
			b.tri_idx(prev_c, ic, il)
			b.tri_idx(prev_c, ir, ic)
			b.tri_idx(prev_c, prev_r, ir)
		prev_c = ic
		prev_l = il
		prev_r = ir


# --------------------------------------------------------------------------- dead / snag

static func tree_dead(b: VLMeshBuilder, rng: RandomNumberGenerator, pal: VLPalette, lod: int, opts: Dictionary) -> void:
	var s := lerpf(0.7, 1.2, _size(rng, opts))
	var h := 4.2 * s
	b.wind_height = h * 2.0
	b.surface(&"prop")
	var c0 := pal.c(&"bark_dark").lerp(pal.c(&"rock"), 0.3)
	var c1 := pal.c(&"bark").lerp(pal.c(&"rock_light"), 0.35)
	var path := trunk_path(rng, h, [5, 3, 2][lod], 0.4 * s, 0.6 * s)
	var r0 := 0.22 * s
	b.tube(path, _radii(path.size(), r0, r0 * 0.25, 1.5), _cols(path.size(), c0, c1), [6, 5, 4][lod], false, true, rng, 0.08)
	if lod == 2:
		return
	var nb := rng.randi_range(4, 6) if lod == 0 else 3
	for i in nb:
		var t := rng.randf_range(0.35, 0.85)
		var idx := int(t * (path.size() - 1))
		var start := path[idx].lerp(path[mini(idx + 1, path.size() - 1)], 0.5)
		var a := rng.randf() * TAU
		var dir := Vector3(cos(a), rng.randf_range(0.2, 0.9), sin(a)).normalized()
		var e := branch(b, rng, start, dir, h * rng.randf_range(0.2, 0.35), r0 * 0.4, 4, c0, c1)
		if lod == 0 and rng.randf() < 0.7:
			var a2 := a + rng.randf_range(-1.0, 1.0)
			branch(b, rng, e - dir * 0.15, Vector3(cos(a2), rng.randf_range(0.3, 1.0), sin(a2)).normalized(), h * 0.12, r0 * 0.18, 3, c1, c1)


# --------------------------------------------------------------------------- abyss (Lepus accent)

static func tree_abyss(b: VLMeshBuilder, rng: RandomNumberGenerator, pal: VLPalette, lod: int, opts: Dictionary) -> void:
	var s := lerpf(0.8, 1.3, _size(rng, opts))
	var h := 5.0 * s
	b.wind_height = h
	b.surface(&"prop")
	var ink := pal.c(&"ink")
	var bark := ink.lerp(pal.c(&"accent"), 0.12)
	var path := trunk_path(rng, h * 0.65, [5, 3, 2][lod], 0.2 * s, 0.9 * s)
	var r0 := 0.24 * s
	b.tube(path, _radii(path.size(), r0, r0 * 0.4, 1.7), _cols(path.size(), ink, bark), [6, 5, 4][lod], false, true, rng, 0.1)
	var top := path[path.size() - 1]
	var tips: Array[Vector3] = []
	var nb: int = [5, 4, 3][lod]
	for i in nb:
		var a := TAU * float(i) / nb + rng.randf_range(-0.3, 0.3)
		var dir := Vector3(cos(a), rng.randf_range(0.35, 0.7), sin(a)).normalized()
		if lod < 2:
			tips.append(branch(b, rng, top - Vector3(0, 0.2, 0), dir, h * 0.32, r0 * 0.4, 4, ink, bark, 0.9))
		else:
			tips.append(top + Vector3(dir.x, 0.1, dir.z) * h * 0.28)
	# umbrella-like violet canopy layers
	b.surface(&"foliage")
	b.flutter = 0.3
	var layers: int = [3, 2, 1][lod]
	for l in layers:
		var y := top.y + 0.35 * s + l * 0.42 * s
		var r := (1.9 - l * 0.5) * s
		var c_low := pal.cj(&"leaf_a", rng).darkened(0.2)
		var c_hi := pal.cj(&"leaf_c", rng).lerp(pal.c(&"bone"), 0.15 * l)
		b.blob(Vector3(top.x, y, top.z), Vector3(r, r * 0.26, r), [2, 1, 1][lod], c_low, c_hi, rng, 0.1, lod > 0, Vector3(top.x, y - r, top.z), 0.4)
	# glowing hanging fruit (white-violet)
	if lod < 2:
		b.surface(&"glow")
		b.cover = 0.0
		for t in tips:
			var hang := t - Vector3(0, rng.randf_range(0.35, 0.6) * s, 0)
			b.blob(hang, Vector3(0.12, 0.16, 0.12) * s, 1 if lod == 0 else 0, pal.c(&"accent_glow"), pal.c(&"bone"), null, 0.0, false)
			b.surface(&"prop")
			b.cylinder(hang + Vector3(0, 0.1 * s, 0), t, 0.015, 0.015, 3, ink, ink, false)
			b.surface(&"glow")
		b.cover = 1.0


# --------------------------------------------------------------------------- giant mushroom

static func tree_mushroom(b: VLMeshBuilder, rng: RandomNumberGenerator, pal: VLPalette, lod: int, opts: Dictionary) -> void:
	var s := lerpf(0.7, 1.3, _size(rng, opts))
	var h := 3.6 * s
	b.wind_height = h * 3.0
	b.surface(&"prop")
	b.cover = 0.0
	var stem := pal.c(&"mushroom_stem")
	var path := trunk_path(rng, h, [4, 3, 2][lod], 0.4 * s, 0.5 * s)
	b.tube(path, _radii(path.size(), 0.26 * s, 0.2 * s, 1.4), _cols(path.size(), stem.darkened(0.15), stem), [8, 6, 4][lod], false, false)
	var top := path[path.size() - 1]
	var cap_r := 1.5 * s * rng.randf_range(0.9, 1.1)
	var cap := pal.cj(&"mushroom_cap", rng)
	# cap dome + gill underside
	b.blob(top + Vector3(0, 0.12 * s, 0), Vector3(cap_r, 0.62 * s, cap_r), [2, 1, 1][lod], cap.darkened(0.25), cap.lightened(0.12), rng, 0.04, false, top - Vector3(0, cap_r, 0), 0.3)
	b.cover = 0.0
	b.disc(top - Vector3(0, 0.02, 0), Vector3.DOWN, cap_r * 0.97, [12, 8, 6][lod], stem.darkened(0.35), stem.darkened(0.15))
	if lod < 2:
		var spots := 9 if lod == 0 else 5
		for i in spots:
			var a := rng.randf() * TAU
			var rr := rng.randf_range(0.15, 0.8) * cap_r
			var y := 0.12 * s + 0.62 * s * sqrt(maxf(0.0, 1.0 - (rr * rr) / (cap_r * cap_r))) * 0.98
			b.blob(top + Vector3(cos(a) * rr, y, sin(a) * rr), Vector3(0.14, 0.05, 0.14) * s * rng.randf_range(0.7, 1.3), 0, pal.c(&"bone"), pal.c(&"bone"), null, 0.0, true)
	b.cover = 1.0
