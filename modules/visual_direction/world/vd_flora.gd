class_name VDFlora
extends RefCounted
## Undergrowth, ground wood and stones of the approved style (TASK-ART-010, rework stage 1 after
## the trees of 009B). Used by styles B and C; A keeps the archived 0.4.2 shapes in VDNature.
## Same kinds, same variant numbers and the same placements as before: only the shapes change, so
## the number of objects and resources in the world does not grow.
##
##   bush       branching stems with leaf-plate clumps (the tree leaf language): 0 hazel, 1 berry
##              bush with red clusters, 2 flowering wild rose; slight fern skirt on L0
##   stump      0 saw-cut with growth rings and bark rim, 1 broken with splinters, 2 old hollow
##              with moss, bracket fungi; flared base and surface roots
##   log        fallen trunk with sag, broken branch stubs, cut end with rings, 0 has an upturned
##              root plate with soil, moss strip and bracket fungi
##   rock       layered stone (strata ledges, lighter edges, lichen spots, moss on top)
##   boulder    the same at boulder size with 3–4 loose stones around the base
##   flowers    0 daisies, 1 buttercups, 2 bellflower spikes, each with a leaf rosette
##   grass      soft tufts lit like the ground, roots in the ground colour (VDNature calls grass())
##   reeds      cattails; fern: arching fronds; lily: floating pads, 1 with a flower (TASK-ART-011)
##   mushrooms  caps with pale spots / rims, gills in shadow; C: violet glowing caps
## Geometry is vertex coloured (no textures); bark and leaves reuse VDTrees helpers.

const KINDS := [&"bush", &"stump", &"log", &"rock", &"boulder", &"flowers", &"mushrooms", &"fern", &"lily"]
## Triangle budgets per LOD (tests check the worst variant).
const BUDGET := {&"bush": [1400, 650], &"stump": [900, 420], &"log": [1300, 600], &"rock": [500, 260],
	&"boulder": [1200, 560], &"flowers": [420, 420], &"mushrooms": [420, 420],
	&"fern": [240, 160], &"lily": [160, 160], &"grass": [40, 24], &"reeds": [150, 150]}


## Fills a (rigid: bark / stone, lit material) and b (swaying: leaves / flowers). Returns true if
## the kind is handled here.
static func build(kind: StringName, style: StringName, variant: int, lod: int, a: VDMesh, b: VDMesh) -> bool:
	var r := RandomNumberGenerator.new()
	r.seed = hash("flora|%s|%d" % [kind, variant])
	var ctx := {"style": style, "lod": lod, "bark": a, "leaves": b, "r": r, "v": variant}
	match kind:
		&"bush":
			_bush(ctx)
		&"stump":
			_stump(ctx)
		&"log":
			_log(ctx)
		&"rock":
			_stone(a, r, style, Vector3(0.55, 0.4, 0.5) * (0.85 + 0.12 * (variant % 3)), lod, 0.6, false)
		&"boulder":
			_stone(a, r, style, Vector3(1.5, 1.05, 1.3) * (0.85 + 0.1 * (variant % 3)), lod, 1.0, true)
		&"flowers":
			_flowers(ctx)
		&"mushrooms":
			_mushrooms(ctx)
		&"fern":
			_fern(ctx)
		&"lily":
			_lily(ctx)
		_:
			return false
	return true


static func leaf_cols(style: StringName, kind := 0) -> Array:
	var d := VDStyle.c(style, "leaf_dark")
	var m := VDStyle.c(style, "leaf")
	var l := VDStyle.c(style, "leaf_light")
	match kind:
		1:   # berry bush: darker, bluer
			return [d.darkened(0.15), m.lerp(d, 0.35), m.lerp(l, 0.3)]
		2:   # wild rose: fresher
			return [d, m.lerp(l, 0.25), l.lightened(0.05)]
	return [d, m, l]


# ------------------------------------------------------------------ bush

static func _bush(ctx: Dictionary) -> void:
	var r: RandomNumberGenerator = ctx.r
	var v: int = ctx.v % 3
	var lod: int = ctx.lod
	var style: StringName = ctx.style
	var bark: VDMesh = ctx.bark
	var cols := leaf_cols(style, v)
	var bc := VDTrees._bark_cols(style)
	var stems: int = [5, 6, 5][v] - lod
	var hgt: float = [1.05, 0.9, 0.8][v]
	var spread: float = [0.5, 0.62, 0.7][v]
	var crown_c := Vector3(0, hgt * 0.62, 0)
	var crown_r := hgt * 0.62
	var tips := []
	for i in stems:
		var a := TAU * (i + r.randf_range(-0.3, 0.3)) / stems
		var d := Vector3(cos(a) * spread, 1.0, sin(a) * spread).normalized()
		var base := Vector3(cos(a), 0, sin(a)) * 0.06
		var L := hgt * r.randf_range(0.85, 1.12)
		var mid := base + d * L * 0.55 + Vector3(r.randf_range(-0.08, 0.08), 0, r.randf_range(-0.08, 0.08))
		var tip := base + d * L
		VDTrees.bark_tube(bark, [base, mid, tip], [0.035, 0.024, 0.012], 4 if lod == 0 else 3, bc[0], bc[1], 0.0,
			0.0, 0.0, 0.35)
		tips.append(tip)
		if lod == 0:
			var side := (mid + Vector3(cos(a + 1.2), 0.6, sin(a + 1.2)) * L * 0.3)
			VDTrees.bark_tube(bark, [mid, side], [0.016, 0.008], 3, bc[0], bc[1], 0.0, 0.0, 0.2, 0.45)
			tips.append(side)
	var plates := 6 if lod == 0 else 4
	for t: Vector3 in tips:
		var cr := hgt * r.randf_range(0.36, 0.44) * (1.0 if lod == 0 else 1.25)
		VDTrees.clump(ctx, t + Vector3(0, -cr * 0.3, 0), cr, plates, 4, -1, crown_c, crown_r, cols, 0.45, 0.2)
	# dense dark body inside (bushes read as one mass from the game camera) + top clump
	VDTrees.clump(ctx, crown_c, crown_r * 0.85, 6 if lod == 0 else 4, 4, 0, crown_c, crown_r,
		[cols[0].darkened(0.12), cols[0], cols[1]], 0.3, 0.1)
	VDTrees.clump(ctx, crown_c + Vector3(0, crown_r * 0.55, 0), crown_r * 0.55, 5 if lod == 0 else 3, 4, -1, crown_c, crown_r,
		cols, 0.5, 0.0)
	var lv: VDMesh = ctx.leaves
	if v == 1:   # berry clusters
		var bc2 := VDStyle.c(style, "berry")
		for i in (9 if lod == 0 else 5):
			var t: Vector3 = tips[i % tips.size()]
			var p := t + Vector3(r.randf_range(-0.16, 0.16), r.randf_range(-0.18, 0.02), r.randf_range(-0.16, 0.16))
			for k in 3:
				lv.blob(p + Vector3(k * 0.035 - 0.035, -absf(k - 1) * 0.02, 0), Vector3.ONE * 0.032, 0, 0.0,
					[bc2.darkened(0.25), bc2.lightened(0.15)], 0.6, 0.15)
	elif v == 2:   # small five-petal flowers on the outside
		var pc := VDStyle.c(style, "flower1").lerp(Color("f2b8c8"), 0.55)
		for i in (10 if lod == 0 else 5):
			var t: Vector3 = tips[i % tips.size()]
			var d := (t - crown_c).normalized()
			var p := t + d * 0.14 + Vector3(r.randf_range(-0.1, 0.1), r.randf_range(-0.05, 0.08), r.randf_range(-0.1, 0.1))
			_bloom(lv, p, (d + Vector3.UP).normalized(), 0.05, 5, pc, VDStyle.c(style, "flower2"), 0.7)


## A flat five-petal bloom (one fan, petals as rim points).
static func _bloom(m: VDMesh, c: Vector3, n: Vector3, radius: float, petals: int, col: Color, center_col: Color, sway: float) -> void:
	var t1 := n.cross(Vector3.UP if absf(n.y) < 0.95 else Vector3.RIGHT).normalized()
	var t2 := n.cross(t1)
	var ci := m._add(c + n * radius * 0.15, n, center_col, sway)
	var cnt := petals * 3
	var rim := []
	for i in cnt:
		var a := TAU * i / cnt
		var k := i % 3
		var rr := radius * (1.0 if k == 1 else (0.72 if k == 0 else 0.86))
		if k == 0:
			rr = radius * 0.35
		var cc := col if k != 0 else col.lerp(center_col, 0.35)
		rim.append(m._add(c + (t1 * cos(a) + t2 * sin(a)) * rr, n, cc, sway))
	for i in cnt:
		m.tri(ci, rim[(i + 1) % cnt], rim[i])


# ------------------------------------------------------------------ wood on the ground

## Cut face with growth rings (annuli of alternating tone) and a bark rim; faces along n.
static func _rings(m: VDMesh, c: Vector3, n: Vector3, radius: float, sides: int, style: StringName, rings: int, crack := true) -> void:
	var t1 := n.cross(Vector3.UP if absf(n.y) < 0.95 else Vector3.RIGHT).normalized()
	var t2 := n.cross(t1)
	var wood := VDStyle.c(style, "plank").lightened(0.22)
	var late := VDStyle.c(style, "plank").darkened(0.08)
	var prev := []
	var ci := m._add(c, n, late)
	for k in rings:
		var rr := radius * float(k + 1) / rings
		var ring := []
		for s in sides:
			var a := TAU * s / sides
			var wob := 1.0 + 0.05 * sin(a * 3.0 + k)
			var col := wood if k % 2 == 0 else late
			if k == rings - 1:
				col = VDStyle.c(style, "bark_dark")
			if crack and k > 0 and s == 2:
				col = col.darkened(0.35)
			ring.append(m._add(c + (t1 * cos(a) + t2 * sin(a)) * rr * wob, n, col))
		for s in sides:
			if k == 0:
				m.tri(ci, ring[s], ring[(s + 1) % sides])
			else:
				m.tri(prev[s], ring[s], ring[(s + 1) % sides])
				m.tri(prev[s], ring[(s + 1) % sides], prev[(s + 1) % sides])
		prev = ring


## Bracket fungus: a flat half disc on a trunk side (normal = out).
static func _bracket(m: VDMesh, p: Vector3, out: Vector3, radius: float, col: Color) -> void:
	var side := out.cross(Vector3.UP).normalized()
	var ci := m._add(p, Vector3.UP, col.darkened(0.2))
	var rim := []
	for i in 7:
		var a := PI * i / 6.0
		var q := p + (side * cos(a) + out * sin(a)) * radius
		q.y += radius * 0.12 * sin(a)
		var cc := col.lightened(0.18) if i % 2 == 0 else col
		rim.append(m._add(q, (Vector3.UP * 0.8 + out * 0.2).normalized(), cc))
	for i in 6:
		m.tri(ci, rim[i + 1], rim[i])
		m.tri(ci, rim[i], rim[i + 1])


static func _stump(ctx: Dictionary) -> void:
	var r: RandomNumberGenerator = ctx.r
	var v: int = ctx.v % 3
	var lod: int = ctx.lod
	var style: StringName = ctx.style
	var m: VDMesh = ctx.bark
	var bc := VDTrees._bark_cols(style)
	var tr: float = [0.34, 0.3, 0.4][v]
	var hgt: float = [0.42, 0.62, 0.55][v]
	var sides := 10 if lod == 0 else 7
	var moss := Color(VDStyle.c(style, "moss"), [0.35, 0.45, 0.85][v])
	VDTrees.bark_tube(m, [Vector3.ZERO, Vector3(0, hgt * 0.3, 0), Vector3(0, hgt * 0.75, 0), Vector3(0, hgt, 0)],
		[tr * 1.08, tr, tr * 0.95, tr * 0.93], sides, bc[0], bc[1], 1.0 if lod == 0 else 0.4, 0.7, 0.0, 0.0, moss,
		false, 0.6)
	var top := Vector3(0, hgt, 0)
	match v:
		0:
			_rings(m, top, Vector3.UP, tr * 0.93, sides, style, 4 if lod == 0 else 2)
		1:   # broken: jagged splinters around a lower core
			_rings(m, top - Vector3(0, 0.04, 0), Vector3.UP, tr * 0.9, sides, style, 2, false)
			for i in (7 if lod == 0 else 4):
				var a := TAU * i / 7.0 + r.randf() * 0.3
				var d := Vector3(cos(a), 0, sin(a))
				var h := r.randf_range(0.12, 0.38)
				var base := top + d * tr * 0.7 - Vector3(0, 0.05, 0)
				m.tube([base, base + Vector3(0, h, 0) + d * 0.03], [tr * 0.22, 0.006], 3,
					VDStyle.c(style, "plank").lightened(0.15), VDStyle.c(style, "plank").lightened(0.3), true)
		2:   # hollow: dark inside, moss lip
			var inner := []
			var lip := []
			var dark := VDStyle.c(style, "bark_dark").darkened(0.5)
			dark.a = 0.3
			for s in sides:
				var a := TAU * s / sides
				var d := Vector3(cos(a), 0, sin(a))
				var mc := VDStyle.c(style, "moss").lightened(0.05)
				lip.append(m._add(top + d * tr * 0.95, Vector3.UP, mc))
				inner.append(m._add(top + d * tr * 0.6 - Vector3(0, 0.02, 0), Vector3.UP, mc.darkened(0.2)))
			var bottom := m._add(top - Vector3(0, hgt * 0.7, 0), Vector3.UP, dark)
			for s in sides:
				var s1 := (s + 1) % sides
				m.tri(inner[s], lip[s], lip[s1])
				m.tri(inner[s], lip[s1], inner[s1])
				m.tri(bottom, inner[s], inner[s1])
	_ground_roots(ctx, tr, 4 if v != 2 else 5)
	if lod == 0:
		var fung := Color("c9a46a") if v != 2 else Color("e6dcc2")
		for i in 2:
			var a := 2.2 + i * 0.7
			var d := Vector3(cos(a), 0, sin(a))
			_bracket(m, d * tr * 1.0 + Vector3(0, hgt * (0.35 + 0.25 * i), 0), d, 0.09 - i * 0.02, fung)


static func _ground_roots(ctx: Dictionary, base_r: float, count: int) -> void:
	var m: VDMesh = ctx.bark
	var r: RandomNumberGenerator = ctx.r
	var bc := VDTrees._bark_cols(ctx.style)
	for i in count:
		var a := TAU * (i + r.randf_range(-0.25, 0.25)) / count
		var d := Vector3(cos(a), 0, sin(a))
		var L := base_r * r.randf_range(0.8, 1.3)
		VDTrees.bark_tube(m, [d * base_r * 0.55 + Vector3(0, base_r * 0.5, 0), d * (base_r + L * 0.35) + Vector3(0, 0.08, 0),
			d * (base_r + L) + Vector3(0, -0.05, 0)], [base_r * 0.42, base_r * 0.26, base_r * 0.1],
			5 if ctx.lod == 0 else 3, bc[0], bc[1], 0.3, 0.0, 0.0, 0.0, Color(0, 0, 0, 0), false, 0.6)


static func _log(ctx: Dictionary) -> void:
	var r: RandomNumberGenerator = ctx.r
	var v: int = ctx.v % 3
	var lod: int = ctx.lod
	var style: StringName = ctx.style
	var m: VDMesh = ctx.bark
	var bc := VDTrees._bark_cols(style)
	var L := 3.4 + 0.5 * (v % 2)
	var tr := 0.3
	var pts := []
	var rs := []
	for i in 6:
		var t := float(i) / 5.0
		pts.append(Vector3(lerpf(-L * 0.5, L * 0.5, t), tr * 0.85 - 0.05 * sin(PI * t) + r.randf_range(-0.02, 0.02),
			0.08 * sin(t * 4.0 + v)))
		rs.append(tr * lerpf(1.0, 0.72, t))
	var moss := Color(VDStyle.c(style, "moss"), 0.0)
	VDTrees.bark_tube(m, pts, rs, 9 if lod == 0 else 6, bc[0], bc[1], 1.0 if lod == 0 else 0.3, 0.0, 0.0, 0.0, moss, false, 0.55)
	# thin end: cut with rings
	var end: Vector3 = pts[5]
	_rings(m, end, Vector3.RIGHT, float(rs[5]) * 0.97, 9 if lod == 0 else 6, style, 3 if lod == 0 else 1)
	# thick end: root plate (v0) or broken
	var start: Vector3 = pts[0]
	if v == 0:
		var soil := VDStyle.c(style, "soil")
		soil.a = 0.7
		var plate_c := start - Vector3(0.05, 0, 0)
		var rim := []
		var ci := m._add(plate_c - Vector3(0.06, 0, 0), Vector3.LEFT, soil.darkened(0.15))
		for s in 10:
			var a := TAU * s / 10.0
			var rr := tr * 2.3 * (1.0 + 0.18 * sin(a * 3.0 + 1.0))
			var q := plate_c + Vector3(0, sin(a), cos(a)) * rr
			q.y = maxf(q.y, -0.05)
			rim.append(m._add(q, Vector3.LEFT, soil if s % 2 == 0 else soil.lightened(0.08)))
		for s in 10:
			m.tri(ci, rim[s], rim[(s + 1) % 10])
			m.tri(ci, rim[(s + 1) % 10], rim[s])
		if lod == 0:
			for i in 5:
				var a := TAU * i / 5.0 + 0.3
				var q := plate_c + Vector3(-0.12, sin(a), cos(a)) * tr * 2.1
				q.y = maxf(q.y, 0.03)
				VDTrees.bark_tube(m, [plate_c + Vector3(-0.04, sin(a), cos(a)) * tr * 1.2, q],
					[0.045, 0.015], 4, bc[0], bc[1], 0.0, 0.0, 0.0, 0.0, Color(0, 0, 0, 0), true, 0.6)
	else:
		_rings(m, start, Vector3.LEFT, float(rs[0]) * 0.97, 9 if lod == 0 else 6, style, 2, true)
	# broken branch stubs
	for i in (3 if lod == 0 else 1):
		var t := 0.3 + 0.22 * i
		var p := (pts[1] as Vector3).lerp(pts[4], t)
		var d := Vector3(r.randf_range(-0.3, 0.3), r.randf_range(0.4, 1.0), r.randf_range(-1, 1)).normalized()
		VDTrees.bark_tube(m, [p, p + d * r.randf_range(0.25, 0.5)], [0.07, 0.03], 4, bc[0], bc[1], 0.0, 0.0, 0.0, 0.0,
			Color(0, 0, 0, 0), true, 0.7)
	# moss strip and fungi on top
	if lod == 0:
		var mc := VDStyle.c(style, "moss")
		for i in 3:
			var p := (pts[1] as Vector3).lerp(pts[3], i / 2.0) + Vector3(0, tr * 0.86, -0.04)
			m.blob(p, Vector3(0.34, 0.035, 0.17), 1, 0.35, [mc.darkened(0.3), mc.darkened(0.08)], 0.0, 0.4)
		for i in 2:
			_bracket(m, (pts[2] as Vector3) + Vector3(0.3 * i, 0.05, tr * 0.95), Vector3.BACK, 0.08, Color("c9a46a"))


# ------------------------------------------------------------------ stones

## Layered stone: an icosphere cut by planes, displaced into 3–4 strata with small ledges; lighter
## rims on upward facets, darker joints, lichen and moss by noise. Faceted (flat normals).
static func _stone(m: VDMesh, r: RandomNumberGenerator, style: StringName, size: Vector3, lod: int, moss: float, loose: bool) -> void:
	var sp: Array = VDMesh.sphere(2 if (lod == 0 and loose) else 1)
	var sv: PackedVector3Array = sp[0]
	var si: PackedInt32Array = sp[1]
	var planes := []
	for i in 9:
		var n := Vector3(r.randf_range(-1, 1), r.randf_range(-0.3, 1.0), r.randf_range(-1, 1)).normalized()
		planes.append([n, r.randf_range(0.6, 0.85)])
	planes.append([Vector3.UP.rotated(Vector3.RIGHT, r.randf_range(-0.25, 0.25)), r.randf_range(0.5, 0.7)])
	var strata := 3 + r.randi() % 2
	var tilt := r.randf_range(-0.2, 0.2)
	var ps := PackedVector3Array()
	ps.resize(sv.size())
	var layer := PackedInt32Array()
	layer.resize(sv.size())
	for i in sv.size():
		var p := sv[i] * (1.0 + 0.07 * VDMesh.noise3(sv[i] * 3.0, 1.3))
		for pl in planes:
			var d := p.dot(pl[0]) - float(pl[1])
			if d > 0.0:
				p -= (pl[0] as Vector3) * d
		var h := (p.y + p.x * tilt + 1.0) * 0.5 * strata
		var li := clampi(int(h), 0, strata - 1)
		var fr := h - li
		# ledge: each layer steps in a little at its top
		var inset := 1.0 - 0.13 * smoothstep(0.7, 1.0, fr) - 0.03 * li
		p.x *= inset
		p.z *= inset
		p.y -= 0.22
		ps[i] = p * size
		layer[i] = li
	var c_side := VDStyle.c(style, "rock")
	var c_dark := VDStyle.c(style, "rock_dark")
	var c_moss := VDStyle.c(style, "moss")
	var c_lichen := c_side.lerp(Color("d8d2a0"), 0.5)
	for t in range(0, si.size(), 3):
		var a := ps[si[t]]
		var b := ps[si[t + 1]]
		var c := ps[si[t + 2]]
		var n := (c - a).cross(b - a)
		if n.length_squared() < 1e-12:
			continue
		n = n.normalized()
		var mid := (a + b + c) / 3.0
		var li := layer[si[t]]
		var cc := c_side.lerp(c_dark, 0.45 if li % 2 == 1 else 0.0)
		cc = VDMesh._shade(cc, 0.07 * VDMesh.noise3(mid * 2.5, 2.0))
		cc = cc.lerp(c_side.lightened(0.18), smoothstep(0.35, 0.8, n.y) * 0.6)   # worn upper facets
		if layer[si[t]] != layer[si[t + 1]] or layer[si[t]] != layer[si[t + 2]]:
			cc = cc.darkened(0.22)   # joint between strata
		var ln := VDMesh.noise3(mid * 4.0 + Vector3(3, 1, 2), 3.0)
		if ln > 0.35 and n.y < 0.6:
			cc = cc.lerp(c_lichen, 0.55)
		var top := smoothstep(0.55, 0.95, n.y) * smoothstep(0.05, 0.45, VDMesh.noise3(mid * 1.6, 1.0) + moss * 0.35 - 0.2)
		cc = cc.lerp(c_moss.darkened(0.1), top * moss * 0.85)
		cc.a = clampf(0.5 + 0.5 * smoothstep(-size.y * 0.2, size.y * 0.55, mid.y), 0.0, 1.0)
		m.tri(m._add(a, n, cc), m._add(b, n, cc), m._add(c, n, cc))
	if loose:
		for i in (4 if lod == 0 else 2):
			var a := TAU * i / 4.0 + r.randf() * 0.6
			var d := Vector3(cos(a) * size.x, 0, sin(a) * size.z) * r.randf_range(0.95, 1.2)
			m.rock(d + Vector3(0, 0.02, 0), size * r.randf_range(0.12, 0.2), 0, c_dark, c_side, 0.4, 5, 0.3)


# ------------------------------------------------------------------ small plants

static func _flowers(ctx: Dictionary) -> void:
	var r: RandomNumberGenerator = ctx.r
	var v: int = ctx.v % 3
	var m: VDMesh = ctx.leaves
	var style: StringName = ctx.style
	var stem := VDStyle.c(style, "grass_dark")
	var leaf := VDStyle.c(style, "leaf")
	# leaf rosette
	for i in 5:
		var a := TAU * i / 5.0 + r.randf() * 0.4
		var d := Vector3(cos(a), 0, sin(a))
		m.blade(d * 0.02, d, 0.14, 0.05, stem, leaf, 0.85, 2)
	match v:
		0:   # daisies
			for i in 4:
				var p := Vector3(r.randf_range(-0.12, 0.12), 0, r.randf_range(-0.12, 0.12))
				var h := r.randf_range(0.22, 0.34)
				m.tube([p, p + Vector3(0.02, h * 0.5, 0), p + Vector3(0.03, h, 0)], [0.006, 0.005, 0.004], 3, stem, stem.lightened(0.1), false, 0.8)
				_bloom(m, p + Vector3(0.03, h, 0), Vector3(r.randf_range(-0.3, 0.3), 1, r.randf_range(-0.3, 0.3)).normalized(), 0.05, 8,
					VDStyle.c(style, "flower1"), VDStyle.c(style, "flower2"), 1.0)
		1:   # buttercups: small cups
			for i in 5:
				var p := Vector3(r.randf_range(-0.13, 0.13), 0, r.randf_range(-0.13, 0.13))
				var h := r.randf_range(0.2, 0.3)
				m.tube([p, p + Vector3(0, h, 0)], [0.005, 0.004], 3, stem, stem, false, 0.8)
				var y := VDStyle.c(style, "flower2")
				m.lathe(p + Vector3(0, h, 0), [[0.0, 0.006], [0.02, 0.025], [0.035, 0.03]], 5, y.darkened(0.15), y.lightened(0.15))
		2:   # bellflower spikes: hanging bells along a curved stem
			var bell := VDStyle.c(style, "flower3")
			for i in 3:
				var p := Vector3(r.randf_range(-0.1, 0.1), 0, r.randf_range(-0.1, 0.1))
				var h := r.randf_range(0.32, 0.45)
				var tip := p + Vector3(0.06, h, 0)
				m.tube([p, p + Vector3(0, h * 0.6, 0), tip], [0.006, 0.005, 0.003], 3, stem, stem.lightened(0.1), false, 0.8)
				for k in 3:
					var q := (p + Vector3(0, h * 0.6, 0)).lerp(tip, 0.2 + k * 0.35) + Vector3(0.025, -0.03, 0)
					m.lathe(q, [[0.0, 0.004], [-0.025, 0.018], [-0.04, 0.024]], 5, bell.lightened(0.15), bell.darkened(0.1))


static func _mushrooms(ctx: Dictionary) -> void:
	var r: RandomNumberGenerator = ctx.r
	var v: int = ctx.v
	var m: VDMesh = ctx.bark
	var style: StringName = ctx.style
	var abyss := VDStyle.shape(style).abyss as bool
	var cap := VDStyle.c(style, "abyss") if abyss else (Color("b84a34") if v % 2 == 0 else Color("a77b52"))
	var stem := Color("e8e0cc")
	var spot := Color("f3ecd9")
	for i in 3 + v % 2:
		var p := Vector3(r.randf_range(-0.22, 0.22), 0, r.randf_range(-0.22, 0.22))
		var s := r.randf_range(0.6, 1.2)
		var e := 0.8 if abyss else 0.0
		m.lathe(p, [[0, 0.028 * s], [0.12 * s, 0.022 * s]], 5, stem.darkened(0.1), stem)
		var top := p + Vector3(0, 0.12 * s, 0)
		# gills: dark underside ring, then the cap
		m.lathe(top, [[0.0, 0.02 * s], [-0.002, 0.085 * s]], 6, cap.darkened(0.55), cap.darkened(0.45))
		m.lathe(top, [[0.0, 0.088 * s], [0.045 * s, 0.07 * s], [0.075 * s, 0.0]], 7, cap.darkened(0.1), cap.lightened(0.12), e)
		if v % 2 == 0 and not abyss:
			for k in 3:
				var a := TAU * k / 3.0 + r.randf()
				m.blob(top + Vector3(cos(a) * 0.04 * s, 0.055 * s, sin(a) * 0.04 * s), Vector3(0.012, 0.005, 0.012) * s, 0, 0.0,
					[spot, spot], 0.0, 0.0)


## Tufts that grow out of the painted ground: the roots carry its colour and the normals point up,
## so a meadow is one soft surface instead of dark spikes.
static func grass(m: VDMesh, style: StringName, v: int, lod: int) -> void:
	var r := m.rng
	var c0 := VDStyle.c(style, "grass").lerp(VDStyle.c(style, "grass_dark"), 0.12)
	var c1 := VDStyle.c(style, "grass_tip").lerp(VDStyle.c(style, "grass2"), 0.45) if v % 3 != 2 else VDStyle.c(style, "grass_dry").lerp(VDStyle.c(style, "grass2"), 0.35)
	var n := 7 if lod == 0 else 5
	for i in n:
		var a := TAU * (i + r.randf() * 0.7) / n
		var d := Vector3(cos(a), 0, sin(a))
		var inner := i % 3 == 0
		m.blade(d * r.randf_range(0.02, 0.12), d, r.randf_range(0.34, 0.46) if inner else r.randf_range(0.2, 0.32),
			r.randf_range(0.07, 0.1), c0, c1, 0.2 if inner else r.randf_range(0.5, 0.85), 2)
	_soften(m, 0.92)
	for k in m.vcount():
		m.col[k].a = maxf(m.col[k].a, 0.9)


static func _soften(m: VDMesh, up: float) -> void:
	for k in m.vcount():
		m.nrm[k] = m.nrm[k].lerp(Vector3.UP, up).normalized()


static func reeds(m: VDMesh, style: StringName, _v: int) -> void:
	var r := m.rng
	var c0 := VDStyle.c(style, "grass_dark")
	var c1 := VDStyle.c(style, "grass2").lerp(VDStyle.c(style, "grass_dry"), 0.4)
	for i in 8:
		var a := TAU * (i + r.randf() * 0.6) / 8.0
		var d := Vector3(cos(a), 0, sin(a))
		m.blade(d * r.randf_range(0.02, 0.2), d, r.randf_range(0.7, 1.25), 0.075, c0, c1, r.randf_range(0.08, 0.35), 2)
	_soften(m, 0.55)
	for i in 3:
		var p := Vector3(r.randf_range(-0.16, 0.16), 0, r.randf_range(-0.16, 0.16))
		var h := r.randf_range(1.0, 1.35)
		var tip := p + Vector3(r.randf_range(-0.08, 0.08), h, r.randf_range(-0.08, 0.08))
		m.tube([p, tip], [0.012, 0.009], 3, c0, c1, false, 1.0)
		m.tube([tip, tip + Vector3(0, 0.05, 0), tip + Vector3(0, 0.2, 0), tip + Vector3(0, 0.23, 0)], [0.012, 0.034, 0.032, 0.006], 4, Color.html("5a3a22"), Color.html("7a5230"), true, 1.0)
		for k in range(maxi(0, m.vcount() - 16), m.vcount()):
			m.uv[k].x = maxf(m.uv[k].x, 0.9)


static func _fern(ctx: Dictionary) -> void:
	var r: RandomNumberGenerator = ctx.r
	var m: VDMesh = ctx.leaves
	var style: StringName = ctx.style
	var c0 := VDStyle.c(style, "leaf_dark")
	var c1 := VDStyle.c(style, "leaf").lerp(VDStyle.c(style, "leaf_light"), 0.5)
	var fronds := 7 if int(ctx.lod) == 0 else 5
	var segs := 5 if int(ctx.lod) == 0 else 4
	for f in fronds:
		var a := TAU * (f + r.randf() * 0.5) / fronds
		var d := Vector3(cos(a), 0, sin(a))
		var side := d.cross(Vector3.UP)
		var len := r.randf_range(0.5, 0.75)
		for s in segs:   # pairs of leaflets along an arch, shorter towards the tip
			var t := (s + 0.6) / segs
			var p := d * len * t + Vector3.UP * len * (1.5 * t - 1.35 * t * t)
			var w := len * 0.34 * (1.0 - t * 0.75) + 0.03
			var fw := d * len * 0.2 + Vector3.UP * len * (0.3 - 0.52 * t)
			var c := c0.lerp(c1, 0.25 + 0.75 * t)
			for sg: float in [-1.0, 1.0]:
				var i0 := m._add(p - fw * 0.35, Vector3.UP, Color(c.darkened(0.18), 0.7), t * 0.7)
				var i1 := m._add(p + side * sg * w - Vector3.UP * w * 0.25, Vector3.UP, Color(c, 1.0), t)
				var i2 := m._add(p + fw * 0.75, Vector3.UP, Color(c.lightened(0.05), 0.95), t)
				m.tri(i0, i1, i2)


static func _lily(ctx: Dictionary) -> void:
	var r: RandomNumberGenerator = ctx.r
	var m: VDMesh = ctx.leaves
	var style: StringName = ctx.style
	var c := VDStyle.c(style, "leaf").lerp(VDStyle.c(style, "grass2"), 0.35)
	for i in 4:
		var a := TAU * i / 4.0 + r.randf()
		var p := Vector3(cos(a), 0, sin(a)) * r.randf_range(0.2, 0.42) + Vector3.UP * 0.012 * i
		var rad := r.randf_range(0.15, 0.24)
		var cut := r.randf() * TAU
		var mid := m._add(p, Vector3.UP, c.darkened(0.12))
		var prev := -1
		for k in 12:   # a round pad with the notch
			var ang := cut + 0.25 + (TAU - 0.5) * k / 11.0
			var at := m._add(p + Vector3(cos(ang), 0.05, sin(ang)) * rad, Vector3.UP, c.lerp(VDStyle.c(style, "leaf_light"), 0.35))
			if prev >= 0:
				m.tri(mid, prev, at)
			prev = at
	if int(ctx.v) % 2 == 1:
		_bloom(m, Vector3(0.05, 0.07, 0), Vector3.UP, 0.13, 8, VDStyle.c(style, "flower1"), VDStyle.c(style, "flower2"), 0.0)
