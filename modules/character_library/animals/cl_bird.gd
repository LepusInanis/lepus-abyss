class_name CLBird
extends RefCounted
## Small birds: sparrow, robin, crow, gull. Facing +Z, feet on y = 0 when perched.
## Flight altitude is the game's business: "fly" / "glide" only tuck the legs and flap.
##
## Bones: root, body, neck, head, eye_l/r, wing_l, wing_l_tip, wing_r, wing_r_tip, tail, leg_l, leg_r
## Wing geometry is modelled flat (horizontal, pointing backward). Euler (0, 0, -75) folds the left
## wing against the body, (flap, -90, 0) spreads it sideways; the right wing mirrors Y and Z.

## L body length, br body radii, head radius, beak [length, radius], wing [length, chord],
## tail [length, width], legs height; palettes [back, belly, head, wing, beak, accent].
const SPECIES := {
	&"sparrow": {"L": 0.075, "br": Vector3(0.036, 0.034, 0.058), "hr": 0.03, "beak": [0.018, 0.009], "wing": [0.09, 0.05], "tail": [0.05, 0.035], "legs": 0.03,
		"walk": 0.35, "run": 6.0, "walk_len": 0.5, "run_len": 0.16,
		"palettes": [[Color(0.55, 0.40, 0.27), Color(0.86, 0.80, 0.70), Color(0.52, 0.50, 0.50), Color(0.45, 0.32, 0.22), Color(0.35, 0.30, 0.28), Color(0.15, 0.12, 0.11)],
			[Color(0.62, 0.50, 0.36), Color(0.90, 0.86, 0.78), Color(0.60, 0.48, 0.36), Color(0.50, 0.38, 0.26), Color(0.48, 0.40, 0.32), Color(0.30, 0.24, 0.20)],
			[Color(0.40, 0.42, 0.38), Color(0.82, 0.84, 0.76), Color(0.85, 0.72, 0.25), Color(0.35, 0.38, 0.32), Color(0.30, 0.28, 0.26), Color(0.85, 0.72, 0.25)]]},
	&"robin": {"L": 0.08, "br": Vector3(0.04, 0.04, 0.06), "hr": 0.032, "beak": [0.016, 0.007], "wing": [0.09, 0.05], "tail": [0.055, 0.035], "legs": 0.035,
		"walk": 0.4, "run": 6.0, "walk_len": 0.45, "run_len": 0.16,
		"palettes": [[Color(0.46, 0.40, 0.32), Color(0.92, 0.88, 0.82), Color(0.46, 0.40, 0.32), Color(0.40, 0.34, 0.27), Color(0.25, 0.22, 0.2), Color(0.92, 0.45, 0.18)],
			[Color(0.38, 0.36, 0.40), Color(0.90, 0.88, 0.90), Color(0.38, 0.36, 0.40), Color(0.32, 0.30, 0.34), Color(0.22, 0.2, 0.2), Color(0.88, 0.32, 0.22)],
			[Color(0.24, 0.22, 0.30), Color(0.80, 0.76, 0.90), Color(0.24, 0.22, 0.30), Color(0.20, 0.18, 0.26), Color(0.9, 0.85, 0.95), Color(0.62, 0.38, 0.95), "glow"]]},
	&"crow": {"L": 0.16, "br": Vector3(0.07, 0.07, 0.12), "hr": 0.055, "beak": [0.05, 0.018], "wing": [0.2, 0.1], "tail": [0.12, 0.07], "legs": 0.07,
		"walk": 0.7, "run": 9.0, "walk_len": 0.6, "run_len": 0.3,
		"palettes": [[Color(0.10, 0.10, 0.13), Color(0.16, 0.16, 0.20), Color(0.11, 0.11, 0.14), Color(0.14, 0.14, 0.2), Color(0.08, 0.08, 0.09), Color(0.30, 0.30, 0.40)],
			[Color(0.30, 0.30, 0.32), Color(0.62, 0.62, 0.64), Color(0.10, 0.10, 0.12), Color(0.12, 0.12, 0.14), Color(0.08, 0.08, 0.09), Color(0.62, 0.62, 0.64)],
			[Color(0.12, 0.08, 0.18), Color(0.20, 0.14, 0.28), Color(0.12, 0.08, 0.18), Color(0.30, 0.16, 0.46), Color(0.08, 0.06, 0.1), Color(0.62, 0.40, 1.0), "glow"]]},
	&"gull": {"L": 0.18, "br": Vector3(0.075, 0.075, 0.14), "hr": 0.055, "beak": [0.055, 0.014], "wing": [0.32, 0.11], "tail": [0.1, 0.08], "legs": 0.08,
		"walk": 0.8, "run": 10.0, "walk_len": 0.6, "run_len": 0.45,
		"palettes": [[Color(0.95, 0.95, 0.96), Color(1.0, 1.0, 1.0), Color(0.97, 0.97, 0.98), Color(0.68, 0.72, 0.78), Color(0.98, 0.80, 0.25), Color(0.12, 0.12, 0.14)],
			[Color(0.90, 0.90, 0.88), Color(0.98, 0.98, 0.96), Color(0.30, 0.28, 0.30), Color(0.50, 0.52, 0.56), Color(0.85, 0.25, 0.2), Color(0.10, 0.10, 0.12)],
			[Color(0.82, 0.78, 0.72), Color(0.92, 0.90, 0.86), Color(0.85, 0.80, 0.74), Color(0.58, 0.52, 0.46), Color(0.25, 0.22, 0.2), Color(0.30, 0.26, 0.22)]]},
}
const LOD_SEGS := [[10, 6], [7, 4], [5, 3]]

static var _rigs := {}
static var _libs := {}


static func rig(species: StringName) -> CLRig:
	if _rigs.has(species):
		return _rigs[species]
	var d: Dictionary = SPECIES[species]
	var br: Vector3 = d.br
	var lh: float = d.legs
	var r := CLRig.new(species)
	r.add(&"root", &"", Vector3.ZERO)
	r.add(&"body", &"root", Vector3(0, lh + br.y * 0.85, 0))
	r.add(&"neck", &"body", Vector3(0, br.y * 0.55, br.z * 0.6))
	r.add(&"head", &"neck", Vector3(0, float(d.hr) * 0.9, float(d.hr) * 0.2))
	var hr: float = d.hr
	r.add(&"eye_l", &"head", Vector3(hr * 0.68, hr * 0.2, hr * 0.42))
	r.add(&"eye_r", &"head", Vector3(-hr * 0.68, hr * 0.2, hr * 0.42))
	r.add(&"wing_l", &"body", Vector3(br.x * 0.8, br.y * 0.45, br.z * 0.35))
	r.add(&"wing_l_tip", &"wing_l", Vector3(0, 0, -float(d.wing[0]) * 0.5))
	r.add(&"wing_r", &"body", Vector3(-br.x * 0.8, br.y * 0.45, br.z * 0.35))
	r.add(&"wing_r_tip", &"wing_r", Vector3(0, 0, -float(d.wing[0]) * 0.5))
	r.add(&"tail", &"body", Vector3(0, br.y * 0.1, -br.z * 0.85))
	r.add(&"leg_l", &"body", Vector3(br.x * 0.35, -br.y * 0.55, 0))
	r.add(&"leg_r", &"body", Vector3(-br.x * 0.35, -br.y * 0.55, 0))
	r.meta = {"legs": lh}
	_rigs[species] = r
	return r


static func palette(species: StringName, variant: int) -> Array:
	var pals: Array = SPECIES[species].palettes
	return pals[variant % pals.size()]


static func variant_scale(species: StringName, variant: int) -> float:
	var rng := RandomNumberGenerator.new()
	rng.seed = hash(["cl_bird_size", species, variant])
	return rng.randf_range(0.9, 1.1)


static func build(species: StringName, variant: int, lod: int) -> CLMeshBuilder:
	var d: Dictionary = SPECIES[species]
	var r := rig(species)
	var b := CLMeshBuilder.new(r, hash(["cl_bird", species, variant, lod]))
	var seg: Array = LOD_SEGS[clampi(lod, 0, 2)]
	var ss: int = seg[0]
	var sr: int = seg[1]
	var pal := palette(species, variant)
	var back: Color = pal[0]
	var belly: Color = pal[1]
	var headc: Color = pal[2]
	var wingc: Color = pal[3]
	var beakc: Color = pal[4]
	var acc: Color = pal[5]
	var glow := pal.size() > 6
	var br: Vector3 = d.br
	var hr: float = d.hr
	var body := r.pos(&"body")
	var head := r.pos(&"head")
	# body: plump ellipsoid, tilted nose-up a little
	b.bone(&"body")
	var tilt := Basis(Vector3.RIGHT, deg_to_rad(-12))
	b.ellipsoid(body, br, ss, sr, belly, back, tilt)
	if species == &"robin":
		b.ellipsoid(body + Vector3(0, br.y * 0.05, br.z * 0.42), Vector3(br.x * 0.82, br.y * 0.7, br.z * 0.5), ss, sr, acc, acc.lightened(0.1), tilt)
	# head
	b.blend(&"neck", &"head", 0.6)
	b.ellipsoid(r.pos(&"neck") + Vector3(0, 0, -hr * 0.1), Vector3(hr * 0.8, hr * 0.8, hr * 0.8), ss - 2, sr - 1, belly.lerp(back, 0.5), headc)
	b.bone(&"head")
	b.ellipsoid(head, Vector3(hr, hr * 0.95, hr * 1.05), ss, sr, belly.lerp(headc, 0.6), headc)
	if species == &"sparrow" and lod < 2:
		b.ellipsoid(head + Vector3(0, -hr * 0.55, hr * 0.45), Vector3(hr * 0.55, hr * 0.35, hr * 0.4), 6, 3, acc, acc)  # bib
	if species == &"gull" and variant == 0 and lod < 2:
		pass
	# beak
	var bk: Array = d.beak
	var b0 := head + Vector3(0, -hr * 0.1, hr * 0.85)
	b.cone(b0, b0 + Vector3(0, -float(bk[0]) * 0.15, float(bk[0])), bk[1], 5 if lod < 2 else 4, beakc, beakc.lightened(0.15))
	if species == &"gull" and variant == 0:
		b.ellipsoid(b0 + Vector3(0, -float(bk[1]) * 0.4, float(bk[0]) * 0.7), Vector3(bk[1] * 0.6, bk[1] * 0.6, bk[1] * 0.6), 5, 3, Color(0.85, 0.25, 0.2), Color(0.85, 0.25, 0.2))
	# eyes
	for e in [&"eye_l", &"eye_r"]:
		b.bone(e)
		if glow:
			b.glow = 1.0
		var ec := acc if glow else Color(0.05, 0.04, 0.05)
		b.ellipsoid(r.pos(e), Vector3(hr * 0.2, hr * 0.24, hr * 0.2), 6, 3, ec, ec.lightened(0.2))
		b.glow = 0.0
		if lod == 0 and not glow:
			b.ellipsoid(r.pos(e) + Vector3(0, hr * 0.08, hr * 0.12), Vector3(hr * 0.06, hr * 0.06, hr * 0.05), 4, 2, Color(1, 1, 1), Color(1, 1, 1))
	# wings: flat feather blades in the horizontal plane, pointing back from the shoulder
	var wl: float = d.wing[0]
	var wc: float = d.wing[1]
	for side in [[&"wing_l", &"wing_l_tip", 1.0], [&"wing_r", &"wing_r_tip", -1.0]]:
		var sx: float = side[2]
		var s0 := r.pos(side[0])
		var s1 := r.pos(side[1])
		var tipc := acc if species == &"gull" else wingc.darkened(0.15)
		b.bone(side[0])
		b.flat(PackedVector3Array([s0 + Vector3(-0.004 * sx, 0, 0.004), s0 + Vector3(wc * sx, 0, -wc * 0.3), s1 + Vector3(wc * 0.95 * sx, 0, 0), s1]), wingc, belly.lerp(wingc, 0.5))
		b.bone(side[1])
		b.flat(PackedVector3Array([s1, s1 + Vector3(wc * 0.95 * sx, 0, 0), s1 + Vector3(wc * 0.55 * sx, 0, -wl * 0.5), s1 + Vector3(wc * 0.1 * sx, 0, -wl * 0.42)]), tipc, tipc.lightened(0.1))
		if lod == 0:
			b.flat(PackedVector3Array([s0 + Vector3(0, 0.002, 0), s0 + Vector3(wc * 0.55 * sx, 0.002, -wc * 0.1), s0 + Vector3(wc * 0.4 * sx, 0.002, -wl * 0.35)]), wingc.lightened(0.12), wingc)
	# tail fan
	b.bone(&"tail")
	var t0 := r.pos(&"tail")
	var tl: float = d.tail[0]
	var tw: float = d.tail[1]
	b.flat(PackedVector3Array([t0 + Vector3(-tw * 0.25, 0, 0.01), t0 + Vector3(tw * 0.25, 0, 0.01), t0 + Vector3(tw * 0.5, -tl * 0.15, -tl), t0 + Vector3(0, -tl * 0.18, -tl * 1.05), t0 + Vector3(-tw * 0.5, -tl * 0.15, -tl)]), wingc.darkened(0.1), belly.lerp(wingc, 0.6))
	# legs + toes
	var legc := Color(0.55, 0.40, 0.30) if species != &"gull" else Color(0.85, 0.55, 0.40)
	if species == &"crow":
		legc = Color(0.10, 0.10, 0.11)
	var lt := maxf(hr * 0.09, 0.0035)
	for leg in [&"leg_l", &"leg_r"]:
		b.bone(leg)
		var p := r.pos(leg)
		var f := Vector3(p.x, 0.0, p.z)
		b.tube(PackedVector3Array([p + Vector3(0, br.y * 0.2, 0), f + Vector3(0, lt, 0)]), [lt * 1.8, lt], [legc], 4, false, true)
		if lod < 2:
			for k in [-1.0, 0.0, 1.0]:
				b.tube(PackedVector3Array([f + Vector3(0, lt, 0), f + Vector3(k * hr * 0.3, lt * 0.5, hr * 0.5)]), [lt * 0.8, lt * 0.6], [legc], 3, false, true)
			b.tube(PackedVector3Array([f + Vector3(0, lt, 0), f + Vector3(0, lt * 0.5, -hr * 0.35)]), [lt * 0.8, lt * 0.6], [legc], 3, false, true)
	return b


# =========================================================================== animations

static func library(species: StringName) -> AnimationLibrary:
	if _libs.has(species):
		return _libs[species]
	var r := rig(species)
	var d: Dictionary = SPECIES[species]
	var lib := AnimationLibrary.new()
	lib.add_animation(&"idle", _idle(r))
	lib.add_animation(&"walk", _hop(r, d))
	lib.add_animation(&"run", _fly(r, d, false))
	lib.add_animation(&"fly", _fly(r, d, false))
	lib.add_animation(&"glide", _fly(r, d, true))
	lib.add_animation(&"eat", _peck(r))
	lib.add_animation(&"sleep", _sleep(r))
	_libs[species] = lib
	return lib


static func _make(r: CLRig, length: float, loop: bool, keys: int, rot: Dictionary, pos: Dictionary = {}, scl: Dictionary = {}, events: Array = []) -> Animation:
	var base := {}
	for bn in r.names:
		base[bn] = func(_p: float) -> Vector3: return Vector3.ZERO
	base[&"wing_l"] = func(_p: float) -> Vector3: return Vector3(0, 0, -78)
	base[&"wing_r"] = func(_p: float) -> Vector3: return Vector3(0, 0, 78)
	base.merge(rot, true)
	var bpos := {&"body": func(_p: float) -> Vector3: return Vector3.ZERO}
	bpos.merge(pos, true)
	var bscl := {&"eye_l": func(_p: float) -> Vector3: return Vector3.ONE, &"eye_r": func(_p: float) -> Vector3: return Vector3.ONE, &"body": func(_p: float) -> Vector3: return Vector3.ONE}
	bscl.merge(scl, true)
	return CLAnim.clip(r, length, loop, keys, base, bpos, bscl, events)


static func _c(p: float, keys: Array) -> float:
	return CLQuadruped._c(p, keys)


static func _idle(r: CLRig) -> Animation:
	var rot := {
		&"neck": func(p: float) -> Vector3: return Vector3(0, _c(p, [[0, 0], [0.15, 0], [0.2, 35], [0.4, 35], [0.45, -30], [0.7, -30], [0.75, 0], [1, 0]]), 0),
		&"head": func(p: float) -> Vector3: return Vector3(_c(p, [[0, 0], [0.5, 0], [0.53, 12], [0.6, 12], [0.63, 0], [1, 0]]), 0, _c(p, [[0, 0], [0.2, 0], [0.24, 18], [0.36, 18], [0.4, 0], [1, 0]])),
		&"tail": func(p: float) -> Vector3: return Vector3(-25 * CLAnim.bump(p, 0.82, 0.88), 0, 0),
		&"wing_l": func(p: float) -> Vector3: return Vector3(0, 0, -78 + 20 * CLAnim.bump(p, 0.88, 0.94)),
		&"wing_r": func(p: float) -> Vector3: return Vector3(0, 0, 78 - 20 * CLAnim.bump(p, 0.88, 0.94)),
	}
	return _make(r, 3.0, true, 45, rot, {}, {&"eye_l": func(p: float) -> Vector3: return CLAnim.blink(p, 0.66), &"eye_r": func(p: float) -> Vector3: return CLAnim.blink(p, 0.66)})


## Two-footed hop: body bounces, legs kick back, wings flick.
static func _hop(r: CLRig, d: Dictionary) -> Animation:
	var lh: float = r.meta.legs
	var rot := {
		&"body": func(p: float) -> Vector3: return Vector3(-8 * CLAnim.bump(p, 0.0, 0.5), 0, 0),
		&"leg_l": func(p: float) -> Vector3: return Vector3(35 * CLAnim.bump(p, 0.05, 0.45), 0, 0),
		&"leg_r": func(p: float) -> Vector3: return Vector3(35 * CLAnim.bump(p, 0.05, 0.45), 0, 0),
		&"neck": func(p: float) -> Vector3: return Vector3(10 * CLAnim.bump(p, 0.4, 0.8), 0, 0),
		&"tail": func(p: float) -> Vector3: return Vector3(-15 * CLAnim.bump(p, 0.0, 0.5), 0, 0),
		&"wing_l": func(p: float) -> Vector3: return Vector3(0, 0, -78 + 18 * CLAnim.bump(p, 0.05, 0.4)),
		&"wing_r": func(p: float) -> Vector3: return Vector3(0, 0, 78 - 18 * CLAnim.bump(p, 0.05, 0.4)),
	}
	var pos := {&"body": func(p: float) -> Vector3: return Vector3(0, lh * 1.6 * CLAnim.bump(p, 0.02, 0.5), 0)}
	return _make(r, d.walk_len, true, 24, rot, pos, {}, [[0.02, &"step"]])


## Flapping (or gliding) flight pose: legs tucked, wings out.
static func _fly(r: CLRig, d: Dictionary, glide: bool) -> Animation:
	var amp := 8.0 if glide else 50.0
	var rot := {
		&"body": func(p: float) -> Vector3: return Vector3(-4 * CLAnim.wave(p, 1), 0, (6 * CLAnim.wave(p, 1, 0.1) if glide else 0.0)),
		&"wing_l": func(p: float) -> Vector3: return Vector3(5 + amp * CLAnim.wave(p, 1), -88, 0),
		&"wing_r": func(p: float) -> Vector3: return Vector3(5 + amp * CLAnim.wave(p, 1), 88, 0),
		&"wing_l_tip": func(p: float) -> Vector3: return Vector3(amp * 0.5 * CLAnim.wave(p, 1, -0.12), 0, 0),
		&"wing_r_tip": func(p: float) -> Vector3: return Vector3(amp * 0.5 * CLAnim.wave(p, 1, -0.12), 0, 0),
		&"leg_l": func(_p: float) -> Vector3: return Vector3(70, 0, 0),
		&"leg_r": func(_p: float) -> Vector3: return Vector3(70, 0, 0),
		&"neck": func(p: float) -> Vector3: return Vector3(12 - 3 * CLAnim.wave(p, 1), 0, 0),
		&"head": func(_p: float) -> Vector3: return Vector3(-10, 0, 0),
		&"tail": func(p: float) -> Vector3: return Vector3(-5 + 4 * CLAnim.wave(p, 1, 0.2), 0, 0),
	}
	var lh: float = r.meta.legs
	var pos := {&"body": func(p: float) -> Vector3: return Vector3(0, lh * 1.2 - 0.25 * lh * CLAnim.wave(p, 1, 0.25), 0)}
	var length: float = float(d.run_len) * (4.0 if glide else 1.0)
	return _make(r, length, true, 16 if not glide else 24, rot, pos, {}, [] if glide else [[0.0, &"flap"]])


static func _peck(r: CLRig) -> Animation:
	var peck := func(p: float) -> float: return 55.0 * (CLAnim.bump(p, 0.1, 0.22) + CLAnim.bump(p, 0.3, 0.42) + CLAnim.bump(p, 0.62, 0.74))
	var rot := {
		&"body": func(p: float) -> Vector3: return Vector3(peck.call(p) * 0.35, 0, 0),
		&"neck": func(p: float) -> Vector3: return Vector3(peck.call(p) * 0.6, 0, 0),
		&"head": func(p: float) -> Vector3: return Vector3(peck.call(p) * 0.3, 0, 0),
		&"tail": func(p: float) -> Vector3: return Vector3(-peck.call(p) * 0.4, 0, 0),
	}
	return _make(r, 2.0, true, 40, rot, {}, {}, [[0.16, &"bite"], [0.36, &"bite"], [0.68, &"bite"]])


static func _sleep(r: CLRig) -> Animation:
	var lh: float = r.meta.legs
	var rot := {
		&"neck": func(_p: float) -> Vector3: return Vector3(-20, 150, 0),
		&"head": func(_p: float) -> Vector3: return Vector3(30, 0, 20),
		&"leg_l": func(_p: float) -> Vector3: return Vector3(60, 0, 0),
		&"leg_r": func(_p: float) -> Vector3: return Vector3(60, 0, 0),
		&"tail": func(_p: float) -> Vector3: return Vector3(10, 0, 0),
	}
	var closed := func(_p: float) -> Vector3: return Vector3(1, 0.1, 1)
	var puff := func(p: float) -> Vector3: return Vector3.ONE * (1.12 + 0.03 * CLAnim.wave(p, 1))
	return _make(r, 4.0, true, 20, rot, {&"body": func(_p: float) -> Vector3: return Vector3(0, -lh * 0.85, 0)}, {&"eye_l": closed, &"eye_r": closed, &"body": puff})
