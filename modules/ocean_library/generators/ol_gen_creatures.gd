class_name OLGenCreatures
extends RefCounted
## Sea creatures (visual only, no AI): reef and open-sea fish, a shark, a manta ray, jellyfish,
## crabs, a sea turtle, an octopus, a dolphin and a seahorse.
## Swimmers face -Z (Node3D.look_at convention) with the body centre at the origin (anchor "swim");
## crabs and octopuses stand on the ground. Motion lives in the creature shader:
## UV2.x tail wiggle (0 head .. 1 tail), UV2.y > 0 bell pulse, UV2.y < 0 wing/flipper flap.

const FISH := {
	# id: [length m, height/len, width/len, body shape, pattern, colours from palette or fixed]
	&"reef_fish": [0.28, 0.55, 0.16, "disc", "bands"],
	&"striped_fish": [0.22, 0.38, 0.2, "oval", "stripes"],
	&"parrot_fish": [0.55, 0.36, 0.24, "oval", "scales"],
	&"tuna": [1.3, 0.26, 0.2, "torpedo", "countershade"],
	&"barracuda": [1.1, 0.13, 0.11, "needle", "countershade"],
	&"puffer": [0.32, 0.6, 0.55, "round", "spots"],
	&"lantern_fish": [0.3, 0.3, 0.18, "oval", "lantern"],
}


static func register(r: Callable) -> void:
	for id: StringName in FISH:
		var f: Array = FISH[id]
		var sea: StringName = &"abyss" if id == &"lantern_fish" else (&"temperate" if id in [&"tuna", &"barracuda"] else &"coral")
		r.call(id, "creature", OLGenCreatures.fish.bind(id), 4, [16.0 * maxf(1.0, f[0]), 36.0 * maxf(1.0, f[0])], &"swim", sea, f[0] * f[1])
	r.call(&"shark", "creature", OLGenCreatures.shark, 2, [40.0, 80.0], &"swim", &"tropical", 0.8)
	r.call(&"manta_ray", "creature", OLGenCreatures.manta_ray, 2, [40.0, 80.0], &"swim", &"tropical", 0.5)
	r.call(&"jellyfish", "creature", OLGenCreatures.jellyfish, 4, [18.0, 40.0], &"swim", &"abyss", 0.9)
	r.call(&"crab", "creature", OLGenCreatures.crab, 3, [10.0, 22.0], &"ground", &"tropical", 0.15)
	r.call(&"sea_turtle", "creature", OLGenCreatures.sea_turtle, 2, [30.0, 60.0], &"swim", &"tropical", 0.4)
	r.call(&"octopus", "creature", OLGenCreatures.octopus, 3, [15.0, 32.0], &"ground", &"temperate", 0.5)
	r.call(&"dolphin", "creature", OLGenCreatures.dolphin, 2, [40.0, 80.0], &"swim", &"temperate", 0.5)
	r.call(&"seahorse", "creature", OLGenCreatures.seahorse, 3, [8.0, 18.0], &"swim", &"coral", 0.18)


static func D(lod: int, a: int, b: int, c: int) -> int:
	return [a, b, c][clampi(lod, 0, 2)]


## Lofted fish-like body along Z from head (-L/2) to tail (+L/2).
## prof(t) -> Vector2(half width, half height) in metres; colf(t, angle, up) -> Color.
## Wiggle weight grows from 0 at the head to 1 at the tail (rigid front third).
static func body(b: OLMeshBuilder, length: float, rings: int, sides: int, prof: Callable, colf: Callable, z0 := 0.0, y_off: Callable = Callable()) -> PackedVector3Array:
	var rows := []
	var centres := PackedVector3Array()
	for i in rings + 1:
		var t := float(i) / rings
		var z := -length * 0.5 + length * t + z0
		var wh: Vector2 = prof.call(t)
		var yc: float = float(y_off.call(t)) if y_off.is_valid() else 0.0
		var row := []
		for s in sides:
			var a := TAU * s / sides
			row.append(Vector3(sin(a) * wh.x, yc + cos(a) * wh.y, z))
		rows.append(row)
		centres.append(Vector3(0, yc, z))
	var keep := b.shade
	b.shade = 0.0
	for i in rings:
		for s in sides:
			var s1 := (s + 1) % sides
			var q := [rows[i][s], rows[i][s1], rows[i + 1][s1], rows[i + 1][s]]
			var t0 := float(i) / rings
			var t1 := float(i + 1) / rings
			var a0 := TAU * s / sides
			var a1 := TAU * s1 / sides
			var cs := [colf.call(t0, a0, cos(a0)), colf.call(t0, a1, cos(a1)), colf.call(t1, a1, cos(a1)), colf.call(t1, a0, cos(a0))]
			var mid := (centres[i] + centres[i + 1]) * 0.5
			b.tri_out(q[0], q[1], q[2], mid, cs[0], cs[1], cs[2])
			b.tri_out(q[0], q[2], q[3], mid, cs[0], cs[2], cs[3])
	# closing caps (nose and tail tip are usually ~0 radius, this seals small gaps)
	b.shade = keep
	return centres


## Tail wiggle weights; amplitude grows with body length (the shader amplitude is in metres).
static func wiggle_fn(length: float, z0 := 0.0, rigid := 0.3) -> Callable:
	var k := clampf(length * 0.6, 0.35, 2.0)
	return func(p: Vector3) -> Vector2:
		var t := clampf(((p.z - z0) / length + 0.5 - rigid) / (1.0 - rigid), 0.0, 1.0)
		return Vector2(t * t * k, 0.0)


## Thin double-sided fin as a fan of triangles (front + back faces).
static func fin(b: OLMeshBuilder, pts: PackedVector3Array, col: Color, col_edge: Color) -> void:
	for i in range(1, pts.size() - 1):
		b.tri(pts[0], pts[i], pts[i + 1], col, col_edge, col_edge)
		b.tri(pts[0], pts[i + 1], pts[i], col, col_edge, col_edge)


static func eye(b: OLMeshBuilder, p: Vector3, r: float, lod: int, glow_col: Variant = null) -> void:
	if lod >= 2:
		return
	for sgn: float in [-1.0, 1.0]:
		var c := Vector3(p.x * sgn, p.y, p.z)
		b.blob(c, Vector3(r * 0.5, r, r), 6, 4, 0.0, 1.0, Color(0.92, 0.92, 0.88), Color(0.95, 0.95, 0.9))
		if glow_col != null:
			b.glow = 0.9
		b.blob(c + Vector3(sgn * r * 0.35, 0, -r * 0.15), Vector3(r * 0.3, r * 0.65, r * 0.65), 6, 3, 0.0, 1.0, (glow_col as Color) if glow_col != null else Color(0.05, 0.05, 0.07), (glow_col as Color) if glow_col != null else Color(0.08, 0.08, 0.1))
		b.glow = 0.0


static func _fish_colors(id: StringName, pal: OLPalette, v: int) -> Array:
	var sets := {
		&"reef_fish": [[pal.coral3, Color(0.98, 0.84, 0.25)], [Color(0.2, 0.45, 0.95), Color(0.98, 0.84, 0.25)], [pal.coral1, Color(0.97, 0.97, 0.95)], [Color(0.55, 0.3, 0.8), Color(0.98, 0.84, 0.25)]],
		&"striped_fish": [[Color(1.0, 0.5, 0.12), Color(0.98, 0.98, 0.96)], [Color(0.95, 0.85, 0.2), Color(0.1, 0.1, 0.14)], [Color(0.3, 0.7, 0.9), Color(0.98, 0.98, 0.96)], [pal.coral1, Color(0.2, 0.15, 0.3)]],
		&"parrot_fish": [[Color(0.2, 0.75, 0.6), Color(0.95, 0.5, 0.7)], [Color(0.35, 0.5, 0.95), Color(0.95, 0.8, 0.3)], [Color(0.85, 0.35, 0.45), Color(0.3, 0.8, 0.75)], [Color(0.4, 0.8, 0.35), Color(0.3, 0.55, 0.95)]],
		&"tuna": [[Color(0.12, 0.2, 0.38), Color(0.85, 0.88, 0.92)], [Color(0.15, 0.3, 0.35), Color(0.9, 0.9, 0.85)], [Color(0.1, 0.14, 0.25), Color(0.8, 0.85, 0.95)], [Color(0.2, 0.25, 0.32), Color(0.95, 0.85, 0.3)]],
		&"barracuda": [[Color(0.35, 0.42, 0.48), Color(0.88, 0.9, 0.92)], [Color(0.3, 0.38, 0.3), Color(0.85, 0.88, 0.8)], [Color(0.25, 0.3, 0.42), Color(0.9, 0.92, 0.95)], [Color(0.4, 0.4, 0.45), Color(0.9, 0.9, 0.9)]],
		&"puffer": [[Color(0.85, 0.75, 0.45), Color(0.95, 0.93, 0.85)], [Color(0.45, 0.55, 0.35), Color(0.92, 0.92, 0.85)], [Color(0.9, 0.6, 0.3), Color(0.98, 0.95, 0.9)], [Color(0.4, 0.45, 0.6), Color(0.95, 0.95, 0.95)]],
		&"lantern_fish": [[Color(0.12, 0.1, 0.16), pal.glow], [Color(0.08, 0.08, 0.1), pal.glow2], [Color(0.16, 0.12, 0.22), Color(0.6, 0.95, 1.0)], [Color(0.1, 0.1, 0.12), Color(0.95, 0.95, 0.98)]],
	}
	return sets[id][v % 4]


## Generic fish built from FISH params. v selects one of four colourways.
static func fish(b: OLMeshBuilder, pal: OLPalette, lod: int, v: int, _o: Dictionary, id: StringName = &"reef_fish") -> void:
	var f: Array = FISH[id]
	var L: float = f[0]
	var hh: float = f[1] * L * 0.5
	var hw: float = f[2] * L * 0.5
	var shape: String = f[3]
	var pattern: String = f[4]
	var cs := _fish_colors(id, pal, v)
	var c0: Color = cs[0]
	var c1: Color = cs[1]
	var prof := func(t: float) -> Vector2:
		var k: float
		match shape:
			"disc": k = sin(PI * pow(t, 0.75)) * (1.0 - 0.55 * t)
			"torpedo": k = sin(PI * pow(t, 0.62)) * (1.0 - 0.85 * t * t)
			"needle": k = sin(PI * pow(t, 0.55)) * (1.0 - 0.8 * t)
			"round": k = sin(PI * pow(t, 0.9))
			_: k = sin(PI * pow(t, 0.7)) * (1.0 - 0.6 * t)
		k = maxf(k, 0.12 if t > 0.0 and t < 1.0 else 0.04)
		return Vector2(hw * k, hh * k)
	var colf := func(t: float, a: float, up: float) -> Color:
		var c: Color
		match pattern:
			"bands": c = c0 if fmod(t * 3.2, 1.0) < 0.72 else c1
			"stripes": c = c0 if absf(sin(t * TAU * 2.0)) > 0.35 else c1
			"scales": c = c0.lerp(c1, 0.5 + 0.5 * sin(t * 40.0) * sin(a * 6.0)).lerp(c0, 0.35)
			"countershade": c = c1.lerp(c0, smoothstep(-0.3, 0.4, up))
			"spots": c = c1.lerp(c0, smoothstep(-0.2, 0.3, up)).darkened(0.35 if sin(t * 31.0) * sin(a * 9.0) > 0.6 else 0.0)
			_: c = c0
		if pattern != "countershade" and up < -0.5:
			c = c.lerp(c1.lightened(0.3), 0.35)
		return c
	b.use(&"creature")
	b.anim_fn = wiggle_fn(L)
	body(b, L * 0.82, D(lod, 9, 6, 4), D(lod, 8, 6, 4), prof, colf, -L * 0.05)
	# tail fin
	var tz := L * 0.36
	var tail_h := hh * (1.5 if shape != "disc" else 1.1)
	var forked := shape in ["torpedo", "needle"]
	var tcol := c0.darkened(0.1)
	var tedge := (c1 if pattern in ["bands", "stripes"] else c0).lightened(0.1)
	if forked:
		fin(b, PackedVector3Array([Vector3(0, 0, tz - L * 0.04), Vector3(0, tail_h, tz + L * 0.2), Vector3(0, 0, tz + L * 0.08), Vector3(0, -tail_h, tz + L * 0.2)]), tcol, tedge)
	else:
		fin(b, PackedVector3Array([Vector3(0, 0, tz - L * 0.03), Vector3(0, tail_h * 0.9, tz + L * 0.18), Vector3(0, 0, tz + L * 0.15), Vector3(0, -tail_h * 0.9, tz + L * 0.18)]), tcol, tedge)
	if lod < 2:
		# dorsal and anal fins
		var dh := hh * (0.9 if shape == "disc" else 0.6)
		fin(b, PackedVector3Array([Vector3(0, hh * 0.7, -L * 0.18), Vector3(0, hh + dh, -L * 0.05), Vector3(0, hh * 0.6 + dh * 0.5, L * 0.18), Vector3(0, hh * 0.35, L * 0.24)]), tcol, tedge)
		fin(b, PackedVector3Array([Vector3(0, -hh * 0.6, L * 0.02), Vector3(0, -hh - dh * 0.5, L * 0.14), Vector3(0, -hh * 0.3, L * 0.26)]), tcol, tedge)
		# pectoral fins
		b.anim_fn = Callable()
		b.anim = Vector2(0.15, 0)
		for sgn: float in [-1.0, 1.0]:
			var r := Vector3(hw * 0.9 * sgn, -hh * 0.15, -L * 0.12)
			fin(b, PackedVector3Array([r, r + Vector3(hw * 0.9 * sgn, -hh * 0.3, L * 0.12), r + Vector3(hw * 0.3 * sgn, -hh * 0.2, L * 0.16)]), c1.lerp(c0, 0.5), c1)
		b.anim = Vector2.ZERO
	b.anim_fn = Callable()
	eye(b, Vector3(hw * 0.55, hh * 0.25, -L * 0.33), clampf(L * 0.045, 0.012, 0.05), lod)
	if pattern == "lantern":
		# photophores along the flank and a lure
		b.glow = 1.0
		for i in D(lod, 6, 3, 0):
			for sgn: float in [-1.0, 1.0]:
				b.blob(Vector3(hw * 0.75 * sgn, -hh * 0.35, -L * 0.2 + L * 0.08 * i), Vector3.ONE * L * 0.018, 4, 3, 0.0, 1.0, c1, c1)
		b.tube(PackedVector3Array([Vector3(0, hh * 0.8, -L * 0.3), Vector3(0, hh * 1.8, -L * 0.42), Vector3(0, hh * 1.4, -L * 0.58)]), [0.004, 0.003, 0.003], [c0], 3)
		b.blob(Vector3(0, hh * 1.4, -L * 0.6), Vector3.ONE * L * 0.05, 6, 4, 0.0, 1.0, c1, c1.lightened(0.4))
		b.glow = 0.0


## Reef shark: grey countershaded torpedo, tall dorsal fin, sweeping tail.
static func shark(b: OLMeshBuilder, pal: OLPalette, lod: int, v: int, _o: Dictionary) -> void:
	var L := 2.4 + v * 0.6
	var top: Color = [Color(0.42, 0.48, 0.55), Color(0.5, 0.47, 0.42)][v % 2]
	var belly := Color(0.9, 0.9, 0.88)
	b.use(&"creature")
	b.anim_fn = wiggle_fn(L, 0.0, 0.35)
	var prof := func(t: float) -> Vector2:
		var k := maxf(sin(PI * pow(t, 0.55)) * (1.0 - 0.85 * t), 0.05)
		return Vector2(0.15 * L * k, 0.13 * L * k)
	var colf := func(_t: float, _a: float, up: float) -> Color: return belly.lerp(top, smoothstep(-0.35, 0.2, up))
	body(b, L * 0.88, D(lod, 11, 7, 5), D(lod, 9, 7, 5), prof, colf, -L * 0.06)
	var tz := L * 0.36
	fin(b, PackedVector3Array([Vector3(0, 0, tz - 0.1), Vector3(0, L * 0.22, tz + L * 0.16), Vector3(0, 0.02, tz + L * 0.07), Vector3(0, -L * 0.12, tz + L * 0.1)]), top.darkened(0.1), top)
	fin(b, PackedVector3Array([Vector3(0, L * 0.1, -L * 0.1), Vector3(0, L * 0.25, L * 0.02), Vector3(0, L * 0.09, L * 0.08)]), top.darkened(0.1), top)
	b.anim_fn = Callable()
	b.anim = Vector2(0.05, 0)
	for sgn: float in [-1.0, 1.0]:
		var r := Vector3(L * 0.1 * sgn, -L * 0.05, -L * 0.12)
		fin(b, PackedVector3Array([r, r + Vector3(L * 0.22 * sgn, -L * 0.08, L * 0.12), r + Vector3(L * 0.05 * sgn, -L * 0.02, L * 0.14)]), top, top.lightened(0.1))
	b.anim = Vector2.ZERO
	eye(b, Vector3(L * 0.06, L * 0.03, -L * 0.34), L * 0.012, lod)


## Manta ray: wide diamond wings that flap (UV2.y < 0), cephalic fins and a whip tail.
static func manta_ray(b: OLMeshBuilder, pal: OLPalette, lod: int, v: int, _o: Dictionary) -> void:
	var W := 2.6 + v * 0.8
	var top: Color = [Color(0.12, 0.13, 0.17), pal.water_deep.darkened(0.5)][v % 2]
	var belly := Color(0.92, 0.92, 0.9)
	b.use(&"creature")
	var n := D(lod, 8, 5, 3)
	b.anim_fn = func(p: Vector3) -> Vector2: return Vector2(0.0, -clampf(absf(p.x) / (W * 0.5), 0.0, 1.0) * 0.6)
	for sgn: float in [-1.0, 1.0]:
		# leading edge sweeps back to the wing tip, trailing edge curves back in: a strip of quads
		var lead := []
		var trail := []
		for i in n + 1:
			var t := float(i) / n
			lead.append(Vector3(sgn * W * 0.5 * t, 0.1 * (1.0 - t * t), -W * 0.2 + W * 0.3 * t * t))
			trail.append(Vector3(sgn * W * 0.5 * t, 0.06 * (1.0 - t * t), W * 0.18 - W * 0.06 * t + W * 0.0 * t))
		for i in n:
			var ct := top.lerp(top.lightened(0.12), float(i) / n)
			var a: Vector3 = lead[i]
			var bb: Vector3 = lead[i + 1]
			var c: Vector3 = trail[i + 1]
			var d: Vector3 = trail[i]
			b.tri_out(a, bb, c, Vector3(0, -1, 0), ct)
			b.tri_out(a, c, d, Vector3(0, -1, 0), ct)
			var lo := Vector3(0, -0.07, 0)
			var ab := a * Vector3(1, 0.2, 1) + lo * (1.0 - float(i) / n)
			var bbb := bb * Vector3(1, 0.2, 1) + lo * (1.0 - float(i + 1) / n)
			var cb := c * Vector3(1, 0.2, 1) + lo * (1.0 - float(i + 1) / n)
			var db := d * Vector3(1, 0.2, 1) + lo * (1.0 - float(i) / n)
			b.tri_out(ab, bbb, cb, Vector3(0, 1, 0), belly)
			b.tri_out(ab, cb, db, Vector3(0, 1, 0), belly)
			# leading and trailing edge walls
			b.tri_out(a, bb, bbb, Vector3(0, 0, W), ct.darkened(0.1))
			b.tri_out(a, bbb, ab, Vector3(0, 0, W), ct.darkened(0.1))
			b.tri_out(d, c, cb, Vector3(0, 0, -W), ct.darkened(0.15))
			b.tri_out(d, cb, db, Vector3(0, 0, -W), ct.darkened(0.15))
	b.anim_fn = Callable()
	# body ridge, cephalic fins, tail
	b.blob(Vector3(0, 0.05, 0), Vector3(W * 0.12, 0.13, W * 0.22), D(lod, 8, 6, 5), 4, 0.0, 1.0, belly, top)
	for sgn: float in [-1.0, 1.0]:
		fin(b, PackedVector3Array([Vector3(sgn * W * 0.08, 0.02, -W * 0.2), Vector3(sgn * W * 0.11, 0.0, -W * 0.34), Vector3(sgn * W * 0.05, 0.0, -W * 0.25)]), top, top.lightened(0.1))
	b.anim_fn = wiggle_fn(W, 0.0, 0.5)
	b.tube(PackedVector3Array([Vector3(0, 0.02, W * 0.2), Vector3(0, 0.0, W * 0.45), Vector3(0, -0.02, W * 0.7)]), [0.03, 0.015, 0.004], [top], 3)
	b.anim_fn = Callable()
	eye(b, Vector3(W * 0.1, 0.06, -W * 0.18), W * 0.012, lod)


## Jellyfish: translucent pulsing bell with glowing rim and drifting tentacles.
## v: 0 moon (pale), 1 sea nettle (amber), 2 abyss (violet glow), 3 lion's mane (red, big).
static func jellyfish(b: OLMeshBuilder, pal: OLPalette, lod: int, v: int, _o: Dictionary) -> void:
	var r: float = [0.3, 0.25, 0.35, 0.5][v % 4]
	var col: Color = [Color(0.85, 0.9, 1.0), Color(0.95, 0.65, 0.3), pal.glow2, Color(0.85, 0.3, 0.25)][v % 4]
	var gl: float = [0.35, 0.3, 0.85, 0.25][v % 4]
	b.use(&"creature")
	var segs := D(lod, 12, 8, 6)
	var rings := D(lod, 5, 3, 2)
	b.anim_fn = func(p: Vector3) -> Vector2: return Vector2(0.0, clampf(1.0 - p.y / r, 0.0, 1.0) * 0.9 + 0.1)
	b.glow = gl
	var rows := []
	for i in rings + 1:
		var phi := PI * 0.5 * float(i) / rings
		var row := []
		for s in segs:
			var a := TAU * s / segs
			var scallop := 1.0 + (0.06 * cos(a * segs * 0.5) if i == rings else 0.0)
			row.append(Vector3(sin(phi) * cos(a) * r * scallop, cos(phi) * r * 0.75, sin(phi) * sin(a) * r * scallop))
		rows.append(row)
	for i in rings:
		for s in segs:
			var s1 := (s + 1) % segs
			var c0 := col.lerp(col.lightened(0.4), float(i) / rings)
			if i > 0:
				b.tri_out(rows[i][s], rows[i][s1], rows[i + 1][s1], Vector3(0, -0.5, 0), c0)
			b.tri_out(rows[i][s], rows[i + 1][s1], rows[i + 1][s], Vector3(0, -0.5, 0), c0)
	b.glow = gl * 0.8
	b.blob(Vector3(0, r * 0.25, 0), Vector3(r * 0.4, r * 0.3, r * 0.4), 6, 4, 0.0, 1.0, col.lightened(0.2), col)
	# tentacles and oral arms hang down; they wiggle like a fish tail (along -y via z sway)
	var n := D(lod, 10, 6, 3)
	for i in n:
		var a := TAU * i / n
		var p0 := Vector3(cos(a) * r * 0.85, 0.0, sin(a) * r * 0.85)
		var tl: float = r * float([2.2, 3.0, 2.6, 4.0][v % 4]) * b.rng.randf_range(0.7, 1.0)
		var pts := PackedVector3Array()
		var k := D(lod, 5, 3, 2)
		for j in k + 1:
			var t := float(j) / k
			pts.append(p0 * (1.0 - 0.3 * t) + Vector3(sin(t * 5.0 + a) * 0.05, -tl * t, cos(t * 4.0 + a) * 0.05))
		b.anim_fn = func(p: Vector3) -> Vector2: return Vector2(clampf(-p.y / tl, 0.0, 1.0) * 0.8, clampf(-p.y / tl, 0.0, 1.0) * 0.3)
		b.tube(pts, [0.012, 0.004], [col.lightened(0.2), col.lightened(0.45)], 3, false, false)
	b.anim_fn = Callable()
	b.glow = 0.0
	if v % 4 == 2 and lod < 2:
		b.light(Vector3(0, 0.0, 0), pal.glow2, 0.5, 3.0, 0)


## Beach / reef crab with claws and jointed legs (v: colour, size).
static func crab(b: OLMeshBuilder, pal: OLPalette, lod: int, v: int, _o: Dictionary) -> void:
	var s := 0.12 + v * 0.04
	var col: Color = [Color(0.85, 0.35, 0.2), Color(0.95, 0.6, 0.25), pal.coral3.lerp(Color(0.3, 0.25, 0.5), 0.5)][v % 3]
	b.use(&"creature")
	b.blob(Vector3(0, s * 0.9, 0), Vector3(s * 1.2, s * 0.5, s), D(lod, 9, 7, 5), D(lod, 5, 4, 3), 0.05, 2.0, col.darkened(0.3).lerp(Color(0.95, 0.9, 0.8), 0.4), col.lightened(0.1))
	var sides := D(lod, 4, 3, 3)
	for sgn: float in [-1.0, 1.0]:
		for i in D(lod, 3, 3, 2):
			var a := lerpf(-0.6, 0.7, float(i) / 2.0)
			var hip := Vector3(sgn * s * 1.0, s * 0.85, s * 0.6 * sin(a))
			var knee := hip + Vector3(sgn * s * 0.8, s * 0.35, s * 0.3 * sin(a))
			var foot := knee + Vector3(sgn * s * 0.5, -s * 1.2, s * 0.2 * sin(a))
			b.tube(PackedVector3Array([hip, knee, foot]), [s * 0.1, s * 0.08, s * 0.03], [col.darkened(0.1), col], sides, false, true)
		# claw arm
		var sh := Vector3(sgn * s * 0.8, s * 0.9, -s * 0.8)
		var el := sh + Vector3(sgn * s * 0.5, s * 0.2, -s * 0.5)
		b.tube(PackedVector3Array([sh, el]), [s * 0.12, s * 0.12], [col], sides)
		var cs := 1.25 if sgn > 0.0 and v == 1 else 1.0   # fiddler-style big claw
		b.blob(el + Vector3(sgn * s * 0.1, 0, -s * 0.35 * cs), Vector3(s * 0.28, s * 0.22, s * 0.45) * cs, 7, 4, 0.0, 1.0, col.darkened(0.15), col.lightened(0.15))
		b.spike(el + Vector3(sgn * s * 0.15, s * 0.05, -s * 0.7 * cs), el + Vector3(sgn * s * 0.05, s * 0.1, -s * 1.1 * cs), s * 0.08, 3, 1, [col.lightened(0.2)])
	# eye stalks
	for sgn: float in [-1.0, 1.0]:
		b.cylinder(Vector3(sgn * s * 0.3, s * 1.2, -s * 0.7), Vector3(sgn * s * 0.35, s * 1.55, -s * 0.8), s * 0.04, s * 0.04, 3, col, col, false)
		b.blob(Vector3(sgn * s * 0.35, s * 1.58, -s * 0.8), Vector3.ONE * s * 0.08, 5, 3, 0.0, 1.0, Color(0.05, 0.05, 0.06), Color(0.1, 0.1, 0.12))


## Sea turtle: domed shell with plates, flapping flippers (UV2.y < 0), head and tail.
static func sea_turtle(b: OLMeshBuilder, pal: OLPalette, lod: int, v: int, _o: Dictionary) -> void:
	var L := 0.9 + v * 0.3
	var shell_c: Color = [Color(0.42, 0.36, 0.2), Color(0.3, 0.38, 0.3)][v % 2]
	var skin := Color(0.55, 0.55, 0.42)
	b.use(&"creature")
	var segs := D(lod, 12, 8, 6)
	var rings := D(lod, 4, 3, 2)
	var keep := b.shade
	b.shade = 0.0
	var rows := []
	for i in rings + 1:
		var phi := PI * 0.5 * float(i) / rings
		var row := []
		for s in segs:
			var a := TAU * s / segs
			row.append(Vector3(sin(phi) * cos(a) * L * 0.36, cos(phi) * L * 0.18, sin(phi) * sin(a) * L * 0.5))
		rows.append(row)
	for i in rings:
		for s in segs:
			var s1 := (s + 1) % segs
			var c := shell_c.lightened(0.18 if (s + i) % 2 == 0 else 0.0)
			if i > 0:
				b.tri_out(rows[i][s], rows[i][s1], rows[i + 1][s1], Vector3(0, -0.2, 0), c, c, c.darkened(0.2))
			b.tri_out(rows[i][s], rows[i + 1][s1], rows[i + 1][s], Vector3(0, -0.2, 0), c, c.darkened(0.2), c.darkened(0.2))
	b.shade = keep
	b.disc(Vector3(0, 0.0, 0), L * 0.36, segs, Color(0.85, 0.8, 0.6), null, true)
	# head and tail
	b.blob(Vector3(0, 0.02, -L * 0.58), Vector3(L * 0.1, L * 0.08, L * 0.13), 7, 4, 0.0, 1.0, skin.lightened(0.2), skin)
	eye(b, Vector3(L * 0.07, L * 0.05, -L * 0.62), L * 0.02, lod)
	b.spike(Vector3(0, 0, L * 0.45), Vector3(0, 0, L * 0.6), L * 0.04, 4, 1, [skin])
	# flippers
	b.anim_fn = func(p: Vector3) -> Vector2: return Vector2(0.0, -clampf((absf(p.x) - L * 0.25) / (L * 0.4), 0.0, 1.0))
	for sgn: float in [-1.0, 1.0]:
		var f := Vector3(sgn * L * 0.28, 0.0, -L * 0.25)
		fin(b, PackedVector3Array([f + Vector3(0, 0, -L * 0.05), f + Vector3(sgn * L * 0.45, -0.02, L * 0.05), f + Vector3(sgn * L * 0.4, -0.02, L * 0.15), f + Vector3(0, 0, L * 0.08)]), skin, skin.lightened(0.15))
		var r := Vector3(sgn * L * 0.22, 0.0, L * 0.35)
		fin(b, PackedVector3Array([r, r + Vector3(sgn * L * 0.15, -0.01, L * 0.1), r + Vector3(0, 0, L * 0.12)]), skin, skin.lightened(0.1))
	b.anim_fn = Callable()


## Octopus resting on the seabed: mantle and eight curling arms.
static func octopus(b: OLMeshBuilder, pal: OLPalette, lod: int, v: int, _o: Dictionary) -> void:
	var s := 0.35 + v * 0.1
	var col: Color = [Color(0.8, 0.35, 0.3), Color(0.6, 0.45, 0.65), pal.glow2.lerp(Color(0.3, 0.2, 0.4), 0.5)][v % 3]
	b.use(&"creature")
	if v == 2:
		b.glow = 0.3
	b.blob(Vector3(0, s * 0.9, s * 0.25), Vector3(s * 0.55, s * 0.7, s * 0.65), D(lod, 10, 8, 6), D(lod, 6, 5, 4), 0.06, 2.0, col.darkened(0.1), col.lightened(0.15), Basis(Vector3.RIGHT, 0.5))
	b.glow = 0.0
	eye(b, Vector3(s * 0.33, s * 0.45, -s * 0.2), s * 0.08, lod)
	var arms := D(lod, 8, 8, 6)
	for i in arms:
		var a := TAU * (i + 0.5) / arms
		var d := Vector3(cos(a), 0, sin(a))
		var pts := PackedVector3Array()
		var k := D(lod, 6, 4, 3)
		for j in k + 1:
			var t := float(j) / k
			var curl := t * t * 1.8
			var dd := d.rotated(Vector3.UP, curl * (1.0 if i % 2 == 0 else -1.0))
			pts.append(Vector3(0, s * 0.3, 0) + dd * s * 1.6 * t + Vector3(0, -s * 0.28 * minf(t * 3.0, 1.0) + s * 0.15 * t * t, 0))
		var rads := []
		for j in k + 1:
			rads.append(lerpf(s * 0.22, s * 0.03, float(j) / k))
		b.anim_fn = func(p: Vector3) -> Vector2: return Vector2(clampf(Vector2(p.x, p.z).length() / (s * 1.6), 0.0, 1.0) * 0.4, 0.0)
		b.tube(pts, rads, [col, col.lightened(0.1), col.lightened(0.3)], D(lod, 5, 4, 3), false, true)
	b.anim_fn = Callable()


## Dolphin: sleek countershaded body, beak, dorsal fin, horizontal flukes.
static func dolphin(b: OLMeshBuilder, pal: OLPalette, lod: int, v: int, _o: Dictionary) -> void:
	var L := 2.0 + v * 0.4
	var top: Color = [Color(0.4, 0.46, 0.55), Color(0.22, 0.24, 0.3)][v % 2]
	var belly := Color(0.88, 0.9, 0.92)
	b.use(&"creature")
	var prof := func(t: float) -> Vector2:
		var k := sin(PI * pow(t, 0.65)) * (1.0 - 0.8 * t * t)
		if t < 0.1:
			k = lerpf(0.18, sin(PI * pow(0.1, 0.65)), t / 0.1)   # beak
		return Vector2(0.11 * L * maxf(k, 0.05), 0.12 * L * maxf(k, 0.05))
	var colf := func(_t: float, _a: float, up: float) -> Color: return belly.lerp(top, smoothstep(-0.3, 0.25, up))
	# dolphins beat their flukes vertically; the shader only wiggles sideways, so the body stays still
	body(b, L * 0.9, D(lod, 11, 7, 5), D(lod, 9, 7, 5), prof, colf, -L * 0.03)
	fin(b, PackedVector3Array([Vector3(0, L * 0.1, -L * 0.02), Vector3(0, L * 0.21, L * 0.1), Vector3(0, L * 0.1, L * 0.12)]), top.darkened(0.1), top)
	for sgn: float in [-1.0, 1.0]:
		fin(b, PackedVector3Array([Vector3(0, -0.01, L * 0.4), Vector3(sgn * L * 0.15, 0, L * 0.5), Vector3(sgn * L * 0.08, 0, L * 0.53), Vector3(0, 0, L * 0.46)]), top, top.lightened(0.1))
		fin(b, PackedVector3Array([Vector3(sgn * L * 0.08, -L * 0.06, -L * 0.18), Vector3(sgn * L * 0.2, -L * 0.1, -L * 0.06), Vector3(sgn * L * 0.08, -L * 0.07, -L * 0.08)]), top, top)
	eye(b, Vector3(L * 0.065, L * 0.02, -L * 0.33), L * 0.01, lod)


## Seahorse: curled tail, upright body, snout and a small fluttering dorsal fin.
static func seahorse(b: OLMeshBuilder, pal: OLPalette, lod: int, v: int, _o: Dictionary) -> void:
	var h := 0.18 + v * 0.04
	var col: Color = [Color(0.95, 0.7, 0.25), pal.coral3, pal.coral1][v % 3]
	b.use(&"creature")
	var pts := PackedVector3Array()
	var rad := []
	var k := D(lod, 12, 8, 5)
	for i in k + 1:
		var t := float(i) / k
		var p: Vector3
		if t < 0.45:
			var a := (0.45 - t) / 0.45 * PI * 1.6
			p = Vector3(0, -h * 0.35 + sin(a) * h * 0.12, h * 0.05 + (1.0 - cos(a)) * h * 0.1 - h * 0.12 * (0.45 - t) / 0.45)
		else:
			var u := (t - 0.45) / 0.55
			p = Vector3(0, -h * 0.35 + u * h * 0.8, -sin(u * PI) * h * 0.12)
		pts.append(p)
		rad.append(h * (0.02 + 0.09 * sin(PI * clampf(t * 1.1 - 0.05, 0.0, 1.0))))
	b.anim_fn = func(p: Vector3) -> Vector2: return Vector2(clampf((-p.y) / (h * 0.4), 0.0, 1.0) * 0.4, 0.0)
	b.tube(pts, rad, [col.darkened(0.2), col, col.lightened(0.15)], D(lod, 6, 5, 4))
	b.anim_fn = Callable()
	var head := pts[k]
	b.blob(head + Vector3(0, h * 0.03, -h * 0.03), Vector3(h * 0.07, h * 0.08, h * 0.09), 6, 4, 0.0, 1.0, col, col.lightened(0.15))
	b.cylinder(head + Vector3(0, 0, -h * 0.08), head + Vector3(0, -h * 0.04, -h * 0.24), h * 0.03, h * 0.02, 4, col, col.lightened(0.1))
	eye(b, Vector3(h * 0.06, head.y + h * 0.03, head.z - h * 0.04), h * 0.025, lod)
	b.anim = Vector2(0.6, 0)
	fin(b, PackedVector3Array([head + Vector3(0, -h * 0.35, h * 0.12), head + Vector3(0, -h * 0.25, h * 0.2), head + Vector3(0, -h * 0.45, h * 0.18)]), col.lightened(0.3), col.lightened(0.45))
	b.anim = Vector2.ZERO
