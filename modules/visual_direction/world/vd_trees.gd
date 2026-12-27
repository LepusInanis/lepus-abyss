class_name VDTrees
extends RefCounted
## Tree generator of the approved style (TASK-ART-009B), used by styles B and C (A keeps the
## archived 0.4.2 trees in VDNature).
##
## Every tree is grown as a branch skeleton first (trunk -> limbs -> branches -> twig tips), from
## one seed; all three LODs are emitted from the same skeleton, so a tree keeps its silhouette when
## the LOD switches. Vertex colours carry the palette and baked light:
##   * bark: tapered tubes with vertical grooves (darker) and ridges (lighter), root flare and
##     surface roots at the base, moss on old trunks, dead grey limbs on old / damaged trees;
##   * broadleaf crowns: closed lobes around shared branch-tip bundles, folded edges, vein
##     highlights on new shoots, different droop and colour per species. Only shrubs use plates.
##   * conifers: seven solid whorls anchored at the trunk and six irregular branch tips per layer.
## Ages and forms per variant (VARIANTS = 6): 0 young, 1..3 adult, 4 old, 5 special (oak: storm
## damaged with a broken limb and a scar, pine: wind-bent with a snapped top, birch: three
## leaning stems). pick_variant() weights them for scattering (young 3, adult 9, old 2, special 2
## of 16) without changing the number of trees.
##
## Budgets (triangles, worst variant; tests/timber21.gd checks them): oak 3800 / 1400 / 600,
## pine 2000 / 700 / 250, birch 3600 / 1600 / 900 (the three-stem birch is the worst case).
## Wind: UV.x is the sway weight; it grows continuously from 0 at the trunk along the branches to
## the leaf tips, so leaves and branches move together (trunks and trees materials share the wind).

const VARIANTS := 6
const AGES := [&"young", &"adult", &"adult", &"adult", &"old", &"special"]


static func age(variant: int) -> StringName:
	return AGES[posmod(variant, VARIANTS)]


## Weighted variant from any random integer: young 3, adult 9 (three shapes), old 2, special 2 of 16.
static func pick_variant(roll: int) -> int:
	var r := posmod(roll, 16)
	if r < 3:
		return 0
	if r < 12:
		return 1 + (r - 3) % 3
	if r < 14:
		return 4
	return 5


## Variant used on LOW / MEDIUM: the adult shapes 1..3 collapse into 1 (fewer MultiMeshes).
static func lod_variant(variant: int) -> int:
	return 1 if variant in [1, 2, 3] else variant


static func height(kind: StringName, variant: int) -> float:
	var r := float(posmod(variant * 53 + 17, 100)) / 100.0
	var h := 5.9 + r * 1.3
	match kind:
		&"pine":
			h = 7.8 + r * 1.6
		&"birch":
			h = 6.6 + r * 1.4
	match age(variant):
		&"young":
			h *= 0.52
		&"old":
			h *= 1.14
		&"special":
			h *= 0.96
	return h


# Shared with the strike marker. Never read a running mesh back from the GPU.
static func stem_radius(kind: StringName, variant: int) -> float:
	var a := age(variant)
	if kind == &"pine":
		return .13 if a == &"young" else (.36 if a == &"old" else .27)
	if kind == &"ash" or kind == &"birch":
		var width := .07 if a == &"young" else (.2 if a == &"old" else .15)
		return width * (.75 if a == &"special" else 1.) * (1.43 if kind == &"ash" else 1.)
	return .13 if a == &"young" else (.44 if a in [&"old", &"special"] else .3)


## Builds the tree into bark (trunks material) and leaves (trees material).
static func build(kind: StringName, style: StringName, variant: int, lod: int, bark: VDMesh, leaves: VDMesh) -> void:
	var r := RandomNumberGenerator.new()
	r.seed = hash("tree|%s|%d" % [kind, variant])
	var ctx := {"style": style, "lod": lod, "bark": bark, "leaves": leaves, "age": age(variant),
		"h": height(kind, variant), "r": r, "extent": AABB(), "tr": stem_radius(kind,variant)}
	match kind:
		&"pine":
			_pine(ctx)
		&"birch", &"ash":
			_birch(ctx,kind==&"ash")
		_:
			_oak(ctx)
	# Keep the six shared ridges and caps of every lobe as boundaries.
	# Detail can decorate a silhouette without changing the model bounds
	# the camera and cutaway use. Bounds include crowns far from the stem.
	if lod < 2:
		var bounds: AABB = ctx.extent
		for i in leaves.pos.size():
			leaves.pos[i] = leaves.pos[i].clamp(bounds.position, bounds.end)


# ------------------------------------------------------------------ skeleton

## Grows one branch (and its children) into sk = {segs: [], tips: [], g1: int}.
## segs: {pts, rs, depth, s0, s1, bare}; tips: {pos, dir, size, sway, g1, g2, bare}.
static func _grow(r: RandomNumberGenerator, sk: Dictionary, pr: Dictionary, start: Vector3, dir: Vector3,
		length: float, radius: float, depth: int, s0: float, g1: int, g2: int, bare: bool) -> void:
	if depth == 1:
		g1 = int(sk.g1)
		sk.g1 = g1 + 1
	if depth == 0:
		sk.tips.append({"pos": start + dir * length * 0.43, "dir": dir, "size": length, "sway": s0 + 0.15,
			"g1": g1, "g2": g2, "bare": bare})
		return
	var n := 3
	var pts := [start]
	var rs := [radius]
	var d := dir
	var p := start
	var wig: float = pr.wiggle
	for i in n:
		d = (d + Vector3(r.randf_range(-wig, wig), float(pr.rise), r.randf_range(-wig, wig))).normalized()
		p += d * length / n
		pts.append(p)
		rs.append(radius * lerpf(1.0, float(pr.taper), float(i + 1) / n))
	var s1 := s0 + float(pr.sway_step)
	sk.segs.append({"pts": pts, "rs": rs, "depth": depth, "s0": s0, "s1": s1, "bare": bare})
	var kids: int = int(pr.kids) + (1 if r.randf() < float(pr.kid_extra) else 0)
	for k in kids:
		var t := 1.0 if k == 0 else r.randf_range(0.45, 0.9)
		var fi := t * n
		var i0 := mini(int(fi), n - 1)
		var at: Vector3 = (pts[i0] as Vector3).lerp(pts[i0 + 1], fi - i0)
		var dl: Vector3 = ((pts[i0 + 1] as Vector3) - (pts[i0] as Vector3)).normalized()
		var perp := dl.cross(Vector3.UP if absf(dl.y) < 0.95 else Vector3.RIGHT).normalized()
		perp = perp.rotated(dl, r.randf() * TAU + k * 2.1)
		var spr := deg_to_rad(r.randf_range(float(pr.spread_min), float(pr.spread_max)))
		var cd := (dl * cos(spr) + perp * sin(spr)).normalized()
		cd = (cd + Vector3(0, float(pr.kid_rise), 0)).normalized()
		var rr := lerpf(float(rs[i0]), float(rs[i0 + 1]), fi - i0) * 0.68
		_grow(r, sk, pr, at, cd, length * r.randf_range(0.58, 0.76), rr, depth - 1, lerpf(s0, s1, t), g1, g2, bare)


# ------------------------------------------------------------------ geometry helpers

## Bark tube: grooves (every other vertex inset and darker), ridges lighter, root flare on the
## first ring(s), moss on one side near the base, sway from s0 to s1.
static func bark_tube(m: VDMesh, pts: Array, rs: Array, sides: int, c_dark: Color, c_light: Color, grooves: float,
		flare := 0.0, s0 := 0.0, s1 := 0.0, moss := Color(0, 0, 0, 0), cap := true, ao_base := 0.75, sink := 0.) -> void:
	var n := pts.size()
	if n < 2 or sides < 3:
		return
	var rings := []
	var prev_side := Vector3.RIGHT
	var ph := 8. * float(rs[0]) + (pts[0] as Vector3).length()
	var lobes := 5
	var moss_dir := Vector3(-0.35, 0, -0.94)
	for i in n:
		var p: Vector3 = pts[i]
		if i == 0:
			p.y -= sink
		var dir: Vector3 = ((pts[mini(i + 1, n - 1)] as Vector3) - (pts[maxi(i - 1, 0)] as Vector3)).normalized()
		var side := prev_side - dir * prev_side.dot(dir)
		if side.length_squared() < 1e-6:
			side = dir.cross(Vector3.FORWARD if absf(dir.z) < 0.9 else Vector3.RIGHT)
		side = side.normalized()
		prev_side = side
		var up := dir.cross(side).normalized()
		var t := float(i) / (n - 1)
		var fl := 0.0
		if flare > 0.0:
			fl = flare * (1.0 if i == 0 else (0.38 if i == 1 else 0.0))
		var ring := []
		for s in sides:
			var a := TAU * s / sides + .17*t + .055*sin(t*4.5+ph)
			var off := side * cos(a) + up * sin(a)
			# Fissures run along the grain. Alternating both row and column
			# produced a checkerboard that read as scales on every trunk.
			var groove := s % 2 == 1
			var rr := float(rs[i]) * (1.0 - (grooves * 0.16 if groove else 0.0))
			rr *= 1.0 + 0.05 * VDMesh.noise3(off * 2.0 + p, 1.7)
			if fl > 0.0:
				rr *= 1.0 + fl * (0.55 + 0.45 * cos(a * lobes + ph))
			var c := c_dark.lerp(c_light, (0.18 if groove else 0.78) * grooves + (1.0 - grooves) * 0.55)
			c = VDMesh._shade(c, 0.05 * VDMesh.noise3(p * 1.3 + off, 2.1))
			if moss.a > 0.0:
				var mz := clampf(1.0 - p.y / 1.6, 0.0, 1.0) * smoothstep(-0.1, 0.7, off.dot(moss_dir))
				c = c.lerp(Color(moss, 1.0), mz * moss.a)
			c.a = lerpf(ao_base, 1.0, clampf(t * 3.0, 0.0, 1.0))
			ring.append(m._add(p + off * rr, (off + dir * 0.15 * fl).normalized(), c, lerpf(s0, s1, t)))
		rings.append(ring)
	for i in n - 1:
		for s in sides:
			var a2: int = rings[i][s]
			var b2: int = rings[i][(s + 1) % sides]
			var c2: int = rings[i + 1][s]
			var d2: int = rings[i + 1][(s + 1) % sides]
			m.tri(a2, c2, b2)
			m.tri(b2, c2, d2)
	if cap:
		var last: Vector3 = pts[n - 1]
		var dir2: Vector3 = (last - (pts[n - 2] as Vector3)).normalized()
		var ci := m._add(last + dir2 * float(rs[n - 1]) * 0.3, dir2, c_light, s1)
		for s in sides:
			m.tri(rings[n - 1][s], ci, rings[n - 1][(s + 1) % sides])


## Serrated, domed leaf plate (a spray of leaves read as one shape). Normals bend away from the
## crown centre for soft volumetric light. k = number of leaf points on the rim.
static func plate(m: VDMesh, c: Vector3, n: Vector3, radius: float, k: int, col_in: Color, col_out: Color,
		crown_c: Vector3, sway_in: float, sway_out: float, ao_in: float, droop := 0.18) -> void:
	var t1 := n.cross(Vector3.UP if absf(n.y) < 0.95 else Vector3.RIGHT).normalized()
	var t2 := n.cross(t1)
	var ph := m.rng.randf() * TAU
	var center := c + n * radius * 0.26
	var nc := ((center - crown_c).normalized() * 0.65 + n * 0.35).normalized()
	var ci_col := col_in
	ci_col.a = ao_in
	var ci := m._add(center, nc, ci_col, sway_in)
	var rim := []
	var cnt := k * 2
	for i in cnt:
		var a := ph + TAU * i / cnt
		var outer := i % 2 == 0
		var rr := radius * (1.0 if outer else 0.61) * m.rng.randf_range(0.82, 1.14)
		var p := c + (t1 * cos(a) + t2 * sin(a)) * rr - n * radius * (0.1 if outer else 0.0)
		p.y -= radius * droop * (1.0 if outer else 0.35)
		var nn := ((p - crown_c).normalized() * 0.65 + n * 0.35).normalized()
		var cc := col_out if outer else col_in.lerp(col_out, 0.37)
		if outer:cc=cc.lightened(.055*(1.+cos(ph+3.*a)))
		cc.a = lerpf(ao_in, 1.0, 0.75 if outer else 0.4)
		rim.append(m._add(p, nn, cc, sway_out if outer else lerpf(sway_in, sway_out, 0.55)))
	for i in cnt:
		m.tri(ci, rim[(i + 1) % cnt], rim[i])


## Clump of leaf plates around a small dark core, at a branch tip.
static func clump(ctx: Dictionary, c: Vector3, radius: float, plates: int, k: int, core_subdiv: int, crown_c: Vector3,
		crown_r: float, cols: Array, sway: float, hang := 0.0) -> void:
	var m: VDMesh = ctx.leaves
	var r := m.rng
	var shift := r.randf_range(-1.0, 1.0)
	var warm := Color(0.05, 0.04, -0.035, 0.0) * shift if shift > 0.0 else Color(-0.03, 0.0, 0.03, 0.0) * -shift
	var c_dark: Color = cols[0]
	var c_mid: Color = cols[1]
	var c_light: Color = cols[2]
	var rel := clampf((c.y - (crown_c.y - crown_r)) / maxf(crown_r * 2.0, 0.01), 0.0, 1.0)
	var outward := clampf((c - crown_c).length() / maxf(crown_r, 0.01), 0.0, 1.0)
	if core_subdiv >= 0:
		m.blob(c - Vector3(0, radius * 0.08, 0), Vector3(radius * 0.74, radius * 0.6, radius * 0.74), core_subdiv, 0.22,
			[c_dark.darkened(0.12) + warm, c_dark.lerp(c_mid, 0.5) + warm], sway, 0.55)
	for i in plates:
		var d := Vector3(r.randf_range(-1, 1), r.randf_range(-0.3 - hang, 1.0 - hang), r.randf_range(-1, 1))
		if d.length_squared() < 0.01:
			d = Vector3.UP
		# Tilt each rosette toward the branch tip and keep a reader-facing
		# upper spray. This fills the crown without new draw calls.
		if i==0:d=Vector3(d.x*.27,1.,d.z*.27)
		d = (d.normalized() + (c - crown_c).normalized() * 0.49).normalized()
		var pc := c + d * radius * r.randf_range(0.33, 0.54)
		var up := smoothstep(-0.4, 0.9, d.y)
		var lit := clampf(rel * 0.55 + up * 0.3 + outward * 0.25, 0.0, 1.0)
		var col_in := c_dark.lerp(c_mid, lit * 0.5) + warm
		var col_out := c_dark.lerp(c_mid, 0.55 + lit * 0.45).lerp(c_light, lit * lit * 0.55) + warm
		var ao := lerpf(0.42, 0.9, clampf(lit + 0.15, 0.0, 1.0))
		plate(m, pc, d, radius * r.randf_range(0.6, 0.8), k, col_in, col_out, crown_c, sway, sway + 0.45, ao,
			0.18 + hang * 0.3)


static func _bark_cols(style: StringName, bare := false) -> Array:
	var cd := VDStyle.c(style, "bark_dark")
	var cl := VDStyle.c(style, "bark").lightened(0.1)
	if bare:
		return [cd.lerp(Color(0.42, 0.4, 0.38), 0.55), cl.lerp(Color(0.66, 0.63, 0.58), 0.55)]
	return [cd, cl]


## Keep every fork. Collapse intermediate rings only on the lightest twigs.
static func _emit_branches(ctx: Dictionary, sk: Dictionary, max_depth: int, base_sides: int) -> void:
	var lod: int = ctx.lod
	var m: VDMesh = ctx.bark
	for sg: Dictionary in sk.segs:
		var dep: int = sg.depth
		if lod == 2 and dep == 1:
			var c := _bark_cols(ctx.style, sg.bare)
			bark_tube(m, [sg.pts[0], sg.pts[-1]], [sg.rs[0], sg.rs[-1]], 3,
				c[0], c[1], .4, 0., sg.s0, sg.s1)
			continue
		var sides: int = maxi(3, base_sides - (max_depth - dep) - lod * 2)
		var cols := _bark_cols(ctx.style, sg.bare)
		bark_tube(m, sg.pts, sg.rs, sides, cols[0], cols[1], 0.5 if lod == 0 else 0.0, 0.0, sg.s0, sg.s1)


# The same meridians, clump centres, tips and wind anchors survive every
# reduction. L1 adds a fold between anchors, L0 curls the edge and adds
# smaller shoots. Closed surfaces give the shadow pass the same volume.
static func _sew(m: VDMesh, top: int, start: int, rings: int, sides: int, base: int) -> void:
	for i in sides:
		var a := start + i
		var b := start + (i + 1) % sides
		m.tri(top, a, b)
		for j in rings - 1:
			m.tri(a, a + sides, b)
			m.tri(b, a + sides, b + sides)
			a += sides
			b += sides
		m.tri(base, b, a)


# A short folded cluster, top lit and undercut, growing out of a larger
# lobe. All five points stay inside the parent bounds including in wind.
static func _shoot(m: VDMesh, root: Vector3, end: Vector3, side: Vector3, tint: Color,
		normal: Vector3, sway: float) -> void:
	var mid := root.lerp(end, .65)
	var a := m._add(root, normal, tint.darkened(.16), sway)
	var b := m._add(mid + side, normal, tint, sway)
	var c := m._add(mid + normal * side.length() * .58, normal, tint.lightened(.055), sway)
	var d := m._add(mid - side, normal, tint.darkened(.06), sway)
	var e := m._add(end, normal, tint.lightened(.03), sway)
	m.tri(a, b, c)
	m.tri(a, c, d)
	m.tri(a, d, b)
	m.tri(e, c, b)
	m.tri(e, d, c)
	m.tri(e, b, d)


static func _lobe(ctx: Dictionary, centre: Vector3, radius: float, crown: Vector3,
		cols: Array, sway: float, hang: float) -> void:
	var m: VDMesh = ctx.leaves
	var lod: int = ctx.lod
	var step := 3 - lod
	var sides := 6 * step
	var ph := centre.dot(Vector3(1.7, 3.2, 2.8))
	var d := (centre - crown).normalized()
	var outward := Vector3(d.x, 0, d.z)
	var rel := clampf(.45 + (centre.y - crown.y) / (ctx.h * .51), 0., 1.)
	var tint := Color(.042, .018, -.025, 0) * sin(ph)
	var shade: Color = cols[0].lerp(cols[1], .23 + rel * .25) + tint
	var light: Color = cols[1].lerp(cols[2], .32 + rel * .43) + tint
	var high := radius * (.77 + hang * .21 + .07 * sin(ph))
	var drift := outward * radius * .22
	var top := m._add(centre + Vector3.UP * high - drift, Vector3.UP, light, sway + .22)
	var base := m._add(centre - Vector3.UP * high * (.84 + hang), Vector3.DOWN, Color(shade,.61), sway)
	var start := m.vcount()
	var bounds: AABB = ctx.extent.expand(m.pos[top]).expand(m.pos[base])
	for ring in 2:
		for i in sides:
			# Six shared irregular ridges, drooping on birch, lifted on ash.
			var a := ph + TAU * i / sides + ring * .39
			var axis := Vector3(cos(a),0,sin(a))
			var rib := sin(3. * a + ph) * .105 + cos(2. * a + ph) * .08
			var notch := .0 if i % step == 0 else (.115 if i % step == 1 else -.042)
			var r := (.80 if ring == 0 else .92) + rib - notch
			var y := .41 + rib + notch if ring == 0 else -.22 - hang + rib * 1.68 + notch * 1.5
			var p := centre + (axis * r + Vector3.UP * y) * radius + drift * ring
			p.y += .14 * radius * cos(a + ph + ring * .62)
			if i % step == 0:
				bounds = bounds.expand(p)
			var n := (axis + Vector3.UP * (y * 1.4 + notch) + d * .47).normalized()
			var c := shade.lerp(light, .67 if ring == 0 else .15)
			c = VDMesh._shade(c, rib * .57 - notch * .8)
			c.a = .96 if ring == 0 else .78
			m._add(p, n, c, sway + .27 + rib * .4)
	ctx.extent = bounds
	_sew(m, top, start, 2, sides, base)
	if lod != 0:
		return
	for i in sides:
		var j := start + i
		var q := start + (i + 1) % sides
		var v := m.pos[j]
		var normal := (m.nrm[j] + Vector3.UP * .72).normalized()
		var t := (m.pos[q] - v).normalized()
		var edge := v.lerp(m.pos[q], .44)
		var upper := i % 3 == 2
		var root := m.pos[top].lerp(edge,.22) if upper else edge.lerp(centre,.12)
		var end := edge.lerp(m.pos[top],.36) if upper else edge.lerp(m.pos[sides + j],1.13)
		_shoot(m, root, end + normal * radius * .092, t * radius * .15,
			m.col[j].lerp(shade,.21), normal, sway + .27)


static func _emit_crown(ctx: Dictionary, sk: Dictionary, crown_c: Vector3, cols: Array,
		clump_r: float, hang := 0.0) -> void:
	var groups := {}
	for t: Dictionary in sk.tips:
		if t.bare: continue
		var key: int = t.g1
		if not groups.has(key):
			groups[key] = []
		groups[key].append(t)
	for g: Array in groups.values():
		var avg := Vector3.ZERO
		var sw := 0.0
		for t: Dictionary in g:
			avg += t.pos
			sw += float(t.sway)
		avg /= g.size()
		sw /= g.size()
		var ext := 0.0
		for t: Dictionary in g:
			ext = maxf(ext, (t.pos as Vector3).distance_to(avg))
		_lobe(ctx, avg, clump_r + ext * .77, crown_c, cols, sw, hang)


static func _roots(ctx: Dictionary, base_r: float, count: int, reach: float) -> void:
	var m: VDMesh = ctx.bark
	# Root paths do not change when a higher tier adds bark rings.
	var r := RandomNumberGenerator.new()
	r.seed = hash(Vector2(ctx.h, base_r))
	var cols := _bark_cols(ctx.style)
	for i in count:
		var a := TAU * (i + r.randf_range(-0.25, 0.25)) / count
		var d := Vector3(cos(a), 0, sin(a))
		# Buttresses grow out of the basal flare. Sink their taper before it
		# extends into the player's stance, even on the large veteran oaks.
		# Reuse the same three rings and random draws across near LODs.
		var length := minf(.74,reach*.43) * r.randf_range(.72,1.08)
		var bend := Vector3(-d.z,0,d.x)*length*.16*sin(2.4*a)
		var pts := [d*base_r*.71 + Vector3.UP*base_r*.89,
			d*(base_r+length*.32) + Vector3.UP*base_r*.14 + bend,
			d*(base_r+length) + Vector3.DOWN*maxf(.14,length*.29) + bend*1.35]
		if int(ctx.lod) == 2:
			var k := m.vcount()
			for sign_x: float in [-1.,1.]:
				var side := Vector3(-d.z,0,d.x) * sign_x
				m._add(pts[1] + side * base_r * .21, side, cols[0])
			m._add(pts[0] + Vector3.UP * .04, Vector3.UP, cols[1])
			m._add(pts[2], Vector3.UP, cols[0])
			m.tri(k, k + 1, k + 2)
			m.tri(k + 3, k + 1, k)
			m.tri(k + 3, k + 2, k + 1)
			m.tri(k + 3, k, k + 2)
			continue
		bark_tube(m, pts, [base_r*.39,base_r*.245,base_r*.075], 5 if ctx.lod == 0 else 4, cols[0], cols[1],
			0.53, 0.0, 0.0, 0.0, Color(0, 0, 0, 0), false, 0.6)


# ------------------------------------------------------------------ species

static func _oak(ctx: Dictionary) -> void:
	var r: RandomNumberGenerator = ctx.r
	var h: float = ctx.h
	var ag: StringName = ctx.age
	var style: StringName = ctx.style
	var young := ag == &"young"
	var old := ag == &"old"
	var special := ag == &"special"
	var tr: float = ctx.tr
	var fork := h * (0.4 if young else (0.3 if old else 0.36))
	var lean := Vector3(r.randf_range(-0.35, 0.35), 0, r.randf_range(-0.35, 0.35)) * (0.5 if young else 1.0)
	var top := Vector3(0, fork, 0) + lean
	var pts := [Vector3.ZERO, Vector3(0, fork * 0.12, 0) + lean * 0.02, Vector3(0, fork * 0.45, 0) + lean * 0.3,
		Vector3(0, fork * 0.8, 0) + lean * 0.75, top]
	var rs := [tr * 1.05, tr, tr * 0.9, tr * 0.82, tr * 0.74]
	var cols := _bark_cols(style)
	var moss := Color(VDStyle.c(style, "moss"), 0.65 if (old or special) else 0.0)
	var lod: int = ctx.lod
	bark_tube(ctx.bark, pts, rs, [11, 8, 6][lod], cols[0], cols[1], 1.0,
		0.0 if young else (0.75 if old or special else 0.5), 0.0, 0.0, moss, true, 0.6, .18)
	if not young:
		_roots(ctx, tr, 5 if old or special else 4, tr * (4.2 if old else 3.2))
	# skeleton
	var pr := {"wiggle": 0.22, "rise": 0.08, "taper": 0.5, "sway_step": 0.18, "kids": 2, "kid_extra": 0.4,
		"spread_min": 28.0, "spread_max": 52.0, "kid_rise": 0.05}
	var sk := {"segs": [], "tips": [], "g1": 0}
	var limbs := 3 if young else 4
	var depth := 1 if young else 2
	var limb_len := h * (0.34 if young else 0.3) * (1.12 if old else 1.0)
	var ph := r.randf() * TAU
	for i in limbs:
		var a := ph + TAU * (i + r.randf_range(-0.2, 0.2)) / limbs
		var spread := r.randf_range(0.75, 1.15) * (0.6 if young else 1.0)
		var d := Vector3(cos(a) * spread, r.randf_range(0.85, 1.25), sin(a) * spread).normalized()
		var at := _along(pts, 1. - r.randf_range(0., .2))
		var bare := special and i == 0
		var L := limb_len * r.randf_range(0.85, 1.12) * (0.45 if bare else 1.0)
		_grow(r, sk, pr, at, d, L, tr * 0.62, depth, 0.0, -1, i, bare)
	if special:
		# split top: a dead snag continues the trunk, and a scar of pale wood on the trunk
		bark_tube(ctx.bark, [top, top + Vector3(0.15, h * 0.12, 0.05), top + Vector3(0.22, h * 0.2, 0.1)],
			[tr * 0.6, tr * 0.42, tr * 0.2], [7, 5, 4][lod], cols[0], VDStyle.c(style, "bark").lightened(0.35), 0.6)
		if lod < 2:
			ctx.bark.blob(Vector3(0, fork * 0.42, tr * 0.88) + lean * 0.3, Vector3(tr * 0.32, fork * 0.2, tr * 0.12), 0, 0.05,
				[Color(0.74, 0.6, 0.42), Color(0.84, 0.72, 0.52)], 0.0, 0.3)
	_emit_branches(ctx, sk, depth, 7)
	var crown_c := top + Vector3(0, h * 0.26, 0)
	var crown_r := h * 0.36
	var lc := [VDStyle.c(style, "leaf_dark"), VDStyle.c(style, "leaf"), VDStyle.c(style, "leaf_light")]
	var cr := h * (0.19 if young else 0.155)
	_emit_crown(ctx, sk, crown_c, lc, cr)
	# crown top cap so the crown never reads hollow from the game camera
	if not special:
		var cap_c := crown_c + Vector3(0, crown_r * 0.25, 0)
		_lobe(ctx, cap_c, cr * 1.15, crown_c, lc, .45, .0)


static func _pine(ctx: Dictionary) -> void:
	var r: RandomNumberGenerator = ctx.r
	var h: float = ctx.h
	var ag: StringName = ctx.age
	var style: StringName = ctx.style
	var lod: int = ctx.lod
	var young := ag == &"young"
	var old := ag == &"old"
	var special := ag == &"special"
	var tr: float = ctx.tr
	var bend := Vector3(r.randf_range(-1, 1), 0, r.randf_range(-1, 1)).normalized() * (0.9 if special else 0.12)
	var top_h := h * (0.86 if special else 1.0)
	var pts := []
	var rs := []
	var segs := 6
	for i in segs + 1:
		var t := float(i) / segs
		pts.append(Vector3(0, top_h * t * 0.9, 0) + bend * t * t + Vector3(sin(t * 4.0 + h) * 0.04, 0, 0))
		rs.append(lerpf(tr, tr * 0.1, pow(t, 0.8)) * (1.15 if i == 0 else 1.0))
	var cols := _bark_cols(style)
	bark_tube(ctx.bark, pts, rs, [9, 7, 4][lod], cols[0], cols[1], 1.0, 0.0 if young else 0.45, 0.0,
		0.12, Color(VDStyle.c(style, "moss"), 0.5 if old else 0.0), true, 0.6, .18)
	if not young:
		_roots(ctx, tr, 4 if old else 3, tr * 2.6)
	var c0 := VDStyle.c(style, "pine_dark")
	var c1 := VDStyle.c(style, "pine")
	var c2 := VDStyle.c(style, "pine_light")
	var y0 := h * (.19 if young else (.38 if old else .29))
	var wind_dir := bend.normalized() if special else Vector3.ZERO
	var m: VDMesh = ctx.leaves
	var sides := 24 if lod == 0 else 12
	var rings := 3 - lod
	# Each tier grows six distinct, folded, downward-curving boughs.
	# Anchor every branch to the bowed stem even on the wind-swept pine.
	for layer in 7:
		var f := float(layer) / 6.
		var y := lerpf(y0, top_h * .87, f)
		var centre := _along(pts, y / (top_h * .9))
		var radius := h * lerpf(.279, .053, f) * (.8 if young else 1.)
		var rise := top_h * lerpf(.163, .118, f)
		var sw := .12 * y / (top_h * .9)
		var ph := f * 16. + h + .33 * sin(2. * layer)
		var gradient := clampf(f + .09 * cos(ph), 0., 1.)
		var dark := c0.lerp(c1, .32 * gradient)
		var light := c1.lerp(c2, .28 + .58 * gradient)
		var top := m._add(centre + Vector3.UP * rise, Vector3.UP, light, sw)
		var base := m._add(centre - Vector3.UP * radius * .23, Vector3.DOWN, Color(dark,.55), sw)
		var start := m.vcount()
		var bounds: AABB = ctx.extent.expand(m.pos[top]).expand(m.pos[base])
		for ring in rings:
			var u := float(ring + 1) / rings
			for i in sides:
				var a := ph + TAU * i / sides
				var d := Vector3(cos(a), 0, sin(a))
				var fan := .5 + .5 * cos((a - ph) * 6.)
				var span := radius * (.72 + fan * .26 + .105 * sin(3. * a + f))
				span *= 1. - .31 * d.dot(wind_dir)
				var drop := span * (.21 + .12 * fan) * (.98 - .4 * f)
				var p := centre + d * span * u
				p.y += lerpf(rise, -drop, u) + sin(u * PI) * span * (.17 * fan - .06)
				if ring == rings - 1 and (sides == 12 or i % 2 == 0):
					bounds = bounds.expand(p)
				var n := (d * .89 + Vector3.UP * (.32 + fan)).normalized()
				var c := dark.lerp(light, .29 + .6 * fan)
				c.a = .7 + .28 * u
				m._add(p, n, c, sw + u * .55)
				if lod == 0 and layer < 4 and i % 4 == 0 and ring == 0:
					# Each exposed lower rib reaches into the folded volume.
					bark_tube(ctx.bark, [centre, centre + d * span * .73 - Vector3.UP * drop * .7],
						[tr * .15, tr * .034], 3, cols[0], cols[1], .3, 0., sw, sw + .39,
						Color.TRANSPARENT, false)
		ctx.extent = bounds
		_sew(m, top, start, rings, sides, base)
		if lod == 0:
			for i in range(0,sides,2):
				var v := start + sides + i
				var n := m.nrm[v]
				var side := n.cross(Vector3.UP).normalized() * radius * .16
				var tip := m.pos[v + sides]
				_shoot(m, m.pos[v - sides], tip.lerp(m.pos[v],.1) + n * radius * .12, side,
					m.col[v], n, sw + .48)


static func _birch(ctx: Dictionary, ash:bool=false) -> void:
	var r: RandomNumberGenerator = ctx.r
	var h: float = ctx.h
	var ag: StringName = ctx.age
	var style: StringName = ctx.style
	var lod: int = ctx.lod
	var young := ag == &"young"
	var old := ag == &"old"
	var special := ag == &"special"
	var stems := 3 if special and not ash else 1
	var cw := VDStyle.c(style, "birch")
	var cm := VDStyle.c(style, "birch_mark")
	# birch foliage: a little cooler and darker than the palette's lime so it sits with the oaks
	var bl := VDStyle.c(style, "birch_leaf").lerp(VDStyle.c(style, "leaf"), 0.35)
	var lc := [bl.darkened(0.28), bl, VDStyle.c(style, "birch_leaf_light").lerp(bl, 0.35)]
	var pr := {"wiggle": 0.18, "rise": -0.06, "taper": 0.45, "sway_step": 0.22, "kids": 2, "kid_extra": 0.5,
		"spread_min": 25.0, "spread_max": 45.0, "kid_rise": -0.12}
	# Ash has a ridged stem and ascending paired scaffold branches.
	# Birch has white bark, fine drooping branchlets and a lighter crown.
	if ash:
		cw = VDStyle.c(style,"bark").lerp(Color("aaa080"),.33)
		cm = VDStyle.c(style,"bark_dark")
		lc = [VDStyle.c(style,"leaf_dark"),VDStyle.c(style,"leaf"),bl.lerp(Color("c2cd64"),.32)]
		pr.rise=.09
		pr.kid_rise=.09
		pr.wiggle=.1
	var crown_c := Vector3(0, h * 0.68, 0)

	for k in stems:
		var sk := {"segs": [], "tips": [], "g1": 0}
		var tr: float = ctx.tr
		var a0 := TAU * k / stems + r.randf() * 0.6
		var lean := Vector3(r.randf_range(-0.3, 0.3), 0, r.randf_range(-0.3, 0.3))
		if special:
			lean = Vector3(cos(a0), 0, sin(a0)) * h * 0.16
		var hh := h * (r.randf_range(0.82, 1.0) if special else 1.0)
		var pts := []
		var rs := []
		var segs := 7
		for i in segs + 1:
			var t := float(i) / segs
			pts.append(Vector3(0.12 * k, 0, -0.08 * k) + Vector3(0, hh * 0.95 * t, 0) + lean * t * t + Vector3(sin(t * 5.0 + k) * 0.05, 0, 0))
			rs.append(lerpf(tr, tr * 0.2, t) * (1.12 if i == 0 else 1.0))
		var bm: VDMesh = ctx.bark
		var start := bm.vcount()
		bark_tube(bm, pts, rs, [9, 7, 5][lod], cw.darkened(.49 if ash else .09), cw, .92 if ash else .25, 0.0 if young else 0.3, 0., 0., Color.TRANSPARENT, true, .6, .18)
		if not young and k == 0:
			_roots(ctx,tr,3,tr * 3.)
		# dark horizontal lenticel dashes and a rough dark base (old birches darker and higher)
		var base_h := hh * (0.2 if old else 0.1)
		for i in range(start, bm.vcount()):
			var p: Vector3 = bm.pos[i]
			var c: Color = bm.col[i]
			var mark := not ash and (sin(p.y * 6. + p.z * 12. + p.x * 23.) > .89 or p.y < base_h)
			if mark:
				var cc := cm if p.y >= base_h else cm.lerp(VDStyle.c(style, "bark_dark"), 0.5)
				cc.a = c.a
				bm.col[i] = cc
		# branches from the upper two thirds of the stem
		var nb := 4 if young else (8 if not special else 4)
		for b in nb:
			var t := lerpf(0.38, 0.86, float(b) / maxf(nb - 1, 1)) + r.randf_range(-0.04, 0.04)
			var at := _along(pts, t)
			var a := r.randf() * TAU + b * 2.4
			var d := Vector3(cos(a) * 0.9, r.randf_range(0.5, 0.9), sin(a) * 0.9).normalized()
			if ash:
				var pair_angle := a0+PI*(b%2)+1.48*floorf(b/2.)
				d=Vector3(cos(pair_angle),.22,sin(pair_angle)).normalized()
			_grow(r, sk, pr, at, d, h * r.randf_range(0.2, 0.27) * (1.0 - t * 0.35) * (1.34 if ash else 1.), tr * 0.4, 1, 0.05,
				-1, b + k * 20, false)
		_emit_branches(ctx, sk, 1, 5)
		var cc_k := crown_c + lean * 0.7
		_emit_crown(ctx, sk, cc_k, lc, h * (.157 if not young else .17), -.09 if ash else .28)
		var top: Vector3 = pts[pts.size() - 1]
		_lobe(ctx, top, h * .131, cc_k, lc, .4, .2)


## Point at fraction t (0..1) along a polyline.
static func _along(pts: Array, t: float) -> Vector3:
	var n := pts.size() - 1
	var f := clampf(t, 0.0, 1.0) * n
	var i := mini(int(f), n - 1)
	return (pts[i] as Vector3).lerp(pts[i + 1], f - i)


## Crown sphere [centre, radius] in model space, for the see-through test.
static func canopy(kind: StringName, variant: int) -> Array:
	var h := height(kind, variant)
	match kind:
		&"pine":
			return [Vector3(0, h * 0.55, 0), h * 0.3]
		&"birch":
			return [Vector3(0, h * 0.66, 0), h * 0.27]
	return [Vector3(0, h * 0.62, 0), h * 0.4]
