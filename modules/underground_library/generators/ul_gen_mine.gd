class_name ULGenMine
extends RefCounted
## Abandoned mine: timber supports, rails, minecarts, ladders, rope bridges, scaffolds,
## lanterns, plank walkways, ore piles, wooden stairs, barrels and crates.
## Timber uses pal.wood, iron uses pal.metal (rusty), lanterns carry the warm light.


static func register(r: Callable) -> void:
	r.call(&"mine_support", "mine", ULGenMine.support, 3, [20.0, 45.0], &"floor", &"mine", 3.2)
	r.call(&"rail_straight", "mine", ULGenMine.rail, 2, [15.0, 35.0], &"floor", &"mine", 0.15)
	r.call(&"rail_curve", "mine", ULGenMine.rail_curve, 1, [15.0, 35.0], &"floor", &"mine", 0.15)
	r.call(&"minecart", "mine", ULGenMine.minecart, 3, [15.0, 35.0], &"floor", &"mine", 1.1)
	r.call(&"ladder", "mine", ULGenMine.ladder, 2, [12.0, 28.0], &"floor", &"mine", 3.0)
	r.call(&"rope_bridge", "mine", ULGenMine.rope_bridge, 2, [25.0, 55.0], &"floor", &"mine", 1.2)
	r.call(&"scaffold", "mine", ULGenMine.scaffold, 2, [20.0, 45.0], &"floor", &"mine", 3.0)
	r.call(&"mine_lantern", "mine", ULGenMine.lantern, 2, [12.0, 28.0], &"floor", &"mine", 1.8)
	r.call(&"plank_walkway", "mine", ULGenMine.walkway, 2, [15.0, 35.0], &"floor", &"mine", 0.6)
	r.call(&"ore_pile", "mine", ULGenMine.ore_pile, 3, [12.0, 28.0], &"floor", &"mine", 0.6)
	r.call(&"wood_stairs", "mine", ULGenMine.wood_stairs, 2, [15.0, 35.0], &"floor", &"mine", 1.6)
	r.call(&"mine_crates", "mine", ULGenMine.crates, 3, [12.0, 28.0], &"floor", &"mine", 1.0)


static func D(lod: int, a: int, b: int, c: int) -> int:
	return [a, b, c][clampi(lod, 0, 2)]


static func beam(b: ULMeshBuilder, pal: ULPalette, a: Vector3, c: Vector3, t: float, k := 0.0) -> void:
	var d := c - a
	var l := d.length()
	var y := d / l
	var x := (Vector3.UP if absf(y.y) < 0.9 else Vector3.RIGHT).cross(y).normalized()
	var z := x.cross(y)
	var col := pal.wood.lerp(pal.wood.darkened(0.35), clampf(0.3 + k + b.rng.randf_range(-0.15, 0.15), 0.0, 1.0))
	b.box((a + c) * 0.5, Vector3(t, l, t), col, Basis(x, y, z), col.lightened(0.1))


## Timber frame: two posts and a cap beam with braces (opening 3 m wide along X).
static func support(b: ULMeshBuilder, pal: ULPalette, lod: int, v: int, o: Dictionary) -> void:
	var w: float = float(o.get("width", 3.0))
	var h: float = float(o.get("height", 3.0))
	var lean := 0.0 if v != 2 else 0.12
	for sgn: float in [-1.0, 1.0]:
		beam(b, pal, Vector3(sgn * w * 0.5, 0, 0), Vector3(sgn * w * 0.5 + (lean if sgn > 0 else 0.0), h, 0), 0.22)
	beam(b, pal, Vector3(-w * 0.5 - 0.25, h + 0.11, 0), Vector3(w * 0.5 + 0.25 + lean, h + 0.11 - lean * 0.4, 0), 0.24, 0.1)
	if lod < 2:
		for sgn: float in [-1.0, 1.0]:
			beam(b, pal, Vector3(sgn * w * 0.5, h - 0.7, 0), Vector3(sgn * (w * 0.5 - 0.6), h, 0), 0.12, 0.2)
		if v == 1:
			# loose planks on top (lagging)
			for i in 4:
				beam(b, pal, Vector3(-w * 0.5 + 0.3 + i * 0.8, h + 0.25, -0.6), Vector3(-w * 0.5 + 0.3 + i * 0.8, h + 0.25, 0.6), 0.1, 0.3)
		b.use(&"solid")
		var m := pal.metal
		b.box(Vector3(-w * 0.5, h - 0.05, 0.12), Vector3(0.3, 0.06, 0.02), m)
		b.box(Vector3(w * 0.5, h - 0.05, 0.12), Vector3(0.3, 0.06, 0.02), m)


## Rail segment along X (length 2 m), sleepers + two rails; tile end-to-end.
static func rail(b: ULMeshBuilder, pal: ULPalette, lod: int, v: int, o: Dictionary) -> void:
	var l: float = float(o.get("length", 2.0))
	var gauge := 0.7
	var n := int(l / 0.5)
	for i in n:
		if v == 1 and i == 1:
			continue
		var x := -l * 0.5 + (i + 0.5) * l / n
		beam(b, pal, Vector3(x, 0.04, -0.55), Vector3(x, 0.04, 0.55), 0.09, 0.2)
	var m := pal.metal
	for sgn: float in [-1.0, 1.0]:
		b.box(Vector3(0, 0.12, sgn * gauge * 0.5), Vector3(l, 0.07, 0.05), m.darkened(0.15), Basis.IDENTITY, m.lightened(0.25))


## Quarter-curve rail (radius 3 m), from +X heading turning toward -Z.
static func rail_curve(b: ULMeshBuilder, pal: ULPalette, lod: int, _v: int, _o: Dictionary) -> void:
	var R := 3.0
	var n := D(lod, 10, 6, 4)
	var c := Vector3(0, 0, -R)
	for i in n:
		var a := PI * 0.5 * (i + 0.5) / n
		var d := Vector3(sin(a), 0, cos(a))
		beam(b, pal, c + d * (R - 0.55) + Vector3(0, 0.04, 0), c + d * (R + 0.55) + Vector3(0, 0.04, 0), 0.09, 0.2)
	for rr: float in [R - 0.35, R + 0.35]:
		for i in n:
			var a0 := PI * 0.5 * i / n
			var a1 := PI * 0.5 * (i + 1) / n
			var p0 := c + Vector3(sin(a0), 0, cos(a0)) * rr + Vector3(0, 0.12, 0)
			var p1 := c + Vector3(sin(a1), 0, cos(a1)) * rr + Vector3(0, 0.12, 0)
			var d := p1 - p0
			b.box((p0 + p1) * 0.5, Vector3(0.05, 0.07, d.length() + 0.01), pal.metal.darkened(0.15), Basis.looking_at(d.normalized(), Vector3.UP), pal.metal.lightened(0.25))


## Minecart on wheels; variant 1 full of ore, variant 2 tipped over.
static func minecart(b: ULMeshBuilder, pal: ULPalette, lod: int, v: int, _o: Dictionary) -> void:
	var tip := Basis(Vector3.RIGHT, 1.35) if v == 2 else Basis.IDENTITY
	var base := Vector3(0, 0.45 if v == 2 else 0.0, 0)
	var m := pal.metal
	var body := func(p: Vector3, s: Vector3, col: Color) -> void: b.box(base + tip * p, s, col, tip, col.lightened(0.12))
	body.call(Vector3(0, 0.42, 0), Vector3(1.2, 0.08, 0.8), m.darkened(0.2))
	for sgn: float in [-1.0, 1.0]:
		body.call(Vector3(sgn * 0.6, 0.72, 0), Vector3(0.06, 0.6, 0.86), m)
		body.call(Vector3(0, 0.72, sgn * 0.42), Vector3(1.26, 0.6, 0.06), m.darkened(0.05))
		body.call(Vector3(0, 1.02, sgn * 0.44), Vector3(1.3, 0.06, 0.06), m.lightened(0.15))
	if lod < 2:
		for sx: float in [-0.38, 0.38]:
			for sz: float in [-0.42, 0.42]:
				var wc: Vector3 = base + tip * Vector3(sx, 0.2, sz * 1.08)
				b.torus(wc, 0.15, 0.05, D(lod, 10, 8, 6), 4, m.darkened(0.3), tip * Basis(Vector3.RIGHT, PI * 0.5))
	if v == 1:
		ore_pile(b, pal, lod + 1, 0, {"at": Vector3(0, 0.95, 0), "scale": 0.55})


## Wooden ladder leaning on a wall (top at y = h, leaning toward -Z).
static func ladder(b: ULMeshBuilder, pal: ULPalette, lod: int, v: int, _o: Dictionary) -> void:
	var h := 3.0 + v * 1.5
	var lean := 0.25 * h
	for sgn: float in [-1.0, 1.0]:
		beam(b, pal, Vector3(sgn * 0.25, 0, 0), Vector3(sgn * 0.25, h, -lean), 0.07)
	var n := int(h / 0.32)
	for i in range(1, n):
		if lod == 2 and i % 2 == 1:
			continue
		var t := float(i) / n
		beam(b, pal, Vector3(-0.27, h * t, -lean * t), Vector3(0.27, h * t, -lean * t), 0.05, 0.25)


## Rope bridge along X (span 8 m) sagging between posts.
static func rope_bridge(b: ULMeshBuilder, pal: ULPalette, lod: int, v: int, o: Dictionary) -> void:
	var span: float = float(o.get("span", 8.0 + v * 3.0))
	var sag := 0.35 + v * 0.15
	var n := int(span / 0.3) if lod < 2 else int(span / 0.6)
	var rope := pal.wood.lerp(Color(0.75, 0.66, 0.48), 0.5)
	var plank := func(x: float) -> float: return 1.0 - sag * (1.0 - pow(2.0 * x / span, 2.0))
	for i in n:
		var x := -span * 0.5 + (i + 0.5) * span / n
		if v == 1 and i % 7 == 3:
			continue
		var y: float = plank.call(x)
		b.box(Vector3(x, y, 0), Vector3(span / n * 0.8, 0.05, 1.1), pal.wood.lerp(pal.wood.darkened(0.3), b.rng.randf()), Basis(Vector3.FORWARD, b.rng.randf_range(-0.05, 0.05)))
	for sgn: float in [-1.0, 1.0]:
		for hgt in ([0.0, 0.9] if lod < 2 else [0.9]):
			var pts := PackedVector3Array()
			var k := D(lod, 12, 8, 4)
			for i in k + 1:
				var x := lerpf(-span * 0.5, span * 0.5, float(i) / k)
				pts.append(Vector3(x, float(plank.call(x)) + hgt + (0.0 if hgt > 0.0 else -0.03), sgn * 0.6))
			b.tube(pts, [0.025], [rope], 4 if lod == 0 else 3, false, false)
		for px: float in [-span * 0.5 - 0.2, span * 0.5 + 0.2]:
			beam(b, pal, Vector3(px, 0, sgn * 0.6), Vector3(px, 2.0, sgn * 0.6), 0.16)


## Timber scaffold: a 2 x 2 m tower, platform at 2.4 m with a rail.
static func scaffold(b: ULMeshBuilder, pal: ULPalette, lod: int, v: int, _o: Dictionary) -> void:
	var h := 2.4 + v * 1.2
	var s := 1.0
	for sx: float in [-s, s]:
		for sz: float in [-s, s]:
			beam(b, pal, Vector3(sx, 0, sz), Vector3(sx, h + 1.0, sz), 0.14)
	for i in 5:
		beam(b, pal, Vector3(-s - 0.1, h, -s + i * 0.5), Vector3(s + 0.1, h, -s + i * 0.5), 0.1, 0.25)
	if lod < 2:
		for sx: float in [-s, s]:
			beam(b, pal, Vector3(sx, 0.2, -s), Vector3(sx, h - 0.1, s), 0.08, 0.3)
		beam(b, pal, Vector3(-s, h + 0.9, s), Vector3(s, h + 0.9, s), 0.08)
		beam(b, pal, Vector3(-s, h + 0.9, -s), Vector3(-s, h + 0.9, s), 0.08)
		ladder(b, pal, lod + 1, 0, {})


## Hanging lantern on a post (variant 1: standing on a crate). Key warm light of the mine.
static func lantern(b: ULMeshBuilder, pal: ULPalette, lod: int, v: int, _o: Dictionary) -> void:
	var top := Vector3(0.35, 1.7, 0)
	if v == 0:
		beam(b, pal, Vector3.ZERO, Vector3(0, 1.9, 0), 0.12)
		beam(b, pal, Vector3(-0.05, 1.82, 0), Vector3(0.45, 1.82, 0), 0.07)
	else:
		# floor lantern on a small crate
		top = Vector3(0, 0.82, 0)
		b.box(Vector3(0, 0.25, 0), Vector3(0.5, 0.5, 0.5), pal.wood, Basis(Vector3.UP, 0.3), pal.wood.lightened(0.1))
	var m := pal.metal
	var lc := top + Vector3(0, -0.25, 0)
	b.box(lc + Vector3(0, 0.15, 0), Vector3(0.2, 0.04, 0.2), m.darkened(0.2))
	b.box(lc + Vector3(0, -0.15, 0), Vector3(0.22, 0.04, 0.22), m.darkened(0.2))
	b.use(&"glass")
	b.glow = 1.0
	b.box(lc, Vector3(0.15, 0.26, 0.15), pal.glow, Basis.IDENTITY, pal.glow.lightened(0.3))
	b.glow = 0.0
	b.use(&"solid")
	if lod < 2:
		for sx: float in [-0.09, 0.09]:
			for sz: float in [-0.09, 0.09]:
				b.box(lc + Vector3(sx, 0, sz), Vector3(0.025, 0.3, 0.025), m)
		b.torus(lc + Vector3(0, 0.22, 0), 0.04, 0.012, 6, 3, m, Basis(Vector3.RIGHT, PI * 0.5))
	if lod == 0:
		b.light(lc, pal.light_color, pal.light_energy, 6.0, 2)


## Plank walkway on short posts along X (3 m), for wet or uneven floors.
static func walkway(b: ULMeshBuilder, pal: ULPalette, lod: int, v: int, o: Dictionary) -> void:
	var l: float = float(o.get("length", 3.0))
	var y := 0.35 + v * 0.25
	var n := int(l / 0.25) if lod < 2 else int(l / 0.5)
	for i in n:
		var x := -l * 0.5 + (i + 0.5) * l / n
		b.box(Vector3(x, y, 0), Vector3(l / n * 0.88, 0.05, 1.0), pal.wood.lerp(pal.wood.darkened(0.3), b.rng.randf()), Basis(Vector3.FORWARD, b.rng.randf_range(-0.03, 0.03)))
	for sgn: float in [-1.0, 1.0]:
		beam(b, pal, Vector3(-l * 0.5, y - 0.07, sgn * 0.4), Vector3(l * 0.5, y - 0.07, sgn * 0.4), 0.1, 0.3)
		for px: float in [-l * 0.4, l * 0.4]:
			beam(b, pal, Vector3(px, -0.1, sgn * 0.4), Vector3(px, y - 0.07, sgn * 0.4), 0.1, 0.35)


## Heap of mined ore with glinting nuggets. opts: at, scale.
static func ore_pile(b: ULMeshBuilder, pal: ULPalette, lod: int, v: int, o: Dictionary) -> void:
	var at: Vector3 = o.get("at", Vector3.ZERO)
	var s: float = float(o.get("scale", 1.0)) * (0.8 + v * 0.25)
	b.use(&"solid")
	b.blob(at + Vector3(0, 0.0, 0), Vector3(0.75, 0.42, 0.65) * s, D(lod, 10, 8, 6), D(lod, 6, 5, 4), 0.25, 2.2, pal.rock_dark, pal.rock, Basis.IDENTITY, at.y)
	var nugget := [pal.accent, Color(0.62, 0.38, 0.95), Color(0.30, 0.75, 0.55)][v % 3] as Color
	b.glow = 0.45
	for i in D(lod, 10, 6, 3):
		var a := b.rng.randf() * TAU
		var r := b.rng.randf_range(0.1, 0.6)
		var p := at + Vector3(cos(a) * r * 0.75, (1.0 - r * r) * 0.4 * 1.0, sin(a) * r * 0.65) * s
		b.blob(p, Vector3.ONE * b.rng.randf_range(0.05, 0.09) * s, 5, 3, 0.3, 3.0, nugget.darkened(0.2), nugget.lightened(0.2))
	b.glow = 0.0
	if lod < 2 and v == 0 and o.is_empty():
		# pickaxe resting on the heap
		beam(b, pal, Vector3(0.6, 0.05, 0.3), Vector3(0.1, 0.55, 0.0), 0.05)
		b.box(Vector3(0.12, 0.57, 0.0), Vector3(0.06, 0.06, 0.5), pal.metal, Basis(Vector3.FORWARD, 0.8), pal.metal.lightened(0.2))


## Wooden stairs climbing along -Z, with stringers.
static func wood_stairs(b: ULMeshBuilder, pal: ULPalette, lod: int, v: int, o: Dictionary) -> void:
	var steps: int = int(o.get("steps", 6 + v * 3))
	var rise := 0.25
	var run := 0.3
	for i in steps:
		var y := (i + 1) * rise
		b.box(Vector3(0, y - 0.025, -i * run - run * 0.5), Vector3(1.3, 0.05, run * 0.95), pal.wood.lerp(pal.wood.darkened(0.3), b.rng.randf()))
	for sgn: float in [-1.0, 1.0]:
		beam(b, pal, Vector3(sgn * 0.65, 0.0, 0.0), Vector3(sgn * 0.65, steps * rise, -steps * run), 0.1)
		if lod < 2:
			for i in range(0, steps, 3):
				beam(b, pal, Vector3(sgn * 0.65, 0, -i * run - run * 0.5), Vector3(sgn * 0.65, (i + 1) * rise - 0.05, -i * run - run * 0.5), 0.09, 0.3)


## Crates and a barrel (mine supplies).
static func crates(b: ULMeshBuilder, pal: ULPalette, lod: int, v: int, _o: Dictionary) -> void:
	var n := 1 + v
	for i in n:
		var s := b.rng.randf_range(0.5, 0.7)
		var p := Vector3(i * 0.75 - n * 0.3, s * 0.5, b.rng.randf_range(-0.2, 0.2))
		if i == 2:
			p = Vector3(0.0, 0.55 + s * 0.5, 0.0)
		var basis := Basis(Vector3.UP, b.rng.randf_range(-0.4, 0.4))
		b.box(p, Vector3(s, s, s), pal.wood, basis, pal.wood.lightened(0.1))
		if lod < 2:
			for k: float in [-1.0, 1.0]:
				b.box(p + basis * Vector3(0, k * s * 0.38, s * 0.505), Vector3(s * 1.0, 0.06, 0.02), pal.wood.darkened(0.3), basis)
	b.cylinder(Vector3(-0.9, 0, 0.3), Vector3(-0.9, 0.85, 0.3), 0.3, 0.3, D(lod, 10, 8, 6), pal.wood.darkened(0.1), pal.wood)
	if lod < 2:
		for y: float in [0.15, 0.7]:
			b.torus(Vector3(-0.9, y, 0.3), 0.305, 0.02, D(lod, 10, 8, 6), 3, pal.metal.darkened(0.2))
