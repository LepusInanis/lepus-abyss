class_name ULGenLiquids
extends RefCounted
## Water, lava and ice: underground lakes, pools, waterfalls, lava pools / rivers / falls / cracks,
## basalt columns, magma vents, ice spikes, icicles, frozen pools, ice blocks, snow drifts,
## frost crystals. Liquid surfaces sit slightly below y = 0 so they read as recessed.


static func register(r: Callable) -> void:
	r.call(&"lake", "water", ULGenLiquids.lake, 3, [30.0, 60.0], &"floor", &"lake", 0.4)
	r.call(&"pool", "water", ULGenLiquids.pool, 3, [14.0, 30.0], &"floor", &"lake", 0.2)
	r.call(&"waterfall", "water", ULGenLiquids.waterfall, 2, [25.0, 55.0], &"floor", &"lake", 4.0)
	r.call(&"lava_pool", "lava", ULGenLiquids.lava_pool, 3, [25.0, 55.0], &"floor", &"lava", 0.4)
	r.call(&"lava_river", "lava", ULGenLiquids.lava_river, 2, [30.0, 60.0], &"floor", &"lava", 0.3)
	r.call(&"lava_fall", "lava", ULGenLiquids.lava_fall, 2, [25.0, 55.0], &"floor", &"lava", 4.0)
	r.call(&"lava_crack", "lava", ULGenLiquids.lava_crack, 3, [12.0, 28.0], &"floor", &"lava", 0.05)
	r.call(&"basalt_columns", "rock", ULGenLiquids.basalt_columns, 3, [18.0, 40.0], &"floor", &"lava", 2.0)
	r.call(&"magma_vent", "lava", ULGenLiquids.magma_vent, 2, [15.0, 35.0], &"floor", &"lava", 1.2)
	r.call(&"ice_spike", "ice", ULGenLiquids.ice_spike, 4, [15.0, 35.0], &"floor", &"ice", 2.5)
	r.call(&"icicles", "ice", ULGenLiquids.icicles, 3, [10.0, 24.0], &"ceiling", &"ice", 1.2)
	r.call(&"frozen_pool", "ice", ULGenLiquids.frozen_pool, 2, [20.0, 45.0], &"floor", &"ice", 0.2)
	r.call(&"ice_block", "ice", ULGenLiquids.ice_block, 3, [15.0, 35.0], &"floor", &"ice", 1.2)
	r.call(&"snow_drift", "ice", ULGenLiquids.snow_drift, 3, [12.0, 28.0], &"floor", &"ice", 0.5)
	r.call(&"frost_crystal", "ice", ULGenLiquids.frost_crystal, 3, [10.0, 24.0], &"floor", &"ice", 0.8)


static func D(lod: int, a: int, b: int, c: int) -> int:
	return [a, b, c][clampi(lod, 0, 2)]


## Irregular closed outline (radius per angle) used by lakes and pools.
static func outline(b: ULMeshBuilder, n: int, r: float, rough: float) -> PackedVector3Array:
	var pts := PackedVector3Array()
	for i in n:
		var a := TAU * i / n
		var d := Vector3(cos(a), 0, sin(a))
		var k := 1.0 + rough * b.n3(d * 0.6, 1.0) + rough * 0.5 * sin(a * 3.0 + r)
		pts.append(d * r * k)
	return pts


## Basin on a flat floor: a raised shore lip around a liquid surface that sits ABOVE y = 0, so
## it works on any flat ground without cutting a hole. Depth is suggested by colour (dark centre
## and the water shader's fresnel). surf: water, lava or glass (frozen). depth is kept for the
## bed tint only. Returns the outline (y = 0).
static func basin(b: ULMeshBuilder, pal: ULPalette, lod: int, r: float, depth: float, surf: StringName, liquid: Color, liquid_deep: Color, shore: Color, bed: Color, glow: float, rough := 0.18) -> PackedVector3Array:
	var n := D(lod, 28, 18, 12)
	var edge := outline(b, n, r, rough)
	var level := 0.07
	var lip_h := 0.15
	b.use(&"solid")
	var outer := PackedVector3Array()
	var lip := PackedVector3Array()
	var inner := PackedVector3Array()
	for p in edge:
		outer.append(p * (1.0 + 0.5 / maxf(r, 0.5)))
		lip.append(p * (1.0 + 0.12 / maxf(r, 0.5)) + Vector3(0, lip_h + 0.05 * b.n3(p, 2.0), 0))
		inner.append(p * 0.9 + Vector3(0, 0.02, 0))
	for i in n:
		var i1 := (i + 1) % n
		b.quad(outer[i], outer[i1], lip[i1], lip[i], shore.darkened(0.15), shore.lightened(0.08))
		b.quad(lip[i], lip[i1], inner[i1], inner[i], shore.lightened(0.05), bed)
	b.flat(PackedVector3Array([Vector3(0, 0.02, 0)] + Array(inner) + [inner[0]]), bed.lerp(liquid_deep, clampf(depth * 0.5, 0.0, 1.0)))
	# liquid surface (deep colour in the centre, lighter towards the shore)
	b.use(surf)
	b.glow = glow
	for i in n:
		var i1 := (i + 1) % n
		var c := Vector3(0, level, 0)
		var m0 := edge[i] * 0.55 + Vector3(0, level, 0)
		var m1 := edge[i1] * 0.55 + Vector3(0, level, 0)
		var e0 := edge[i] * 0.97 + Vector3(0, level, 0)
		var e1 := edge[i1] * 0.97 + Vector3(0, level, 0)
		b.tri_out(c, m0, m1, Vector3(0, -1, 0), liquid_deep, liquid_deep.lerp(liquid, 0.5), liquid_deep.lerp(liquid, 0.5))
		b.tri_out(m0, e0, e1, Vector3(0, -1, 0), liquid_deep.lerp(liquid, 0.5), liquid, liquid)
		b.tri_out(m0, e1, m1, Vector3(0, -1, 0), liquid_deep.lerp(liquid, 0.5), liquid, liquid_deep.lerp(liquid, 0.5))
	b.glow = 0.0
	b.use(&"solid")
	return edge


static func lake(b: ULMeshBuilder, pal: ULPalette, lod: int, v: int, o: Dictionary) -> void:
	var r: float = float(o.get("radius", [4.0, 6.0, 8.0][v % 3]))
	var edge := basin(b, pal, lod, r, 0.9, &"water", pal.water, pal.water_deep, pal.floor_alt, pal.floor_alt.darkened(0.3), 0.15)
	# shore stones and a few glowing reeds
	var n := D(lod, 14, 8, 4)
	for i in n:
		var p: Vector3 = edge[b.rng.randi() % edge.size()] * b.rng.randf_range(1.0, 1.15)
		var s := b.rng.randf_range(0.18, 0.5)
		b.blob(p + Vector3(0, s * 0.3, 0), Vector3(s, s * 0.6, s * 0.85), 7, 4, 0.2, 1.5, pal.rock_dark, pal.rock_light, Basis(Vector3.UP, b.rng.randf() * TAU), 0.0)
	if lod < 2:
		b.use(&"foliage")
		for i in D(lod, 18, 8, 0):
			var p: Vector3 = edge[b.rng.randi() % edge.size()] * b.rng.randf_range(0.9, 1.0)
			var h := b.rng.randf_range(0.4, 0.9)
			b.glow = 0.0
			b.tube(PackedVector3Array([p + Vector3(0, 0.06, 0), p + Vector3(0.03, h, 0.02)]), [0.015, 0.008], [pal.plant], 3, false, false)
			b.glow = 0.85
			b.blob(p + Vector3(0.03, h, 0.02), Vector3(0.03, 0.06, 0.03), 5, 3, 0.0, 1.0, pal.plant_glow, pal.glow2)
		b.glow = 0.0
	if lod == 0:
		b.light(Vector3(0, 0.6, 0), pal.glow, pal.light_energy * 0.7, r * 1.3, 1)
		b.emitter(&"bubble", Vector3(0, 0.08, 0), Vector3(r * 0.5, 0.05, r * 0.5))


static func pool(b: ULMeshBuilder, pal: ULPalette, lod: int, v: int, _o: Dictionary) -> void:
	var r := 0.8 + v * 0.5
	basin(b, pal, lod, r, 0.3, &"water", pal.water, pal.water_deep, pal.rock, pal.rock_dark, 0.1, 0.25)


## Waterfall from a ledge 4 m up into a splash pool; anchor at the pool centre.
static func waterfall(b: ULMeshBuilder, pal: ULPalette, lod: int, v: int, _o: Dictionary) -> void:
	var h := 4.0 + v * 1.5
	_fall(b, pal, lod, h, 1.0 + v * 0.4, &"water", pal.water.lightened(0.3), pal.water, 0.2)
	basin(b, pal, lod, 1.8 + v * 0.4, 0.5, &"water", pal.water, pal.water_deep, pal.rock, pal.rock_dark, 0.15)
	if lod == 0:
		b.emitter(&"drip", Vector3(0, 0.3, -1.0), Vector3(0.6, 0.2, 0.3))


## Ledge + falling sheet. Shared by water and lava falls.
static func _fall(b: ULMeshBuilder, pal: ULPalette, lod: int, h: float, w: float, surf: StringName, top: Color, bottom: Color, glow: float) -> void:
	b.use(&"solid")
	# rock ledge / cliff behind
	b.blob(Vector3(0, h * 0.5, -1.6), Vector3(w + 1.2, h * 0.58, 0.9), D(lod, 12, 9, 6), D(lod, 9, 6, 4), 0.2, 0.6, pal.rock_dark, pal.rock_light, Basis.IDENTITY, 0.0)
	b.blob(Vector3(0, h, -0.9), Vector3(w * 0.9, 0.3, 0.6), D(lod, 9, 7, 5), 4, 0.15, 1.0, pal.rock, pal.rock_light)
	b.use(surf)
	var segs := D(lod, 10, 6, 4)
	var cols := D(lod, 4, 3, 2)
	var prev := []
	for i in segs + 1:
		var t := float(i) / segs
		var y := h * (1.0 - t)
		var z := -0.6 + 0.8 * t * t - 0.25
		var row := []
		for j in cols + 1:
			var x := lerpf(-w * 0.5, w * 0.5, float(j) / cols) * (1.0 + 0.25 * t)
			row.append(Vector3(x, y, z))
		if i > 0:
			b.glow = glow + 0.25 * t
			for j in cols:
				b.quad(prev[j], prev[j + 1], row[j + 1], row[j], top.lerp(bottom, t - 1.0 / segs), top.lerp(bottom, t))
				b.quad(prev[j], row[j], row[j + 1], prev[j + 1], top.lerp(bottom, t - 1.0 / segs), top.lerp(bottom, t))
		prev = row
	b.glow = 0.0
	b.use(&"solid")


static func lava_pool(b: ULMeshBuilder, pal: ULPalette, lod: int, v: int, o: Dictionary) -> void:
	var r: float = float(o.get("radius", [2.0, 3.5, 5.0][v % 3]))
	var edge := basin(b, pal, lod, r, 0.4, &"lava", pal.water, pal.water_deep, pal.rock, pal.rock_dark, 1.0, 0.22)
	# cooled crust plates floating on the surface
	b.use(&"solid")
	for i in D(lod, 6, 3, 0) + v:
		var a := b.rng.randf() * TAU
		var p := Vector3(cos(a) * r * b.rng.randf_range(0.1, 0.6), 0.08, sin(a) * r * b.rng.randf_range(0.1, 0.6))
		var s := b.rng.randf_range(0.25, 0.6)
		b.blob(p, Vector3(s, 0.06, s * 0.8), 7, 3, 0.25, 2.0, pal.rock_dark, pal.rock, Basis(Vector3.UP, a), 0.05)
	if lod == 0:
		b.light(Vector3(0, 0.8, 0), pal.light_color, pal.light_energy * 1.2, r * 2.0 + 2.0, 2)
		b.emitter(&"ember", Vector3(0, 0.3, 0), Vector3(r * 0.6, 0.3, r * 0.6))


## Lava river: a channel along X (length 10 m by default) with banks; tile end-to-end.
static func lava_river(b: ULMeshBuilder, pal: ULPalette, lod: int, v: int, o: Dictionary) -> void:
	var length: float = float(o.get("length", 10.0))
	var w := 1.4 + v * 0.6
	var segs := D(lod, 16, 10, 6)
	var lp := []
	var rp := []
	for i in segs + 1:
		var t := float(i) / segs
		var x := lerpf(-length * 0.5, length * 0.5, t)
		var z := sin(t * PI * 1.5 + v) * 0.8 * (1.0 if i > 0 and i < segs else 0.0)
		var ww := w * (1.0 + 0.2 * b.n3(Vector3(x, 0, 0), 0.3))
		lp.append(Vector3(x, 0, z - ww * 0.5))
		rp.append(Vector3(x, 0, z + ww * 0.5))
	b.use(&"lava")
	b.glow = 1.0
	for i in segs:
		b.tri_out(lp[i] + Vector3(0, 0.06, 0), lp[i + 1] + Vector3(0, 0.06, 0), rp[i + 1] + Vector3(0, 0.06, 0), Vector3(0, -2, 0), pal.water)
		b.tri_out(lp[i] + Vector3(0, 0.06, 0), rp[i + 1] + Vector3(0, 0.06, 0), rp[i] + Vector3(0, 0.06, 0), Vector3(0, -2, 0), pal.water)
	b.glow = 0.0
	b.use(&"solid")
	for side in [lp, rp]:
		var sgn := -1.0 if side == lp else 1.0
		for i in segs:
			var a: Vector3 = side[i]
			var c: Vector3 = side[i + 1]
			var out := Vector3(0, 0, sgn * 0.7)
			b.quad(a + Vector3(0, 0.02, 0), c + Vector3(0, 0.02, 0), c + Vector3(0, 0.16, 0) + out * 0.3, a + Vector3(0, 0.16, 0) + out * 0.3, pal.rock_dark, pal.rock)
			b.quad(a + Vector3(0, 0.16, 0) + out * 0.3, c + Vector3(0, 0.16, 0) + out * 0.3, c + out, a + out, pal.rock, pal.floor_col)
	if lod == 0:
		b.light(Vector3(0, 0.8, 0), pal.light_color, pal.light_energy, length * 0.6, 1)
		b.emitter(&"ember", Vector3(0, 0.2, 0), Vector3(length * 0.45, 0.2, w * 0.4))


static func lava_fall(b: ULMeshBuilder, pal: ULPalette, lod: int, v: int, _o: Dictionary) -> void:
	var h := 4.0 + v * 1.5
	_fall(b, pal, lod, h, 0.9 + v * 0.3, &"lava", pal.accent2, pal.water, 0.9)
	basin(b, pal, lod, 1.6 + v * 0.4, 0.4, &"lava", pal.water, pal.water_deep, pal.rock, pal.rock_dark, 1.0)
	if lod == 0:
		b.light(Vector3(0, h * 0.5, 0.2), pal.light_color, pal.light_energy * 1.2, 7.0, 2)
		b.emitter(&"ember", Vector3(0, 0.4, 0), Vector3(1.0, 0.4, 1.0))


## Glowing fissure in the floor; good for scattering.
static func lava_crack(b: ULMeshBuilder, pal: ULPalette, lod: int, v: int, _o: Dictionary) -> void:
	var l := 1.5 + v * 0.8
	var n := D(lod, 9, 6, 4)
	var pts := PackedVector3Array()
	for i in n + 1:
		var t := float(i) / n
		pts.append(Vector3(lerpf(-l * 0.5, l * 0.5, t), 0.0, b.n3(Vector3(t * 3.0, v, 0), 1.0) * 0.4))
	b.use(&"lava")
	b.glow = 1.0
	for i in n:
		var w0 := 0.12 * sin(PI * float(i) / n) + 0.02
		var w1 := 0.12 * sin(PI * float(i + 1) / n) + 0.02
		b.quad(pts[i] + Vector3(0, 0.005, -w0), pts[i + 1] + Vector3(0, 0.005, -w1), pts[i + 1] + Vector3(0, 0.005, w1), pts[i] + Vector3(0, 0.005, w0), pal.water)
	b.glow = 0.0
	b.use(&"solid")
	for i in n:
		var w0 := 0.12 * sin(PI * float(i) / n) + 0.02
		for sgn: float in [-1.0, 1.0]:
			b.blob(pts[i] + Vector3(0, 0.0, sgn * (w0 + 0.08)), Vector3(0.16, 0.05, 0.1), 5, 3, 0.2, 2.0, pal.rock_dark, pal.floor_alt, Basis.IDENTITY, 0.0)


## Hexagonal basalt column group (stepped tops, glowing joints in the lava biome).
static func basalt_columns(b: ULMeshBuilder, pal: ULPalette, lod: int, v: int, _o: Dictionary) -> void:
	b.use(&"solid")
	var rings := 1 + v
	var r := 0.32
	var cells := [Vector2i.ZERO]
	for q in range(-rings, rings + 1):
		for s in range(-rings, rings + 1):
			if Vector2i(q, s) != Vector2i.ZERO and absi(q + s) <= rings:
				cells.append(Vector2i(q, s))
	var keep := cells.size() if lod == 0 else (cells.size() * 2) / 3 if lod == 1 else cells.size() / 3 + 1
	for idx in keep:
		var c: Vector2i = cells[idx]
		var p := Vector3(r * 1.75 * (c.x + c.y * 0.5), 0, r * 1.52 * c.y)
		var d := p.length()
		var h := maxf(0.3, 2.0 + v * 0.6 - d * 1.1 + b.rng.randf_range(-0.35, 0.35))
		b.cylinder(Vector3(p.x, 0, p.z), Vector3(p.x, h, p.z), r * 0.97, r * 0.95, 6, pal.rock_dark, pal.rock, true)
		b.disc(Vector3(p.x, h + 0.001, p.z), r * 0.95, 6, pal.rock_light, pal.rock)
		if pal.name == &"lava" and lod < 2 and b.rng.randf() < 0.3:
			b.use(&"lava")
			b.glow = 1.0
			b.disc(Vector3(p.x, h + 0.01, p.z), r * 0.45, 6, pal.water)
			b.glow = 0.0
			b.use(&"solid")


static func magma_vent(b: ULMeshBuilder, pal: ULPalette, lod: int, v: int, _o: Dictionary) -> void:
	var h := 0.8 + v * 0.5
	b.use(&"solid")
	var prof := func(t: float) -> float: return 1.0 - 0.6 * t
	b.spike(Vector3.ZERO, Vector3(0, h, 0), 0.9 + v * 0.2, D(lod, 12, 9, 6), D(lod, 5, 4, 2), [pal.rock_dark, pal.rock, pal.floor_alt], 0.2, 0.0, prof)
	b.use(&"lava")
	b.glow = 1.0
	b.disc(Vector3(0, h + 0.01, 0), (0.9 + v * 0.2) * 0.4 * 0.95, D(lod, 12, 9, 6), pal.accent2, pal.water)
	b.glow = 0.0
	if lod < 2:
		for i in 3:
			var a := TAU * i / 3.0 + 0.4
			b.tube(PackedVector3Array([Vector3(cos(a) * 0.4, h * 0.95, sin(a) * 0.4), Vector3(cos(a) * 0.75, h * 0.45, sin(a) * 0.75), Vector3(cos(a) * 1.0, 0.03, sin(a) * 1.0)]), [0.05, 0.06, 0.04], [pal.water], 4, false, false)
	b.use(&"solid")
	if lod == 0:
		b.light(Vector3(0, h + 0.5, 0), pal.light_color, pal.light_energy, 5.0, 1)
		b.emitter(&"ember", Vector3(0, h + 0.4, 0), Vector3(0.25, 0.4, 0.25))


static func ice_spike(b: ULMeshBuilder, pal: ULPalette, lod: int, v: int, _o: Dictionary) -> void:
	var h: float = [0.9, 1.6, 2.4, 3.2][v % 4]
	b.use(&"glass")
	b.glow = 0.25
	var n := D(lod, 4, 3, 1) + v / 2
	for i in n:
		var a := b.rng.randf() * TAU
		var tilt := 0.0 if i == 0 else b.rng.randf_range(0.2, 0.6)
		var dir := Vector3(cos(a) * tilt, 1, sin(a) * tilt).normalized()
		var l := h * (1.0 if i == 0 else b.rng.randf_range(0.35, 0.7))
		b.prism(Vector3(cos(a), 0, sin(a)) * (0.0 if i == 0 else h * 0.12) - dir * 0.05, dir, l * 0.16, l, 6 if lod == 0 else 5, pal.accent, pal.accent2, 0.35)
	b.glow = 0.0
	b.use(&"solid")
	b.blob(Vector3.ZERO, Vector3(h * 0.35, h * 0.08, h * 0.3), D(lod, 9, 7, 5), 3, 0.2, 1.5, pal.floor_col, pal.floor_alt, Basis.IDENTITY, 0.0)


static func icicles(b: ULMeshBuilder, pal: ULPalette, lod: int, v: int, _o: Dictionary) -> void:
	var n := D(lod, 9, 6, 4) + v * 2
	b.use(&"glass")
	b.glow = 0.3
	var prof := func(t: float) -> float: return pow(1.0 - t, 1.4)
	for i in n:
		var p := Vector3(b.rng.randf_range(-0.8, 0.8), 0.02, b.rng.randf_range(-0.25, 0.25))
		var l := b.rng.randf_range(0.25, 1.2)
		b.spike(p, p + Vector3(b.rng.randf_range(-0.03, 0.03), -l, 0), 0.05 + l * 0.05, 5 if lod == 0 else 4, 3 if lod == 0 else 2, [pal.accent2, pal.accent], 0.15, 0.0, prof)
	b.glow = 0.0
	b.use(&"solid")
	b.blob(Vector3(0, 0.02, 0), Vector3(1.0, 0.08, 0.35), D(lod, 9, 7, 5), 3, 0.2, 2.0, pal.floor_alt, pal.floor_col)


static func frozen_pool(b: ULMeshBuilder, pal: ULPalette, lod: int, v: int, _o: Dictionary) -> void:
	var r := 2.0 + v * 1.4
	var edge := basin(b, pal, lod, r, 0.5, &"glass", pal.water.lightened(0.15), pal.water_deep, pal.floor_alt, pal.water_deep, 0.18, 0.2)
	# frost cracks on the ice
	b.use(&"solid")
	b.glow = 0.4
	for i in D(lod, 6, 3, 0):
		var a := b.rng.randf() * TAU
		var p0 := Vector3(cos(a), 0, sin(a)) * r * b.rng.randf_range(0.0, 0.3)
		var p1 := Vector3(cos(a + 0.4), 0, sin(a + 0.4)) * r * b.rng.randf_range(0.5, 0.85)
		var dir := (p1 - p0).normalized()
		var side := Vector3(-dir.z, 0, dir.x) * 0.02
		b.quad(p0 + side + Vector3(0, 0.075, 0), p1 + side + Vector3(0, 0.075, 0), p1 - side + Vector3(0, 0.075, 0), p0 - side + Vector3(0, 0.075, 0), pal.accent2)
	b.glow = 0.0
	for i in D(lod, 8, 4, 2):
		var p: Vector3 = edge[b.rng.randi() % edge.size()] * b.rng.randf_range(1.0, 1.1)
		var s := b.rng.randf_range(0.2, 0.45)
		b.blob(p, Vector3(s, s * 0.45, s), 7, 4, 0.2, 1.5, pal.floor_col, pal.floor_alt, Basis.IDENTITY, 0.0)


static func ice_block(b: ULMeshBuilder, pal: ULPalette, lod: int, v: int, _o: Dictionary) -> void:
	b.use(&"glass")
	b.glow = 0.2
	var s := 0.6 + v * 0.3
	var basis := Basis(Vector3.UP, b.rng.randf() * TAU) * Basis(Vector3.RIGHT, b.rng.randf_range(-0.15, 0.15))
	b.box(Vector3(0, s * 0.5, 0), Vector3(s * 1.2, s, s), pal.accent, basis, pal.accent2)
	if lod < 2:
		b.box(Vector3(s * 0.7, s * 0.3, s * 0.3), Vector3(s * 0.6, s * 0.6, s * 0.55), pal.accent.darkened(0.1), Basis(Vector3.UP, 0.6), pal.accent2)
	b.glow = 0.0
	b.use(&"solid")
	b.blob(Vector3(0, s * 1.0, 0), Vector3(s * 0.55, s * 0.12, s * 0.45), 8, 3, 0.15, 2.0, pal.floor_alt, pal.floor_alt.lightened(0.1), basis)


static func snow_drift(b: ULMeshBuilder, pal: ULPalette, lod: int, v: int, _o: Dictionary) -> void:
	b.use(&"solid")
	var n := 2 + v
	for i in n:
		var p := Vector3(b.rng.randf_range(-0.8, 0.8), 0, b.rng.randf_range(-0.5, 0.5))
		var s := b.rng.randf_range(0.6, 1.2)
		b.blob(p, Vector3(s, s * 0.35, s * 0.7), D(lod, 10, 8, 6), D(lod, 5, 4, 3), 0.12, 0.8, pal.floor_col, pal.floor_alt, Basis(Vector3.UP, b.rng.randf() * TAU), 0.0)


## Branching frost crystal "flower": delicate star of thin glowing prisms.
static func frost_crystal(b: ULMeshBuilder, pal: ULPalette, lod: int, v: int, _o: Dictionary) -> void:
	b.use(&"glass")
	var arms := D(lod, 7, 5, 4) + v
	for i in arms:
		var a := TAU * i / arms + b.rng.randf_range(-0.2, 0.2)
		var dir := Vector3(cos(a) * 0.7, 1.0, sin(a) * 0.7).normalized()
		var l := b.rng.randf_range(0.4, 0.8)
		b.glow = 0.55
		b.prism(Vector3.ZERO, dir, 0.035, l, 4, pal.accent, pal.glow, 0.4)
		if lod == 0:
			var mid := dir * l * 0.5
			b.prism(mid, (dir + Vector3(cos(a + 1.2), 0, sin(a + 1.2))).normalized(), 0.02, l * 0.35, 4, pal.accent2, pal.glow, 0.4)
	b.glow = 0.0
	if lod == 0:
		b.light(Vector3(0, 0.6, 0), pal.glow, pal.light_energy * 0.5, 2.5, 0)
