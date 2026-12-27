class_name WLGeo
extends RefCounted
## Geometry of the weapon library. One instance per mesh build; see WeaponLibrary.build().
## Conventions: grip at the origin, weapon along +Y, cutting edge towards -Z, flat side of
## blades seen from +/-X. Shields: face towards +X (outside of the left forearm).

var b: CLMeshBuilder
var head: Color
var edge: Color
var wood: Color
var wrap: Color
var fit: Color
var glow: float
var lod: int
var mat: StringName
var sides: int


func _init(p_b: CLMeshBuilder, pal: Array, p_lod: int, p_mat: StringName) -> void:
	b = p_b
	head = pal[0]
	edge = pal[1]
	wood = pal[2]
	wrap = pal[3]
	fit = pal[4]
	glow = pal[5]
	lod = p_lod
	mat = p_mat
	sides = 7 if lod == 0 else 5


# --- primitives ----------------------------------------------------------------------------

static func rr(n: int, r: float) -> Array:
	var a := []
	a.resize(n)
	a.fill(r)
	return a


func shaft(y0: float, y1: float, r0: float, r1: float, col := Color.BLACK) -> void:
	var c: Color = wood if col == Color.BLACK else col
	b.tube(PackedVector3Array([Vector3(0, y0, 0), Vector3(0, (y0 + y1) * 0.5, 0), Vector3(0, y1, 0)]), [r0, (r0 + r1) * 0.5, r1], [c.darkened(0.1), c, c.lightened(0.05)], sides, true, true)


## Leather / cord wrap: alternating rings (LOD0) or one tube (LOD1).
func grip(y0: float, y1: float, r: float) -> void:
	if lod > 0:
		b.tube(PackedVector3Array([Vector3(0, y0, 0), Vector3(0, y1, 0)]), [r, r], [wrap], sides, true, true)
		return
	var n := maxi(2, int((y1 - y0) / 0.025))
	for i in n:
		var a := y0 + (y1 - y0) * float(i) / n
		var c := wrap if i % 2 == 0 else wrap.lightened(0.12)
		b.tube(PackedVector3Array([Vector3(0, a, 0), Vector3(0, a + (y1 - y0) / n, 0)]), [r, r * 1.04], [c], sides, true, true)


func band(y: float, r: float, h := 0.016, col := Color.BLACK) -> void:
	var c: Color = fit if col == Color.BLACK else col
	b.tube(PackedVector3Array([Vector3(0, y - h * 0.5, 0), Vector3(0, y + h * 0.5, 0)]), [r, r], [c], sides, true, true)


func knob(p: Vector3, r: float, col: Color) -> void:
	b.ellipsoid(p, Vector3(r, r, r), 7 if lod == 0 else 5, 4 if lod == 0 else 3, col.darkened(0.15), col.lightened(0.1))


## Ridged blade through stations [y, z_edge, z_back]; t = half thickness at the ridge.
## The cutting edges get the highlight colour; the last station may have width (axe edge).
func blade(stations: Array, t: float, col := Color.BLACK, hi := Color.BLACK, glow_edge := -1.0) -> void:
	var c: Color = head if col == Color.BLACK else col
	var e: Color = edge if hi == Color.BLACK else hi
	var ge := glow if glow_edge < 0.0 else glow_edge
	var rings := []
	for s in stations:
		var y: float = s[0]
		var zl: float = s[1]
		var zr: float = s[2]
		var zc := (zl + zr) * 0.5
		var w := absf(zr - zl)
		var tt := minf(t, w * 0.35 + 0.002)
		# 8 points around: edge, bevel, ridge, bevel, back edge, bevel, ridge, bevel
		var bz := 0.28
		rings.append([Vector3(0, y, zl), Vector3(tt * 0.45, y, lerpf(zl, zc, bz)), Vector3(tt, y, zc), Vector3(tt * 0.45, y, lerpf(zr, zc, bz)),
			Vector3(0, y, zr), Vector3(-tt * 0.45, y, lerpf(zr, zc, bz)), Vector3(-tt, y, zc), Vector3(-tt * 0.45, y, lerpf(zl, zc, bz))])
	for i in rings.size() - 1:
		var r0: Array = rings[i]
		var r1: Array = rings[i + 1]
		var inside := ((r0[2] + r0[6] + r1[2] + r1[6]) as Vector3) * 0.25
		for k in 8:
			var k1 := (k + 1) % 8
			var fc := e if (k == 7 or k == 0) else c.lightened(0.06 if k < 4 else 0.0)
			b.glow = ge if (k == 7 or k == 0) else 0.0
			b.quad_out(r0[k], r0[k1], r1[k1], r1[k], inside, fc)
	b.glow = 0.0
	# caps (base hidden in the guard; the end is the axe edge when it has width)
	var first: Array = rings[0]
	var last: Array = rings[rings.size() - 1]
	var lc := ((last[0] + last[4]) as Vector3) * 0.5
	if absf((last[0] as Vector3).z - (last[4] as Vector3).z) > 0.004:
		b.glow = ge
		for k in 8:
			b.tri_out(lc + Vector3(0, 0.0005, 0), last[k], last[(k + 1) % 8], lc - Vector3(0, 0.05, 0), e)
		b.glow = 0.0
	var fcn := ((first[0] + first[4]) as Vector3) * 0.5
	for k in 8:
		b.tri_out(fcn, first[k], first[(k + 1) % 8], fcn + Vector3(0, 0.05, 0), c.darkened(0.2))


## Convex polygon (y, z) extruded along X between x0 and x1.
func prism(pts: Array, x0: float, x1: float, front: Color, back: Color, side: Color) -> void:
	var n := pts.size()
	var cy := 0.0
	var cz := 0.0
	for p in pts:
		cy += p.x
		cz += p.y
	var centre := Vector3((x0 + x1) * 0.5, cy / n, cz / n)
	for i in range(1, n - 1):
		b.tri_out(Vector3(x1, pts[0].x, pts[0].y), Vector3(x1, pts[i].x, pts[i].y), Vector3(x1, pts[i + 1].x, pts[i + 1].y), centre, front)
		b.tri_out(Vector3(x0, pts[0].x, pts[0].y), Vector3(x0, pts[i].x, pts[i].y), Vector3(x0, pts[i + 1].x, pts[i + 1].y), centre, back)
	for i in n:
		var a: Vector2 = pts[i]
		var c: Vector2 = pts[(i + 1) % n]
		b.quad_out(Vector3(x0, a.x, a.y), Vector3(x1, a.x, a.y), Vector3(x1, c.x, c.y), Vector3(x0, c.x, c.y), centre, side)


func with_xform(t: Transform3D, f: Callable) -> void:
	var keep := b.xform
	b.xform = keep * t
	f.call()
	b.xform = keep


func crystal(base: Vector3, dir: Vector3, r: float, h: float) -> void:
	b.glow = 0.6
	b.cone(base, base + dir.normalized() * h, r, 5, Color(0.40, 0.24, 0.62), Color(0.82, 0.64, 1.0), true)
	b.glow = 0.0


# --- weapons -------------------------------------------------------------------------------

func pommel_guard(y_pommel: float, r: float) -> void:
	if mat == &"abyssite":
		b.glow = 0.7
		knob(Vector3(0, y_pommel, 0), r, Color(0.62, 0.40, 0.98))
		b.glow = 0.0
	else:
		knob(Vector3(0, y_pommel, 0), r, fit)


func club(v: int) -> void:
	grip(-0.1, 0.1, 0.024)
	knob(Vector3(0, -0.11, 0), 0.028, wrap)
	match v:
		0:
			b.tube(PackedVector3Array([Vector3(0, 0.1, 0), Vector3(0, 0.3, 0.005), Vector3(0, 0.46, 0.0), Vector3(0, 0.54, 0)]), [0.025, 0.036, 0.05, 0.046], [wood.darkened(0.05), wood, wood.lightened(0.05), wood.lightened(0.08)], sides, false, false)
			knob(Vector3(0, 0.54, 0), 0.047, wood.lightened(0.08))
			_studs(0.32, 0.52, 0.045, 3 if lod == 0 else 2)
		1:
			b.tube(PackedVector3Array([Vector3(0, 0.1, 0), Vector3(0, 0.36, 0)]), [0.025, 0.04], [wood, wood.lightened(0.05)], sides, false, false)
			b.ellipsoid(Vector3(0, 0.46, 0), Vector3(0.07, 0.11, 0.07), 8 if lod == 0 else 6, 5 if lod == 0 else 3, wood.darkened(0.05), wood.lightened(0.1))
			var n := 8 if lod == 0 else 4
			for i in n:
				var a := TAU * float(i) / n + (0.4 if i % 2 else 0.0)
				var y := 0.42 + 0.08 * (i % 2)
				var d := Vector3(cos(a), 0.15, sin(a))
				var spike_col := head if mat != &"wood" else wood.darkened(0.25)
				b.glow = glow * 0.6
				b.cone(Vector3(0, y, 0) + d * 0.06, Vector3(0, y, 0) + d * 0.115, 0.014, 4, spike_col, spike_col.lightened(0.3), true)
				b.glow = 0.0
		2:
			shaft(0.1, 0.42, 0.022, 0.024, fit.darkened(0.2) if mat != &"wood" else wood)
			band(0.12, 0.028)
			var hc := head if mat != &"wood" else wood.lightened(0.1)
			b.ellipsoid(Vector3(0, 0.47, 0), Vector3(0.045, 0.06, 0.045), 7, 4, hc.darkened(0.15), hc)
			var n := 6 if lod == 0 else 4
			for i in n:
				var a := TAU * float(i) / n
				var bas := Basis(Vector3.UP, -a)
				b.box(Vector3(cos(a) * 0.05, 0.47, sin(a) * 0.05), Vector3(0.05, 0.11, 0.012), hc, bas, hc.lightened(0.2))
			knob(Vector3(0, 0.55, 0), 0.02, hc.lightened(0.15))


func _studs(y0: float, y1: float, r: float, rows: int) -> void:
	if mat == &"wood":
		return
	for j in rows:
		var y := lerpf(y0, y1, float(j) / maxi(rows - 1, 1))
		var n := 5
		for i in n:
			var a := TAU * float(i) / n + j * 0.6
			var d := Vector3(cos(a), 0, sin(a))
			var p := Vector3(0, y, 0) + d * r
			if mat == &"abyssite":
				crystal(p - d * 0.01, d + Vector3(0, 0.3, 0), 0.012, 0.04)
			elif mat == &"stone":
				b.box(p, Vector3(0.026, 0.022, 0.026), head, Basis(Vector3.UP, a), edge)
			else:
				b.cone(p - d * 0.005, p + d * 0.02, 0.012, 4, head, edge, true)


func dagger(v: int) -> void:
	grip(-0.07, 0.045, 0.017)
	pommel_guard(-0.08, 0.022)
	match v:
		0:
			b.box(Vector3(0, 0.055, 0), Vector3(0.022, 0.02, 0.06), fit)
			blade([[0.06, -0.016, 0.016], [0.15, -0.026, 0.026], [0.26, -0.013, 0.013], [0.33, 0.0, 0.0]], 0.006)
		1:
			b.box(Vector3(0, 0.055, 0), Vector3(0.024, 0.02, 0.11), fit, Basis.IDENTITY, fit.lightened(0.15))
			for sz in [-1.0, 1.0]:
				knob(Vector3(0, 0.055, 0.055 * sz), 0.012, fit)
			blade([[0.06, -0.018, 0.018], [0.27, -0.014, 0.014], [0.34, 0.0, 0.0]], 0.006)
		2:
			b.box(Vector3(0, 0.055, 0.005), Vector3(0.022, 0.02, 0.07), fit)
			var st := []
			for i in 6:
				var k := float(i) / 5.0
				var c := -0.07 * k * k
				var w := 0.02 * (1.0 - k * 0.92)
				st.append([0.06 + 0.25 * k, c - w, c + w * 0.5])
			blade(st, 0.006)


func sword(v: int) -> void:
	grip(-0.1, 0.095, 0.019)
	pommel_guard(-0.115, 0.026)
	match v:
		0:
			b.box(Vector3(0, 0.105, 0), Vector3(0.03, 0.024, 0.085), fit, Basis.IDENTITY, fit.lightened(0.15))
			blade([[0.115, -0.026, 0.026], [0.36, -0.031, 0.031], [0.5, -0.02, 0.02], [0.58, 0.0, 0.0]], 0.008)
		1:
			b.box(Vector3(0, 0.105, 0), Vector3(0.028, 0.026, 0.17), fit, Basis.IDENTITY, fit.lightened(0.15))
			for sz in [-1.0, 1.0]:
				b.cone(Vector3(0, 0.105, 0.08 * sz), Vector3(0, 0.085, 0.105 * sz), 0.014, 4, fit, fit.lightened(0.2), true)
			blade([[0.115, -0.024, 0.024], [0.6, -0.02, 0.02], [0.7, 0.0, 0.0]], 0.008)
			if lod == 0:
				b.box(Vector3(0.0085, 0.35, 0), Vector3(0.002, 0.4, 0.008), head.darkened(0.25))
				b.box(Vector3(-0.0085, 0.35, 0), Vector3(0.002, 0.4, 0.008), head.darkened(0.25))
		2:
			b.box(Vector3(0, 0.105, 0), Vector3(0.026, 0.022, 0.08), fit)
			if lod == 0:
				b.tube(PackedVector3Array([Vector3(0, 0.1, -0.035), Vector3(0, 0.0, -0.06), Vector3(0, -0.1, -0.04)]), [0.006, 0.006, 0.006], [fit], 4, true, true)
			var st := []
			for i in 7:
				var k := float(i) / 6.0
				var c := 0.09 * k * k
				var w := 0.03 * (1.0 - k * k * 0.8) if i < 6 else 0.0
				st.append([0.115 + 0.56 * k, c - w, c + w * 0.45])
			blade(st, 0.008)


func spear(v: int) -> void:
	shaft(-0.55, 0.76, 0.018, 0.016)
	grip(-0.07, 0.08, 0.02)
	grip(-0.38, -0.28, 0.02)
	knob(Vector3(0, -0.56, 0), 0.02, fit)
	b.cone(Vector3(0, 0.72, 0), Vector3(0, 0.8, 0), 0.022, sides, fit, fit.lightened(0.1), true)
	match v:
		0:
			blade([[0.78, -0.026, 0.026], [0.85, -0.036, 0.036], [0.94, -0.016, 0.016], [1.0, 0.0, 0.0]], 0.009)
		1:
			b.box(Vector3(0, 0.765, 0), Vector3(0.018, 0.018, 0.15), fit)
			blade([[0.78, -0.034, 0.034], [0.88, -0.048, 0.048], [0.98, -0.02, 0.02], [1.05, 0.0, 0.0]], 0.01)
		2:
			b.glow = glow
			b.cone(Vector3(0, 0.78, 0), Vector3(0, 1.0, 0), 0.02, 4, head, edge, true)
			b.glow = 0.0
			if lod == 0:
				var ribbon := Color(0.55, 0.38, 0.86)
				b.flat(PackedVector3Array([Vector3(0, 0.72, 0.0), Vector3(0, 0.72, -0.03), Vector3(0.01, 0.55, -0.09), Vector3(0.005, 0.58, -0.06)]), ribbon, Color(0.95, 0.95, 0.97))
	if mat == &"stone" and lod == 0:
		b.tube(PackedVector3Array([Vector3(0, 0.74, 0), Vector3(0, 0.79, 0)]), [0.024, 0.022], [wrap.lightened(0.15)], sides, true, true)


func battle_axe(v: int) -> void:
	shaft(-0.36, 0.6, 0.02, 0.019)
	grip(-0.06, 0.08, 0.022)
	grip(-0.34, -0.24, 0.022)
	b.box(Vector3(0, 0.5, 0), Vector3(0.04, 0.1, 0.05), fit.darkened(0.1))
	# blade space: y' -> -Z (out from the shaft), z' -> +Y
	var out_front := Transform3D(Basis(Vector3(1, 0, 0), Vector3(0, 0, -1), Vector3(0, 1, 0)), Vector3(0, 0.5, -0.02))
	var out_back := Transform3D(Basis(Vector3(-1, 0, 0), Vector3(0, 0, 1), Vector3(0, 1, 0)), Vector3(0, 0.5, 0.02))
	match v:
		0:
			with_xform(out_front, func() -> void: blade([[0.0, -0.035, 0.035], [0.08, -0.045, 0.045], [0.14, -0.13, 0.065], [0.16, -0.14, 0.075]], 0.009))
			b.cone(Vector3(0, 0.5, 0.02), Vector3(0, 0.5, 0.07), 0.018, 4, fit, fit.lightened(0.2), true)
		1:
			for t in [out_front, out_back]:
				with_xform(t, func() -> void: blade([[0.0, -0.035, 0.035], [0.07, -0.05, 0.05], [0.13, -0.1, 0.1], [0.145, -0.105, 0.105]], 0.009))
		2:
			with_xform(out_front, func() -> void: blade([[0.0, -0.03, 0.03], [0.06, -0.06, 0.06], [0.12, -0.14, 0.14], [0.135, -0.15, 0.15]], 0.009))
			b.cone(Vector3(0, 0.5, 0.02), Vector3(0, 0.52, 0.11), 0.02, 4, head, edge, true)
	b.cone(Vector3(0, 0.55, 0), Vector3(0, 0.62, 0), 0.016, 4, fit, fit.lightened(0.2), true)


func war_hammer(v: int) -> void:
	shaft(-0.36, 0.56, 0.02, 0.019)
	grip(-0.06, 0.08, 0.022)
	grip(-0.34, -0.24, 0.022)
	var hc := head if mat != &"wood" else wood.lightened(0.12)
	var hi := edge if mat != &"wood" else wood.lightened(0.25)
	b.glow = glow * 0.4
	match v:
		0:
			b.box(Vector3(0, 0.56, 0), Vector3(0.1, 0.1, 0.22), hc, Basis.IDENTITY, hi)
			for sz in [-1.0, 1.0]:
				b.box(Vector3(0, 0.56, 0.112 * sz), Vector3(0.105, 0.105, 0.012), hi)
		1:
			b.box(Vector3(0, 0.56, -0.05), Vector3(0.075, 0.075, 0.12), hc, Basis.IDENTITY, hi)
			b.box(Vector3(0, 0.56, -0.115), Vector3(0.085, 0.085, 0.015), hi)
			b.cone(Vector3(0, 0.56, 0.01), Vector3(0, 0.53, 0.16), 0.03, 4, hc, hi, true)
			b.cone(Vector3(0, 0.6, 0), Vector3(0, 0.68, 0), 0.02, 4, hc, hi, true)
		2:
			b.tube(PackedVector3Array([Vector3(0, 0.56, -0.13), Vector3(0, 0.56, 0.0), Vector3(0, 0.56, 0.13)]), [0.075, 0.08, 0.075], [hc.darkened(0.1), hc, hc.darkened(0.1)], 8 if lod == 0 else 6, true, true, [], Vector3.UP)
			for z in [-0.09, 0.09]:
				b.tube(PackedVector3Array([Vector3(0, 0.56, z - 0.01), Vector3(0, 0.56, z + 0.01)]), [0.084, 0.084], [fit], 8 if lod == 0 else 6, true, true, [], Vector3.UP)
	b.glow = 0.0
	if mat == &"abyssite":
		crystal(Vector3(0.05, 0.56, 0), Vector3(1, 0.2, 0), 0.018, 0.05)


func bow(v: int) -> void:
	var limb := wood if mat in [&"wood", &"copper", &"iron"] else Color(0.18, 0.14, 0.24)
	var half := 0.47 if v != 2 else 0.4
	var prof: Array
	match v:
		0:
			prof = [[0.0, 0.0], [0.16, -0.02], [0.3, -0.06], [0.42, -0.12], [half, -0.16]]
		1:
			prof = [[0.0, 0.0], [0.16, -0.025], [0.3, -0.09], [0.4, -0.13], [0.45, -0.12], [half, -0.08]]
		_:
			prof = [[0.0, 0.0], [0.12, -0.03], [0.26, -0.1], [0.34, -0.11], [half, -0.07]]
	for sy in [-1.0, 1.0]:
		var pts := PackedVector3Array()
		var radii := []
		var cols := []
		for i in prof.size():
			pts.append(Vector3(0, prof[i][0] * sy, prof[i][1]))
			var k := float(i) / (prof.size() - 1)
			radii.append(Vector2(lerpf(0.02, 0.008, k), lerpf(0.014, 0.007, k)))
			cols.append(limb.lerp(limb.lightened(0.12), k))
		b.tube(pts, radii, cols, 6 if lod == 0 else 4, false, true, [], Vector3.RIGHT)
		if mat != &"wood":
			var t: Array = prof[prof.size() - 1]
			b.glow = glow
			b.cone(Vector3(0, (t[0] - 0.03) * sy, t[1]), Vector3(0, (t[0] + 0.02) * sy, t[1] - 0.01), 0.011, 4, fit, edge, true)
			b.glow = 0.0
		if v == 2 and lod == 0:
			for k in [1, 2]:
				var q: Array = prof[k]
				var c := Vector3(0, q[0] * sy, q[1])
				var d := (Vector3(0, float(prof[k + 1][0]) * sy, prof[k + 1][1]) - c).normalized() * 0.008
				b.tube(PackedVector3Array([c - d, c + d]), [0.019, 0.019], [fit], 6, true, true, [], Vector3.RIGHT)
	grip(-0.06, 0.06, 0.021)
	if mat == &"abyssite":
		b.glow = 0.8
		knob(Vector3(0, 0.0, 0.02), 0.014, Color(0.62, 0.40, 0.98))
		b.glow = 0.0


static func bow_tips(v: int) -> Array:
	var half := 0.47 if v != 2 else 0.4
	var z := -0.16 if v == 0 else (-0.08 if v == 1 else -0.07)
	return [Vector3(0, half, z), Vector3(0, -half, z)]


func arrow(v: int) -> void:
	b.tube(PackedVector3Array([Vector3(0, 0.0, 0), Vector3(0, 0.5, 0)]), [0.006, 0.006], [wood.lightened(0.15)], 4 if lod == 0 else 3, true, true)
	b.box(Vector3(0, 0.005, 0), Vector3(0.012, 0.012, 0.012), wrap)
	var cols := [Color(0.96, 0.96, 0.98), Color(0.55, 0.38, 0.86), Color(0.12, 0.11, 0.14)]
	for i in 3:
		var a := TAU * float(i) / 3.0
		var d := Vector3(cos(a), 0, sin(a))
		b.flat(PackedVector3Array([Vector3(0, 0.02, 0) + d * 0.004, Vector3(0, 0.1, 0) + d * 0.004, Vector3(0, 0.085, 0) + d * 0.024, Vector3(0, 0.03, 0) + d * 0.026]), cols[i], (cols[i] as Color).darkened(0.15))
	match v:
		0:
			blade([[0.49, -0.01, 0.01], [0.52, -0.014, 0.014], [0.56, 0.0, 0.0]], 0.004)
		1:
			blade([[0.49, -0.008, 0.008], [0.5, -0.024, 0.024], [0.57, 0.0, 0.0]], 0.004)
		2:
			b.glow = glow
			b.cone(Vector3(0, 0.49, 0), Vector3(0, 0.58, 0), 0.009, 4, head, edge, true)
			b.glow = 0.0


func shield(v: int) -> void:
	# face towards +X; the hand strap at the origin on the inside (-X)
	b.box(Vector3(-0.025, 0, 0), Vector3(0.02, 0.12, 0.03), wrap)
	var plank := Color(0.62, 0.44, 0.27) if mat != &"abyssite" else Color(0.15, 0.13, 0.19)
	var n := 16 if lod == 0 else 10
	match v:
		0, 2:
			var r := 0.25 if v == 0 else 0.16
			var dome := 0.0 if v == 0 else 0.05
			var face := plank if v == 0 else head
			# body: a short disc along X with planks painted on the face
			var ring := []
			for i in n:
				var a := TAU * float(i) / n
				ring.append(Vector2(sin(a) * r, cos(a) * r))
			prism(ring, -0.012, 0.012, face, face.darkened(0.2), fit)
			if v == 0 and lod == 0:
				# Lepus colours: black and white halves with a violet stripe
				var paint := [Color(0.95, 0.95, 0.97), Color(0.12, 0.11, 0.14)]
				for side in 2:
					var poly := [Vector2(0, 0)]
					for i in range(n / 2 + 1):
						var a := PI * float(i) / (n / 2) + PI * side
						poly.append(Vector2(sin(a) * r * 0.82, cos(a) * r * 0.82))
					prism(poly, 0.0125, 0.014, paint[side], paint[side], paint[side])
				b.box(Vector3(0.015, 0, 0), Vector3(0.003, r * 1.64, 0.026), Color(0.55, 0.38, 0.86))
			if dome > 0.0:
				b.ellipsoid(Vector3(0.0, 0, 0), Vector3(r * 0.95, dome, r * 0.95), n, 4, face.darkened(0.1), face.lightened(0.1), Basis(Vector3.BACK, deg_to_rad(-90.0)))
			# rim
			var rim := PackedVector3Array()
			for i in n + 1:
				var a := TAU * float(i) / n
				rim.append(Vector3(0, cos(a) * r, sin(a) * r))
			b.tube(rim, rr(rim.size(), 0.016), [fit], 4, false, false, [], Vector3.RIGHT)
			# boss
			b.glow = glow
			b.ellipsoid(Vector3(0.012 + dome, 0, 0), Vector3(0.06, 0.035, 0.06), 8, 4, fit.darkened(0.1), edge, Basis(Vector3.BACK, deg_to_rad(-90.0)))
			b.glow = 0.0
		1:
			var pts := [Vector2(0.24, -0.18), Vector2(0.24, 0.18), Vector2(0.05, 0.19), Vector2(-0.14, 0.12), Vector2(-0.3, 0.0), Vector2(-0.14, -0.12), Vector2(0.05, -0.19)]
			prism(pts, -0.014, 0.012, plank, plank.darkened(0.2), fit)
			# heraldry: white field, black chief, violet pale
			var field := [Vector2(0.2, -0.16), Vector2(0.2, 0.16), Vector2(0.04, 0.165), Vector2(-0.13, 0.1), Vector2(-0.26, 0.0), Vector2(-0.13, -0.1), Vector2(0.04, -0.165)]
			prism(field, 0.012, 0.0135, Color(0.95, 0.95, 0.97), Color(0.95, 0.95, 0.97), Color(0.95, 0.95, 0.97))
			prism([Vector2(0.2, -0.16), Vector2(0.2, 0.16), Vector2(0.11, 0.163), Vector2(0.11, -0.163)], 0.0135, 0.015, Color(0.12, 0.11, 0.14), Color(0.12, 0.11, 0.14), Color(0.12, 0.11, 0.14))
			b.glow = glow
			prism([Vector2(0.11, -0.035), Vector2(0.11, 0.035), Vector2(-0.2, 0.025), Vector2(-0.24, 0.0), Vector2(-0.2, -0.025)], 0.0135, 0.0155, Color(0.55, 0.38, 0.86), Color(0.55, 0.38, 0.86), Color(0.55, 0.38, 0.86))
			b.glow = 0.0
			var rim := PackedVector3Array()
			for p in pts + [pts[0]]:
				rim.append(Vector3(0, p.x, p.y))
			b.tube(rim, rr(rim.size(), 0.013), [fit], 4, false, false, [], Vector3.RIGHT)
