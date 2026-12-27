class_name VDNature
extends RefCounted
## Natural models of the prototype location, rebuilt per style (palette + shape detail) and LOD.
## Model space: base at y = 0, metres, +Y up. Trees have two surfaces (bark, leaves) that use the
## MultiMesh materials (per-instance fade when they hide the hero).
##   VDNature.get_mesh(&"oak", &"B", variant, lod)
##
## Kinds: oak, pine, birch, bush, rock, boulder, stump, log, grass, flowers, mushrooms, reeds, fern, lily (B and C),
## menhir (mossy standing stone; obsidian with violet runes in style C), crystals (style C).

const KINDS := [&"oak", &"pine", &"birch", &"bush", &"rock", &"boulder", &"stump", &"log", &"grass",
	&"flowers", &"mushrooms", &"reeds", &"fern", &"lily", &"menhir", &"crystals"]
## Approximate canopy sphere for the see-through fade: [height of centre, radius] as factors.
const TREE_KINDS := [&"oak", &"pine", &"birch"]

static var _cache := {}
## Development switch for before / after shots: false = the 0.4.3 undergrowth in B and C.
static var use_flora := true


static func get_mesh(kind: StringName, style: StringName, variant := 0, lod := 0) -> ArrayMesh:
	var key := "%s|%s|%d|%d" % [kind, style, variant, lod]
	if not _cache.has(key):
		_cache[key] = build(kind, style, variant, lod)
	return _cache[key]


static func clear_cache() -> void:
	_cache.clear()


static func cache_size() -> int:
	return _cache.size()


static func build(kind: StringName, style: StringName, variant: int, lod: int) -> ArrayMesh:
	var seed_value := hash("%s%d" % [kind, variant])
	var m := VDMaterials.get_set(style)
	var a := VDMesh.new(seed_value)
	var b := VDMesh.new(seed_value + 1)
	var sh := VDStyle.shape(style)
	if (kind in TREE_KINDS or kind==&"ash") and style != &"A":
		VDTrees.build(kind, style, variant, lod, a, b)
		return _two(a, b, m.trunks, m.trees)
	if style != &"A" and use_flora and VDFlora.build(kind, style, variant, lod, a, b):
		match kind:
			&"bush":
				return _two(a, b, m.lit, m.foliage)
			&"flowers", &"fern", &"lily":
				return b.commit(null, m.grass)
			&"mushrooms":
				return a.commit(null, m.glow if VDStyle.shape(style).abyss else m.lit)
		return a.commit(null, m.lit)
	match kind:
		&"oak":
			_oak(a, b, style, sh, variant, lod)
			return _two(a, b, m.trunks, m.trees)
		&"pine":
			_pine(a, b, style, variant, lod)
			return _two(a, b, m.trunks, m.trees)
		&"birch":
			_birch(a, b, style, sh, variant, lod)
			return _two(a, b, m.trunks, m.trees)
		&"bush":
			_bush(b, a, style, sh, variant, lod)
			return _two(a, b, m.lit, m.foliage)
		&"rock", &"boulder":
			var s := Vector3(0.55, 0.38, 0.5) if kind == &"rock" else Vector3(1.5, 1.05, 1.3)
			s *= 0.8 + 0.35 * ((variant * 37) % 10) / 10.0
			a.rock(Vector3.ZERO, s, [1, 2, 2][lod] if kind == &"boulder" else [1, 1, 1][lod], VDStyle.c(style, "rock"),
				VDStyle.c(style, "moss"), sh.moss if kind == &"boulder" else sh.moss * 0.6, sh.rock_cuts)
			if kind == &"boulder" and lod < 2 and sh.moss > 0.4:
				a.blob(Vector3(s.x * 0.15, s.y * 0.72, 0.0), Vector3(s.x * 0.5, s.y * 0.12, s.z * 0.45), 1, 0.2,
					[VDStyle.c(style, "moss").darkened(0.15), VDStyle.c(style, "moss").lightened(0.1)], 0.0, 0.2)
			return a.commit(null, m.lit)
		&"stump":
			_stump(a, style, variant, lod)
			return a.commit(null, m.lit)
		&"log":
			_log(a, style, variant, lod)
			return a.commit(null, m.lit)
		&"grass":
			_grass(b, style, variant, lod)
			return b.commit(null, m.grass)
		&"flowers":
			_flowers(b, style, variant)
			return b.commit(null, m.grass)
		&"mushrooms":
			_mushrooms(a, style, variant, sh.abyss)
			return a.commit(null, m.glow if sh.abyss else m.lit)
		&"reeds":
			_reeds(b, style, variant)
			return b.commit(null, m.grass)
		&"menhir":
			_menhir(a, style, sh, variant, lod)
			return a.commit(null, m.glow)
		&"crystals":
			_crystals(a, style, variant)
			return a.commit(null, m.glow)
	push_error("VDNature: unknown kind %s" % kind)
	return ArrayMesh.new()


static func _two(a: VDMesh, b: VDMesh, ma: Material, mb: Material) -> ArrayMesh:
	var mesh := a.commit(null, ma)
	b.commit(mesh, mb)
	return mesh


## Canopy sphere used for the see-through fade: [centre, radius] in model space.
static func canopy(kind: StringName, variant: int, style := &"A") -> Array:
	if style != &"A":
		return VDTrees.canopy(kind, variant)
	var h := tree_height(kind, variant)
	match kind:
		&"pine":
			return [Vector3(0, h * 0.55, 0), h * 0.32]
		&"birch":
			return [Vector3(0, h * 0.68, 0), h * 0.26]
	return [Vector3(0, h * 0.66, 0), h * 0.36]


static func tree_height(kind: StringName, variant: int) -> float:
	var r := float((variant * 53 + 17) % 100) / 100.0
	match kind:
		&"pine":
			return 7.2 + r * 2.6
		&"birch":
			return 6.0 + r * 1.8
	return 5.6 + r * 1.8


# ------------------------------------------------------------------ trees

static func _oak(bark: VDMesh, leaves: VDMesh, style: StringName, sh: Dictionary, v: int, lod: int) -> void:
	var r := bark.rng
	var h := tree_height(&"oak", v)
	var sides: int = [9, 7, 5][lod]
	var cb := VDStyle.c(style, "bark_dark")
	var ct := VDStyle.c(style, "bark")
	var lean := Vector3(r.randf_range(-0.3, 0.3), 0, r.randf_range(-0.3, 0.3))
	var crown := Vector3(0, h * 0.64, 0) + lean
	var trunk := [Vector3.ZERO, Vector3(0, h * 0.18, 0) + lean * 0.2, Vector3(0, h * 0.36, 0) + lean * 0.6, crown - Vector3(0, h * 0.12, 0)]
	bark.tube(trunk, [0.36, 0.27, 0.23, 0.17], sides, cb, ct, false, 0.0, 0.12)
	if lod < 2:
		for i in (5 if lod == 0 else 3):
			var a := TAU * (i + r.randf() * 0.5) / (5 if lod == 0 else 3)
			var d := Vector3(cos(a), 0, sin(a))
			bark.tube([d * 0.12 + Vector3(0, 0.45, 0), d * 0.45 + Vector3(0, 0.12, 0), d * 0.8 + Vector3(0, -0.06, 0)], [0.15, 0.1, 0.04], 5, cb, cb, true)
	var lobes: int = maxi(3, sh.lobes - lod * 2)
	var radius := h * 0.33
	var cols := [VDStyle.c(style, "leaf_dark"), VDStyle.c(style, "leaf_light")]
	var subdiv: int = maxi(1, sh.canopy_subdiv - (1 if lod > 0 else 0))
	var bumps: float = sh.canopy_bumps
	# branches to the lobes, then lobes
	leaves.blob(crown + Vector3(0, radius * 0.15, 0), Vector3(radius * 0.95, radius * 0.75, radius * 0.95), subdiv, bumps, cols, 0.6, 0.55)
	for i in lobes:
		var a := TAU * i / lobes + r.randf_range(-0.3, 0.3)
		var up := r.randf_range(-0.25, 0.55)
		var d := Vector3(cos(a), up, sin(a)).normalized()
		var p := crown + d * radius * r.randf_range(0.55, 0.8) + Vector3(0, radius * 0.1, 0)
		var lr := radius * r.randf_range(0.42, 0.62)
		if lod < 2 and i % 2 == 0:
			bark.tube([crown - Vector3(0, h * 0.1, 0), crown.lerp(p, 0.5) - Vector3(0, 0.2, 0), p - d * lr * 0.5], [0.12, 0.08, 0.05], 5, cb, ct, true)
		leaves.blob(p, Vector3(lr, lr * 0.82, lr), subdiv, bumps, cols, 1.0, 0.5)
	if lod == 0:
		for i in int(sh.fringe):
			var a := TAU * (i + 0.5) / maxi(int(sh.fringe), 1) + r.randf_range(-0.2, 0.2)
			var d := Vector3(cos(a), r.randf_range(-0.1, 0.4), sin(a)).normalized()
			var p := crown + d * radius * 1.02 + Vector3(0, radius * 0.05, 0)
			var lr := radius * r.randf_range(0.2, 0.3)
			leaves.blob(p, Vector3(lr, lr * 0.8, lr), 1, bumps * 1.5, [VDStyle.c(style, "leaf"), VDStyle.c(style, "leaf_light")], 1.0, 0.35)


static func _pine(bark: VDMesh, leaves: VDMesh, style: StringName, v: int, lod: int) -> void:
	var r := bark.rng
	var h := tree_height(&"pine", v)
	bark.tube([Vector3.ZERO, Vector3(0, h * 0.5, 0), Vector3(0, h * 0.92, 0)], [0.26, 0.15, 0.05], [8, 6, 5][lod], VDStyle.c(style, "bark_dark"), VDStyle.c(style, "bark"), true)
	var tiers: int = [7, 5, 4][lod]
	var pts: int = [11, 9, 7][lod]
	var c0 := VDStyle.c(style, "pine_dark")
	var c1 := VDStyle.c(style, "pine")
	var c2 := VDStyle.c(style, "pine_light")
	for t in tiers:
		var f := float(t) / (tiers - 1)
		var y := lerpf(h * 0.2, h * 0.84, f)
		var rad := lerpf(h * 0.27, h * 0.07, f) * r.randf_range(0.92, 1.08)
		var tall := lerpf(h * 0.24, h * 0.2, f)
		_skirt(leaves, Vector3(0, y, 0), rad, tall, pts, c0.lerp(c1, f * 0.6), c1.lerp(c2, 0.3 + f * 0.5), r.randf() * TAU)
	leaves.blob(Vector3(0, h * 0.97, 0), Vector3(0.12, 0.35, 0.12), 0, 0.0, [c1, c2], 1.0, 0.1)


## Star-shaped drooping cone (one pine tier): jagged rim, lighter tips, dark underside.
static func _skirt(m: VDMesh, base: Vector3, radius: float, height: float, pts: int, c_low: Color, c_tip: Color, phase: float) -> void:
	var apex := m._add(base + Vector3(0, height, 0), Vector3.UP, c_tip, 1.0)
	var under := m._add(base + Vector3(0, height * 0.2, 0), Vector3.DOWN, c_low.darkened(0.35), 0.4)
	var rim := []
	var n := pts * 2
	for i in n:
		var a := phase + TAU * i / n
		var outer := i % 2 == 0
		var bend:=sin(phase*7.+i*2.35)
		var rr := radius * (1.08 if outer else 0.62) * (1.+bend*.13)
		var droop := -height * (.21+.15*bend if outer else .02)
		var p := base + Vector3(cos(a) * rr, droop, sin(a) * rr)
		var nn := Vector3(cos(a) * 0.7, 0.75, sin(a) * 0.7).normalized()
		var cc := c_tip if outer else c_low
		cc.a = 0.85 if outer else 0.6
		rim.append(m._add(p, nn, cc, 1.0))
	for i in n:
		var a2: int = rim[i]
		var b2: int = rim[(i + 1) % n]
		# Clockwise top surface. Inverted cones lit their undersides.
		m.tri(apex, a2, b2)
		m.tri(under, b2, a2)


static func _birch(bark: VDMesh, leaves: VDMesh, style: StringName, sh: Dictionary, v: int, lod: int) -> void:
	var r := bark.rng
	var h := tree_height(&"birch", v)
	var trunks := 1 if v % 3 != 1 else 2
	var cw := VDStyle.c(style, "birch")
	var cm := VDStyle.c(style, "birch_mark")
	for k in trunks:
		var off := Vector3(0.18 * k, 0, -0.1 * k)
		var lean := Vector3(r.randf_range(-0.4, 0.4), 0, r.randf_range(-0.4, 0.4)) * (1.5 if k == 1 else 1.0)
		var pts := []
		var rs := []
		var segs := 7 if lod < 2 else 4
		for i in segs + 1:
			var t := float(i) / segs
			pts.append(off + Vector3(0, h * 0.8 * t, 0) + lean * t * t + Vector3(sin(t * 5.0 + v) * 0.06, 0, 0))
			rs.append(lerpf(0.15, 0.05, t))
		var start := bark.vcount()
		bark.tube(pts, rs, [8, 6, 5][lod], cw, cw, true, 0.0, 0.05)
		# dark lenticel marks: darken random vertices
		for i in range(start, bark.vcount()):
			if r.randf() < 0.22:
				var c := cm
				c.a = bark.col[i].a
				bark.col[i] = c
	var cols := [VDStyle.c(style, "birch_leaf"), VDStyle.c(style, "birch_leaf_light")]
	var clusters := 4 - lod
	for i in clusters:
		var a := TAU * i / clusters + r.randf()
		var y := h * r.randf_range(0.55, 0.86)
		var p := Vector3(cos(a) * h * 0.12, y, sin(a) * h * 0.12)
		var lr := h * r.randf_range(0.14, 0.2)
		leaves.blob(p, Vector3(lr, lr * 1.25, lr), maxi(1, sh.canopy_subdiv - (1 if lod > 0 else 0)), sh.canopy_bumps * 1.3, cols, 1.0, 0.45)
	leaves.blob(Vector3(0, h * 0.93, 0), Vector3(h * 0.13, h * 0.16, h * 0.13), 1, sh.canopy_bumps, cols, 1.0, 0.4)


static func _bush(leaves: VDMesh, extra: VDMesh, style: StringName, sh: Dictionary, v: int, lod: int) -> void:
	var r := leaves.rng
	var n := 3 + v % 3
	var cols := [VDStyle.c(style, "leaf_dark"), VDStyle.c(style, "leaf")]
	for i in n:
		var a := TAU * i / n + r.randf()
		var p := Vector3(cos(a) * 0.4, 0.35 + r.randf() * 0.15, sin(a) * 0.4)
		var s := r.randf_range(0.42, 0.6)
		leaves.blob(p, Vector3(s, s * 0.8, s), 1 if lod > 0 else 2, sh.canopy_bumps * 1.5, cols, 0.7, 0.55, 0.0, -0.4)
	if sh.flowers > 0.6 and lod == 0 and v % 2 == 0:
		var key := "berry" if v % 4 == 0 else "flower1"
		for i in 9:
			var d := Vector3(r.randf_range(-1, 1), r.randf_range(0.2, 1), r.randf_range(-1, 1)).normalized()
			extra.blob(Vector3(0, 0.4, 0) + d * 0.68, Vector3.ONE * 0.06, 0, 0.0, [VDStyle.c(style, key), VDStyle.c(style, key)], 0.0, 0.0)


# ------------------------------------------------------------------ ground details

static func _stump(m: VDMesh, style: StringName, v: int, lod: int) -> void:
	var cb := VDStyle.c(style, "bark_dark")
	var ct := VDStyle.c(style, "bark")
	var hgt := 0.45 + 0.1 * (v % 3)
	m.tube([Vector3.ZERO, Vector3(0, hgt * 0.5, 0), Vector3(0, hgt, 0)], [0.42, 0.36, 0.34], [10, 8, 6][lod], cb, ct, false, 0.0, 0.1)
	m.disc(Vector3(0, hgt, 0), 0.33, [10, 8, 6][lod], VDStyle.c(style, "plank").lightened(0.15), VDStyle.c(style, "plank"), 0.04)
	for i in 4:
		var a := TAU * i / 4 + 0.4
		var d := Vector3(cos(a), 0, sin(a))
		m.tube([d * 0.2 + Vector3(0, 0.2, 0), d * 0.55 + Vector3(0, 0.02, 0), d * 0.75 + Vector3(0, -0.06, 0)], [0.14, 0.08, 0.03], 5, cb, cb)


static func _log(m: VDMesh, style: StringName, v: int, lod: int) -> void:
	var cb := VDStyle.c(style, "bark_dark")
	var ct := VDStyle.c(style, "bark")
	var length := 3.2 + 0.6 * (v % 2)
	m.tube([Vector3(-length * 0.5, 0.26, 0), Vector3(0, 0.3, 0.05), Vector3(length * 0.5, 0.24, -0.05)], [0.3, 0.27, 0.23], [9, 7, 6][lod], cb, ct, false, 0.0, 0.08)
	var t := Transform3D(Basis(Vector3.BACK, PI * 0.5), Vector3.ZERO)
	m.xf = Transform3D(Basis(Vector3.BACK, -PI * 0.5), Vector3(length * 0.5, 0.24, -0.05))
	m.disc(Vector3.ZERO, 0.22, 8, VDStyle.c(style, "plank").lightened(0.2), VDStyle.c(style, "plank"), 0.03)
	m.xf = Transform3D.IDENTITY
	if lod == 0:
		m.blob(Vector3(0.3, 0.52, 0.02), Vector3(0.55, 0.08, 0.22), 1, 0.25, [VDStyle.c(style, "moss"), VDStyle.c(style, "moss").lightened(0.1)], 0.0, 0.2)
		m.tube([Vector3(-0.5, 0.4, 0.1), Vector3(-0.3, 0.75, 0.3), Vector3(-0.1, 0.95, 0.35)], [0.06, 0.04, 0.02], 4, cb, ct)
	t = t


static func _grass(m: VDMesh, style: StringName, v: int, lod: int) -> void:
	var r := m.rng
	var blades := 9 if lod == 0 else 6
	if style != &"A":
		VDFlora.grass(m, style, v, lod)
		return
	var c0 := VDStyle.c(style, "grass_dark")
	var c1 := VDStyle.c(style, "grass_tip") if v % 3 != 2 else VDStyle.c(style, "grass_dry")
	for i in blades:
		var a := r.randf() * TAU
		var d := Vector3(cos(a), 0, sin(a))
		var root := d * r.randf_range(0.0, 0.14)
		m.blade(root, d, r.randf_range(0.28, 0.5), r.randf_range(0.05, 0.08), c0, c1, r.randf_range(0.15, 0.45), 2)


static func _flowers(m: VDMesh, style: StringName, v: int) -> void:
	var r := m.rng
	var key: String = ["flower1", "flower2", "flower3"][v % 3]
	var c := VDStyle.c(style, key)
	var stem := VDStyle.c(style, "grass_dark")
	for i in 4:
		var a := r.randf() * TAU
		var p := Vector3(cos(a), 0, sin(a)) * r.randf_range(0.0, 0.18)
		var h := r.randf_range(0.25, 0.4)
		m.blade(p, Vector3(cos(a + 1.0), 0, sin(a + 1.0)), h, 0.03, stem, stem.lightened(0.1), 0.1, 1)
		var top := p + Vector3(0, h, 0)
		for k in 5:
			var pa := TAU * k / 5.0
			m.blob(top + Vector3(cos(pa), 0.1, sin(pa)) * 0.045, Vector3(0.04, 0.02, 0.04), 0, 0.0, [c, c.lightened(0.1)], 1.0, 0.0)
		m.blob(top + Vector3(0, 0.015, 0), Vector3.ONE * 0.025, 0, 0.0, [VDStyle.c(style, "flower2"), VDStyle.c(style, "flower2")], 1.0, 0.0)


static func _mushrooms(m: VDMesh, style: StringName, v: int, abyss: bool) -> void:
	var r := m.rng
	var cap := VDStyle.c(style, "abyss") if abyss else (Color.html("c4553b") if v % 2 == 0 else Color.html("b58a5c"))
	var stem := VDStyle.c(style, "cloth")
	for i in 3 + v % 2:
		var p := Vector3(r.randf_range(-0.25, 0.25), 0, r.randf_range(-0.25, 0.25))
		var s := r.randf_range(0.6, 1.2)
		m.lathe(p, [[0, 0.03 * s], [0.12 * s, 0.025 * s], [0.14 * s, 0.0]], 6, stem, stem)
		var e := 1.0 if abyss else 0.0
		m.lathe(p + Vector3(0, 0.11 * s, 0), [[0, 0.0], [0.0, 0.09 * s], [0.035 * s, 0.085 * s], [0.07 * s, 0.05 * s], [0.085 * s, 0.0]], 8, cap.darkened(0.1), cap.lightened(0.1), e)


static func _reeds(m: VDMesh, style: StringName, _v: int) -> void:
	if style != &"A":
		VDFlora.reeds(m, style, _v)
		return
	var r := m.rng
	var c0 := VDStyle.c(style, "grass_dark")
	var c1 := VDStyle.c(style, "grass_dry")
	for i in 7:
		var a := r.randf() * TAU
		var d := Vector3(cos(a), 0, sin(a))
		m.blade(d * r.randf_range(0, 0.2), d, r.randf_range(0.8, 1.3), 0.05, c0, c1, 0.1, 3)
	for i in 3:
		var p := Vector3(r.randf_range(-0.15, 0.15), 0, r.randf_range(-0.15, 0.15))
		m.tube([p, p + Vector3(0, 1.1, 0), p + Vector3(0.02, 1.25, 0)], [0.012, 0.012, 0.035], 4, c0, Color.html("6b4a2e"), true, 1.0)


static func _menhir(m: VDMesh, style: StringName, sh: Dictionary, _v: int, lod: int) -> void:
	var abyss: bool = sh.abyss
	var cs := VDStyle.c(style, "obsidian") if abyss else VDStyle.c(style, "stone_dark")
	var ct := VDStyle.c(style, "obsidian").lightened(0.1) if abyss else VDStyle.c(style, "moss")
	m.xf = Transform3D(Basis(Vector3.BACK, 0.08), Vector3.ZERO)
	m.rock(Vector3(0, 1.25, 0), Vector3(0.55, 1.6, 0.42), [2, 2, 1][lod], cs, ct, 0.3 if abyss else 0.6, 8, 0.0)
	# rune grooves: thin emissive boxes on the front face (dark carving on A / B)
	var rune := VDStyle.c(style, "abyss_glow") if abyss else VDStyle.c(style, "stone_dark").darkened(0.35)
	var e := 1.0 if abyss else 0.0
	for i in 5:
		var y := 0.7 + i * 0.32
		m.box(Transform3D(Basis(Vector3.FORWARD, 0.6 * (i % 2 - 0.5)), Vector3(0.02 * (i % 3 - 1), y, 0.4)), Vector3(0.2, 0.035, 0.04), rune, 0.0, 0.0, e)
		m.box(Transform3D(Basis.IDENTITY, Vector3(-0.08 + 0.08 * (i % 3), y + 0.1, 0.39)), Vector3(0.035, 0.12, 0.04), rune, 0.0, 0.0, e)
	m.xf = Transform3D.IDENTITY
	for i in 5:
		var a := TAU * i / 5.0 + 0.3
		m.rock(Vector3(cos(a) * 0.75, 0.1, sin(a) * 0.65), Vector3(0.22, 0.18, 0.2), 1, VDStyle.c(style, "rock"), VDStyle.c(style, "moss"), 0.5, 5)


static func _crystals(m: VDMesh, style: StringName, v: int) -> void:
	var r := m.rng
	var c0 := VDStyle.c(style, "abyss")
	var c1 := VDStyle.c(style, "abyss_glow")
	for i in 4 + v % 3:
		var a := r.randf() * TAU
		var tilt := r.randf_range(0.1, 0.5)
		var dir := Vector3(cos(a) * tilt, 1, sin(a) * tilt).normalized()
		var base := Vector3(cos(a), 0, sin(a)) * r.randf_range(0.0, 0.3)
		var len := r.randf_range(0.35, 0.9)
		var w := len * 0.16
		var pts := [base - dir * 0.1, base + dir * len * 0.75, base + dir * len]
		var start := m.vcount()
		m.tube(pts, [w, w, 0.0], 5, c0, c1, false)
		for k in range(start, m.vcount()):
			m.uv[k] = Vector2(0, 0.35 + 0.65 * float(k - start) / maxf(m.vcount() - start, 1))
	m.rock(Vector3.ZERO, Vector3(0.45, 0.2, 0.4), 1, VDStyle.c(style, "obsidian"), VDStyle.c(style, "rock_dark"), 0.3, 5)
