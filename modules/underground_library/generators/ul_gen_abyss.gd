class_name ULGenAbyss
extends RefCounted
## The Abyss: a mysterious dimension in Lepus Inanis colours (ink black, bone white, violet).
## Void rifts, floating monoliths, shard halos, tendrils, eye flowers, bone arches, void pools,
## the Lepus sigil, and glowing artifacts (relic orb, rune tablet, relic lantern, crystal key,
## abyss compass). Rift geometry uses the additive "rift" surface (vertex RGB = intensity).


static func register(r: Callable) -> void:
	r.call(&"void_rift", "abyss", ULGenAbyss.void_rift, 2, [30.0, 60.0], &"floor", &"abyss", 4.0)
	r.call(&"floating_monolith", "abyss", ULGenAbyss.monolith, 3, [30.0, 60.0], &"float", &"abyss", 3.5)
	r.call(&"abyss_shards", "abyss", ULGenAbyss.shard_halo, 2, [20.0, 45.0], &"float", &"abyss", 2.0)
	r.call(&"abyss_tendrils", "abyss", ULGenAbyss.tendrils, 3, [15.0, 35.0], &"floor", &"abyss", 2.2)
	r.call(&"eye_flower", "abyss", ULGenAbyss.eye_flower, 3, [12.0, 28.0], &"floor", &"abyss", 1.0)
	r.call(&"bone_arch", "abyss", ULGenAbyss.bone_arch, 2, [25.0, 55.0], &"floor", &"abyss", 4.5)
	r.call(&"abyss_crystal", "abyss", ULGenAbyss.abyss_crystal, 3, [20.0, 45.0], &"floor", &"abyss", 2.5)
	r.call(&"void_pool", "abyss", ULGenAbyss.void_pool, 2, [25.0, 55.0], &"floor", &"abyss", 0.2)
	r.call(&"lepus_sigil", "abyss", ULGenAbyss.sigil, 2, [20.0, 45.0], &"floor", &"abyss", 0.1)
	r.call(&"relic_orb", "artifact", ULGenAbyss.relic_orb, 3, [10.0, 24.0], &"floor", &"abyss", 0.9)
	r.call(&"rune_tablet", "artifact", ULGenAbyss.rune_tablet, 2, [10.0, 24.0], &"floor", &"ruins", 0.8)
	r.call(&"relic_lantern", "artifact", ULGenAbyss.relic_lantern, 2, [10.0, 24.0], &"floor", &"abyss", 0.6)
	r.call(&"crystal_key", "artifact", ULGenAbyss.crystal_key, 2, [8.0, 18.0], &"floor", &"abyss", 0.6)
	r.call(&"abyss_compass", "artifact", ULGenAbyss.compass, 2, [8.0, 18.0], &"floor", &"abyss", 0.3)


static func D(lod: int, a: int, b: int, c: int) -> int:
	return [a, b, c][clampi(lod, 0, 2)]


## Vertical additive disc (portal surface) in the XY plane: bright rim, dark violet core swirl.
static func _portal_disc(b: ULMeshBuilder, c: Vector3, rx: float, ry: float, segs: int, core: Color, rim: Color) -> void:
	b.use(&"rift")
	for s in segs:
		var a0 := TAU * s / segs
		var a1 := TAU * (s + 1) / segs
		var p0 := c + Vector3(cos(a0) * rx, sin(a0) * ry, 0)
		var p1 := c + Vector3(cos(a1) * rx, sin(a1) * ry, 0)
		b.tri(c, p0, p1, core, rim, rim)
	b.use(&"solid")


## Standing rift: obsidian frame shards around a swirling violet tear in space.
static func void_rift(b: ULMeshBuilder, pal: ULPalette, lod: int, v: int, _o: Dictionary) -> void:
	var h := 3.4 + v * 0.8
	var w := 1.3 + v * 0.3
	var c := Vector3(0, h * 0.55, 0)
	_portal_disc(b, c, w, h * 0.45, D(lod, 28, 18, 12), Color(0.35, 0.15, 0.6), Color(0.9, 0.75, 1.0))
	_portal_disc(b, c + Vector3(0, 0, -0.02), w * 0.55, h * 0.27, D(lod, 20, 14, 10), Color(0.6, 0.4, 1.0) * 0.6, Color(0.2, 0.05, 0.35))
	# frame of floating obsidian shards around the ellipse
	var n := D(lod, 14, 10, 6)
	for i in n:
		var a := TAU * i / n + b.rng.randf_range(-0.1, 0.1)
		var d := Vector3(cos(a) * (w + 0.35), sin(a) * (h * 0.45 + 0.35), 0)
		var dir := Vector3(cos(a), sin(a), 0).normalized()
		if (c + d).y < 0.45:
			continue
		b.use(&"glass")
		b.glow = 0.15
		b.prism(c + d - dir * 0.2, dir, 0.12, b.rng.randf_range(0.4, 0.8), 4, pal.rock, pal.accent, 0.4, 0.3)
	b.glow = 0.0
	b.use(&"solid")
	# cracked ground
	b.blob(Vector3.ZERO, Vector3(w + 0.8, 0.18, 1.0), D(lod, 12, 9, 6), 4, 0.25, 1.2, pal.rock_dark, pal.floor_alt, Basis.IDENTITY, 0.0)
	b.glow = 0.95
	for i in D(lod, 6, 3, 0):
		var a := b.rng.randf() * PI
		var p := Vector3(cos(a) * (w + 0.5), 0.13, sin(a) * 0.6 - 0.1)
		b.quad(p + Vector3(-0.3, 0, -0.02), p + Vector3(0.3, 0, -0.02), p + Vector3(0.3, 0, 0.02), p + Vector3(-0.3, 0, 0.02), pal.glow)
	b.glow = 0.0
	if lod == 0:
		b.light(c + Vector3(0, 0, 0.6), pal.light_color, pal.light_energy * 1.3, 8.0, 2)
		b.emitter(&"mote", c, Vector3(w, h * 0.4, 0.4))


## Floating monolith: inverted bone-white / obsidian obelisk hovering above a violet glow
## (anchor "float": origin is the ground point under it; geometry starts ~0.8 m up).
static func monolith(b: ULMeshBuilder, pal: ULPalette, lod: int, v: int, _o: Dictionary) -> void:
	var h := 2.6 + v * 0.5
	var y0 := 0.9
	var col := pal.accent2 if v == 1 else pal.rock
	b.spike(Vector3(0, y0 + h, 0), Vector3(0, y0, 0), 0.6, 4, 5, [col.lightened(0.05), col.darkened(0.15)], 0.0, PI * 0.25, func(t: float) -> float: return 1.0 - 0.75 * t * t)
	b.spike(Vector3(0, y0 + h - 0.001, 0), Vector3(0, y0 + h + 0.5, 0), 0.6, 4, 1, [col.lightened(0.1)], 0.0, PI * 0.25)
	if lod < 2:
		b.glow = 0.95
		for k in 4:
			var a := TAU * k / 4.0 + PI * 0.25
			var nrm := Vector3(cos(a), 0, sin(a))
			var rt := Vector3(-nrm.z, 0, nrm.x)
			var y := y0 + h * 0.65
			var inset := 0.6 * (1.0 - 0.75 * pow(1.0 - 0.65, 2.0)) * 0.707 + 0.01
			ULGenRuins.runes(b, pal, nrm * inset + Vector3(0, y, 0), rt, Vector3.UP, 1, 0.3, pal.glow)
		b.glow = 0.0
		# orbiting ring
		b.glow = 0.9
		b.torus(Vector3(0, y0 + h * 0.5, 0), 1.0 + v * 0.15, 0.03, D(lod, 24, 16, 10), 3, pal.glow2, Basis(Vector3.FORWARD, 0.35) * Basis(Vector3.RIGHT, 0.2))
		b.glow = 0.0
	# ground glow ring
	b.use(&"rift")
	var segs := D(lod, 20, 14, 10)
	for s in segs:
		var a0 := TAU * s / segs
		var a1 := TAU * (s + 1) / segs
		b.tri(Vector3(0, 0.03, 0), Vector3(cos(a1), 0, sin(a1)) * 1.3 + Vector3(0, 0.03, 0), Vector3(cos(a0), 0, sin(a0)) * 1.3 + Vector3(0, 0.03, 0), Color(0.45, 0.25, 0.75), Color(0, 0, 0), Color(0, 0, 0))
	b.use(&"solid")
	if lod == 0:
		b.light(Vector3(0, 0.5, 0), pal.light_color, pal.light_energy * 0.8, 5.0, 1)


## Halo of floating shards (anchor float).
static func shard_halo(b: ULMeshBuilder, pal: ULPalette, lod: int, v: int, _o: Dictionary) -> void:
	b.use(&"glass")
	var n := D(lod, 16, 10, 6) + v * 4
	for i in n:
		var a := TAU * i / n + b.rng.randf_range(-0.15, 0.15)
		var r := b.rng.randf_range(0.8, 1.5)
		var p := Vector3(cos(a) * r, 1.0 + b.rng.randf_range(-0.4, 0.9), sin(a) * r)
		var dir := Vector3(b.rng.randf_range(-1, 1), b.rng.randf_range(-1, 1), b.rng.randf_range(-1, 1)).normalized()
		b.glow = 0.9 if i % 4 == 0 else 0.2
		var c := pal.accent2 if i % 3 == 0 else pal.rock_light
		b.prism(p, dir, 0.06, b.rng.randf_range(0.25, 0.55), 4, c, pal.glow, 0.5)
	b.glow = 0.0
	b.use(&"solid")


## Writhing tendrils rising from the floor, bone-white tips.
static func tendrils(b: ULMeshBuilder, pal: ULPalette, lod: int, v: int, _o: Dictionary) -> void:
	b.use(&"foliage")
	var n := D(lod, 6, 4, 3) + v
	for i in n:
		var a := b.rng.randf() * TAU
		var base := Vector3(cos(a), 0, sin(a)) * b.rng.randf_range(0.0, 0.6)
		var h := b.rng.randf_range(1.0, 2.2)
		var pts := PackedVector3Array()
		var k := D(lod, 8, 6, 4)
		var ph := b.rng.randf() * TAU
		for j in k + 1:
			var t := float(j) / k
			pts.append(base + Vector3(sin(t * 5.0 + ph) * 0.25 * t, t * h, cos(t * 4.0 + ph) * 0.25 * t))
		var cols := [pal.rock_dark, pal.rock, pal.accent2]
		b.glow = 0.1
		b.tube(pts, [0.09, 0.07, 0.05, 0.03, 0.015], cols, D(lod, 6, 5, 4), false, true)
		b.glow = 0.9
		b.blob(pts[k], Vector3.ONE * 0.04, 5, 3, 0.0, 1.0, pal.glow, pal.glow2)
	b.glow = 0.0
	b.use(&"solid")


## Eye flower: dark petals around a glowing iris (purely decorative, does not move).
static func eye_flower(b: ULMeshBuilder, pal: ULPalette, lod: int, v: int, _o: Dictionary) -> void:
	b.use(&"foliage")
	var h := 0.6 + v * 0.2
	b.tube(PackedVector3Array([Vector3.ZERO, Vector3(0.05, h * 0.5, 0), Vector3(0, h, 0.05)]), [0.03, 0.025, 0.02], [pal.rock_dark, pal.plant], 4, false, false)
	var head := Vector3(0, h, 0.05)
	var nrm := Vector3(0, 0.5, 1).normalized()
	var rt := Vector3.RIGHT
	var up := nrm.cross(rt).normalized() * -1.0
	var petals := D(lod, 7, 5, 4)
	for i in petals:
		var a := TAU * i / petals
		var d := rt * cos(a) + up * sin(a)
		var side := rt * cos(a + PI * 0.5) + up * sin(a + PI * 0.5)
		b.flat(PackedVector3Array([head, head + d * 0.15 + side * 0.06 - nrm * 0.02, head + d * 0.24 - nrm * 0.05, head + d * 0.15 - side * 0.06 - nrm * 0.02]), pal.plant.darkened(0.1), pal.accent.darkened(0.3))
	b.use(&"solid")
	b.blob(head + nrm * 0.02, Vector3(0.07, 0.07, 0.04), 8, 5, 0.0, 1.0, pal.accent2, pal.accent2, Basis.looking_at(-nrm, Vector3.UP))
	b.glow = 1.0
	b.blob(head + nrm * 0.055, Vector3(0.035, 0.035, 0.015), 7, 4, 0.0, 1.0, pal.glow, pal.glow, Basis.looking_at(-nrm, Vector3.UP))
	b.glow = 0.0
	b.blob(head + nrm * 0.068, Vector3(0.012, 0.018, 0.006), 5, 3, 0.0, 1.0, Color(0.02, 0.0, 0.04), Color(0.02, 0.0, 0.04), Basis.looking_at(-nrm, Vector3.UP))


## Arch made of giant ribs / bones (bone white) over the path.
static func bone_arch(b: ULMeshBuilder, pal: ULPalette, lod: int, v: int, _o: Dictionary) -> void:
	var w := 2.2 + v * 0.5
	var h := 4.2 + v * 0.4
	var ribs := 2 + v
	var bone := pal.accent2.darkened(0.08)
	for r in ribs:
		var z := (r - (ribs - 1) * 0.5) * 0.9
		for sgn: float in [-1.0, 1.0]:
			var pts := PackedVector3Array()
			var k := D(lod, 8, 6, 4)
			for i in k + 1:
				var t := float(i) / k
				var a := PI * 0.5 * t
				pts.append(Vector3(sgn * (w * cos(a) * (1.0 - 0.1 * t) + 0.1), h * sin(a) * 0.95, z + sin(t * PI) * 0.15))
			b.tube(pts, [0.22, 0.16, 0.12, 0.1, 0.09], [bone.darkened(0.15), bone], D(lod, 7, 5, 4), true, false)
		b.blob(Vector3(0, h * 0.95, z), Vector3(0.22, 0.18, 0.2), 8, 5, 0.05, 2.0, bone, bone.lightened(0.05))
	if lod < 2:
		b.glow = 0.95
		b.torus(Vector3(0, h * 0.75, 0), 0.32, 0.03, 16, 3, pal.glow, Basis(Vector3.RIGHT, PI * 0.5))
		b.glow = 0.0
		b.use(&"solid")
		b.blob(Vector3(0, 0.0, 0), Vector3(w + 0.4, 0.12, ribs * 0.6), 10, 3, 0.2, 1.4, pal.rock_dark, pal.floor_alt, Basis.IDENTITY, 0.0)


## Black crystal spire with violet core glow and white tips.
static func abyss_crystal(b: ULMeshBuilder, pal: ULPalette, lod: int, v: int, o: Dictionary) -> void:
	var h := 1.6 + v * 0.6
	b.use(&"glass")
	var n := D(lod, 5, 4, 2) + v
	for i in n:
		var a := b.rng.randf() * TAU
		var tilt := 0.0 if i == 0 else b.rng.randf_range(0.25, 0.7)
		var dir := Vector3(cos(a) * tilt, 1, sin(a) * tilt).normalized()
		var l := h * (1.0 if i == 0 else b.rng.randf_range(0.3, 0.65))
		b.glow = 0.5 if i == 0 else 0.3
		b.prism(Vector3(cos(a), 0, sin(a)) * (0.0 if i == 0 else 0.25) - dir * 0.05, dir, l * 0.14, l, 5 if lod < 2 else 4, pal.rock_dark.lerp(pal.accent, 0.25), pal.accent2, 0.3, 0.2)
	b.glow = 0.0
	ULGenCrystals._base(b, pal, lod, h * 0.4)
	if lod == 0:
		b.light(Vector3(0, h * 0.6, 0), pal.glow, pal.light_energy * 0.8, 4.0, 1)


## Pool of void: black reflective surface with a violet swirl and a bone-white rim.
static func void_pool(b: ULMeshBuilder, pal: ULPalette, lod: int, v: int, _o: Dictionary) -> void:
	var r := 1.8 + v * 1.2
	ULGenLiquids.basin(b, pal, lod, r, 0.6, &"water", pal.water, pal.water_deep, pal.accent2.darkened(0.35), pal.rock_dark, 0.0, 0.12)
	b.use(&"rift")
	var segs := D(lod, 24, 16, 10)
	for s in segs:
		var a0 := TAU * s / segs
		var a1 := TAU * (s + 1) / segs
		b.tri(Vector3(0, 0.075, 0), Vector3(cos(a1), 0, sin(a1)) * r * 0.75 + Vector3(0, 0.075, 0), Vector3(cos(a0), 0, sin(a0)) * r * 0.75 + Vector3(0, 0.075, 0), Color(0.5, 0.25, 0.85), Color(0.03, 0.0, 0.08), Color(0.03, 0.0, 0.08))
	b.use(&"solid")
	if lod == 0:
		b.light(Vector3(0, 0.5, 0), pal.glow, pal.light_energy * 0.7, r * 2.0, 1)
		b.emitter(&"mote", Vector3(0, 0.4, 0), Vector3(r * 0.5, 0.3, r * 0.5))


## Lepus Inanis sigil inlaid in the floor: a circle, a crescent and two long ears (original mark).
static func sigil(b: ULMeshBuilder, pal: ULPalette, lod: int, v: int, _o: Dictionary) -> void:
	var R := 1.6 + v * 0.6
	b.use(&"solid")
	b.disc(Vector3(0, 0.03, 0), R * 1.15, D(lod, 32, 20, 12), pal.floor_col.darkened(0.2), pal.floor_col)
	b.glow = 1.0
	var seg := D(lod, 40, 24, 16)
	b.torus(Vector3(0, 0.04, 0), R, 0.04, seg, 3, pal.accent2, Basis.IDENTITY.scaled(Vector3(1, 0.4, 1)))
	b.torus(Vector3(0, 0.04, 0), R * 0.86, 0.025, seg, 3, pal.glow, Basis.IDENTITY.scaled(Vector3(1, 0.4, 1)))
	# crescent: two offset arcs of quads
	var cn := D(lod, 18, 12, 8)
	for i in cn:
		var t0 := float(i) / cn
		var t1 := float(i + 1) / cn
		var a0 := lerpf(PI * 0.15, PI * 0.85, t0) + PI
		var a1 := lerpf(PI * 0.15, PI * 0.85, t1) + PI
		var w0 := sin(t0 * PI) * 0.18 + 0.01
		var w1 := sin(t1 * PI) * 0.18 + 0.01
		var r0 := R * 0.55
		b.quad(Vector3(cos(a0) * r0, 0.045, sin(a0) * r0), Vector3(cos(a1) * r0, 0.045, sin(a1) * r0), Vector3(cos(a1) * (r0 - w1), 0.045, sin(a1) * (r0 - w1)), Vector3(cos(a0) * (r0 - w0), 0.045, sin(a0) * (r0 - w0)), pal.glow)
	# ears: two long leaf shapes rising toward +Z
	for sgn: float in [-1.0, 1.0]:
		var base := Vector3(sgn * R * 0.12, 0.045, -R * 0.05)
		var tip := Vector3(sgn * R * 0.32, 0.045, R * 0.7)
		var mid := (base + tip) * 0.5
		var sd := Vector3(R * 0.09, 0, 0)
		b.quad(base, mid + sd, tip, mid - sd, pal.accent2)
		b.quad(base, mid - sd, tip, mid + sd, pal.accent2)
	b.glow = 0.0
	if lod < 2:
		for i in 8:
			var a := TAU * i / 8.0
			ULGenRuins.runes(b, pal, Vector3(cos(a), 0.0, sin(a)) * R * 1.0 + Vector3(0, 0.05, 0), Vector3(-sin(a), 0, cos(a)), Vector3(cos(a), 0, sin(a)), 1, 0.1, pal.glow)
	if lod == 0:
		b.light(Vector3(0, 0.6, 0), pal.glow, pal.light_energy * 0.6, R * 2.0, 0)


# ------------------------------------------------------------------ artifacts (small pickups)

static func _pedestal(b: ULMeshBuilder, pal: ULPalette, lod: int) -> void:
	b.use(&"solid")
	b.cylinder(Vector3.ZERO, Vector3(0, 0.08, 0), 0.24, 0.22, D(lod, 8, 6, 5), pal.rock_dark, pal.rock)
	b.cylinder(Vector3(0, 0.08, 0), Vector3(0, 0.42, 0), 0.1, 0.08, D(lod, 8, 6, 5), pal.rock, pal.rock_light)
	b.cylinder(Vector3(0, 0.42, 0), Vector3(0, 0.48, 0), 0.16, 0.18, D(lod, 8, 6, 5), pal.rock_light, pal.rock_light)


static func relic_orb(b: ULMeshBuilder, pal: ULPalette, lod: int, v: int, _o: Dictionary) -> void:
	_pedestal(b, pal, lod)
	var c := [pal.glow, pal.glow2, pal.accent][v % 3] as Color
	b.use(&"glass")
	b.glow = 0.85
	b.blob(Vector3(0, 0.66, 0), Vector3.ONE * 0.15, D(lod, 12, 9, 6), D(lod, 8, 6, 4), 0.0, 1.0, c, c.lightened(0.5))
	b.glow = 0.0
	b.use(&"solid")
	b.torus(Vector3(0, 0.66, 0), 0.21, 0.012, D(lod, 16, 12, 8), 3, pal.metal, Basis(Vector3.RIGHT, 0.6))
	if lod == 0:
		b.light(Vector3(0, 0.7, 0), c, pal.light_energy * 0.5, 2.5, 0)


static func rune_tablet(b: ULMeshBuilder, pal: ULPalette, lod: int, v: int, _o: Dictionary) -> void:
	var basis := Basis(Vector3.RIGHT, -0.25)
	b.box(Vector3(0, 0.34, 0), Vector3(0.5, 0.66, 0.08), ULGenRuins.stone(pal, 0.05), basis)
	ULGenRuins.runes(b, pal, Vector3(0, 0.5, 0.06) + basis * Vector3(0, -0.02, 0), basis * Vector3.RIGHT, basis * Vector3.UP, 2, 0.12, pal.glow2 if v == 1 else pal.glow)
	ULGenRuins.runes(b, pal, Vector3(0, 0.25, 0.0) + basis * Vector3(0, 0, 0.045), basis * Vector3.RIGHT, basis * Vector3.UP, 3, 0.08, pal.glow2 if v == 1 else pal.glow)
	b.box(Vector3(0, 0.03, 0.05), Vector3(0.6, 0.06, 0.3), pal.rock_dark)


static func relic_lantern(b: ULMeshBuilder, pal: ULPalette, lod: int, v: int, _o: Dictionary) -> void:
	var m := pal.metal
	b.cylinder(Vector3.ZERO, Vector3(0, 0.06, 0), 0.14, 0.12, D(lod, 8, 6, 5), m.darkened(0.2), m)
	b.use(&"glass")
	b.glow = 0.95
	var c := pal.glow if v == 0 else pal.glow2
	b.spike(Vector3(0, 0.06, 0), Vector3(0, 0.42, 0), 0.1, D(lod, 8, 6, 5), 3, [c, c.lightened(0.4)], 0.0, 0.0, func(t: float) -> float: return 0.7 + 0.5 * sin(t * PI))
	b.glow = 0.0
	b.use(&"solid")
	b.spike(Vector3(0, 0.42, 0), Vector3(0, 0.55, 0), 0.12, D(lod, 8, 6, 5), 1, [m])
	b.torus(Vector3(0, 0.6, 0), 0.05, 0.01, 8, 3, m, Basis(Vector3.RIGHT, PI * 0.5))
	if lod == 0:
		b.light(Vector3(0, 0.25, 0), c, pal.light_energy * 0.6, 3.0, 1)


static func crystal_key(b: ULMeshBuilder, pal: ULPalette, lod: int, v: int, _o: Dictionary) -> void:
	# lying on a small stone slab, tilted toward the camera
	b.box(Vector3(0, 0.04, 0), Vector3(0.5, 0.08, 0.3), pal.rock_dark, Basis.IDENTITY, pal.rock)
	var m := pal.metal.lerp(Color(0.95, 0.8, 0.4), 0.5 if v == 0 else 0.0)
	b.torus(Vector3(-0.15, 0.12, 0), 0.06, 0.015, D(lod, 12, 8, 6), 3, m, Basis(Vector3.RIGHT, PI * 0.5 + 0.3))
	b.cylinder(Vector3(-0.09, 0.12, 0), Vector3(0.18, 0.12, 0), 0.012, 0.012, 5, m, m)
	b.box(Vector3(0.15, 0.1, 0), Vector3(0.03, 0.05, 0.015), m)
	b.box(Vector3(0.09, 0.1, 0), Vector3(0.025, 0.04, 0.015), m)
	b.use(&"glass")
	b.glow = 0.9
	b.prism(Vector3(-0.15, 0.12, 0) + Vector3(0, 0, -0.02), Vector3(0, 0.3, 1), 0.03, 0.08, 4, pal.accent, pal.glow)
	b.glow = 0.0
	b.use(&"solid")


static func compass(b: ULMeshBuilder, pal: ULPalette, lod: int, v: int, _o: Dictionary) -> void:
	var m := pal.metal.lerp(Color(0.85, 0.7, 0.4), 0.4)
	b.cylinder(Vector3.ZERO, Vector3(0, 0.06, 0), 0.2, 0.2, D(lod, 16, 12, 8), m.darkened(0.25), m)
	b.disc(Vector3(0, 0.061, 0), 0.17, D(lod, 16, 12, 8), Color(0.06, 0.04, 0.1), pal.rock)
	b.glow = 1.0
	var a := 0.6 + v * 1.7
	var d := Vector3(cos(a), 0, sin(a))
	var s := Vector3(-d.z, 0, d.x)
	b.flat(PackedVector3Array([Vector3(0, 0.065, 0) + d * 0.15, Vector3(0, 0.065, 0) + s * 0.025, Vector3(0, 0.065, 0) - d * 0.05, Vector3(0, 0.065, 0) - s * 0.025]), pal.glow)
	b.torus(Vector3(0, 0.065, 0), 0.12, 0.006, D(lod, 16, 12, 8), 3, pal.glow2.darkened(0.3), Basis.IDENTITY.scaled(Vector3(1, 0.3, 1)))
	b.glow = 0.0
