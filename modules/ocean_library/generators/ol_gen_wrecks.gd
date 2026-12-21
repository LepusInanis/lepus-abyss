class_name OLGenWrecks
extends RefCounted
## Sunken treasure and history: broken shipwrecks, a capsized boat, underwater ruins (columns,
## arches, a giant statue head, temple steps), sunken chests and treasure piles, amphorae,
## anchors, cannons and glowing ancient artifacts. Anchor "ground": they rest on the seabed.

static func register(r: Callable) -> void:
	r.call(&"shipwreck", "wreck", OLGenWrecks.shipwreck, 2, [60.0, 140.0], &"ground", &"tropical", 6.0)
	r.call(&"capsized_boat", "wreck", OLGenWrecks.capsized_boat, 2, [25.0, 55.0], &"ground", &"temperate", 0.9)
	r.call(&"broken_mast", "wreck", OLGenWrecks.broken_mast, 2, [25.0, 55.0], &"ground", &"temperate", 0.6)
	r.call(&"ruin_column", "ruin", OLGenWrecks.ruin_column, 3, [35.0, 80.0], &"ground", &"coral", 4.0)
	r.call(&"ruin_arch", "ruin", OLGenWrecks.ruin_arch, 2, [40.0, 90.0], &"ground", &"coral", 5.5)
	r.call(&"statue_head", "ruin", OLGenWrecks.statue_head, 2, [40.0, 90.0], &"ground", &"coral", 3.2)
	r.call(&"temple_steps", "ruin", OLGenWrecks.temple_steps, 2, [45.0, 100.0], &"ground", &"coral", 2.4)
	r.call(&"sunken_chest", "treasure", OLGenWrecks.sunken_chest, 3, [15.0, 35.0], &"ground", &"tropical", 0.7)
	r.call(&"treasure_pile", "treasure", OLGenWrecks.treasure_pile, 2, [15.0, 35.0], &"ground", &"tropical", 0.5)
	r.call(&"amphora", "treasure", OLGenWrecks.amphora, 3, [12.0, 28.0], &"ground", &"coral", 0.8)
	r.call(&"ship_anchor", "wreck", OLGenWrecks.ship_anchor, 2, [20.0, 45.0], &"ground", &"temperate", 1.8)
	r.call(&"cannon", "wreck", OLGenWrecks.cannon, 2, [20.0, 45.0], &"ground", &"temperate", 0.6)
	r.call(&"abyss_idol", "artifact", OLGenWrecks.abyss_idol, 2, [25.0, 55.0], &"ground", &"abyss", 1.5)
	r.call(&"trident_relic", "artifact", OLGenWrecks.trident_relic, 2, [25.0, 55.0], &"ground", &"coral", 2.2)
	r.call(&"pearl_shrine", "artifact", OLGenWrecks.pearl_shrine, 2, [25.0, 55.0], &"ground", &"coral", 1.6)


static func D(lod: int, a: int, b: int, c: int) -> int:
	return [a, b, c][clampi(lod, 0, 2)]


static func _algae(b: OLMeshBuilder, pal: OLPalette, lod: int, at: Array, h := 0.5) -> void:
	if lod >= 2:
		return
	b.use(&"foliage")
	for p: Vector3 in at:
		OLGenFlora.blades(b, p, D(lod, 5, 3, 2), h, 0.035, pal.plant.darkened(0.25), pal.plant, b.rng.randf() * TAU, 0.25)
	b.use(&"solid")


## Broken hull lying on its side on the seabed, with a snapped mast and scattered cargo.
static func shipwreck(b: OLMeshBuilder, pal: OLPalette, lod: int, v: int, _o: Dictionary) -> void:
	var L := 13.0 + v * 2.0
	var B := 4.2
	var wood := pal.wood.darkened(0.2).lerp(pal.seabed, 0.2)
	b.use(&"solid")
	var rot := Basis(Vector3.FORWARD, 0.55 if v == 0 else -0.4).rotated(Vector3.RIGHT, 0.06)
	var hopts := {"freeboard": 1.5, "draft": 1.6, "sheer": 0.5, "transom": 0.7, "open": true, "cut": 0.78 if v == 0 else 0.86, "holes": 0.6}
	var cols := [wood, wood.lightened(0.06), wood.darkened(0.25), wood.lightened(0.1)]
	# measure the tilted hull first so it rests on the seabed, sunk 0.4 m into the sand
	var probe := OLMeshBuilder.new(0)
	probe.xform = Transform3D(rot, Vector3.ZERO)
	OLGenBoats.hull(probe, L, B, cols, 2, hopts)
	b.xform = Transform3D(rot, Vector3(0, -probe.min_y() - 0.4, 0))
	var h := OLGenBoats.hull(b, L, B, cols, lod, hopts)
	var st: Array = h.stations
	var m: int = h.m
	# exposed ribs past the broken end
	if lod < 2:
		var last: Array = st[st.size() - 1]
		var z0: float = last[m].z
		for i in D(lod, 4, 2, 0):
			var z := z0 + 0.6 + i * 0.7
			for sgn: int in [0, 2 * m]:
				var top: Vector3 = last[sgn]
				b.tube(PackedVector3Array([Vector3(0, last[m].y, z), Vector3(top.x * 0.8, top.y * 0.5, z), Vector3(top.x, top.y * (0.8 - 0.25 * i), z)]), [0.09, 0.07, 0.05], [wood.darkened(0.2), wood], 4)
	b.xform = Transform3D.IDENTITY
	# snapped mast lying on the seabed
	b.cylinder(Vector3(-1.5, 0.2, -1.0), Vector3(-7.5, 0.25, 2.5), 0.2, 0.15, D(lod, 6, 5, 4), wood, wood.lightened(0.05))
	if lod < 2:
		b.use(&"cloth")
		b.anim = Vector2(0.4, 0)
		b.blob(Vector3(-5.0, 0.1, 1.2), Vector3(1.6, 0.2, 1.1), 8, 3, 0.4, 1.5, pal.cloth.darkened(0.45), pal.cloth.darkened(0.3), Basis(Vector3.UP, 0.6), 0.0)
		b.anim = Vector2.ZERO
		b.use(&"solid")
		# spilled barrels and a crate
		for i in 3:
			var p := Vector3(2.5 + i * 0.9, 0.3, 3.0 + i * 0.6)
			b.cylinder(p + Vector3(-0.35, 0, 0), p + Vector3(0.35, 0, 0), 0.3, 0.3, 7, wood, wood.lightened(0.05))
		b.box(Vector3(3.5, 0.3, -2.0), Vector3(0.7, 0.6, 0.7), wood.lightened(0.05), Basis(Vector3.UP, 0.5))
	_algae(b, pal, lod, [Vector3(1.8, 0.0, -3.5), Vector3(-1.0, 0.0, 4.0), Vector3(2.2, 0.0, 1.0), Vector3(-3.0, 0.0, -2.0)], 0.6)
	b.emitter(&"bubble", Vector3(0, 2.0, 0), Vector3(1.5, 0.5, 3.0))


static func capsized_boat(b: OLMeshBuilder, pal: OLPalette, lod: int, v: int, _o: Dictionary) -> void:
	var wood := pal.wood.darkened(0.3).lerp(pal.seabed, 0.2)
	b.use(&"solid")
	b.xform = Transform3D(Basis(Vector3.FORWARD, PI - 0.15).rotated(Vector3.UP, 0.4), Vector3(0, 0.38, 0))
	OLGenBoats.hull(b, 3.8, 1.4, [wood, wood.lightened(0.06), wood.darkened(0.2)], lod, {"freeboard": 0.4, "draft": 0.25, "sheer": 0.12, "transom": 0.6, "open": true, "holes": 0.5 if v == 1 else 0.0})
	b.xform = Transform3D.IDENTITY
	if lod < 2:
		b.use(&"solid")
		for i in D(lod, 10, 5, 0):
			var a := b.rng.randf() * TAU
			b.blob(Vector3(cos(a) * b.rng.randf_range(0.1, 0.5), 0.75, sin(a) * b.rng.randf_range(0.3, 1.5)), Vector3.ONE * 0.05, 5, 3, 0.0, 1.0, pal.rock_light, pal.rock_light.lightened(0.2))
	_algae(b, pal, lod, [Vector3(0.9, 0, 0.6), Vector3(-0.8, 0, -1.0)], 0.4)


static func broken_mast(b: OLMeshBuilder, pal: OLPalette, lod: int, v: int, _o: Dictionary) -> void:
	var wood := pal.wood.darkened(0.3).lerp(pal.seabed, 0.2)
	b.use(&"solid")
	var l := 5.0 + v * 2.0
	b.cylinder(Vector3(-l * 0.5, 0.18, 0), Vector3(l * 0.5, 0.15, 0.4), 0.18, 0.13, D(lod, 6, 5, 4), wood, wood.lightened(0.05))
	b.cylinder(Vector3(l * 0.1, 0.18, -1.5), Vector3(l * 0.15, 0.12, 1.8), 0.07, 0.07, 4, wood.darkened(0.1), wood.darkened(0.1))
	if lod < 2:
		b.spike(Vector3(-l * 0.5, 0.18, 0), Vector3(-l * 0.5 - 0.5, 0.25, 0.1), 0.18, 5, 2, [wood, wood.lightened(0.2)], 0.4)
		b.use(&"cloth")
		b.anim = Vector2(0.25, 0.0)    # torn sail drifts in the current
		b.blob(Vector3(l * 0.15, 0.1, 0.6), Vector3(1.2, 0.15, 0.9), 7, 3, 0.4, 1.5, pal.cloth.darkened(0.45), pal.cloth.darkened(0.3), Basis.IDENTITY, 0.0)
		b.anim = Vector2.ZERO
	b.use(&"solid")


static func _stone(pal: OLPalette) -> Color:
	return pal.sand.lerp(pal.rock_light, 0.55).lerp(Color(0.85, 0.85, 0.82), 0.2)


## Fluted column: v0 standing, v1 broken stump with a fallen drum, v2 toppled.
static func ruin_column(b: OLMeshBuilder, pal: OLPalette, lod: int, v: int, _o: Dictionary) -> void:
	var c := _stone(pal)
	var r := 0.42
	var sides := D(lod, 12, 8, 6)
	b.use(&"solid")
	b.box(Vector3(0, 0.15, 0), Vector3(1.2, 0.3, 1.2), c.darkened(0.1))
	var h: float = [4.0, 1.6, 0.0][v % 3]
	if v % 3 == 2:
		b.xform = Transform3D(Basis(Vector3.FORWARD, PI * 0.5 - 0.06), Vector3(0.6, 0.45, 0))
		h = 3.6
		r = 0.42
	b.cylinder(Vector3(0, 0.3 if v % 3 != 2 else -0.3, 0), Vector3(0, h, 0), r, r * 0.92, sides, c.darkened(0.08), c)
	if lod == 0:
		# flutes as darker grooves
		for i in sides:
			var a := TAU * (i + 0.5) / sides
			b.box(Vector3(cos(a) * r * 0.97, h * 0.5 + 0.15, sin(a) * r * 0.97), Vector3(0.04, h - 0.4, 0.04), c.darkened(0.25), Basis(Vector3.UP, -a))
	if v % 3 == 0:
		b.box(Vector3(0, h + 0.15, 0), Vector3(1.1, 0.3, 1.1), c.lightened(0.05))
	b.xform = Transform3D.IDENTITY
	if v % 3 == 1:
		b.cylinder(Vector3(1.3, 0.4, 0.6), Vector3(1.5, 0.4, 1.7), r, r, sides, c, c.darkened(0.1))
	if v % 3 != 2:
		_algae(b, pal, lod, [Vector3(0.6, 0.3, 0.5), Vector3(-0.55, 0.3, -0.4)], 0.5)
	if lod < 2 and v % 3 == 0:
		b.use(&"solid")
		OLGenReef.coral_brain(b, pal, lod + 1, 1, {"at": Vector3(0.0, h + 0.3, 0.0), "scale": 0.45})


## Sunken arch: two piers and a voussoir arch, half buried in sand, ivy-like seaweed.
static func ruin_arch(b: OLMeshBuilder, pal: OLPalette, lod: int, v: int, _o: Dictionary) -> void:
	var c := _stone(pal)
	var w := 3.6
	var ph := 3.0
	b.use(&"solid")
	for sgn: float in [-1.0, 1.0]:
		b.box(Vector3(sgn * w * 0.5, ph * 0.5, 0), Vector3(0.8, ph, 0.9), c.darkened(0.05), Basis.IDENTITY, c)
	var n := D(lod, 11, 7, 5)
	var broken := v == 1
	for i in n:
		if broken and i >= n - 3:
			continue
		var a0 := PI * float(i) / n
		var a1 := PI * float(i + 1) / n
		var am := (a0 + a1) * 0.5
		var R := w * 0.5
		var p := Vector3(cos(am) * R, ph + sin(am) * R * 0.9, 0)
		var size := Vector3(0.8, R * (a1 - a0) * 0.95, 0.9)
		b.box(p, size, c if i % 2 == 0 else c.darkened(0.06), Basis(Vector3.FORWARD, am - PI * 0.5))
	if broken:
		for i in 3:
			b.box(Vector3(w * 0.8 + i * 0.6, 0.3, b.rng.randf_range(-1.0, 1.0)), Vector3(0.8, 0.55, 0.9), c.darkened(0.1), Basis(Vector3(b.rng.randf(), 1, b.rng.randf()).normalized(), b.rng.randf() * 1.5))
	if lod < 2:
		# carved Lepus-violet rune on the keystone
		b.glow = 0.7
		if not broken:
			b.box(Vector3(0, ph + w * 0.45 + 0.05, -0.47), Vector3(0.3, 0.3, 0.03), pal.glow2)
		b.glow = 0.0
	_algae(b, pal, lod, [Vector3(w * 0.5 + 0.5, 0, 0.4), Vector3(-w * 0.5 - 0.5, 0, -0.3), Vector3(-w * 0.5, 0, 0.6)], 0.7)
	b.use(&"solid")


## Giant half-buried stone head with a calm face and closed eyes (original design).
static func statue_head(b: OLMeshBuilder, pal: OLPalette, lod: int, v: int, _o: Dictionary) -> void:
	var c := _stone(pal).darkened(0.08)
	b.use(&"solid")
	var tilt := Basis(Vector3.FORWARD, 0.25 if v == 1 else 0.0).rotated(Vector3.UP, 0.3)
	b.xform = Transform3D(tilt, Vector3(0, 0, 0))
	b.blob(Vector3(0, 1.4, 0), Vector3(1.25, 1.75, 1.35), D(lod, 14, 10, 7), D(lod, 10, 7, 5), 0.04, 1.0, c.darkened(0.15), c, Basis.IDENTITY, 0.0)
	# brow, nose, lips, ears and a crown band
	b.box(Vector3(0, 2.05, -1.2), Vector3(1.6, 0.22, 0.4), c.darkened(0.05))
	b.spike(Vector3(0, 1.95, -1.25), Vector3(0, 1.3, -1.6), 0.22, 4, 2, [c, c.lightened(0.05)], 0.0, 0.0, func(t: float) -> float: return 0.6 + 0.4 * t)
	b.box(Vector3(0, 1.0, -1.32), Vector3(0.7, 0.12, 0.25), c.darkened(0.2))
	for sgn: float in [-1.0, 1.0]:
		b.box(Vector3(sgn * 0.48, 1.8, -1.28), Vector3(0.45, 0.06, 0.12), c.darkened(0.35))
		b.blob(Vector3(sgn * 1.25, 1.55, 0.1), Vector3(0.2, 0.55, 0.3), 6, 4, 0.0, 1.0, c.darkened(0.1), c)
	b.torus(Vector3(0, 2.75, 0), 1.0, 0.18, D(lod, 14, 10, 7), 4, c.darkened(0.12), Basis(Vector3.RIGHT, -0.15))
	if lod < 2:
		b.glow = 0.75
		b.box(Vector3(0, 2.4, -1.25), Vector3(0.25, 0.25, 0.05), pal.glow2, Basis(Vector3.FORWARD, PI * 0.25))
		b.glow = 0.0
	b.xform = Transform3D.IDENTITY
	_algae(b, pal, lod, [Vector3(1.2, 0, 1.0), Vector3(-1.3, 0, 0.4), Vector3(0.4, 0, 1.4)], 0.6)
	if lod < 2:
		OLGenReef.anemone(b, pal, lod + 1, 0, {"at": Vector3(0.2, 3.0, 0.4), "scale": 0.9})
		b.use(&"solid")


## Stepped temple platform with a broken altar on top.
static func temple_steps(b: OLMeshBuilder, pal: OLPalette, lod: int, v: int, _o: Dictionary) -> void:
	var c := _stone(pal)
	b.use(&"solid")
	var steps := 4 + v
	for i in steps:
		var s := 6.0 - i * 1.0
		b.box(Vector3(0, 0.25 + i * 0.5, 0), Vector3(s, 0.5, s * 0.8), c.darkened(0.04 * (i % 2)), Basis.IDENTITY, c.lightened(0.04))
	var top := steps * 0.5
	b.box(Vector3(0, top + 0.35, 0), Vector3(1.2, 0.7, 0.7), c.darkened(0.08))
	b.glow = 0.6
	b.box(Vector3(0, top + 0.72, 0), Vector3(0.9, 0.05, 0.45), pal.glow2.darkened(0.2))
	b.glow = 0.0
	if lod < 2:
		b.light(Vector3(0, top + 1.2, 0), pal.glow2, 0.8, 5.0, 1)
		for i in 4:
			var a := TAU * i / 4 + PI * 0.25
			var p := Vector3(cos(a) * 1.9, top, sin(a) * 1.5)
			if i != 1:
				b.cylinder(p, p + Vector3(0, 1.3 - (0.6 if i == 3 else 0.0), 0), 0.18, 0.16, D(lod, 8, 6, 5), c.darkened(0.05), c)
	_algae(b, pal, lod, [Vector3(2.8, 0, 2.0), Vector3(-2.6, 0, -1.8), Vector3(-2.0, 0.5, 2.0)], 0.6)


## Treasure chest: v0 closed, v1 open with glowing gold, v2 encrusted (barnacles, coral).
static func sunken_chest(b: OLMeshBuilder, pal: OLPalette, lod: int, v: int, _o: Dictionary) -> void:
	var wood := pal.wood.darkened(0.2).lerp(pal.seabed, 0.15 if v == 2 else 0.0)
	var metal := pal.metal
	var gold := Color(1.0, 0.82, 0.3)
	b.use(&"solid")
	b.box(Vector3(0, 0.25, 0), Vector3(1.0, 0.5, 0.65), wood, Basis.IDENTITY, wood.lightened(0.05))
	for x: float in [-0.38, 0.38]:
		b.box(Vector3(x, 0.25, 0), Vector3(0.08, 0.52, 0.67), metal)
	var hinge := Vector3(0, 0.5, 0.32)
	var lid := Basis(Vector3.RIGHT, 1.15) if v == 1 else Basis.IDENTITY
	var sides := D(lod, 8, 6, 4)
	for i in sides:
		var a0 := PI * float(i) / sides
		var a1 := PI * float(i + 1) / sides
		var p := [Vector3(-0.5, sin(a0) * 0.22, -0.32 + (1.0 - cos(a0)) * 0.32), Vector3(0.5, sin(a0) * 0.22, -0.32 + (1.0 - cos(a0)) * 0.32), Vector3(0.5, sin(a1) * 0.22, -0.32 + (1.0 - cos(a1)) * 0.32), Vector3(-0.5, sin(a1) * 0.22, -0.32 + (1.0 - cos(a1)) * 0.32)]
		var q := []
		for pp: Vector3 in p:
			q.append(hinge + lid * (pp - Vector3(0, 0, 0.32)))
		var lc := wood.lightened(0.05) if i % 2 == 0 else wood
		b.tri_out(q[0], q[1], q[2], hinge + lid * Vector3(0, 0, -0.32), lc)
		b.tri_out(q[0], q[2], q[3], hinge + lid * Vector3(0, 0, -0.32), lc)
	b.box(Vector3(0, 0.42, -0.33), Vector3(0.12, 0.16, 0.04), gold.darkened(0.2))
	if v == 1:
		b.glow = 0.55
		b.blob(Vector3(0, 0.48, 0), Vector3(0.45, 0.12, 0.28), 8, 4, 0.25, 6.0, gold.darkened(0.2), gold, Basis.IDENTITY, 0.45)
		b.glow = 0.0
		if lod < 2:
			b.light(Vector3(0, 0.9, 0), gold, 0.7, 3.0, 1)
			b.emitter(&"sparkle", Vector3(0, 0.6, 0), Vector3(0.4, 0.2, 0.3))
	if v == 2 and lod < 2:
		for i in D(lod, 14, 6, 0):
			b.blob(Vector3(b.rng.randf_range(-0.5, 0.5), b.rng.randf_range(0.1, 0.72), b.rng.randf_range(-0.33, 0.33) * (1.0 if i % 2 == 0 else 1.05)), Vector3.ONE * 0.05, 5, 3, 0.0, 1.0, pal.rock_light, pal.rock_light.lightened(0.2))
		OLGenReef.coral_branch(b, pal, 2, 0, {"at": Vector3(0.3, 0.7, 0.0), "scale": 0.3})
		b.use(&"solid")


## Heap of gold coins, goblets and gems spilling over the sand.
static func treasure_pile(b: OLMeshBuilder, pal: OLPalette, lod: int, v: int, _o: Dictionary) -> void:
	var gold := Color(1.0, 0.8, 0.28)
	b.use(&"solid")
	b.glow = 0.4
	b.blob(Vector3(0, 0.0, 0), Vector3(0.9 + v * 0.3, 0.45 + v * 0.1, 0.8 + v * 0.2), D(lod, 12, 9, 6), D(lod, 6, 4, 3), 0.15, 5.0, gold.darkened(0.25), gold, Basis.IDENTITY, 0.0)
	if lod < 2:
		for i in D(lod, 14, 6, 0):
			var a := b.rng.randf() * TAU
			var r := b.rng.randf_range(0.5, 1.3)
			b.xform = Transform3D(Basis(Vector3(b.rng.randf(), 1, b.rng.randf()).normalized(), b.rng.randf() * 0.6), Vector3(cos(a) * r, 0.02, sin(a) * r))
			b.cylinder(Vector3.ZERO, Vector3(0, 0.02, 0), 0.06, 0.06, 6, gold.darkened(0.1), gold)
		b.xform = Transform3D.IDENTITY
		b.glow = 0.0
		b.use(&"glass")
		b.glow = 0.6
		for i in 4:
			var a := TAU * i / 4.0 + 0.3
			var col: Color = [Color(0.3, 0.9, 0.5), Color(0.9, 0.2, 0.3), pal.glow2, Color(0.3, 0.6, 1.0)][i]
			b.prism(Vector3(cos(a) * 0.4, 0.3, sin(a) * 0.35), Vector3(cos(a) * 0.3, 1, sin(a) * 0.3), 0.06, 0.18, 6, col, col.lightened(0.4))
		b.use(&"solid")
		b.glow = 0.3
		b.cylinder(Vector3(-0.3, 0.32, 0.1), Vector3(-0.3, 0.55, 0.1), 0.03, 0.03, 5, gold, gold)
		b.cylinder(Vector3(-0.3, 0.55, 0.1), Vector3(-0.3, 0.75, 0.1), 0.05, 0.12, 6, gold.darkened(0.1), gold, false)
		b.light(Vector3(0, 0.9, 0), gold, 0.6, 3.0, 0)
		b.emitter(&"sparkle", Vector3(0, 0.5, 0), Vector3(0.6, 0.2, 0.6))
	b.glow = 0.0


static func amphora(b: OLMeshBuilder, pal: OLPalette, lod: int, v: int, _o: Dictionary) -> void:
	var col: Color = [Color(0.72, 0.42, 0.28), Color(0.62, 0.5, 0.38), Color(0.5, 0.35, 0.3)][v % 3]
	b.use(&"solid")
	if v == 2:
		b.xform = Transform3D(Basis(Vector3.FORWARD, PI * 0.5 - 0.1), Vector3(0, 0.24, 0))
	var pts := PackedVector3Array([Vector3(0, 0.0, 0), Vector3(0, 0.12, 0), Vector3(0, 0.35, 0), Vector3(0, 0.55, 0), Vector3(0, 0.68, 0), Vector3(0, 0.8, 0)])
	b.tube(pts, [0.03, 0.14, 0.22, 0.16, 0.06, 0.07], [col.darkened(0.15), col, col.lightened(0.05), col, col.darkened(0.1)], D(lod, 9, 7, 5))
	if lod < 2:
		for sgn: float in [-1.0, 1.0]:
			b.tube(PackedVector3Array([Vector3(sgn * 0.05, 0.74, 0), Vector3(sgn * 0.16, 0.76, 0), Vector3(sgn * 0.14, 0.58, 0)]), [0.018], [col.darkened(0.1)], 4)
		b.cylinder(Vector3(0, 0.38, 0), Vector3(0, 0.44, 0), 0.215, 0.205, D(lod, 9, 7, 5), Color(0.15, 0.1, 0.08), Color(0.15, 0.1, 0.08), false)
	b.xform = Transform3D.IDENTITY


static func ship_anchor(b: OLMeshBuilder, pal: OLPalette, lod: int, v: int, _o: Dictionary) -> void:
	var metal := pal.metal.darkened(0.2).lerp(Color(0.45, 0.3, 0.2), 0.35)
	b.use(&"solid")
	b.xform = Transform3D(Basis(Vector3.RIGHT, -PI * 0.5 + 0.12).rotated(Vector3.UP, 0.4), Vector3(0, 0.12, 0)) if v == 0 else Transform3D(Basis(Vector3.FORWARD, 0.35), Vector3.ZERO)
	var sides := D(lod, 6, 5, 4)
	b.cylinder(Vector3(0, 0, 0), Vector3(0, 1.8, 0), 0.07, 0.06, sides, metal, metal)
	b.cylinder(Vector3(-0.6, 1.6, 0), Vector3(0.6, 1.6, 0), 0.05, 0.05, sides, pal.wood_dark, pal.wood_dark)
	b.torus(Vector3(0, 1.92, 0), 0.13, 0.03, 8, 4, metal, Basis(Vector3.RIGHT, PI * 0.5))
	var arc := PackedVector3Array()
	var n := D(lod, 7, 5, 3)
	for i in n + 1:
		var a := lerpf(-1.25, 1.25, float(i) / n)
		arc.append(Vector3(sin(a) * 0.75, 0.75 - cos(a) * 0.75, 0))
	b.tube(arc, [0.07], [metal], sides)
	for sgn: float in [-1.0, 1.0]:
		var tip := Vector3(sin(1.25 * sgn) * 0.75, 0.75 - cos(1.25) * 0.75, 0)
		b.spike(tip, tip + Vector3(sgn * 0.1, 0.25, 0), 0.12, 3, 1, [metal])
	b.xform = Transform3D.IDENTITY
	_algae(b, pal, lod, [Vector3(0.4, 0, 0.3)], 0.35)


static func cannon(b: OLMeshBuilder, pal: OLPalette, lod: int, v: int, _o: Dictionary) -> void:
	var metal := Color(0.22, 0.24, 0.24).lerp(Color(0.3, 0.45, 0.35), 0.3 if v == 1 else 0.0)
	b.use(&"solid")
	b.xform = Transform3D(Basis(Vector3.UP, 0.5).rotated(Vector3.FORWARD, 0.15 if v == 1 else 0.0), Vector3(0, 0.0, 0))
	var sides := D(lod, 10, 7, 5)
	b.tube(PackedVector3Array([Vector3(0, 0.25, 0.8), Vector3(0, 0.25, 0.65), Vector3(0, 0.25, -0.2), Vector3(0, 0.25, -0.95), Vector3(0, 0.25, -1.0)]), [0.12, 0.22, 0.2, 0.16, 0.18], [metal], sides)
	b.disc(Vector3(0, 0.25, -1.005), 0.1, sides, Color(0.03, 0.03, 0.03))
	if v == 0:
		b.box(Vector3(0, 0.12, 0.1), Vector3(0.55, 0.22, 1.0), pal.wood.darkened(0.35))
		for z: float in [-0.25, 0.45]:
			for sgn: float in [-1.0, 1.0]:
				b.cylinder(Vector3(sgn * 0.3, 0.1, z), Vector3(sgn * 0.36, 0.1, z), 0.11, 0.11, 7, pal.wood.darkened(0.4), pal.wood.darkened(0.4))
	b.xform = Transform3D.IDENTITY


## Abyss idol: a black obelisk-like figure with violet glowing eyes and floating rings (Lepus accent).
static func abyss_idol(b: OLMeshBuilder, pal: OLPalette, lod: int, v: int, _o: Dictionary) -> void:
	var dark := Color(0.08, 0.07, 0.1)
	b.use(&"solid")
	b.box(Vector3(0, 0.15, 0), Vector3(1.0, 0.3, 1.0), dark.lightened(0.08))
	b.spike(Vector3(0, 0.3, 0), Vector3(0, 1.5, 0), 0.35, 4, 3, [dark, dark.lightened(0.1)], 0.0, PI * 0.25, func(t: float) -> float: return 1.0 - 0.5 * t)
	# long ears of the hare-like figure
	for sgn: float in [-1.0, 1.0]:
		b.spike(Vector3(sgn * 0.1, 1.35, 0), Vector3(sgn * 0.3, 2.1, 0.08), 0.1, 4, 2, [dark, Color(0.95, 0.95, 0.95)], 0.0, 0.0, func(t: float) -> float: return 1.0 - 0.7 * t)
	b.glow = 1.0
	for sgn: float in [-1.0, 1.0]:
		b.box(Vector3(sgn * 0.1, 1.25, -0.16), Vector3(0.08, 0.05, 0.04), pal.glow2)
	b.glow = 0.0
	if lod < 2:
		b.use(&"glow")
		b.anim = Vector2(1.0, 0.0)
		b.torus(Vector3(0, 0.9 + v * 0.1, 0), 0.7, 0.025, D(lod, 20, 12, 8), 3, pal.glow2.darkened(0.3), Basis(Vector3.RIGHT, 0.35))
		b.anim = Vector2.ZERO
		b.use(&"solid")
		b.light(Vector3(0, 1.3, -0.5), pal.glow2, 1.0, 5.0, 1)
		b.emitter(&"plankton", Vector3(0, 1.0, 0), Vector3(1.2, 0.8, 1.2))


static func trident_relic(b: OLMeshBuilder, pal: OLPalette, lod: int, v: int, _o: Dictionary) -> void:
	var gold := Color(0.95, 0.78, 0.35).lerp(Color(0.4, 0.75, 0.7), 0.4 if v == 1 else 0.0)
	b.use(&"solid")
	b.blob(Vector3(0, 0.0, 0), Vector3(0.7, 0.4, 0.6), D(lod, 9, 7, 5), 4, 0.25, 1.2, pal.rock_dark, pal.rock, Basis.IDENTITY, 0.0)
	b.xform = Transform3D(Basis(Vector3.FORWARD, 0.12), Vector3(0, 0.25, 0))
	b.cylinder(Vector3.ZERO, Vector3(0, 1.6, 0), 0.035, 0.035, 5, gold.darkened(0.2), gold)
	b.cylinder(Vector3(-0.25, 1.6, 0), Vector3(0.25, 1.6, 0), 0.035, 0.035, 4, gold, gold)
	for x: float in [-0.25, 0.0, 0.25]:
		b.cylinder(Vector3(x, 1.6, 0), Vector3(x, 1.85 + (0.1 if x == 0.0 else 0.0), 0), 0.03, 0.03, 4, gold, gold)
		b.spike(Vector3(x, 1.85 + (0.1 if x == 0.0 else 0.0), 0), Vector3(x, 2.05 + (0.1 if x == 0.0 else 0.0), 0), 0.06, 4, 1, [gold.lightened(0.2)])
	b.glow = 0.9
	b.blob(Vector3(0, 1.62, -0.03), Vector3.ONE * 0.07, 6, 4, 0.0, 1.0, pal.water_shallow.lightened(0.3), pal.water_shallow.lightened(0.5))
	b.glow = 0.0
	b.xform = Transform3D.IDENTITY
	if lod < 2:
		b.light(Vector3(0, 1.9, 0), pal.water_shallow.lightened(0.3), 0.8, 4.0, 1)


## Pearl shrine: a carved shell pedestal holding a huge glowing pearl.
static func pearl_shrine(b: OLMeshBuilder, pal: OLPalette, lod: int, v: int, _o: Dictionary) -> void:
	var c := _stone(pal)
	b.use(&"solid")
	b.cylinder(Vector3(0, 0, 0), Vector3(0, 0.25, 0), 0.75, 0.7, D(lod, 10, 8, 6), c.darkened(0.1), c)
	b.cylinder(Vector3(0, 0.25, 0), Vector3(0, 0.95, 0), 0.22, 0.18, D(lod, 8, 6, 5), c.darkened(0.05), c)
	b.xform = Transform3D(Basis.IDENTITY.scaled(Vector3.ONE * 3.2), Vector3(0, 0.92, 0.1))
	OLGenReef.shell(b, pal, lod, 1, {})
	b.xform = Transform3D.IDENTITY
	b.use(&"glass")
	b.glow = 0.85
	var pc: Color = [Color(0.95, 0.93, 0.98), pal.glow2.lightened(0.3)][v % 2]
	b.blob(Vector3(0, 1.22, 0), Vector3.ONE * 0.2, D(lod, 10, 8, 6), D(lod, 7, 5, 4), 0.0, 1.0, pc.darkened(0.1), pc)
	b.glow = 0.0
	b.use(&"solid")
	if lod < 2:
		b.light(Vector3(0, 1.6, 0), pc, 0.9, 4.5, 1)
		b.emitter(&"sparkle", Vector3(0, 1.3, 0), Vector3(0.3, 0.3, 0.3))
