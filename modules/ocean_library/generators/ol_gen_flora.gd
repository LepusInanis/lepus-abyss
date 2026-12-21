class_name OLGenFlora
extends RefCounted
## Tropical and coastal vegetation above water, seagrass, seaweed and kelp below.
## Every plant writes UV2.x sway weights (0 at the root, 1 at the tips): the foliage shader sways
## them with the wind above the waterline and with a slow current below it.

static func register(r: Callable) -> void:
	r.call(&"palm", "flora", OLGenFlora.palm, 4, [35.0, 80.0], &"ground", &"tropical", 7.5)
	r.call(&"palm_cluster", "flora", OLGenFlora.palm_cluster, 2, [40.0, 90.0], &"ground", &"tropical", 7.0)
	r.call(&"banana_plant", "flora", OLGenFlora.banana_plant, 3, [22.0, 50.0], &"ground", &"tropical", 2.6)
	r.call(&"fern", "flora", OLGenFlora.fern, 3, [15.0, 35.0], &"ground", &"tropical", 1.0)
	r.call(&"flower_bush", "flora", OLGenFlora.flower_bush, 3, [18.0, 40.0], &"ground", &"tropical", 1.2)
	r.call(&"beach_grass", "flora", OLGenFlora.beach_grass, 3, [12.0, 28.0], &"ground", &"temperate", 0.7)
	r.call(&"seagrass", "flora", OLGenFlora.seagrass, 3, [12.0, 28.0], &"ground", &"tropical", 0.6)
	r.call(&"kelp", "flora", OLGenFlora.kelp, 3, [30.0, 70.0], &"ground", &"temperate", 9.0)
	r.call(&"seaweed", "flora", OLGenFlora.seaweed, 3, [15.0, 35.0], &"ground", &"temperate", 1.1)
	r.call(&"sea_lily", "flora", OLGenFlora.sea_lily, 2, [15.0, 35.0], &"ground", &"abyss", 1.4)


static func D(lod: int, a: int, b: int, c: int) -> int:
	return [a, b, c][clampi(lod, 0, 2)]


## Sway weight that grows with height: anim_fn helper.
static func height_weight(y0: float, y1: float, power := 1.5) -> Callable:
	return func(p: Vector3) -> Vector2: return Vector2(pow(clampf((p.y - y0) / maxf(y1 - y0, 0.01), 0.0, 1.0), power), 0.0)


## Fan of thin blades from base (grass, seagrass, small seaweed). Double-sided, tips sway.
static func blades(b: OLMeshBuilder, base: Vector3, count: int, h: float, w: float, col: Color, col_tip: Color, rot := 0.0, curl := 0.35) -> void:
	for i in count:
		var a := rot + TAU * i / count + b.rng.randf_range(-0.3, 0.3)
		var d := Vector3(cos(a), 0, sin(a))
		var side := Vector3(-d.z, 0, d.x) * w
		var hh := h * b.rng.randf_range(0.65, 1.1)
		var lean := d * hh * curl * b.rng.randf_range(0.6, 1.2)
		var p0 := base + d * w
		var p1 := base + d * w + lean * 0.4 + Vector3(0, hh * 0.55, 0)
		var p2 := base + d * w + lean + Vector3(0, hh, 0)
		var c1 := col.lerp(col_tip, 0.5)
		b.anim_fn = func(q: Vector3) -> Vector2: return Vector2(clampf((q.y - base.y) / hh, 0.0, 1.0), 0.0)
		b.quad(p0 - side, p0 + side, p1 + side * 0.7, p1 - side * 0.7, col, c1)
		b.tri(p1 - side * 0.7, p1 + side * 0.7, p2, c1, c1, col_tip)
		b.anim_fn = Callable()
	b.anim = Vector2.ZERO


## Arched frond (palm leaf, fern, banana leaf) as a double-sided ribbon with leaflet notches.
## from p along horizontal dir; droop bends it down. Weights from anim_w0 (base) to 1 (tip).
static func frond(b: OLMeshBuilder, p: Vector3, dir: Vector3, length: float, width: float, droop: float, segs: int, col: Color, col_tip: Color, rise := 0.35, notched := true, anim_w0 := 0.2) -> void:
	dir = Vector3(dir.x, 0, dir.z).normalized()
	var side := Vector3(-dir.z, 0, dir.x)
	var prev_c := p
	var prev_l := p
	var prev_r := p
	for i in range(1, segs + 1):
		var t := float(i) / segs
		var c := p + dir * length * t + Vector3.UP * (rise * length * t - droop * length * t * t)
		var wd := width * sin(PI * minf(t * 1.15, 1.0)) * (0.65 if notched and i % 2 == 0 else 1.0)
		var tilt := Vector3.DOWN * wd * 0.35   # leaflets angle down: a "V" cross-section
		var l := c - side * wd + tilt
		var r := c + side * wd + tilt
		var ca := col.lerp(col_tip, float(i - 1) / segs)
		var cb := col.lerp(col_tip, t)
		var w0 := lerpf(anim_w0, 1.0, float(i - 1) / segs)
		var w1 := lerpf(anim_w0, 1.0, t)
		b.anim_fn = func(q: Vector3) -> Vector2: return Vector2(w0 if (q - prev_c).length_squared() < (q - c).length_squared() else w1, 0.0)
		# foliage material is double-sided (cull_disabled): one face per triangle
		b.tri(prev_c, l, prev_l, ca, cb, ca)
		b.tri(prev_c, c, l, ca, cb, cb)
		b.tri(prev_c, r, c, ca, cb, cb)
		b.tri(prev_c, prev_r, r, ca, ca, cb)
		prev_c = c
		prev_l = l
		prev_r = r
	b.anim_fn = Callable()


## Leaning coconut palm with a ringed trunk, crown of drooping fronds and coconuts.
## v: 0 tall lean, 1 short straight, 2 double curve, 3 young palm.
static func palm(b: OLMeshBuilder, pal: OLPalette, lod: int, v: int, o: Dictionary) -> void:
	var h: float = [7.5, 5.0, 8.5, 3.2][v % 4] * float(o.get("scale", 1.0))
	var lean_a := b.rng.randf() * TAU
	var lean_d := Vector3(cos(lean_a), 0, sin(lean_a))
	var lean: float = [0.28, 0.08, 0.2, 0.15][v % 4]
	var n := D(lod, 9, 5, 3)
	var pts := PackedVector3Array()
	var radii := []
	var cols := []
	for i in n + 1:
		var t := float(i) / n
		var bend := lean * h * t * t + (sin(t * PI) * 0.6 if v % 4 == 2 else 0.0)
		pts.append(lean_d * bend + Vector3(0, t * h, 0))
		radii.append(lerpf(0.24, 0.15, t) * (1.0 if v % 4 != 3 else 0.7) * (1.15 if i % 2 == 0 and lod == 0 else 1.0))
		cols.append(pal.wood.lerp(pal.wood_dark, 0.35 if i % 2 == 0 else 0.0).lightened(0.12 * t))
	b.use(&"foliage")
	b.anim_fn = func(p: Vector3) -> Vector2: return Vector2(0.25 * pow(clampf(p.y / h, 0.0, 1.0), 2.0), 0.0)
	b.tube(pts, radii, cols, D(lod, 7, 5, 4), false, true)
	b.anim_fn = Callable()
	var top := pts[pts.size() - 1]
	# coconuts
	if lod < 2:
		b.anim = Vector2(0.25, 0)
		for i in 3 + v % 2:
			var a := TAU * i / 3.0 + 0.4
			b.blob(top + Vector3(cos(a) * 0.22, -0.25, sin(a) * 0.22), Vector3.ONE * 0.15, 6, 4, 0.0, 1.0, pal.wood_dark, pal.wood.lerp(pal.grass, 0.4))
		b.anim = Vector2.ZERO
	var fronds := D(lod, 9, 7, 5) - (2 if v % 4 == 3 else 0)
	var fl := h * 0.42 + 1.2
	for i in fronds:
		var a := TAU * i / fronds + b.rng.randf_range(-0.2, 0.2)
		var d := Vector3(cos(a), 0, sin(a))
		frond(b, top + Vector3(0, 0.05, 0), d, fl * b.rng.randf_range(0.85, 1.1), 0.42, b.rng.randf_range(0.75, 1.05), D(lod, 7, 4, 3), pal.jungle, pal.grass.lightened(0.1), 0.55, lod < 2, 0.25)


static func palm_cluster(b: OLMeshBuilder, pal: OLPalette, lod: int, v: int, o: Dictionary) -> void:
	var cnt := 2 + v
	for i in cnt:
		var a := TAU * i / cnt + b.rng.randf_range(-0.4, 0.4)
		b.xform = Transform3D(Basis(Vector3.UP, b.rng.randf() * TAU), Vector3(cos(a), 0, sin(a)) * (0.0 if i == 0 else b.rng.randf_range(0.9, 1.6)))
		palm(b, pal, lod, [0, 2, 1, 3][i % 4], {"scale": 1.0 if i == 0 else b.rng.randf_range(0.6, 0.9)})
	b.xform = Transform3D.IDENTITY
	if lod < 2:
		b.use(&"foliage")
		blades(b, Vector3.ZERO, D(lod, 10, 6, 0), 0.6, 0.05, pal.jungle.darkened(0.2), pal.grass)
	b.use(&"solid")


## Broad-leaf banana-like plant with a few huge paddle leaves.
static func banana_plant(b: OLMeshBuilder, pal: OLPalette, lod: int, v: int, _o: Dictionary) -> void:
	var h := 1.4 + v * 0.35
	b.use(&"foliage")
	b.anim_fn = func(p: Vector3) -> Vector2: return Vector2(0.15 * clampf(p.y / h, 0.0, 1.0), 0.0)
	b.cylinder(Vector3.ZERO, Vector3(0, h, 0), 0.16, 0.1, D(lod, 6, 5, 4), pal.jungle.darkened(0.25), pal.grass.darkened(0.1), false)
	b.anim_fn = Callable()
	var leaves := D(lod, 7, 5, 4)
	for i in leaves:
		var a := TAU * i / leaves * 1.0 + b.rng.randf_range(-0.3, 0.3)
		frond(b, Vector3(0, h * b.rng.randf_range(0.8, 1.0), 0), Vector3(cos(a), 0, sin(a)), 1.4 + v * 0.2, 0.32, 0.7, D(lod, 5, 3, 2), pal.jungle, pal.jungle.lerp(pal.grass, 0.6), 0.9, false, 0.15)


static func fern(b: OLMeshBuilder, pal: OLPalette, lod: int, v: int, _o: Dictionary) -> void:
	b.use(&"foliage")
	var cnt := D(lod, 9, 6, 4) + v
	for i in cnt:
		var a := TAU * i / cnt + b.rng.randf_range(-0.2, 0.2)
		frond(b, Vector3(0, 0.05, 0), Vector3(cos(a), 0, sin(a)), 0.8 + v * 0.15, 0.14, 0.9, D(lod, 6, 4, 3), pal.jungle.darkened(0.1), pal.grass, 1.0, true, 0.0)


## Shrub of glossy leaves crowned with large five-petal flowers (hibiscus-like, original shapes).
static func flower_bush(b: OLMeshBuilder, pal: OLPalette, lod: int, v: int, _o: Dictionary) -> void:
	var r := 0.55 + v * 0.15
	b.use(&"foliage")
	# short woody base so the bush sits on the ground at every size
	b.cylinder(Vector3(0, -0.05, 0), Vector3(0, r * 0.7, 0), r * 0.16, r * 0.08, D(lod, 5, 4, 3), pal.wood.darkened(0.3), pal.jungle.darkened(0.3))
	b.anim_fn = func(p: Vector3) -> Vector2: return Vector2(0.35 * clampf(p.y / (r * 1.8), 0.0, 1.0), 0.0)
	for i in D(lod, 4, 3, 1):
		var a := TAU * i / 4.0 + b.rng.randf() * 0.5
		var c := Vector3(cos(a) * r * 0.45, r * b.rng.randf_range(0.75, 1.0), sin(a) * r * 0.45)
		b.blob(c, Vector3(r, r * 0.75, r) * b.rng.randf_range(0.65, 0.85), D(lod, 9, 7, 5), D(lod, 6, 4, 3), 0.3, 2.2, pal.jungle.darkened(0.25), pal.jungle.lerp(pal.grass, 0.4), Basis.IDENTITY, 0.0)
	b.anim_fn = Callable()
	if lod < 2:
		var petal: Color = [pal.coral1, pal.cloth2, pal.coral3][v % 3]
		for i in D(lod, 8, 4, 0):
			var a := b.rng.randf() * TAU
			var e := b.rng.randf_range(0.2, 1.1)
			var dir := Vector3(cos(a) * cos(e), sin(e), sin(a) * cos(e))
			var c := Vector3(0, r * 0.85, 0) + Vector3(dir.x * r * 1.05, dir.y * r * 0.85, dir.z * r * 1.05)
			flower(b, c, dir, 0.13, petal, pal.glow2.lerp(Color(1, 0.95, 0.5), 0.6), lod)


static func flower(b: OLMeshBuilder, c: Vector3, n: Vector3, size: float, petal: Color, centre: Color, lod: int) -> void:
	var side := (Vector3.UP if absf(n.y) < 0.9 else Vector3.RIGHT).cross(n).normalized()
	var up := n.cross(side)
	b.anim = Vector2(0.4, 0)
	var k := 5 if lod == 0 else 4
	for i in k:
		var a := TAU * i / k
		var d := side * cos(a) + up * sin(a)
		var d2 := side * cos(a + 0.6) + up * sin(a + 0.6)
		var d0 := side * cos(a - 0.6) + up * sin(a - 0.6)
		var tip := c + d * size * 1.6 + n * size * 0.4
		b.tri(c, c + d0 * size * 0.9 + n * size * 0.2, tip, petal.darkened(0.15), petal, petal.lightened(0.15))
		b.tri(c, tip, c + d2 * size * 0.9 + n * size * 0.2, petal.darkened(0.15), petal.lightened(0.15), petal)
	b.tri(c + n * size * 0.1 + side * size * 0.15, c + n * size * 0.9, c + n * size * 0.1 - side * size * 0.15, centre)
	b.anim = Vector2.ZERO


static func beach_grass(b: OLMeshBuilder, pal: OLPalette, lod: int, v: int, _o: Dictionary) -> void:
	b.use(&"foliage")
	var tufts := D(lod, 4, 2, 1) + v
	for i in tufts:
		var a := b.rng.randf() * TAU
		var p := Vector3(cos(a), 0, sin(a)) * (0.0 if i == 0 else b.rng.randf_range(0.2, 0.55))
		blades(b, p, D(lod, 9, 6, 4), 0.55 + v * 0.1, 0.03, pal.grass.lerp(pal.sand, 0.35).darkened(0.1), pal.sand.lerp(pal.grass, 0.4), b.rng.randf() * TAU, 0.55)


static func seagrass(b: OLMeshBuilder, pal: OLPalette, lod: int, v: int, _o: Dictionary) -> void:
	b.use(&"foliage")
	var tufts := D(lod, 5, 3, 1) + v
	for i in tufts:
		var a := b.rng.randf() * TAU
		var p := Vector3(cos(a), 0, sin(a)) * (0.0 if i == 0 else b.rng.randf_range(0.2, 0.7))
		blades(b, p, D(lod, 7, 5, 4), 0.5 + v * 0.08, 0.035, pal.plant.darkened(0.2), pal.plant.lightened(0.15), b.rng.randf() * TAU, 0.2)


## Giant kelp: tall swaying ribbons with gas floats, reaching toward the surface.
static func kelp(b: OLMeshBuilder, pal: OLPalette, lod: int, v: int, o: Dictionary) -> void:
	var h: float = float(o.get("height", 6.0 + v * 2.5))
	b.use(&"foliage")
	b.anim_fn = func(p: Vector3) -> Vector2: return Vector2(clampf(p.y / h, 0.0, 1.0), 0.0)
	b.blob(Vector3(0, 0.08, 0), Vector3(0.25, 0.12, 0.25), 6, 3, 0.2, 2.0, pal.plant2.darkened(0.4), pal.plant2.darkened(0.2))
	var stalks := D(lod, 3, 2, 1) + (1 if v == 2 and lod == 0 else 0)
	for k in stalks:
		var a := TAU * k / stalks + b.rng.randf() * 0.6
		var segs := D(lod, 10, 6, 3)
		var prev := Vector3(cos(a) * 0.1, 0, sin(a) * 0.1)
		var hh := h * b.rng.randf_range(0.75, 1.0)
		for i in range(1, segs + 1):
			var t := float(i) / segs
			var c := Vector3(cos(a) * (0.1 + 0.35 * sin(t * 3.0 + k)), hh * t, sin(a) * (0.1 + 0.35 * sin(t * 3.0 + k)))
			b.cylinder(prev, c, 0.03, 0.03, 3, pal.plant2.darkened(0.25), pal.plant2.darkened(0.15), false)
			if lod < 2 or i % 2 == 0:
				var ld := Vector3(cos(a + i * 2.1), 0, sin(a + i * 2.1))
				var side := Vector3(-ld.z, 0, ld.x) * 0.09
				var tip := c + ld * 0.75 + Vector3(0, 0.55, 0)
				var col := pal.plant2.lerp(pal.plant, 0.35 + 0.3 * t)
				b.quad(c - side, c + side, tip + side * 0.6, tip - side * 0.6, col.darkened(0.1), col.lightened(0.1))
				if lod == 0 and i % 2 == 1:
					b.blob(c + ld * 0.08, Vector3.ONE * 0.06, 5, 3, 0.0, 1.0, pal.plant2.lerp(pal.sand, 0.3), pal.plant2.lerp(pal.sand, 0.5))
			prev = c
	b.anim_fn = Callable()


## Short bushy seaweed (wrack) clinging to rocks: branching ribbons.
static func seaweed(b: OLMeshBuilder, pal: OLPalette, lod: int, v: int, _o: Dictionary) -> void:
	b.use(&"foliage")
	var col: Color = [pal.plant, pal.plant2, pal.coral1.lerp(pal.plant2, 0.5)][v % 3]
	var cnt := D(lod, 7, 5, 3)
	for i in cnt:
		var a := TAU * i / cnt + b.rng.randf_range(-0.3, 0.3)
		frond(b, Vector3(cos(a) * 0.08, 0.02, sin(a) * 0.08), Vector3(cos(a), 0, sin(a)), 0.9 + v * 0.1, 0.08, -0.4, D(lod, 5, 3, 2), col.darkened(0.25), col.lightened(0.1), 1.6, true, 0.0)


## Deep-sea crinoid: a stalk with a crown of feathery glowing arms (abyss accent).
static func sea_lily(b: OLMeshBuilder, pal: OLPalette, lod: int, v: int, _o: Dictionary) -> void:
	var h := 1.0 + v * 0.4
	b.use(&"foliage")
	b.anim_fn = func(p: Vector3) -> Vector2: return Vector2(clampf(p.y / h, 0.0, 1.0) * 0.6, 0.0)
	b.cylinder(Vector3.ZERO, Vector3(0, h, 0), 0.04, 0.03, 4, pal.rock_dark, pal.glow2.darkened(0.5), false)
	b.anim_fn = Callable()
	b.glow = 0.55
	var arms := D(lod, 8, 6, 4)
	for i in arms:
		var a := TAU * i / arms
		frond(b, Vector3(0, h, 0), Vector3(cos(a), 0, sin(a)), 0.5, 0.06, -0.6, D(lod, 5, 3, 2), pal.glow2.darkened(0.3), pal.glow, 1.2, lod == 0, 0.6)
	b.glow = 0.0
