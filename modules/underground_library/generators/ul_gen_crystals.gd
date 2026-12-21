class_name ULGenCrystals
extends RefCounted
## Crystals and rare minerals: glowing clusters, giant crystals, ceiling crystals, geodes,
## loose shards and ore veins of seven rare minerals. Crystals use the "glass" surface;
## glow comes from vertex alpha (see ULMeshBuilder.glow), so no light is needed to read them.

const MINERALS := {
	&"amethyst": [Color(0.56, 0.32, 0.86), Color(0.86, 0.70, 1.0), 0.65],
	&"emerald": [Color(0.16, 0.70, 0.42), Color(0.62, 1.0, 0.76), 0.55],
	&"sapphire": [Color(0.18, 0.36, 0.90), Color(0.62, 0.80, 1.0), 0.6],
	&"ruby": [Color(0.84, 0.14, 0.24), Color(1.0, 0.60, 0.62), 0.6],
	&"gold": [Color(0.95, 0.74, 0.24), Color(1.0, 0.93, 0.60), 0.35],
	&"moonstone": [Color(0.84, 0.88, 0.96), Color(1.0, 1.0, 1.0), 0.7],
	&"abyssite": [Color(0.12, 0.06, 0.20), Color(0.70, 0.46, 1.0), 0.85],
}


static func register(r: Callable) -> void:
	r.call(&"crystal_cluster", "crystal", ULGenCrystals.cluster, 4, [14.0, 32.0], &"floor", &"crystal", 1.2)
	r.call(&"crystal_giant", "crystal", ULGenCrystals.giant, 3, [25.0, 55.0], &"floor", &"crystal", 4.5)
	r.call(&"crystal_ceiling", "crystal", ULGenCrystals.ceiling, 3, [14.0, 32.0], &"ceiling", &"crystal", 1.4)
	r.call(&"crystal_wall", "crystal", ULGenCrystals.wall_growth, 3, [14.0, 32.0], &"surface", &"crystal", 1.0)
	r.call(&"geode", "crystal", ULGenCrystals.geode, 2, [15.0, 35.0], &"floor", &"crystal", 1.3)
	r.call(&"crystal_shards", "crystal", ULGenCrystals.shards, 3, [8.0, 18.0], &"floor", &"crystal", 0.3)
	for m: StringName in MINERALS:
		r.call(StringName("ore_" + String(m)), "mineral", ULGenCrystals.ore.bind(m), 3, [12.0, 28.0], &"floor", &"stone", 1.0)


static func D(lod: int, a: int, b: int, c: int) -> int:
	return [a, b, c][clampi(lod, 0, 2)]


## Crystal colours for a biome. opts.mineral overrides with a MINERALS entry.
static func colors(pal: ULPalette, o: Dictionary, i: int) -> Array:
	if o.has("mineral"):
		var m: Array = MINERALS[StringName(o.mineral)]
		return [m[0], m[1]]
	return [pal.accent, pal.glow] if i % 3 != 2 else [pal.accent2, pal.glow2]


static func _spray(b: ULMeshBuilder, pal: ULPalette, lod: int, o: Dictionary, at: Vector3, up: Vector3, n: int, len0: float, len1: float, spread: float, r_ratio := 0.18) -> void:
	b.use(&"glass")
	var side := (Vector3.FORWARD if absf(up.y) > 0.9 else Vector3.UP).cross(up).normalized()
	var fwd := up.cross(side)
	for i in n:
		var c := colors(pal, o, i)
		var a := b.rng.randf() * TAU
		var tilt := b.rng.randf_range(0.0, spread) * (0.25 if i == 0 else 1.0)
		var dir := (up + (side * cos(a) + fwd * sin(a)) * tilt).normalized()
		var l := lerpf(len1, len0, float(i) / maxf(n - 1, 1)) * b.rng.randf_range(0.8, 1.15)
		var off := (side * cos(a) + fwd * sin(a)) * b.rng.randf_range(0.0, 0.25) * len1 * (0.0 if i == 0 else 1.0)
		b.glow = b.rng.randf_range(0.55, 0.85)
		b.prism(at + off - dir * l * 0.08, dir, l * r_ratio, l, 6 if lod == 0 else 5 if lod == 1 else 4, c[0], c[1], 0.3, b.rng.randf_range(-0.3, 0.3))
	b.glow = 0.0


static func _base(b: ULMeshBuilder, pal: ULPalette, lod: int, r: float) -> void:
	b.use(&"solid")
	b.blob(Vector3(0, r * 0.12, 0), Vector3(r, r * 0.35, r * 0.85), D(lod, 9, 7, 5), D(lod, 5, 4, 3), 0.2, 1.4, pal.rock_dark, pal.rock, Basis(Vector3.UP, b.rng.randf() * TAU), 0.0)


static func cluster(b: ULMeshBuilder, pal: ULPalette, lod: int, v: int, o: Dictionary) -> void:
	var s: float = [0.6, 0.9, 1.2, 1.6][v % 4] * float(o.get("scale", 1.0))
	_base(b, pal, lod, s * 0.5)
	_spray(b, pal, lod, o, Vector3(0, s * 0.1, 0), Vector3.UP, D(lod, 7, 5, 3) + v, s * 0.45, s * 1.1, 0.9)
	var c := colors(pal, o, 0)
	if lod == 0:
		b.light(Vector3(0, s * 0.8, 0), (c[1] as Color), pal.light_energy * 0.7, 3.0 + s * 2.0, 1)


static func giant(b: ULMeshBuilder, pal: ULPalette, lod: int, v: int, o: Dictionary) -> void:
	var h := 3.2 + v * 0.9
	_base(b, pal, lod, h * 0.32)
	b.use(&"glass")
	var c := colors(pal, o, v)
	b.glow = 0.75
	var dir := Vector3(b.rng.randf_range(-0.2, 0.2), 1.0, b.rng.randf_range(-0.2, 0.2)).normalized()
	b.prism(Vector3(0, -0.1, 0), dir, h * 0.15, h, D(lod, 6, 6, 5), c[0], c[1], 0.25, 0.4)
	_spray(b, pal, lod, o, Vector3(0, 0.05, 0), Vector3.UP, D(lod, 6, 4, 2), h * 0.18, h * 0.5, 1.2, 0.17)
	if lod == 0:
		b.light(dir * h * 0.65, c[1], pal.light_energy, 6.0 + v, 2)
		b.emitter(&"mote", Vector3(0, h * 0.5, 0), Vector3(1.2, h * 0.45, 1.2))


## Hangs from the ceiling: anchor at y = 0, geometry below.
static func ceiling(b: ULMeshBuilder, pal: ULPalette, lod: int, v: int, o: Dictionary) -> void:
	var s := 0.8 + v * 0.35
	b.use(&"solid")
	b.blob(Vector3(0, -0.05, 0), Vector3(s * 0.6, s * 0.2, s * 0.5), D(lod, 9, 7, 5), D(lod, 5, 4, 3), 0.2, 1.4, pal.rock, pal.rock_dark, Basis.IDENTITY, -INF)
	_clip_top(b)
	_spray(b, pal, lod, o, Vector3(0, -0.05, 0), Vector3.DOWN, D(lod, 7, 5, 3), s * 0.4, s * 1.4, 0.8)


## Grows from a wall: anchor at the wall surface, crystals point along +Z.
static func wall_growth(b: ULMeshBuilder, pal: ULPalette, lod: int, v: int, o: Dictionary) -> void:
	var s := 0.6 + v * 0.3
	b.use(&"solid")
	b.blob(Vector3(0, 0, 0.0), Vector3(s * 0.6, s * 0.5, s * 0.18), D(lod, 9, 7, 5), D(lod, 5, 4, 3), 0.2, 1.4, pal.rock_dark, pal.rock, Basis.IDENTITY)
	_spray(b, pal, lod, o, Vector3(0, 0, 0.05), Vector3(0, 0.35, 1).normalized(), D(lod, 6, 4, 3), s * 0.35, s * 0.9, 0.9)


static func _clip_top(_b: ULMeshBuilder) -> void:
	pass  # ceiling rock blob is centred slightly below 0; its top at +0.15*s pokes into the ceiling (hidden).


## Split geode: rough rock shell, open on one side, lined with glowing crystals.
static func geode(b: ULMeshBuilder, pal: ULPalette, lod: int, v: int, o: Dictionary) -> void:
	var R := 0.9 + v * 0.4
	var segs := D(lod, 14, 10, 7)
	var rings := D(lod, 9, 7, 5)
	var c := colors(pal, o, v)
	b.use(&"solid")
	# outer shell: hemisphere-ish open towards +Z (the camera side in the demo)
	var center := Vector3(0, R * 0.75, 0)
	for r in rings:
		for s in segs:
			var pts := []
			for k in [[r, s], [r, s + 1], [r + 1, s + 1], [r + 1, s]]:
				var phi := PI * float(k[0]) / rings
				var th := PI * 0.15 + PI * 1.7 * float(k[1]) / segs
				var d := Vector3(sin(phi) * cos(th), cos(phi), -sin(phi) * sin(th))
				pts.append(d)
			var outer := []
			var inner := []
			for d: Vector3 in pts:
				var o_p := b.bump(d * R, d, 0.12 * R, 1.3)
				o_p.y = maxf(o_p.y, -R * 0.75)
				outer.append(center + o_p)
				var i_p := d * R * 0.78
				i_p.y = maxf(i_p.y, -R * 0.6)
				inner.append(center + i_p)
			b.tri_out(outer[0], outer[1], outer[2], center, pal.rock_dark, pal.rock_dark, pal.rock)
			b.tri_out(outer[0], outer[2], outer[3], center, pal.rock_dark, pal.rock, pal.rock)
			b.glow = 0.35
			b.tri_out(inner[0], inner[2], inner[1], center + (inner[0] - center) * 3.0, c[0].darkened(0.2), c[0], c[0])
			b.tri_out(inner[0], inner[3], inner[2], center + (inner[0] - center) * 3.0, c[0].darkened(0.2), c[0], c[0])
			b.glow = 0.0
	# rim between inner and outer at the opening
	for k in rings:
		for side: int in [0, 1]:
			var th := PI * 0.15 + PI * 1.7 * float(side)
			var p0 := []
			for rr: int in [k, k + 1]:
				var phi := PI * float(rr) / rings
				var d := Vector3(sin(phi) * cos(th), cos(phi), -sin(phi) * sin(th))
				var o_p := b.bump(d * R, d, 0.12 * R, 1.3)
				o_p.y = maxf(o_p.y, -R * 0.75)
				var i_p := d * R * 0.78
				i_p.y = maxf(i_p.y, -R * 0.6)
				p0.append(center + o_p)
				p0.append(center + i_p)
			b.flat(PackedVector3Array([p0[0], p0[2], p0[3], p0[1]]), pal.rock_light)
	# crystals lining the inside, pointing to the centre
	var n := D(lod, 22, 12, 6)
	for i in n:
		var phi := b.rng.randf_range(0.3, 2.6)
		var th := PI * 0.25 + PI * 1.5 * b.rng.randf()
		var d := Vector3(sin(phi) * cos(th), cos(phi), -sin(phi) * sin(th))
		var p := center + d * R * 0.76
		p.y = maxf(p.y, center.y - R * 0.58)
		b.use(&"glass")
		b.glow = b.rng.randf_range(0.6, 0.95)
		b.prism(p, -d + Vector3(0, 0.3, 0), R * 0.06, R * b.rng.randf_range(0.2, 0.38), 5 if lod == 0 else 4, c[0], c[1])
	b.glow = 0.0
	if lod == 0:
		b.light(center, c[1], pal.light_energy * 0.8, 4.0, 1)
	b.use(&"solid")


static func shards(b: ULMeshBuilder, pal: ULPalette, lod: int, v: int, o: Dictionary) -> void:
	b.use(&"glass")
	var n := D(lod, 7, 5, 3) + v * 2
	for i in n:
		var c := colors(pal, o, i)
		var a := b.rng.randf() * TAU
		var p := Vector3(cos(a), 0, sin(a)) * b.rng.randf_range(0.0, 0.55)
		b.glow = b.rng.randf_range(0.5, 0.85)
		var dir := Vector3(b.rng.randf_range(-1, 1), b.rng.randf_range(0.2, 1.0), b.rng.randf_range(-1, 1)).normalized()
		b.prism(p - dir * 0.03, dir, 0.03, b.rng.randf_range(0.12, 0.3), 4, c[0], c[1])
	b.glow = 0.0


## Ore vein in a rock: rough host boulder with embedded mineral crystals / nuggets.
static func ore(b: ULMeshBuilder, pal: ULPalette, lod: int, v: int, o: Dictionary, mineral: StringName) -> void:
	var m: Array = MINERALS[mineral]
	var s := 0.75 + v * 0.25
	b.use(&"solid")
	var basis := Basis(Vector3.UP, b.rng.randf() * TAU)
	var radii := Vector3(1.0, 0.75, 0.9) * s
	b.blob(Vector3(0, radii.y * 0.55, 0), radii, D(lod, 12, 9, 6), D(lod, 8, 6, 4), 0.2, 0.9, pal.rock_dark, pal.rock, basis, 0.0)
	var n := D(lod, 9, 6, 3) + v * 2
	for i in n:
		var phi := b.rng.randf_range(0.2, 1.5)
		var th := b.rng.randf() * TAU
		var d := Vector3(sin(phi) * cos(th), cos(phi), sin(phi) * sin(th))
		var p := Vector3(0, radii.y * 0.55, 0) + basis * Vector3(d.x * radii.x, d.y * radii.y, d.z * radii.z) * 0.92
		var g: float = m[2]
		if mineral == &"gold":
			b.use(&"solid")
			b.glow = 0.25
			b.blob(p, Vector3.ONE * s * b.rng.randf_range(0.08, 0.14), 6, 4, 0.3, 3.0, m[0], m[1])
		else:
			b.use(&"glass")
			b.glow = g * b.rng.randf_range(0.8, 1.1)
			b.prism(p - d * 0.05, (d + Vector3(0, 0.6, 0)).normalized(), s * 0.07, s * b.rng.randf_range(0.22, 0.42), 5 if lod == 0 else 4, m[0], m[1])
	b.glow = 0.0
	b.use(&"solid")
