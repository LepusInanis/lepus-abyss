class_name ULGenFungi
extends RefCounted
## Underground vegetation: giant glowing mushrooms, clusters, shelf fungi, glow moss, cave ferns,
## hanging vines, glow-bulb plants, spore pods and root tangles. Uses the "foliage" surface
## (gentle sway, glow pulse) for soft parts and "solid" for stems and roots.


static func register(r: Callable) -> void:
	r.call(&"mushroom_giant", "flora", ULGenFungi.mushroom_giant, 4, [25.0, 55.0], &"floor", &"fungal", 4.0)
	r.call(&"mushroom_cluster", "flora", ULGenFungi.mushroom_cluster, 4, [12.0, 28.0], &"floor", &"fungal", 0.6)
	r.call(&"shelf_fungus", "flora", ULGenFungi.shelf_fungus, 3, [10.0, 24.0], &"surface", &"fungal", 0.5)
	r.call(&"glow_moss", "flora", ULGenFungi.glow_moss, 3, [10.0, 22.0], &"floor", &"fungal", 0.1)
	r.call(&"cave_fern", "flora", ULGenFungi.cave_fern, 3, [10.0, 24.0], &"floor", &"fungal", 0.7)
	r.call(&"hanging_vines", "flora", ULGenFungi.hanging_vines, 3, [12.0, 28.0], &"ceiling", &"fungal", 2.5)
	r.call(&"glow_bulb_plant", "flora", ULGenFungi.glow_bulb, 3, [10.0, 24.0], &"floor", &"fungal", 1.0)
	r.call(&"spore_pod", "flora", ULGenFungi.spore_pod, 2, [14.0, 30.0], &"floor", &"fungal", 1.4)
	r.call(&"root_tangle", "flora", ULGenFungi.root_tangle, 3, [14.0, 30.0], &"floor", &"fungal", 1.0)


static func D(lod: int, a: int, b: int, c: int) -> int:
	return [a, b, c][clampi(lod, 0, 2)]


## Mushroom: curved stem, domed cap with underside gills, glowing spots. Returns cap centre.
static func shroom(b: ULMeshBuilder, pal: ULPalette, lod: int, at: Vector3, h: float, cap_r: float, cap_col: Color, glow_col: Color, lean: Vector3, glow_amt: float) -> Vector3:
	var sides := D(lod, 8, 6, 5)
	var top := at + Vector3(lean.x, h, lean.z)
	var mid := at + Vector3(lean.x * 0.25, h * 0.5, lean.z * 0.25)
	b.use(&"solid")
	b.glow = glow_amt * 0.15
	b.tube(PackedVector3Array([at + Vector3(0, -0.02, 0), mid, top]), [cap_r * 0.22, cap_r * 0.15, cap_r * 0.17], [pal.wood.darkened(0.2), pal.wood, pal.wood.lightened(0.15)], sides, true, false)
	# cap: squashed upper hemisphere (foliage surface so it pulses)
	b.use(&"foliage")
	var segs := D(lod, 12, 9, 6)
	var rings := D(lod, 5, 3, 2)
	var cap_h := cap_r * 0.55
	var prev := []
	for r in rings + 1:
		var t := float(r) / rings
		var phi := t * PI * 0.5
		var ring := []
		for s in segs:
			var th := TAU * float(s) / segs
			var rr := cap_r * cos(phi) * (1.0 + 0.06 * sin(th * 3.0 + h * 7.0))
			ring.append(top + Vector3(cos(th) * rr, sin(phi) * cap_h - cap_h * 0.15, sin(th) * rr))
		if r > 0:
			var c0 := cap_col.lerp(glow_col, 0.25 * (1.0 - t))
			var c1 := cap_col.lightened(0.12 * t)
			for s in segs:
				var s1 := (s + 1) % segs
				b.glow = glow_amt * (0.6 if r == 1 else 0.35)
				b.tri_out(prev[s], prev[s1], ring[s1], top + Vector3(0, -cap_h, 0), c0, c0, c1)
				b.tri_out(prev[s], ring[s1], ring[s], top + Vector3(0, -cap_h, 0), c0, c1, c1)
		else:
			# gills: glowing underside cone
			b.glow = glow_amt
			for s in segs:
				var s1 := (s + 1) % segs
				b.tri_out(ring[s], ring[s1], top + Vector3(0, -cap_h * 0.05, 0), top + Vector3(0, cap_h, 0), glow_col, glow_col, glow_col.darkened(0.3))
		prev = ring
	# spots
	if lod == 0 and cap_r > 0.25:
		b.glow = glow_amt
		for i in 5:
			var th := b.rng.randf() * TAU
			var phi := b.rng.randf_range(0.35, 1.1)
			var n := Vector3(cos(th) * cos(phi), sin(phi) * 0.55, sin(th) * cos(phi)).normalized()
			var p := top + Vector3(cos(th) * cap_r * cos(phi), sin(phi) * cap_h - cap_h * 0.15, sin(th) * cap_r * cos(phi))
			b.blob(p + n * 0.01, Vector3(cap_r, cap_r * 0.4, cap_r) * 0.1, 5, 3, 0.0, 1.0, glow_col, glow_col.lightened(0.3))
	b.glow = 0.0
	return top


static func mushroom_giant(b: ULMeshBuilder, pal: ULPalette, lod: int, v: int, _o: Dictionary) -> void:
	var h := 2.6 + v * 0.6 + b.rng.randf_range(-0.2, 0.2)
	var cap_r := h * 0.45
	var lean := Vector3(b.rng.randf_range(-0.3, 0.3), 0, b.rng.randf_range(-0.3, 0.3))
	var cap_col := pal.accent if v % 2 == 0 else pal.accent2
	var glow_col := pal.glow if v % 2 == 0 else pal.glow2
	# root flare
	b.use(&"solid")
	if lod < 2:
		for i in 4:
			var a := TAU * i / 4.0 + b.rng.randf_range(-0.3, 0.3)
			b.tube(PackedVector3Array([Vector3(0, h * 0.15, 0), Vector3(cos(a) * cap_r * 0.35, 0.05, sin(a) * cap_r * 0.35), Vector3(cos(a) * cap_r * 0.6, -0.02, sin(a) * cap_r * 0.6)]), [cap_r * 0.12, cap_r * 0.07, cap_r * 0.02], [pal.wood.darkened(0.25)], 5, false, false)
	var top := shroom(b, pal, lod, Vector3.ZERO, h, cap_r, cap_col, glow_col, lean, 0.8)
	if lod < 2:
		shroom(b, pal, lod + 1, Vector3(cap_r * 0.55, 0, cap_r * 0.2), h * 0.35, cap_r * 0.32, cap_col.lightened(0.1), glow_col, Vector3(0.12, 0, 0.05), 0.7)
	if lod == 0:
		b.light(top + Vector3(0, -cap_r * 0.3, 0), glow_col, pal.light_energy, 5.0 + v, 2 if v == 0 else 1)
		b.emitter(&"spore", top + Vector3(0, -cap_r * 0.4, 0), Vector3(cap_r, cap_r * 0.6, cap_r))


static func mushroom_cluster(b: ULMeshBuilder, pal: ULPalette, lod: int, v: int, _o: Dictionary) -> void:
	var n := D(lod, 6, 4, 3) + v
	for i in n:
		var a := b.rng.randf() * TAU
		var p := Vector3(cos(a), 0, sin(a)) * (0.0 if i == 0 else b.rng.randf_range(0.12, 0.45))
		var h := b.rng.randf_range(0.15, 0.5) * (1.3 if i == 0 else 1.0)
		var cap_col := pal.accent if (i + v) % 3 != 0 else pal.accent2
		var glow_col := pal.glow if (i + v) % 3 != 0 else pal.glow2
		shroom(b, pal, mini(lod + 1, 2), p, h, h * b.rng.randf_range(0.35, 0.55), cap_col, glow_col, Vector3(p.x, 0, p.z) * 0.25, 0.75)


## Bracket fungus on a wall (anchor "surface": attach point at origin, grows along +Z).
static func shelf_fungus(b: ULMeshBuilder, pal: ULPalette, lod: int, v: int, _o: Dictionary) -> void:
	b.use(&"foliage")
	var n := 2 + v
	for i in n:
		var w := b.rng.randf_range(0.18, 0.35)
		var y := i * 0.16 + b.rng.randf_range(-0.03, 0.03)
		var x := b.rng.randf_range(-0.15, 0.15)
		var segs := D(lod, 8, 6, 4)
		var c := Vector3(x, y, 0)
		var pts := PackedVector3Array([c])
		for s in segs + 1:
			var a := PI * float(s) / segs
			pts.append(c + Vector3(-cos(a) * w, -0.02 * sin(a), sin(a) * w * 0.8))
		b.glow = 0.3
		b.flat(pts, pal.accent2.lerp(pal.wood, 0.4), pal.glow2)
		b.glow = 0.7
		var rim := PackedVector3Array()
		for s in segs + 1:
			var a := PI * float(s) / segs
			rim.append(c + Vector3(-cos(a) * w, -0.025 * sin(a) - 0.015, sin(a) * w * 0.8))
		for s in segs:
			b.quad(pts[s + 1], pts[s + 2], rim[s + 1], rim[s], pal.glow2)
	b.glow = 0.0


## Glowing moss patch: low flat lumps (good MultiMesh/scatter candidate).
static func glow_moss(b: ULMeshBuilder, pal: ULPalette, lod: int, v: int, _o: Dictionary) -> void:
	b.use(&"foliage")
	var n := D(lod, 7, 4, 2) + v * 2
	for i in n:
		var p := Vector3(b.rng.randf_range(-0.6, 0.6), 0, b.rng.randf_range(-0.6, 0.6))
		var s := b.rng.randf_range(0.12, 0.3)
		b.glow = b.rng.randf_range(0.25, 0.6)
		b.blob(p, Vector3(s, s * 0.3, s * 0.85), D(lod, 7, 6, 5), 3, 0.25, 2.0, pal.plant, pal.plant_glow, Basis.IDENTITY, 0.0)
	b.glow = 0.0


## Cave fern: arched fronds with leaflets, glowing tips.
static func cave_fern(b: ULMeshBuilder, pal: ULPalette, lod: int, v: int, _o: Dictionary) -> void:
	b.use(&"foliage")
	var fronds := D(lod, 7, 5, 4) + v
	var h := 0.55 + v * 0.12
	for i in fronds:
		var a := TAU * i / fronds + b.rng.randf_range(-0.2, 0.2)
		var dir := Vector3(cos(a), 0, sin(a))
		var side := Vector3(-dir.z, 0, dir.x)
		var segs := D(lod, 5, 4, 3)
		var prev_l := Vector3.ZERO
		var prev_r := Vector3.ZERO
		var prev_c := Vector3.ZERO
		for s in segs + 1:
			var t := float(s) / segs
			var c := dir * t * h * 0.9 + Vector3.UP * (sin(t * PI * 0.8) * h)
			var wd := 0.09 * sin(t * PI) + 0.01
			var l := c + side * wd
			var rr := c - side * wd
			if s > 0:
				b.glow = 0.55 * t * t
				var col := pal.plant.lerp(pal.plant_glow, t * t)
				b.flat(PackedVector3Array([prev_l, l, rr, prev_r]), col, col.darkened(0.25))
			prev_l = l
			prev_r = rr
			prev_c = c
	b.glow = 0.0


## Hanging vines from the ceiling with glowing berries (anchor at y = 0, hangs down).
static func hanging_vines(b: ULMeshBuilder, pal: ULPalette, lod: int, v: int, _o: Dictionary) -> void:
	var n := D(lod, 6, 4, 3) + v
	for i in n:
		var p := Vector3(b.rng.randf_range(-0.6, 0.6), 0, b.rng.randf_range(-0.3, 0.3))
		var l := b.rng.randf_range(1.0, 2.6)
		var pts := PackedVector3Array()
		var segs := D(lod, 6, 4, 3)
		for s in segs + 1:
			var t := float(s) / segs
			pts.append(p + Vector3(sin(t * 3.0 + i) * 0.08, -t * l, cos(t * 2.0 + i) * 0.05))
		b.use(&"foliage")
		b.glow = 0.1
		b.tube(pts, [0.025, 0.018, 0.012], [pal.plant.darkened(0.2), pal.plant], 4 if lod == 0 else 3, false, true)
		b.glow = 0.0
		if lod < 2:
			for s in range(1, segs + 1, 2 if lod == 0 else 3):
				b.flat(PackedVector3Array([pts[s], pts[s] + Vector3(0.09, 0.05, 0.02), pts[s] + Vector3(0.05, -0.04, -0.03)]), pal.plant.lightened(0.1))
			b.glow = 0.85
			b.blob(pts[segs], Vector3.ONE * 0.05, 6, 4, 0.0, 1.0, pal.plant_glow, pal.glow)
			b.glow = 0.0


## Plant with drooping stems ending in glowing bulbs (natural light source).
static func glow_bulb(b: ULMeshBuilder, pal: ULPalette, lod: int, v: int, _o: Dictionary) -> void:
	var n := 3 + v
	var bulb_col := pal.glow2 if v == 1 else pal.glow
	for i in n:
		var a := TAU * i / n + b.rng.randf_range(-0.3, 0.3)
		var h := b.rng.randf_range(0.6, 1.1)
		var out := Vector3(cos(a), 0, sin(a)) * b.rng.randf_range(0.15, 0.35)
		var tip := out * 1.4 + Vector3(0, h * 0.85, 0)
		b.use(&"foliage")
		b.tube(PackedVector3Array([Vector3(0, 0, 0), out * 0.5 + Vector3(0, h * 0.7, 0), out + Vector3(0, h, 0), tip]), [0.03, 0.022, 0.016, 0.012], [pal.plant.darkened(0.2), pal.plant], 4 if lod == 0 else 3, false, false)
		b.glow = 0.9
		b.blob(tip + Vector3(0, -0.06, 0), Vector3(0.07, 0.09, 0.07) * (1.0 + v * 0.15), D(lod, 7, 6, 4), D(lod, 5, 4, 3), 0.05, 3.0, bulb_col, bulb_col.lightened(0.4))
		b.glow = 0.0
	if lod < 2:
		for i in 5:
			var a := b.rng.randf() * TAU
			var d := Vector3(cos(a), 0, sin(a))
			b.flat(PackedVector3Array([Vector3.ZERO, d * 0.3 + Vector3(0, 0.12, 0) + Vector3(-d.z, 0, d.x) * 0.06, d * 0.42 + Vector3(0, 0.05, 0), d * 0.3 + Vector3(0, 0.12, 0) - Vector3(-d.z, 0, d.x) * 0.06]), pal.plant, pal.plant.darkened(0.2))
	if lod == 0:
		b.light(Vector3(0, 0.9, 0), bulb_col, pal.light_energy * 0.6, 3.0, 0)


## Bulbous spore pod with glowing veins; vents spores.
static func spore_pod(b: ULMeshBuilder, pal: ULPalette, lod: int, v: int, _o: Dictionary) -> void:
	var s := 0.55 + v * 0.25
	b.use(&"foliage")
	b.glow = 0.25
	b.blob(Vector3(0, s * 0.9, 0), Vector3(s * 0.75, s, s * 0.75), D(lod, 12, 9, 6), D(lod, 8, 6, 4), 0.12, 1.2, pal.accent2.darkened(0.45), pal.accent2.darkened(0.1), Basis.IDENTITY, 0.0)
	b.glow = 0.9
	if lod < 2:
		for i in 6:
			var a := TAU * i / 6.0
			var pts := PackedVector3Array()
			for k in 5:
				var t := float(k) / 4.0
				var phi := lerpf(2.6, 0.5, t)
				pts.append(Vector3(0, s * 0.9, 0) + Vector3(cos(a) * sin(phi) * s * 0.78, cos(phi) * s * 1.02, sin(a) * sin(phi) * s * 0.78))
			b.tube(pts, [0.03], [pal.glow2], 3, false, false)
	b.torus(Vector3(0, s * 1.85, 0), s * 0.2, s * 0.06, D(lod, 8, 6, 5), 4, pal.glow2)
	b.glow = 0.0
	if lod == 0:
		b.emitter(&"spore", Vector3(0, s * 2.0, 0), Vector3(0.3, 0.6, 0.3))
		b.light(Vector3(0, s * 1.3, 0), pal.glow2, pal.light_energy * 0.6, 3.5, 0)


## Thick knotted roots breaking out of the floor (also good at the base of walls).
static func root_tangle(b: ULMeshBuilder, pal: ULPalette, lod: int, v: int, _o: Dictionary) -> void:
	b.use(&"solid")
	var n := D(lod, 5, 4, 3) + v
	for i in n:
		var a := b.rng.randf() * TAU
		var d := Vector3(cos(a), 0, sin(a))
		var l := b.rng.randf_range(0.8, 1.6)
		var h := b.rng.randf_range(0.25, 0.7)
		var pts := PackedVector3Array([d * -0.1 + Vector3(0, -0.1, 0), d * l * 0.3 + Vector3(0, h, 0), d * l * 0.7 + Vector3(0, h * 0.6, 0) + Vector3(-d.z, 0, d.x) * 0.2, d * l + Vector3(0, -0.08, 0)])
		b.tube(pts, [0.1, 0.08, 0.06, 0.03], [pal.wood.darkened(0.35), pal.wood.darkened(0.1)], D(lod, 6, 5, 4), false, false)
		if pal.name in [&"fungal", &"abyss"] and lod < 2:
			b.glow = 0.8
			b.blob(pts[1] + Vector3(0, 0.08, 0), Vector3.ONE * 0.05, 5, 3, 0.0, 1.0, pal.plant_glow, pal.glow)
			b.glow = 0.0
