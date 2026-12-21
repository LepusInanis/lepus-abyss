class_name ULGenRuins
extends RefCounted
## Ancient ruins: carved pillars (whole and broken), walls, arches, stairs, bridges, floor tiles,
## ancient doors with glowing runes, gear mechanisms, levers, pressure plates, altars, obelisks,
## a stylised lepus guardian statue, braziers and rune stones.
## Blocks are bevel-free boxes with per-face shade jitter; wear comes from chipped offsets.


static func register(r: Callable) -> void:
	r.call(&"pillar", "ruins", ULGenRuins.pillar, 3, [20.0, 45.0], &"floor", &"ruins", 4.0)
	r.call(&"pillar_broken", "ruins", ULGenRuins.pillar_broken, 3, [18.0, 40.0], &"floor", &"ruins", 2.0)
	r.call(&"ruin_wall", "ruins", ULGenRuins.ruin_wall, 4, [20.0, 45.0], &"floor", &"ruins", 3.0)
	r.call(&"ruin_arch", "ruins", ULGenRuins.ruin_arch, 2, [25.0, 55.0], &"floor", &"ruins", 4.4)
	r.call(&"stairs_stone", "ruins", ULGenRuins.stairs, 3, [18.0, 40.0], &"floor", &"ruins", 1.6)
	r.call(&"bridge_stone", "ruins", ULGenRuins.bridge, 2, [25.0, 55.0], &"floor", &"ruins", 1.2)
	r.call(&"floor_tiles", "ruins", ULGenRuins.floor_tiles, 3, [15.0, 32.0], &"floor", &"ruins", 0.1)
	r.call(&"ancient_door", "ruins", ULGenRuins.ancient_door, 2, [25.0, 55.0], &"floor", &"ruins", 4.0)
	r.call(&"mechanism_gear", "mechanism", ULGenRuins.gear_mechanism, 2, [15.0, 35.0], &"surface", &"ruins", 1.6)
	r.call(&"lever", "mechanism", ULGenRuins.lever, 2, [10.0, 24.0], &"floor", &"ruins", 1.0)
	r.call(&"pressure_plate", "mechanism", ULGenRuins.pressure_plate, 2, [10.0, 22.0], &"floor", &"ruins", 0.1)
	r.call(&"altar", "ruins", ULGenRuins.altar, 3, [20.0, 45.0], &"floor", &"ruins", 1.4)
	r.call(&"obelisk", "ruins", ULGenRuins.obelisk, 2, [25.0, 55.0], &"floor", &"ruins", 4.5)
	r.call(&"statue_guardian", "ruins", ULGenRuins.statue, 2, [25.0, 55.0], &"floor", &"ruins", 3.2)
	r.call(&"brazier", "ruins", ULGenRuins.brazier, 2, [15.0, 35.0], &"floor", &"ruins", 1.2)
	r.call(&"rune_stone", "ruins", ULGenRuins.rune_stone, 3, [15.0, 32.0], &"floor", &"ruins", 1.6)


static func D(lod: int, a: int, b: int, c: int) -> int:
	return [a, b, c][clampi(lod, 0, 2)]


static func stone(pal: ULPalette, k := 0.0) -> Color:
	return pal.rock.lerp(pal.rock_light, 0.35 + k)


## Weathered stone block: random small offset and tint so courses look hand-laid.
static func block(b: ULMeshBuilder, pal: ULPalette, c: Vector3, s: Vector3, wear := 0.03, basis := Basis.IDENTITY) -> void:
	var j := Vector3(b.rng.randf_range(-wear, wear), 0, b.rng.randf_range(-wear, wear))
	var col := stone(pal, b.rng.randf_range(-0.15, 0.1))
	b.box(c + basis * j, s - Vector3(wear, wear * 0.5, wear), col, basis * Basis(Vector3.UP, b.rng.randf_range(-wear, wear)), col.lightened(0.08))


## Glowing rune strip: small emissive marks laid on a plane (origin, right, up, normal).
static func runes(b: ULMeshBuilder, pal: ULPalette, o: Vector3, right: Vector3, up: Vector3, n: int, size: float, col: Color) -> void:
	var nrm := right.cross(up).normalized()
	b.glow = 0.95
	for i in n:
		var c := o + right * (i - (n - 1) * 0.5) * size * 1.6 + nrm * 0.012
		var kind := b.rng.randi() % 4
		var r := right * size * 0.5
		var u := up * size * 0.5
		var w := 0.18
		match kind:
			0:  # vertical bar + dot
				b.quad(c - r * w - u, c + r * w - u, c + r * w + u * 0.4, c - r * w + u * 0.4, col)
				b.quad(c - r * w + u * 0.65, c + r * w + u * 0.65, c + r * w + u, c - r * w + u, col)
			1:  # chevron
				b.quad(c - r - u * 0.2, c - r + u * 0.2, c + u, c + u * 0.6, col)
				b.quad(c + u * 0.6, c + u, c + r + u * 0.2, c + r - u * 0.2, col)
				b.quad(c - r * w - u, c + r * w - u, c + r * w + u * 0.5, c - r * w + u * 0.5, col)
			2:  # ring-ish diamond
				b.quad(c - u, c + r, c + r * 0.6, c - u * 0.6, col)
				b.quad(c + r, c + u, c + u * 0.6, c + r * 0.6, col)
				b.quad(c + u, c - r, c - r * 0.6, c + u * 0.6, col)
				b.quad(c - r, c - u, c - u * 0.6, c - r * 0.6, col)
			_:  # crossbar
				b.quad(c - r - u * w, c + r - u * w, c + r + u * w, c - r + u * w, col)
				b.quad(c - r * w - u, c + r * w - u, c + r * w + u, c - r * w + u, col)
	b.glow = 0.0


## Fluted column: plinth, drum shaft (octagonal), capital.
static func _column(b: ULMeshBuilder, pal: ULPalette, lod: int, at: Vector3, h: float, r: float, broken_at := -1.0) -> void:
	var sides := D(lod, 10, 8, 6)
	block(b, pal, at + Vector3(0, 0.15, 0), Vector3(r * 2.8, 0.3, r * 2.8), 0.02)
	block(b, pal, at + Vector3(0, 0.38, 0), Vector3(r * 2.4, 0.16, r * 2.4), 0.02)
	var top := h - 0.45
	var shaft_end := top if broken_at < 0.0 else minf(top, broken_at)
	var drums := maxi(1, int((shaft_end - 0.46) / 0.7))
	for i in drums:
		var y0 := 0.46 + (shaft_end - 0.46) * i / drums
		var y1 := 0.46 + (shaft_end - 0.46) * (i + 1) / drums
		var col := stone(pal, b.rng.randf_range(-0.1, 0.08))
		b.cylinder(at + Vector3(0, y0, 0), at + Vector3(0, y1, 0), r * (1.0 - 0.04 * float(i) / drums), r * (1.0 - 0.04 * float(i + 1) / drums) * (0.97 if i < drums - 1 else 1.0), sides, col.darkened(0.08), col, true)
	if broken_at < 0.0:
		block(b, pal, at + Vector3(0, h - 0.33, 0), Vector3(r * 2.2, 0.16, r * 2.2), 0.02)
		block(b, pal, at + Vector3(0, h - 0.12, 0), Vector3(r * 2.7, 0.24, r * 2.7), 0.02)
	else:
		# jagged break
		b.spike(at + Vector3(0, shaft_end - 0.05, 0), at + Vector3(r * 0.3, shaft_end + 0.35, 0.1), r * 0.85, sides, 2, [stone(pal), pal.rock_light], 0.3, 0.0, func(t: float) -> float: return 1.0 - t * 0.9)


static func pillar(b: ULMeshBuilder, pal: ULPalette, lod: int, v: int, o: Dictionary) -> void:
	var h: float = float(o.get("height", 4.0 + v * 0.6))
	_column(b, pal, lod, Vector3.ZERO, h, 0.34 + v * 0.04)
	if lod < 2 and pal.name in [&"ruins", &"fungal", &"lake"]:
		_vines(b, pal, lod, Vector3(0, h - 0.4, 0), 0.4, h * 0.6)


static func pillar_broken(b: ULMeshBuilder, pal: ULPalette, lod: int, v: int, _o: Dictionary) -> void:
	var r := 0.36
	var bh := 1.2 + v * 0.6
	_column(b, pal, lod, Vector3.ZERO, 4.0, r, bh)
	if lod < 2:
		# fallen drum next to it
		var a := b.rng.randf() * TAU
		var p := Vector3(cos(a), 0, sin(a)) * 1.2
		var d := Vector3(cos(a + 1.4), 0, sin(a + 1.4)) * 0.6
		var col := stone(pal, -0.05)
		b.cylinder(p - d * 0.5 + Vector3(0, r, 0), p + d * 0.5 + Vector3(0, r, 0), r, r, D(lod, 10, 8, 6), col.darkened(0.1), col, true)
		ULGenRocks.rubble(b, pal, lod + 1, 0, {})


static func _vines(b: ULMeshBuilder, pal: ULPalette, lod: int, at: Vector3, r: float, l: float) -> void:
	b.use(&"foliage")
	for i in 3:
		var a := b.rng.randf() * TAU
		var pts := PackedVector3Array()
		for k in 5:
			var t := float(k) / 4.0
			pts.append(at + Vector3(cos(a + t * 0.8) * r * 1.05, -t * l * b.rng.randf_range(0.7, 1.0), sin(a + t * 0.8) * r * 1.05))
		b.tube(pts, [0.03, 0.02], [pal.plant.darkened(0.15), pal.plant], 3, false, true)
		if lod == 0:
			for k in range(1, 5):
				b.flat(PackedVector3Array([pts[k], pts[k] + Vector3(0.08, 0.04, 0.03), pts[k] + Vector3(0.03, -0.06, 0.06)]), pal.plant.lightened(0.1))
	b.use(&"solid")


## Ashlar wall section (4 m wide along X, faces +Z), crumbled top; variants lose more courses.
static func ruin_wall(b: ULMeshBuilder, pal: ULPalette, lod: int, v: int, o: Dictionary) -> void:
	var w: float = float(o.get("width", 4.0))
	var h := 3.0 - (v % 4) * 0.55
	var course := 0.42 if lod < 2 else 0.84
	var rows := int(ceil(h / course))
	for row in rows:
		var y := row * course
		var off := 0.0 if row % 2 == 0 else 0.35
		var x := -w * 0.5 - off
		while x < w * 0.5:
			var bw := b.rng.randf_range(0.6, 0.95) * (2.0 if lod == 2 else 1.0)
			var x0 := maxf(x, -w * 0.5)
			var x1 := minf(x + bw, w * 0.5)
			# crumbled profile: higher rows only near the middle / random gaps
			var keep := y + course < h * (0.65 + 0.35 * cos((x0 + x1) * 0.5 / w * PI * 1.3 + v)) + 0.3
			if keep and x1 - x0 > 0.12:
				block(b, pal, Vector3((x0 + x1) * 0.5, y + course * 0.5, 0), Vector3(x1 - x0, course, 0.6), 0.03)
			x += bw
	if lod < 2:
		ULGenRocks.rubble(b, pal, lod + 1, v % 3, {})
		if pal.name == &"ruins":
			runes(b, pal, Vector3(0, 1.1, 0.3), Vector3.RIGHT, Vector3.UP, 5, 0.16, pal.glow)


## Round arch with keystone (opening 2.4 m wide x 3.2 m high, along X).
static func ruin_arch(b: ULMeshBuilder, pal: ULPalette, lod: int, v: int, _o: Dictionary) -> void:
	var half := 1.2 + v * 0.3
	var spring := 2.0 + v * 0.3
	var depth := 0.7
	for sgn: float in [-1.0, 1.0]:
		var x: float = sgn * (half + 0.35)
		for i in 5:
			block(b, pal, Vector3(x, 0.2 + i * 0.4, 0), Vector3(0.7, 0.4, depth), 0.025)
	var n := D(lod, 11, 7, 5)
	for i in n:
		var a0 := PI * float(i) / n
		var a1 := PI * float(i + 1) / n
		var am := (a0 + a1) * 0.5
		var ri := half
		var ro := half + 0.7
		var cen := Vector3(0, spring, 0)
		var col := stone(pal, 0.12 if i == n / 2 else b.rng.randf_range(-0.12, 0.05))
		var q0 := cen + Vector3(cos(a0) * ri, sin(a0) * ri, 0)
		var q1 := cen + Vector3(cos(a1) * ri, sin(a1) * ri, 0)
		var q2 := cen + Vector3(cos(a1) * ro, sin(a1) * ro, 0)
		var q3 := cen + Vector3(cos(a0) * ro, sin(a0) * ro, 0)
		var dz := Vector3(0, 0, depth * 0.5)
		var inset := Vector3(cos(am), sin(am), 0) * 0.015
		var pts := [q0 + inset, q1 + inset, q2 - inset, q3 - inset]
		var mid := cen + Vector3(cos(am), sin(am), 0) * (ri + ro) * 0.5
		for k in 4:
			var k1 := (k + 1) % 4
			b.tri_out(pts[k] + dz, pts[k1] + dz, pts[k1] - dz, mid, col.darkened(0.05))
			b.tri_out(pts[k] + dz, pts[k1] - dz, pts[k] - dz, mid, col.darkened(0.05))
		b.tri_out(pts[0] + dz, pts[1] + dz, pts[2] + dz, mid - dz * 3.0, col)
		b.tri_out(pts[0] + dz, pts[2] + dz, pts[3] + dz, mid - dz * 3.0, col)
		b.tri_out(pts[0] - dz, pts[1] - dz, pts[2] - dz, mid + dz * 3.0, col)
		b.tri_out(pts[0] - dz, pts[2] - dz, pts[3] - dz, mid + dz * 3.0, col)
	if lod < 2:
		runes(b, pal, Vector3(0, spring + half + 0.35, depth * 0.5), Vector3.RIGHT, Vector3.UP, 1, 0.3, pal.glow2)


## Stone stairs climbing along -Z (from z = 0 up to height), 1.8 m wide.
static func stairs(b: ULMeshBuilder, pal: ULPalette, lod: int, v: int, o: Dictionary) -> void:
	var steps: int = int(o.get("steps", 5 + v * 2))
	var rise := 0.24
	var run := 0.38
	var w := 1.8
	for i in steps:
		var y := (i + 1) * rise
		block(b, pal, Vector3(0, y * 0.5, -i * run - run * 0.5), Vector3(w, y, run), 0.02)
	if lod < 2:
		for sgn: float in [-1.0, 1.0]:
			for i in steps:
				if i % 2 == 0:
					block(b, pal, Vector3(sgn * (w * 0.5 + 0.18), (i + 1) * rise * 0.5 + 0.15, -i * run - run * 0.5), Vector3(0.36, (i + 1) * rise + 0.3, run * 2.0), 0.03)


## Stone bridge along X (span 6 m) with a shallow arch underside and low parapets.
static func bridge(b: ULMeshBuilder, pal: ULPalette, lod: int, v: int, o: Dictionary) -> void:
	var span: float = float(o.get("span", 6.0 + v * 2.0))
	var w := 2.0
	var segs := D(lod, 10, 6, 4)
	for i in segs:
		var x0 := lerpf(-span * 0.5, span * 0.5, float(i) / segs)
		var x1 := lerpf(-span * 0.5, span * 0.5, float(i + 1) / segs)
		var xm := (x0 + x1) * 0.5
		var t := xm / (span * 0.5)
		var under := 1.0 * (1.0 - t * t)
		var thick := 0.35 + (1.0 - under) * 0.9
		block(b, pal, Vector3(xm, 1.0 - thick * 0.5, 0), Vector3(x1 - x0, thick, w), 0.02)
		if lod < 2 and not (i == segs / 2 and v == 1):
			for sgn: float in [-1.0, 1.0]:
				block(b, pal, Vector3(xm, 1.25, sgn * (w * 0.5 - 0.12)), Vector3(x1 - x0, 0.5, 0.24), 0.03)
	if lod < 2:
		for sgn: float in [-1.0, 1.0]:
			block(b, pal, Vector3(sgn * span * 0.5, 0.5, 0), Vector3(0.8, 1.0, w + 0.3), 0.02)


## Worn floor tiles (2 x 2 m patch) with an inlaid glowing rune circle on variant 2.
static func floor_tiles(b: ULMeshBuilder, pal: ULPalette, lod: int, v: int, o: Dictionary) -> void:
	var size: float = float(o.get("size", 2.0))
	var n := D(lod, 4, 3, 2)
	var t := size / n
	for i in n:
		for j in n:
			if v == 1 and b.rng.randf() < 0.18:
				continue
			var hgt := 0.08 + b.rng.randf_range(-0.02, 0.02)
			var col := pal.floor_col.lerp(pal.rock_light, b.rng.randf_range(0.1, 0.4))
			b.box(Vector3(-size * 0.5 + (i + 0.5) * t, hgt * 0.5, -size * 0.5 + (j + 0.5) * t), Vector3(t - 0.04, hgt, t - 0.04), col, Basis(Vector3.UP, b.rng.randf_range(-0.03, 0.03)), col.lightened(0.05))
	if v == 2:
		b.glow = 0.9
		b.torus(Vector3(0, 0.1, 0), size * 0.32, 0.025, D(lod, 20, 14, 10), 3, pal.glow2, Basis.IDENTITY.scaled(Vector3(1, 0.3, 1)))
		b.glow = 0.0
		runes(b, pal, Vector3(0, 0.1, 0), Vector3.RIGHT, Vector3.FORWARD, 3, 0.14, pal.glow2)


## Monumental door: stone frame, two carved leaves with a rune circle; variant 1 is ajar.
## Opening 2.4 x 3.4 m along X, faces +Z.
static func ancient_door(b: ULMeshBuilder, pal: ULPalette, lod: int, v: int, o: Dictionary) -> void:
	var open_f: float = float(o.get("open", 0.0 if v == 0 else 0.45))
	var w := 2.4
	var h := 3.4
	for sgn: float in [-1.0, 1.0]:
		block(b, pal, Vector3(sgn * (w * 0.5 + 0.35), h * 0.5, 0), Vector3(0.7, h, 0.9), 0.02)
	block(b, pal, Vector3(0, h + 0.3, 0), Vector3(w + 1.6, 0.6, 1.0), 0.02)
	block(b, pal, Vector3(0, h + 0.75, 0), Vector3(1.0, 0.4, 0.8), 0.02)
	var leaf_col := pal.metal.lerp(pal.rock, 0.35)
	for sgn: float in [-1.0, 1.0]:
		var hinge := Vector3(sgn * w * 0.5, 0, 0)
		var basis := Basis(Vector3.UP, -sgn * open_f * 1.4)
		var lw := w * 0.5 - 0.02
		var c := hinge + basis * Vector3(-sgn * lw * 0.5, h * 0.5, 0)
		b.box(c, Vector3(lw, h - 0.04, 0.18), leaf_col, basis, leaf_col.lightened(0.1))
		if lod < 2:
			for k in 3:
				b.box(c + basis * Vector3(0, -h * 0.3 + k * h * 0.3, 0.1), Vector3(lw * 0.85, 0.08, 0.04), leaf_col.darkened(0.25), basis)
			var face := c + basis * Vector3(sgn * lw * 0.32, 0, 0.12)
			runes(b, pal, face + basis * Vector3(0, 0.8, 0), basis * Vector3.RIGHT, Vector3.UP, 1, 0.26, pal.glow2)
			runes(b, pal, face + basis * Vector3(0, -0.6, 0), basis * Vector3.RIGHT, Vector3.UP, 1, 0.2, pal.glow2)
	# seal circle split between leaves (only when closed)
	if open_f < 0.05:
		b.glow = 0.95
		b.torus(Vector3(0, h * 0.55, 0.13), 0.55, 0.04, D(lod, 20, 14, 10), 4, pal.glow2, Basis(Vector3.RIGHT, PI * 0.5))
		b.glow = 0.0
	if lod == 0:
		b.light(Vector3(0, h * 0.55, 0.8), pal.glow2, pal.light_energy * 0.7, 4.5, 1)
	if open_f > 0.05 and lod == 0:
		b.emitter(&"mote", Vector3(0, h * 0.4, -0.5), Vector3(w * 0.4, h * 0.3, 0.3))


## Wall-mounted gear mechanism: two meshing bronze gears and an axle plate (faces +Z).
static func gear_mechanism(b: ULMeshBuilder, pal: ULPalette, lod: int, v: int, _o: Dictionary) -> void:
	block(b, pal, Vector3(0, 0.8, -0.1), Vector3(2.2, 1.6, 0.2), 0.02)
	gear(b, pal, lod, Vector3(-0.42, 0.95, 0.06), 0.55, 12, 0.0)
	gear(b, pal, lod, Vector3(0.43, 0.55, 0.06), 0.36, 8, 0.3 + v * 0.2)
	if v == 1 and lod < 2:
		b.glow = 0.9
		b.disc(Vector3(-0.42, 0.95, 0.16), 0.12, 8, pal.glow2)
		b.glow = 0.0


## A single gear in the XY plane (faces +Z). Exposed for reuse (rotate via node in game).
static func gear(b: ULMeshBuilder, pal: ULPalette, lod: int, c: Vector3, r: float, teeth: int, rot: float) -> void:
	var col := pal.metal
	var basis := Basis(Vector3.RIGHT, PI * 0.5)
	b.cylinder(c + Vector3(0, 0, -0.06), c + Vector3(0, 0, 0.06), r * 0.82, r * 0.82, D(lod, teeth * 2, teeth, 8), col.darkened(0.15), col, true)
	if lod < 2:
		for i in teeth:
			var a := TAU * i / teeth + rot
			var p := c + Vector3(cos(a), sin(a), 0) * r * 0.9
			b.box(p, Vector3(r * 0.22, r * 0.22, 0.1), col, Basis(Vector3.BACK, a), col.lightened(0.1))
		b.cylinder(c + Vector3(0, 0, 0.0), c + Vector3(0, 0, 0.1), r * 0.2, r * 0.18, 8, col.darkened(0.3), col.lightened(0.2), true)


static func lever(b: ULMeshBuilder, pal: ULPalette, lod: int, v: int, _o: Dictionary) -> void:
	block(b, pal, Vector3(0, 0.2, 0), Vector3(0.6, 0.4, 0.4), 0.02)
	var a := -0.6 if v == 0 else 0.6
	var top := Vector3(sin(a) * 0.75, 0.4 + cos(a) * 0.75, 0)
	b.cylinder(Vector3(0, 0.38, 0), top, 0.04, 0.035, D(lod, 6, 5, 4), pal.metal.darkened(0.2), pal.metal)
	b.glow = 0.7 if v == 1 else 0.2
	b.blob(top, Vector3.ONE * 0.08, 7, 4, 0.0, 1.0, pal.glow2.darkened(0.2), pal.glow2)
	b.glow = 0.0


static func pressure_plate(b: ULMeshBuilder, pal: ULPalette, lod: int, v: int, _o: Dictionary) -> void:
	b.box(Vector3(0, 0.03, 0), Vector3(1.1, 0.06, 1.1), stone(pal, -0.1))
	var down := 0.0 if v == 0 else -0.025
	b.box(Vector3(0, 0.07 + down, 0), Vector3(0.85, 0.06, 0.85), stone(pal, 0.1), Basis.IDENTITY, stone(pal, 0.15))
	runes(b, pal, Vector3(0, 0.101 + down, 0), Vector3.RIGHT, Vector3.FORWARD, 1, 0.4, pal.glow if v == 1 else pal.glow.darkened(0.55))


## Altar: stepped dais, carved table, glowing offering bowl (and relic orb on variant 2).
static func altar(b: ULMeshBuilder, pal: ULPalette, lod: int, v: int, _o: Dictionary) -> void:
	block(b, pal, Vector3(0, 0.1, 0), Vector3(2.6, 0.2, 1.8), 0.02)
	block(b, pal, Vector3(0, 0.3, 0), Vector3(2.1, 0.2, 1.4), 0.02)
	block(b, pal, Vector3(0, 0.62, 0), Vector3(1.2, 0.44, 0.7), 0.02)
	block(b, pal, Vector3(0, 0.92, 0), Vector3(1.6, 0.16, 0.95), 0.02)
	if lod < 2:
		runes(b, pal, Vector3(0, 0.62, 0.36), Vector3.RIGHT, Vector3.UP, 4, 0.1, pal.glow)
	var gc := pal.glow if v != 1 else pal.glow2
	b.cylinder(Vector3(0, 1.0, 0), Vector3(0, 1.12, 0), 0.18, 0.28, D(lod, 10, 8, 6), pal.metal.darkened(0.2), pal.metal, true)
	b.glow = 0.95
	b.disc(Vector3(0, 1.125, 0), 0.24, D(lod, 10, 8, 6), gc.lightened(0.3), gc)
	if v == 2:
		b.use(&"glass")
		b.blob(Vector3(0, 1.38, 0), Vector3.ONE * 0.17, D(lod, 10, 8, 6), D(lod, 7, 5, 4), 0.0, 1.0, pal.glow2, pal.glow2.lightened(0.5))
		b.use(&"solid")
	b.glow = 0.0
	if lod == 0:
		b.light(Vector3(0, 1.5, 0), gc, pal.light_energy, 5.0, 2)
		b.emitter(&"mote", Vector3(0, 1.6, 0), Vector3(0.3, 0.4, 0.3))


static func obelisk(b: ULMeshBuilder, pal: ULPalette, lod: int, v: int, _o: Dictionary) -> void:
	var h := 4.2 + v * 0.8
	block(b, pal, Vector3(0, 0.2, 0), Vector3(1.6, 0.4, 1.6), 0.02)
	var col := pal.rock.lerp(pal.rock_dark, 0.4) if v == 1 else stone(pal, 0.05)
	b.spike(Vector3(0, 0.4, 0), Vector3(0, h, 0), 0.62, 4, 8, [col, col.lightened(0.1)], 0.0, 0.0, func(t: float) -> float: return 1.0 - 0.38 * t if t < 0.87 else (1.0 - 0.38 * 0.875) * (1.0 - t) * 8.0)
	if lod < 2:
		for k in 4:
			var a := TAU * k / 4.0
			var nrm := Vector3(cos(a), 0, sin(a))
			var right := Vector3(-nrm.z, 0, nrm.x)
			for row in 3:
				var y := 1.2 + row * 0.75
				var inset := 0.62 * (1.0 - 0.38 * (y - 0.4) / (h - 0.4)) * 0.707
				runes(b, pal, nrm * inset + Vector3(0, y, 0), right, Vector3.UP, 1, 0.22, pal.glow2 if v == 1 else pal.glow)
	if lod == 0 and v == 1:
		b.light(Vector3(0, h * 0.6, 0), pal.glow2, pal.light_energy * 0.6, 4.0, 1)


## Guardian statue: stylised seated long-eared lepus on a plinth (original design).
static func statue(b: ULMeshBuilder, pal: ULPalette, lod: int, v: int, _o: Dictionary) -> void:
	var col := stone(pal, 0.05) if v == 0 else pal.metal.lerp(pal.accent, 0.3)
	var segs := D(lod, 12, 9, 6)
	var rings := D(lod, 8, 6, 4)
	block(b, pal, Vector3(0, 0.3, 0), Vector3(1.4, 0.6, 1.1), 0.02)
	b.shade = 0.04
	# body, haunch, chest, head, ears, paws
	b.blob(Vector3(0, 1.15, -0.1), Vector3(0.48, 0.58, 0.5), segs, rings, 0.04, 1.0, col.darkened(0.1), col)
	b.blob(Vector3(0, 0.82, 0.02), Vector3(0.52, 0.26, 0.55), segs, rings, 0.04, 1.0, col.darkened(0.15), col)
	b.blob(Vector3(0, 1.8, 0.12), Vector3(0.3, 0.28, 0.32), segs, rings, 0.03, 1.0, col.darkened(0.05), col.lightened(0.05))
	b.blob(Vector3(0, 1.72, 0.38), Vector3(0.14, 0.12, 0.13), 8, 5, 0.0, 1.0, col, col.lightened(0.05))
	for sgn: float in [-1.0, 1.0]:
		var base := Vector3(sgn * 0.12, 2.0, 0.05)
		var tip := base + Vector3(sgn * 0.22, 0.95, -0.12)
		b.spike(base, tip, 0.11, D(lod, 7, 5, 4), D(lod, 5, 3, 2), [col, col.lightened(0.08)], 0.0, 0.0, func(t: float) -> float: return 0.75 + 0.5 * sin(t * PI * 0.85) - 0.7 * t * t * t)
		b.blob(Vector3(sgn * 0.16, 0.72, 0.42), Vector3(0.1, 0.08, 0.18), 8, 4, 0.0, 1.0, col.darkened(0.1), col)
		# glowing eyes
		b.glow = 0.95
		b.blob(Vector3(sgn * 0.14, 1.86, 0.38), Vector3(0.045, 0.04, 0.03), 6, 4, 0.0, 1.0, pal.glow2, pal.glow2.lightened(0.4))
		b.glow = 0.0
	b.shade = 0.07
	if lod < 2:
		runes(b, pal, Vector3(0, 0.3, 0.56), Vector3.RIGHT, Vector3.UP, 5, 0.1, pal.glow2)
		if pal.name in [&"ruins", &"fungal", &"lake"]:
			b.use(&"foliage")
			b.blob(Vector3(0.1, 0.62, 0.3), Vector3(0.5, 0.05, 0.35), 8, 3, 0.3, 2.0, pal.plant, pal.plant.lightened(0.15))
			b.use(&"solid")


static func brazier(b: ULMeshBuilder, pal: ULPalette, lod: int, v: int, _o: Dictionary) -> void:
	var sides := D(lod, 10, 8, 6)
	if v == 0:
		b.cylinder(Vector3.ZERO, Vector3(0, 0.15, 0), 0.32, 0.3, sides, pal.metal.darkened(0.3), pal.metal.darkened(0.2))
		b.cylinder(Vector3(0, 0.15, 0), Vector3(0, 0.75, 0), 0.08, 0.06, sides, pal.metal.darkened(0.2), pal.metal)
	else:
		block(b, pal, Vector3(0, 0.38, 0), Vector3(0.45, 0.76, 0.45), 0.02)
	b.cylinder(Vector3(0, 0.75, 0), Vector3(0, 0.98, 0), 0.18, 0.36, sides, pal.metal.darkened(0.1), pal.metal.lightened(0.1))
	b.glow = 1.0
	b.disc(Vector3(0, 0.96, 0), 0.33, sides, pal.accent2.lightened(0.3), pal.glow)
	b.glow = 0.0
	if lod < 2:
		b.use(&"lava")
		b.glow = 1.0
		for i in 3:
			var a := TAU * i / 3.0
			b.spike(Vector3(cos(a) * 0.1, 0.95, sin(a) * 0.1), Vector3(cos(a) * 0.05, 1.3 + b.rng.randf_range(0, 0.2), sin(a) * 0.05), 0.1, 5, 2, [Color(1.0, 0.55, 0.15), Color(1.0, 0.85, 0.4)], 0.0, 0.4)
		b.glow = 0.0
		b.use(&"solid")
	if lod == 0:
		b.light(Vector3(0, 1.3, 0), Color(1.0, 0.7, 0.4), 1.6, 6.0, 2)
		b.emitter(&"ember", Vector3(0, 1.2, 0), Vector3(0.12, 0.2, 0.12))


## Standing rune stone (menhir) with a glowing carved face.
static func rune_stone(b: ULMeshBuilder, pal: ULPalette, lod: int, v: int, _o: Dictionary) -> void:
	var h := 1.4 + v * 0.3
	b.blob(Vector3(0, h * 0.48, 0), Vector3(0.42, h * 0.55, 0.22), D(lod, 9, 7, 5), D(lod, 7, 5, 4), 0.08, 1.0, pal.rock_dark, pal.rock_light, Basis(Vector3.FORWARD, b.rng.randf_range(-0.1, 0.1)), 0.0)
	if lod < 2:
		runes(b, pal, Vector3(0, h * 0.62, 0.2), Vector3.RIGHT, Vector3.UP, 1, 0.24, pal.glow2 if v == 2 else pal.glow)
		runes(b, pal, Vector3(0, h * 0.38, 0.2), Vector3.RIGHT, Vector3.UP, 2, 0.12, pal.glow2 if v == 2 else pal.glow)
