class_name OLGenReef
extends RefCounted
## Coral reef and seabed life: branching, brain, fan, table and pillar corals, tube sponges,
## anemones, whole reef clusters, shells, starfish, urchins and a giant clam with a glowing pearl.
## Coral colours come from the sea palette (coral1..3) and the variant, so reefs differ per sea.

static func register(r: Callable) -> void:
	r.call(&"coral_branch", "coral", OLGenReef.coral_branch, 4, [18.0, 40.0], &"ground", &"coral", 1.0)
	r.call(&"coral_brain", "coral", OLGenReef.coral_brain, 3, [18.0, 40.0], &"ground", &"coral", 0.6)
	r.call(&"coral_fan", "coral", OLGenReef.coral_fan, 3, [18.0, 40.0], &"ground", &"coral", 1.3)
	r.call(&"coral_table", "coral", OLGenReef.coral_table, 3, [20.0, 45.0], &"ground", &"coral", 0.9)
	r.call(&"coral_pillar", "coral", OLGenReef.coral_pillar, 3, [20.0, 45.0], &"ground", &"coral", 1.6)
	r.call(&"tube_sponge", "coral", OLGenReef.tube_sponge, 3, [15.0, 35.0], &"ground", &"coral", 0.9)
	r.call(&"anemone", "coral", OLGenReef.anemone, 3, [12.0, 28.0], &"ground", &"coral", 0.4)
	r.call(&"reef_cluster", "coral", OLGenReef.reef_cluster, 4, [30.0, 70.0], &"ground", &"coral", 1.6)
	r.call(&"shell", "shell", OLGenReef.shell, 4, [8.0, 18.0], &"ground", &"tropical", 0.12)
	r.call(&"starfish", "shell", OLGenReef.starfish, 3, [8.0, 18.0], &"ground", &"tropical", 0.05)
	r.call(&"sea_urchin", "shell", OLGenReef.sea_urchin, 2, [8.0, 18.0], &"ground", &"temperate", 0.15)
	r.call(&"giant_clam", "shell", OLGenReef.giant_clam, 2, [15.0, 32.0], &"ground", &"coral", 0.5)


static func D(lod: int, a: int, b: int, c: int) -> int:
	return [a, b, c][clampi(lod, 0, 2)]


static func coral_col(pal: OLPalette, v: int) -> Color:
	return [pal.coral1, pal.coral2, pal.coral3, pal.coral1.lerp(pal.coral3, 0.5)][posmod(v, 4)]


static func _place(b: OLMeshBuilder, o: Dictionary) -> void:
	if o.has("at") or o.has("scale"):
		var s: float = float(o.get("scale", 1.0))
		b.xform = Transform3D(Basis(Vector3.UP, b.rng.randf() * TAU).scaled(Vector3.ONE * s), o.get("at", Vector3.ZERO))


## Staghorn-like branching coral: recursive tapering branches with pale tips.
static func coral_branch(b: OLMeshBuilder, pal: OLPalette, lod: int, v: int, o: Dictionary) -> void:
	_place(b, o)
	var col := coral_col(pal, v)
	b.use(&"solid")
	var depth := D(lod, 3, 2, 1)
	var trunks := D(lod, 5, 4, 3)
	for i in trunks:
		var a := TAU * i / trunks + b.rng.randf_range(-0.3, 0.3)
		var d := Vector3(cos(a) * 0.45, 1.0, sin(a) * 0.45).normalized()
		_branch(b, Vector3(cos(a) * 0.08, 0, sin(a) * 0.08), d, 0.55 + v * 0.05, 0.07, depth, col, D(lod, 5, 4, 3))
	b.xform = Transform3D.IDENTITY


static func _branch(b: OLMeshBuilder, p: Vector3, d: Vector3, l: float, r: float, depth: int, col: Color, sides: int) -> void:
	var e := p + d * l
	var tip := col.lightened(0.35) if depth == 0 else col
	b.cylinder(p, e, r, r * 0.72, sides, col.darkened(0.12), tip, depth == 0)
	if depth == 0:
		return
	for k in 2:
		var side := d.cross(Vector3.UP if absf(d.y) < 0.95 else Vector3.RIGHT).normalized().rotated(d, b.rng.randf() * TAU)
		var nd := (d + side * b.rng.randf_range(0.45, 0.8)).normalized()
		nd.y = maxf(nd.y, 0.25)
		_branch(b, e, nd.normalized(), l * 0.72, r * 0.72, depth - 1, col, sides)


## Brain coral: a squashed dome with meandering grooves (colour bands per vertex).
static func coral_brain(b: OLMeshBuilder, pal: OLPalette, lod: int, v: int, o: Dictionary) -> void:
	_place(b, o)
	var col := coral_col(pal, v + 1)
	var r := 0.6 + v * 0.2
	var segs := D(lod, 20, 12, 8)
	var rings := D(lod, 10, 6, 4)
	var rows := []
	for i in rings + 1:
		var phi := PI * 0.5 * float(i) / rings
		var row := []
		for s in segs:
			var th := TAU * s / segs
			var dir := Vector3(sin(phi) * cos(th), cos(phi), sin(phi) * sin(th))
			var groove := sin(th * 7.0 + phi * 9.0 + sin(phi * 13.0 + th * 3.0) * 1.5)
			var k := 1.0 + groove * 0.04 * (1.0 if lod == 0 else 0.5)
			row.append(Vector3(dir.x * r, dir.y * r * 0.62, dir.z * r) * k)
		rows.append(row)
	b.use(&"solid")
	var keep := b.shade
	b.shade = 0.0
	for i in rings:
		for s in segs:
			var s1 := (s + 1) % segs
			var cs := []
			for q in [rows[i][s], rows[i][s1], rows[i + 1][s1], rows[i + 1][s]]:
				var g := sin(atan2(q.z, q.x) * 7.0 + acos(clampf(q.y / (r * 0.62), -1, 1)) * 9.0)
				cs.append(col.darkened(0.25).lerp(col.lightened(0.2), g * 0.5 + 0.5))
			if i > 0:
				b.tri_out(rows[i][s], rows[i][s1], rows[i + 1][s1], Vector3.ZERO, cs[0], cs[1], cs[2])
			b.tri_out(rows[i][s], rows[i + 1][s1], rows[i + 1][s], Vector3.ZERO, cs[0], cs[2], cs[3])
	b.shade = keep
	b.xform = Transform3D.IDENTITY


## Sea fan: a flat lattice of fine branches that sways with the current.
static func coral_fan(b: OLMeshBuilder, pal: OLPalette, lod: int, v: int, o: Dictionary) -> void:
	_place(b, o)
	var col := coral_col(pal, v + 2)
	var h := 1.1 + v * 0.2
	b.use(&"foliage")
	b.anim_fn = func(p: Vector3) -> Vector2: return Vector2(clampf(p.y / h, 0.0, 1.0) * 0.35, 0.0)
	b.cylinder(Vector3.ZERO, Vector3(0, h * 0.25, 0), 0.05, 0.035, 4, col.darkened(0.3), col.darkened(0.15), false)
	# fan blade: a fan of polygons with a darker lattice
	var n := D(lod, 12, 8, 5)
	var base := Vector3(0, h * 0.25, 0)
	for i in n:
		var a0 := lerpf(-1.15, 1.15, float(i) / n)
		var a1 := lerpf(-1.15, 1.15, float(i + 1) / n)
		var r0 := h * 0.75 * (0.85 + 0.15 * sin(i * 1.7))
		var r1 := h * 0.75 * (0.85 + 0.15 * sin((i + 1) * 1.7))
		var p0 := base + Vector3(sin(a0) * r0, cos(a0) * r0, 0)
		var p1 := base + Vector3(sin(a1) * r1, cos(a1) * r1, 0)
		var m0 := base + (p0 - base) * 0.5
		var m1 := base + (p1 - base) * 0.5
		b.tri(base, m0, m1, col.darkened(0.2), col.darkened(0.05), col.darkened(0.05))
		b.quad(m0, p0, p1, m1, col.darkened(0.05) if i % 2 == 0 else col, col.lightened(0.15))
	b.anim_fn = Callable()
	b.xform = Transform3D.IDENTITY


## Table coral: a wide flat plate on a short stem.
static func coral_table(b: OLMeshBuilder, pal: OLPalette, lod: int, v: int, o: Dictionary) -> void:
	_place(b, o)
	var col := coral_col(pal, v + 3)
	var r := 0.9 + v * 0.3
	var h := 0.55 + v * 0.1
	b.use(&"solid")
	b.cylinder(Vector3.ZERO, Vector3(0, h, 0), 0.16, 0.1, D(lod, 7, 5, 4), col.darkened(0.3), col.darkened(0.1))
	var segs := D(lod, 14, 10, 7)
	var top := []
	var bot := []
	for s in segs:
		var a := TAU * s / segs
		var rr := r * (1.0 + 0.12 * sin(a * 3.0 + v) + b.rng.randf_range(-0.05, 0.05))
		top.append(Vector3(cos(a) * rr, h + 0.12 + 0.06 * sin(a * 5.0), sin(a) * rr))
		bot.append(Vector3(cos(a) * rr * 0.97, h + 0.02, sin(a) * rr * 0.97))
	var c := Vector3(0, h + 0.15, 0)
	for s in segs:
		var s1 := (s + 1) % segs
		b.tri_out(c, top[s], top[s1], c + Vector3.DOWN, col.lightened(0.1), col.lightened(0.25), col.lightened(0.25))
		b.tri_out(Vector3(0, h, 0), bot[s], bot[s1], Vector3(0, h + 1, 0), col.darkened(0.35))
		b.quad(bot[s], bot[s1], top[s1], top[s], col.darkened(0.1), col.lightened(0.2))
	b.xform = Transform3D.IDENTITY


## Pillar coral: clustered upright fingers.
static func coral_pillar(b: OLMeshBuilder, pal: OLPalette, lod: int, v: int, o: Dictionary) -> void:
	_place(b, o)
	var col := coral_col(pal, v)
	b.use(&"solid")
	var n := D(lod, 9, 6, 4)
	for i in n:
		var a := b.rng.randf() * TAU
		var p := Vector3(cos(a), 0, sin(a)) * (0.0 if i == 0 else b.rng.randf_range(0.15, 0.5))
		var h := b.rng.randf_range(0.8, 1.6) * (1.0 + v * 0.15)
		b.spike(p, p + Vector3(b.rng.randf_range(-0.08, 0.08), h, b.rng.randf_range(-0.08, 0.08)), b.rng.randf_range(0.1, 0.15), D(lod, 7, 5, 4), D(lod, 4, 3, 2), [col.darkened(0.25), col, col.lightened(0.3)], 0.1, 0.0, func(t: float) -> float: return 1.0 - 0.15 * t)
	b.xform = Transform3D.IDENTITY


static func tube_sponge(b: OLMeshBuilder, pal: OLPalette, lod: int, v: int, o: Dictionary) -> void:
	_place(b, o)
	var col: Color = [pal.coral2.lerp(pal.cloth2, 0.3), pal.glow2.lerp(pal.coral3, 0.5), pal.coral1.darkened(0.15)][v % 3]
	b.use(&"solid")
	var n := D(lod, 5, 4, 3)
	for i in n:
		var a := TAU * i / n + b.rng.randf() * 0.5
		var base := Vector3(cos(a), 0, sin(a)) * (0.0 if i == 0 else 0.18)
		var h := b.rng.randf_range(0.45, 0.9)
		var top := base + Vector3(cos(a) * 0.12, h, sin(a) * 0.12)
		var sides := D(lod, 8, 6, 5)
		b.cylinder(base, top, 0.09, 0.12, sides, col.darkened(0.2), col, false)
		# hollow rim: inner wall and dark opening
		b.cylinder(top, top + Vector3(0, -h * 0.4, 0), 0.1, 0.08, sides, col.darkened(0.45), col.darkened(0.55), false)
		b.disc(top + Vector3(0, -h * 0.4, 0), 0.08, sides, col.darkened(0.6))
	b.xform = Transform3D.IDENTITY


## Sea anemone: a column with soft tentacles (sway) and glowing tips on deep seas.
static func anemone(b: OLMeshBuilder, pal: OLPalette, lod: int, v: int, o: Dictionary) -> void:
	_place(b, o)
	var col: Color = [pal.coral3, pal.coral1, pal.glow2][v % 3]
	b.use(&"solid")
	b.cylinder(Vector3.ZERO, Vector3(0, 0.15, 0), 0.14, 0.16, D(lod, 8, 6, 5), col.darkened(0.35), col.darkened(0.15))
	b.use(&"foliage")
	var n := D(lod, 18, 10, 6)
	for i in n:
		var a := TAU * i / n
		var ring := 0.07 + 0.07 * float(i % 2)
		var p := Vector3(cos(a) * ring, 0.15, sin(a) * ring)
		var tip := p + Vector3(cos(a) * 0.12, 0.25 + 0.06 * (i % 3), sin(a) * 0.12)
		b.anim_fn = func(q: Vector3) -> Vector2: return Vector2(clampf((q.y - 0.15) / 0.3, 0.0, 1.0) * 0.5, 0.0)
		b.glow = 0.0
		var side := Vector3(-sin(a), 0, cos(a)) * 0.02
		b.tri(p - side, p + side, tip, col, col, col.lightened(0.4))
	b.anim_fn = Callable()
	b.xform = Transform3D.IDENTITY


## Reef outcrop: a rock base covered with a mix of corals and sponges (one mesh, few surfaces).
static func reef_cluster(b: OLMeshBuilder, pal: OLPalette, lod: int, v: int, o: Dictionary) -> void:
	var r := 1.4 + v * 0.3
	b.use(&"solid")
	b.blob(Vector3(0, 0.25, 0), Vector3(r, 0.55, r * 0.85), D(lod, 12, 9, 6), D(lod, 6, 5, 3), 0.3, 1.1, pal.rock_dark, pal.rock, Basis(Vector3.UP, b.rng.randf() * TAU), 0.0)
	var gens := [OLGenReef.coral_branch, OLGenReef.coral_brain, OLGenReef.coral_fan, OLGenReef.coral_table, OLGenReef.tube_sponge, OLGenReef.anemone, OLGenReef.coral_pillar]
	var n := D(lod, 9, 6, 3)
	for i in n:
		var a := TAU * i / n + b.rng.randf_range(-0.3, 0.3)
		var d := b.rng.randf_range(0.0, 0.75) * r if i > 0 else 0.0
		var y := 0.25 + 0.5 * sqrt(maxf(0.0, 1.0 - (d / r) * (d / r))) - 0.05
		var g: Callable = gens[(i + v * 2) % gens.size()]
		var lod2 := mini(lod + 1, 2)
		b.xform = Transform3D(Basis(Vector3.UP, b.rng.randf() * TAU).scaled(Vector3.ONE * b.rng.randf_range(0.5, 0.8)), Vector3(cos(a) * d, y, sin(a) * d))
		g.call(b, pal, lod2, (i + v) % 3, {})
		b.xform = Transform3D.IDENTITY
		b.use(&"solid")
	b.xform = Transform3D.IDENTITY


## Seashells: 0 spiral conch, 1 scallop, 2 cowrie, 3 cone.
static func shell(b: OLMeshBuilder, pal: OLPalette, lod: int, v: int, o: Dictionary) -> void:
	_place(b, o)
	b.use(&"solid")
	var base: Color = [pal.sand.lerp(pal.coral1, 0.45), pal.coral3.lerp(pal.sand, 0.35), pal.sand.lightened(0.2), pal.wood.lerp(pal.sand, 0.5)][v % 4]
	match v % 4:
		0:
			var n := D(lod, 14, 9, 6)
			var pts := PackedVector3Array()
			var rad := []
			var cols := []
			for i in n:
				var t := float(i) / (n - 1)
				var a := t * TAU * 2.2
				pts.append(Vector3(cos(a) * 0.06 * (1.0 - t), 0.05 + t * 0.12, sin(a) * 0.06 * (1.0 - t)))
				rad.append(lerpf(0.07, 0.008, t))
				cols.append(base.lerp(base.lightened(0.35), float(i % 2)))
			b.tube(pts, rad, cols, D(lod, 7, 5, 4))
			b.xform = b.xform * Transform3D(Basis(Vector3.RIGHT, PI * 0.5), Vector3.ZERO)
		1:
			var ribs := D(lod, 9, 6, 4)
			for i in ribs:
				var a0 := lerpf(-1.2, 1.2, float(i) / ribs)
				var a1 := lerpf(-1.2, 1.2, float(i + 1) / ribs)
				var am := (a0 + a1) * 0.5
				var h := Vector3(0, 0.015, -0.02)
				b.tri(h, Vector3(sin(a0) * 0.13, 0.015, cos(a0) * 0.13 - 0.02), Vector3(sin(am) * 0.14, 0.05, cos(am) * 0.14 - 0.02), base.darkened(0.1), base, base.lightened(0.25))
				b.tri(h, Vector3(sin(am) * 0.14, 0.05, cos(am) * 0.14 - 0.02), Vector3(sin(a1) * 0.13, 0.015, cos(a1) * 0.13 - 0.02), base.darkened(0.1), base.lightened(0.25), base)
		2:
			b.blob(Vector3(0, 0.035, 0), Vector3(0.05, 0.035, 0.08), D(lod, 8, 6, 5), D(lod, 5, 4, 3), 0.0, 1.0, base.darkened(0.3), base.lerp(pal.cloth2, 0.25), Basis.IDENTITY, 0.0)
		_:
			b.spike(Vector3(0, 0.04, 0.1), Vector3(0, 0.04, -0.1), 0.055, D(lod, 7, 5, 4), D(lod, 4, 3, 2), [base.darkened(0.2), base, base.lightened(0.3)], 0.0)
	b.xform = Transform3D.IDENTITY


static func starfish(b: OLMeshBuilder, pal: OLPalette, lod: int, v: int, o: Dictionary) -> void:
	_place(b, o)
	b.use(&"solid")
	var col: Color = [pal.coral1.lerp(Color(0.95, 0.45, 0.25), 0.5), pal.cloth2, pal.coral3][v % 3]
	var arms := 5
	var r := 0.16 + v * 0.03
	var c := Vector3(0, 0.035, 0)
	var segs := D(lod, 3, 2, 1)
	for i in arms:
		var a := TAU * i / arms
		var d := Vector3(cos(a), 0, sin(a))
		var side := Vector3(-d.z, 0, d.x)
		var prev_l := c + side.rotated(Vector3.UP, 0.0) * 0.05
		var prev_r := c - side * 0.05
		var prev_c := c + Vector3(0, 0.015, 0)
		for k in range(1, segs + 1):
			var t := float(k) / segs
			var cc := c + d * r * t + Vector3(0, 0.015 * (1.0 - t) - 0.02 * t, 0)
			var w := 0.05 * (1.0 - t * 0.85)
			var l := cc + side * w + Vector3(0, -0.02, 0)
			var rr := cc - side * w + Vector3(0, -0.02, 0)
			b.tri_out(prev_c, prev_l, l, c + Vector3.DOWN * 0.1, col, col.darkened(0.15))
			b.tri_out(prev_c, l, cc, c + Vector3.DOWN * 0.1, col, col.darkened(0.15), col.lightened(0.1))
			b.tri_out(prev_c, cc, rr, c + Vector3.DOWN * 0.1, col, col.lightened(0.1), col.darkened(0.15))
			b.tri_out(prev_c, rr, prev_r, c + Vector3.DOWN * 0.1, col, col.darkened(0.15))
			prev_l = l
			prev_r = rr
			prev_c = cc
	b.xform = Transform3D.IDENTITY


static func sea_urchin(b: OLMeshBuilder, pal: OLPalette, lod: int, v: int, o: Dictionary) -> void:
	_place(b, o)
	b.use(&"solid")
	var col: Color = [Color(0.18, 0.1, 0.22), pal.coral3.darkened(0.4)][v % 2]
	b.blob(Vector3(0, 0.07, 0), Vector3(0.09, 0.07, 0.09), 8, 5, 0.0, 1.0, col.darkened(0.2), col.lightened(0.1), Basis.IDENTITY, 0.0)
	var n := D(lod, 26, 12, 0)
	for i in n:
		var y := 1.0 - (float(i) + 0.5) / n
		var rr := sqrt(maxf(0.0, 1.0 - y * y))
		var a := i * 2.39996
		var d := Vector3(cos(a) * rr, absf(y) * 0.9 + 0.1, sin(a) * rr).normalized()
		b.spike(Vector3(0, 0.07, 0) + d * 0.07, Vector3(0, 0.07, 0) + d * 0.2, 0.012, 3, 1, [col, col.lightened(0.3)])
	b.xform = Transform3D.IDENTITY


## Giant clam with wavy lips and a glowing pearl (v1: open, v0: half closed).
static func giant_clam(b: OLMeshBuilder, pal: OLPalette, lod: int, v: int, o: Dictionary) -> void:
	_place(b, o)
	var col := pal.sand.lerp(pal.rock_light, 0.4)
	var lip := pal.glow2.lerp(pal.coral3, 0.4)
	var segs := D(lod, 12, 8, 6)
	var open := 0.45 if v == 1 else 0.18
	b.use(&"solid")
	for k in 2:
		var sgn := 1.0 if k == 0 else -1.0
		var basis := Basis(Vector3.RIGHT, -open * sgn)
		var c := Vector3(0, 0.05, 0)
		for i in segs:
			var a0 := PI * float(i) / segs
			var a1 := PI * float(i + 1) / segs
			var wv0 := 1.0 + 0.08 * sin(a0 * 10.0)
			var wv1 := 1.0 + 0.08 * sin(a1 * 10.0)
			var p0 := c + basis * Vector3(-cos(a0) * 0.45 * wv0, sin(a0) * 0.28 * wv0, 0.25 * sgn)
			var p1 := c + basis * Vector3(-cos(a1) * 0.45 * wv1, sin(a1) * 0.28 * wv1, 0.25 * sgn)
			var hinge := c + Vector3(0, 0, 0)
			b.tri_out(hinge, p0, p1, c - Vector3(0, 0, 0.3 * sgn) + Vector3(0, 0.3, 0), col.darkened(0.25), col, col)
			b.tri_out(hinge, p0, p1, c + Vector3(0, 0, 0.6 * sgn), lip.darkened(0.2), lip, lip)
	b.glow = 0.8
	b.blob(Vector3(0, 0.16, 0), Vector3.ONE * 0.07, 8, 5, 0.0, 1.0, pal.glow2.lightened(0.4), Color(1, 0.98, 0.94))
	b.glow = 0.0
	if lod < 2:
		b.light(Vector3(0, 0.35, 0), pal.glow2.lightened(0.3), 0.6, 2.5, 0)
	b.use(&"solid")
	b.xform = Transform3D.IDENTITY
