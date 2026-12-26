class_name VDTrees
extends RefCounted
## Tree generator of the approved style (TASK-ART-009B), used by styles B and C (A keeps the
## archived 0.4.2 trees in VDNature).
##
## Every tree is grown as a branch skeleton first (trunk -> limbs -> branches -> twig tips), from
## one seed; all three LODs are emitted from the same skeleton, so a tree keeps its silhouette when
## the LOD switches. Geometry is vertex coloured (no textures):
##   * bark: tapered tubes with vertical grooves (darker) and ridges (lighter), root flare and
##     surface roots at the base, moss on old trunks, dead grey limbs on old / damaged trees;
##   * broadleaf crowns: clumps of serrated, domed leaf plates around a small dark core, normals
##     bent away from the crown centre (soft volume light), lighter outer tips, darker interior,
##     warm / cool colour shift per clump, gaps through which the branches are visible;
##   * conifers: whorls of drooping needle sprays that curl up at the tips, darker towards the
##     trunk and the bottom; bare lower trunk with dead stubs on old pines.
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


## Builds the tree into bark (trunks material) and leaves (trees material).
static func build(kind: StringName, style: StringName, variant: int, lod: int, bark: VDMesh, leaves: VDMesh) -> void:
	var r := RandomNumberGenerator.new()
	r.seed = hash("tree|%s|%d" % [kind, variant])
	var ctx := {"style": style, "lod": lod, "bark": bark, "leaves": leaves, "age": age(variant),
		"h": height(kind, variant), "r": r}
	match kind:
		&"pine":
			_pine(ctx)
		&"birch", &"ash":
			_birch(ctx,kind==&"ash")
		_:
			_oak(ctx)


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
		flare := 0.0, s0 := 0.0, s1 := 0.0, moss := Color(0, 0, 0, 0), cap := true, ao_base := 0.75) -> void:
	var n := pts.size()
	if n < 2 or sides < 3:
		return
	var rings := []
	var prev_side := Vector3.RIGHT
	var ph := m.rng.randf() * TAU
	var lobes := 5
	var moss_dir := Vector3(-0.35, 0, -0.94)
	for i in n:
		var p: Vector3 = pts[i]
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


## Needle spray of a conifer branch: a flat serrated leaf shape along dir, edges hanging down,
## tip curling up. segs spine segments (4 tris each).
static func spray(m: VDMesh, start: Vector3, dir: Vector3, length: float, width: float, segs: int, c_base: Color,
		c_tip: Color, ao0: float, s0: float, s1: float, droop: float) -> void:
	var side := dir.cross(Vector3.UP)
	if side.length_squared() < 1e-4:
		side = Vector3.RIGHT
	side = side.normalized()
	var up := side.cross(dir).normalized()
	var pc := -1
	var pl := -1
	var pr := -1
	for i in segs + 1:
		var t := float(i) / segs
		var sp := start + dir * length * t + up * (length * 0.05 * sin(PI * t))
		sp.y += length * (0.12 * t * t * t - droop * t * (1.0 - t))
		# Avoid an inverted final sample at sin(PI)~=0. Alternate
		# asymmetrical needle fans with long drooping branch tips.
		var w := width * pow(maxf(0.,sin(PI * clampf(t * .93 + .07, 0., 1.))), .67) * (1.15 if i % 2 else .78)
		var cc := c_base.lerp(c_tip, smoothstep(0.0, 1.0, t))
		cc.a = lerpf(ao0, 1.0, t)
		var ce := cc.darkened(0.12)
		ce.a = cc.a * 0.9
		var sw := lerpf(s0, s1, t)
		var ic := m._add(sp + up * w * 0.1, (up + dir * 0.1).normalized(), cc, sw)
		var il := m._add(sp - side * w - up * w * 0.50 + dir * w * .16, (up - side * 0.7).normalized(), ce, sw + 0.1)
		var ir := m._add(sp + side * w - up * w * 0.39 - dir * w * .13, (up + side * 0.7).normalized(), ce, sw + 0.1)
		if i > 0:
			m.tri(pc, pl, il)
			m.tri(pc, il, ic)
			m.tri(pc, ic, ir)
			m.tri(pc, ir, pr)
		pc = ic
		pl = il
		pr = ir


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


## Emits skeleton branches for a LOD: L0 all, L1 all with fewer sides, L2 only the top depth.
static func _emit_branches(ctx: Dictionary, sk: Dictionary, max_depth: int, base_sides: int) -> void:
	var lod: int = ctx.lod
	var m: VDMesh = ctx.bark
	for sg: Dictionary in sk.segs:
		var dep: int = sg.depth
		if lod == 2 and dep < max_depth:
			continue
		var sides: int = maxi(3, base_sides - (max_depth - dep) - lod * 2)
		var cols := _bark_cols(ctx.style, sg.bare)
		bark_tube(m, sg.pts, sg.rs, sides, cols[0], cols[1], 0.5 if lod == 0 else 0.0, 0.0, sg.s0, sg.s1)


## Emits the foliage of a broadleaf skeleton: L0 clump per tip, L1 clump per depth-1 branch,
## L2 a small volume and two sprays per primary scaffold branch.
static func _emit_crown(ctx: Dictionary, sk: Dictionary, crown_c: Vector3, crown_r: float, cols: Array, clump_r: float,
		pl: Array, l2_merge := 1, hang := 0.0) -> void:
	var lod: int = ctx.lod
	var m: VDMesh = ctx.leaves
	var tips: Array = sk.tips.filter(func(t: Dictionary) -> bool: return not t.bare)
	if tips.is_empty():
		return
	if lod == 0:
		for t: Dictionary in tips:
			var rad: float = clump_r * clampf(float(t.size) / maxf(float(sk.tip_ref), 0.01), 0.75, 1.25)
			clump(ctx, t.pos, rad, pl[0], pl[1], 0, crown_c, crown_r, cols, t.sway, hang)
		return
	var groups := {}
	for t: Dictionary in tips:
		var key: int = int(t.g1) if lod == 1 and int(t.g1) >= 0 else int(t.g2) / l2_merge
		if lod == 1 and int(t.g1) < 0:
			key = 100000 + groups.size()
		if not groups.has(key):
			groups[key] = []
		groups[key].append(t)
	for key: int in groups:
		var g: Array = groups[key]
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
		var rad := ext * .96 + clump_r * 1.04
		if lod == 1:
			clump(ctx, avg, rad * 0.92, 5, 4, 0, crown_c, crown_r, cols, sw, hang)
		else:
			var rel := clampf((avg.y - (crown_c.y - crown_r)) / maxf(crown_r * 2.0, 0.01), 0.0, 1.0)
			var c_lo: Color = (cols[0] as Color).darkened(0.08)
			var c_hi: Color = (cols[1] as Color).lerp(cols[2], rel * 0.55)
			# Preserve irregular outlines on Low using two six-triangle
			# sprays per volume, without another surface or material.
			m.blob(avg, Vector3(rad*.94, rad * .74, rad*.94), 0, .32, [c_lo, c_hi], sw + .3, .5)
			var axis := (avg-crown_c+Vector3.UP*.16).normalized()
			for sign_x:float in ([-1.] if ctx.age==&"special" else [-1.,1.]):
				var outward := (axis+Vector3(sign_x,.34,.15)*.45).normalized()
				plate(m,avg+outward*rad*.51,outward,rad*.85,3,c_lo,c_hi,crown_c,sw,sw+.32,.76,.25)


static func _roots(ctx: Dictionary, base_r: float, count: int, reach: float) -> void:
	if int(ctx.lod) == 2:
		return
	var m: VDMesh = ctx.bark
	# Root detail must not advance the structural RNG when L2 skips roots.
	var r: RandomNumberGenerator = m.rng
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
	var tr := 0.3 if not young else 0.13
	if old or special:
		tr = 0.44
	var fork := h * (0.4 if young else (0.3 if old else 0.36))
	var lean := Vector3(r.randf_range(-0.35, 0.35), 0, r.randf_range(-0.35, 0.35)) * (0.5 if young else 1.0)
	var top := Vector3(0, fork, 0) + lean
	var pts := [Vector3.ZERO, Vector3(0, fork * 0.12, 0) + lean * 0.02, Vector3(0, fork * 0.45, 0) + lean * 0.3,
		Vector3(0, fork * 0.8, 0) + lean * 0.75, top]
	var rs := [tr * 1.05, tr, tr * 0.9, tr * 0.82, tr * 0.74]
	var cols := _bark_cols(style)
	var moss := Color(VDStyle.c(style, "moss"), 0.65 if (old or special) else 0.0)
	var lod: int = ctx.lod
	bark_tube(ctx.bark, pts, rs, [11, 8, 6][lod], cols[0], cols[1], 1.0 if lod < 2 else 0.4,
		0.0 if young else (0.75 if old or special else 0.5), 0.0, 0.0, moss, false, 0.6)
	if not young:
		_roots(ctx, tr, 5 if old or special else 4, tr * (4.2 if old else 3.2))
	# skeleton
	var pr := {"wiggle": 0.22, "rise": 0.08, "taper": 0.5, "sway_step": 0.18, "kids": 2, "kid_extra": 0.4,
		"spread_min": 28.0, "spread_max": 52.0, "kid_rise": 0.05}
	var sk := {"segs": [], "tips": [], "g1": 0, "tip_ref": 1.0}
	var limbs := 3 if young else 4
	var depth := 1 if young else 2
	var limb_len := h * (0.34 if young else 0.3) * (1.12 if old else 1.0)
	var ph := r.randf() * TAU
	for i in limbs:
		var a := ph + TAU * (i + r.randf_range(-0.2, 0.2)) / limbs
		var spread := r.randf_range(0.75, 1.15) * (0.6 if young else 1.0)
		var d := Vector3(cos(a) * spread, r.randf_range(0.85, 1.25), sin(a) * spread).normalized()
		var at: Vector3 = top - Vector3(0, r.randf_range(0.0, fork * 0.18), 0) + Vector3(0, 0, 0)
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
	var tip_sum := 0.0
	for t: Dictionary in sk.tips:
		tip_sum += float(t.size)
	sk.tip_ref = tip_sum / maxf(float(sk.tips.size()), 1.0)
	_emit_branches(ctx, sk, depth, 7)
	var crown_c := top + Vector3(0, h * 0.26, 0)
	var crown_r := h * 0.36
	var lc := [VDStyle.c(style, "leaf_dark"), VDStyle.c(style, "leaf"), VDStyle.c(style, "leaf_light")]
	var cr := h * (0.19 if young else 0.155)
	_emit_crown(ctx, sk, crown_c, crown_r, lc, cr, [6, 6])
	# crown top cap so the crown never reads hollow from the game camera
	if not special:
		var cap_c := crown_c + Vector3(0, crown_r * 0.25, 0)
		if lod == 0:
			clump(ctx, cap_c, cr * 1.15, 6, 5, 0, crown_c, crown_r, lc, 0.45)
		elif lod == 1:
			clump(ctx, cap_c, cr * 1.2, 5, 4, 0, crown_c, crown_r, lc, 0.45)


static func _pine(ctx: Dictionary) -> void:
	var r: RandomNumberGenerator = ctx.r
	var h: float = ctx.h
	var ag: StringName = ctx.age
	var style: StringName = ctx.style
	var lod: int = ctx.lod
	var young := ag == &"young"
	var old := ag == &"old"
	var special := ag == &"special"
	var tr := 0.13 if young else (0.36 if old else 0.27)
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
	bark_tube(ctx.bark, pts, rs, [9, 7, 5][lod], cols[0], cols[1], 1.0 if lod < 2 else 0.3, 0.0 if young else 0.45, 0.0,
		0.12, Color(VDStyle.c(style, "moss"), 0.5 if old else 0.0), not special, 0.6)
	if not young:
		_roots(ctx, tr, 4 if old else 3, tr * 2.6)
	var c0 := VDStyle.c(style, "pine_dark")
	var c1 := VDStyle.c(style, "pine")
	var c2 := VDStyle.c(style, "pine_light")
	var whorls := 6 if young else (10 if old else 9)
	var y0 := h * (0.06 if young else (0.34 if old else 0.2))
	var y1 := top_h * 0.86
	var wind_dir := bend.normalized() if special else Vector3.ZERO
	# The same overlapping radial layers anchor inner needles at all
	# distances. At the far tier keep these alone. Never replace the
	# entire live silhouette with four disconnected cones.
	for t in 6:
		var f := float(t)/5.
		var y := lerpf(y0,y1-h*.037,f)
		var rad := lerpf(.23,.05,f)*h*(.79 if young else 1.)
		var at := _along(pts,y/(top_h*.9))
		VDNature._skirt(ctx.leaves, at, rad*(1. if lod==2 else .71),
			h*lerpf(.195,.155,f),6,c0.lerp(c1,f*.32),c1.lerp(c2,.1+f*.39),t*2.4)
	if lod==2:return
	# dead stubs on the bare lower trunk of old trees
	if old or special:
		var dead := _bark_cols(style, true)
		for i in (6 if old else 3):
			var y := r.randf_range(h * 0.12, y0)
			var a := r.randf() * TAU
			var at := _along(pts, y / (top_h * 0.9))
			var d := Vector3(cos(a), r.randf_range(-0.25, 0.1), sin(a)).normalized()
			if lod == 0:
				bark_tube(ctx.bark, [at, at + d * ctx.bark.rng.randf_range(0.4, 0.9)], [tr * 0.22, tr * 0.06], 4, dead[0], dead[1], 0.0)
	for w in whorls:
		var f := float(w) / (whorls - 1)
		var y := lerpf(y0, y1, pow(f, 0.92))
		var at := _along(pts, y / (top_h * 0.9))
		var n := 5 + (1 if r.randf() < 0.5 else 0) + (1 if f < 0.4 and not young else 0)
		var ph := r.randf() * TAU
		var base_len := lerpf(h * 0.3, h * 0.07, f) * (0.85 if young else 1.0) * (1.08 if old else 1.0)
		for b in n:
			if r.randf() < (0.22 if old or special else 0.08):
				continue
			var a := ph + TAU * (b + r.randf_range(-0.2, 0.2)) / n
			var d := Vector3(cos(a), 0, sin(a))
			var L := base_len * r.randf_range(0.82, 1.14)
			if special:
				L *= lerpf(0.45, 1.25, clampf(d.dot(-wind_dir) * 0.5 + 0.5, 0.0, 1.0))
			var droop := lerpf(0.5, 0.12, f) * (1.2 if old else 1.0)
			d = (d + Vector3(0, -0.12 - 0.22 * (1.0 - f), 0)).normalized()
			var sw0 := 0.05 + f * 0.25
			var lo := clampf(f * 0.8 + 0.2, 0.0, 1.0)
			var cb := c0.lerp(c1, lo * 0.55)
			var ct := c1.lerp(c2, 0.25 + 0.55 * lo)
			var shift := r.randf_range(-0.04, 0.04)
			cb = VDMesh._shade(cb, shift)
			ct = VDMesh._shade(ct, shift)
			var start := at + d * tr * (1.0 - f) * 0.42
			if lod == 0 and f < 0.55:
				var dc := _bark_cols(style)
				bark_tube(ctx.bark, [start, start + d * L * 0.55 + Vector3(0, -droop * L * 0.12, 0)], [tr * 0.14, tr * 0.05], 3,
					dc[0], dc[1], 0.0, 0.0, sw0 * 0.5, sw0 + 0.2, Color(0, 0, 0, 0), false)
			var segs_s := 4 if lod == 0 else (2 if f<.65 else 1)
			spray(ctx.leaves, start, d, L, L * .50, segs_s, cb, ct, lerpf(0.45, 0.75, lo), sw0, sw0 + 0.6, droop)
			if lod == 0 and f < 0.6 and ctx.leaves.rng.randf() < 0.7:
				# a second, shorter and darker layer under the first: depth in the skirt
				var d2 := (d + Vector3(ctx.leaves.rng.randf_range(-0.25, 0.25), -0.18, ctx.leaves.rng.randf_range(-0.25, 0.25))).normalized()
				spray(ctx.leaves, start - Vector3(0, L * 0.08, 0), d2, L * 0.72, L * 0.28, 3, cb.darkened(0.15), ct.darkened(0.1),
					0.4, sw0, sw0 + 0.5, droop * 1.2)
	if not special:
		var tip: Vector3 = pts[pts.size() - 1]
		spray(ctx.leaves, tip - Vector3(0, h * 0.03, 0), Vector3(0.05, 1, 0).normalized(), h * 0.09, h * 0.018, 2, c1, c2, 0.85,
			0.3, 0.6, 0.0)
	else:
		# snapped top: jagged pale wood
		var tip2: Vector3 = pts[pts.size() - 1]
		bark_tube(ctx.bark, [tip2, tip2 + Vector3(0.05, 0.3, 0.02)], [tr * 0.13, tr * 0.03], 4, cols[0],
			Color(0.8, 0.68, 0.5), 0.0, 0.0, 0.12, 0.12)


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
	var crown_r := h * 0.27
	for k in stems:
		var sk := {"segs": [], "tips": [], "g1": 0, "tip_ref": 1.0}
		var tr := (0.07 if young else (0.2 if old else 0.15)) * (0.75 if special else 1.0)
		if ash:tr*=1.43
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
		bark_tube(bm, pts, rs, [9, 7, 5][lod], cw.darkened(.49 if ash else .09), cw, .92 if ash else .25, 0.0 if young else 0.3)
		# dark horizontal lenticel dashes and a rough dark base (old birches darker and higher)
		var base_h := hh * (0.2 if old else 0.1)
		for i in range(start, bm.vcount()):
			var p: Vector3 = bm.pos[i]
			var c: Color = bm.col[i]
			var mark := bm.rng.randf() < .11 or (p.y < base_h and bm.rng.randf() < .75)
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
		var tip_sum := 0.0
		for tp: Dictionary in sk.tips:
			tip_sum += float(tp.size)
		sk.tip_ref = tip_sum / maxf(float(sk.tips.size()), 1.0)
		_emit_branches(ctx, sk, 1, 5)
		var cc_k := crown_c + lean * 0.7
		_emit_crown(ctx, sk, cc_k, crown_r, lc, h * (.157 if not young else .17), [5, 6], 1, -.09 if ash else .28)
		var top: Vector3 = pts[pts.size() - 1]
		clump(ctx, top, h * .131, 5 if lod<2 else 0, 5, 0, cc_k, crown_r, lc, .4, .2)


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
