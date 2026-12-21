class_name CLQuadruped
extends RefCounted
## Four-legged wildlife: rabbit, fox, deer, wolf, boar. One parametric rig + mesh + gait library,
## specialised by the SPECIES table. Model space: facing +Z, feet on y = 0, left = +X.
##
## Bones: root, hips, chest, neck, head, eye_l/r, ear_l/r, tail1, tail2,
##        {fl, fr, bl, br}_{upper, lower, foot}

const LEGS := ["fl", "fr", "bl", "br"]

## L body length, hb / cb body-axis height at hips / chest, br body radii (width, height),
## neck / head offsets, hr head radii, snout [length, radius], ear [length, width, style],
## lr leg radius [front, hind], tail [style, length, radius, direction], gait, speeds (m/s),
## cycle lengths (s), palettes [base, belly, dark] (+ "glow" = glowing eyes).
const SPECIES := {
	&"rabbit": {
		"L": 0.22, "hb": 0.15, "cb": 0.12, "br": Vector2(0.075, 0.08), "neck": Vector3(0, 0.05, 0.05), "head": Vector3(0, 0.03, 0.03),
		"hr": Vector3(0.06, 0.06, 0.068), "snout": [0.025, 0.036], "ear": [0.15, 0.032, "long"], "lr": [0.016, 0.03],
		"tail": ["puff", 0.03, 0.034, Vector3(0, 0.3, -1)], "gait": "hop", "walk": 0.6, "run": 4.5, "walk_len": 0.7, "run_len": 0.38,
		"palettes": [[Color(0.56, 0.43, 0.31), Color(0.90, 0.84, 0.74), Color(0.33, 0.24, 0.17)], [Color(0.58, 0.56, 0.55), Color(0.88, 0.87, 0.86), Color(0.30, 0.29, 0.30)],
			[Color(0.94, 0.93, 0.91), Color(1.0, 1.0, 0.98), Color(0.80, 0.72, 0.72)], [Color(0.22, 0.20, 0.23), Color(0.80, 0.78, 0.80), Color(0.12, 0.11, 0.13)],
			[Color(0.86, 0.74, 0.56), Color(0.97, 0.92, 0.84), Color(0.55, 0.42, 0.30)], [Color(0.34, 0.28, 0.42), Color(0.76, 0.70, 0.86), Color(0.18, 0.15, 0.24), "glow"]],
	},
	&"fox": {
		"L": 0.40, "hb": 0.31, "cb": 0.33, "br": Vector2(0.095, 0.105), "neck": Vector3(0, 0.09, 0.09), "head": Vector3(0, 0.04, 0.05),
		"hr": Vector3(0.085, 0.076, 0.082), "snout": [0.1, 0.034], "ear": [0.11, 0.06, "pointed"], "lr": [0.022, 0.026],
		"tail": ["bushy", 0.38, 0.068, Vector3(0, -0.45, -1)], "gait": "gallop", "walk": 1.1, "run": 6.0, "walk_len": 0.8, "run_len": 0.45,
		"palettes": [[Color(0.88, 0.44, 0.16), Color(0.97, 0.94, 0.88), Color(0.16, 0.11, 0.09)], [Color(0.94, 0.94, 0.96), Color(1.0, 1.0, 1.0), Color(0.55, 0.56, 0.62)],
			[Color(0.24, 0.24, 0.28), Color(0.86, 0.86, 0.88), Color(0.10, 0.10, 0.12)], [Color(0.78, 0.36, 0.14), Color(0.95, 0.90, 0.82), Color(0.20, 0.13, 0.10)],
			[Color(0.66, 0.50, 0.36), Color(0.94, 0.90, 0.84), Color(0.25, 0.18, 0.14)], [Color(0.26, 0.18, 0.36), Color(0.82, 0.74, 0.94), Color(0.10, 0.08, 0.14), "glow"]],
	},
	&"deer": {
		"L": 0.60, "hb": 0.76, "cb": 0.80, "br": Vector2(0.16, 0.18), "neck": Vector3(0, 0.26, 0.14), "head": Vector3(0, 0.08, 0.04),
		"hr": Vector3(0.085, 0.09, 0.105), "snout": [0.11, 0.048], "ear": [0.14, 0.06, "leaf"], "lr": [0.03, 0.036],
		"tail": ["short", 0.08, 0.03, Vector3(0, 0.4, -1)], "gait": "gallop", "walk": 1.3, "run": 8.0, "walk_len": 1.0, "run_len": 0.6,
		"palettes": [[Color(0.68, 0.47, 0.28), Color(0.94, 0.88, 0.78), Color(0.30, 0.20, 0.14)], [Color(0.50, 0.35, 0.22), Color(0.90, 0.84, 0.74), Color(0.22, 0.15, 0.10)],
			[Color(0.80, 0.66, 0.48), Color(0.97, 0.93, 0.86), Color(0.40, 0.30, 0.22)], [Color(0.62, 0.42, 0.26), Color(0.94, 0.88, 0.78), Color(0.28, 0.18, 0.12)],
			[Color(0.92, 0.90, 0.88), Color(1.0, 1.0, 1.0), Color(0.62, 0.58, 0.56)], [Color(0.30, 0.24, 0.40), Color(0.80, 0.74, 0.92), Color(0.14, 0.11, 0.2), "glow"]],
	},
	&"wolf": {
		"L": 0.56, "hb": 0.56, "cb": 0.61, "br": Vector2(0.14, 0.165), "neck": Vector3(0, 0.12, 0.12), "head": Vector3(0, 0.05, 0.06),
		"hr": Vector3(0.105, 0.095, 0.105), "snout": [0.12, 0.05], "ear": [0.1, 0.06, "pointed"], "lr": [0.036, 0.04],
		"tail": ["bushy", 0.38, 0.06, Vector3(0, -0.6, -1)], "gait": "gallop", "walk": 1.3, "run": 8.0, "walk_len": 0.85, "run_len": 0.5,
		"palettes": [[Color(0.56, 0.57, 0.60), Color(0.90, 0.90, 0.90), Color(0.24, 0.24, 0.27)], [Color(0.55, 0.47, 0.38), Color(0.88, 0.84, 0.78), Color(0.25, 0.21, 0.18)],
			[Color(0.92, 0.92, 0.94), Color(1.0, 1.0, 1.0), Color(0.62, 0.62, 0.68)], [Color(0.17, 0.16, 0.19), Color(0.42, 0.40, 0.46), Color(0.08, 0.08, 0.10), "glow"],
			[Color(0.66, 0.62, 0.58), Color(0.92, 0.90, 0.88), Color(0.30, 0.28, 0.27)], [Color(0.34, 0.33, 0.37), Color(0.70, 0.70, 0.74), Color(0.14, 0.14, 0.16)]],
	},
	&"boar": {
		"L": 0.58, "hb": 0.40, "cb": 0.45, "br": Vector2(0.18, 0.22), "neck": Vector3(0, 0.03, 0.12), "head": Vector3(0, -0.02, 0.08),
		"hr": Vector3(0.12, 0.13, 0.15), "snout": [0.12, 0.07], "ear": [0.09, 0.06, "floppy"], "lr": [0.045, 0.05],
		"tail": ["thin", 0.15, 0.012, Vector3(0, -0.7, -1)], "gait": "trot", "walk": 1.0, "run": 5.0, "walk_len": 0.75, "run_len": 0.45,
		"palettes": [[Color(0.42, 0.31, 0.23), Color(0.55, 0.43, 0.34), Color(0.18, 0.13, 0.10)], [Color(0.30, 0.27, 0.27), Color(0.42, 0.38, 0.37), Color(0.12, 0.11, 0.11)],
			[Color(0.55, 0.36, 0.24), Color(0.66, 0.50, 0.38), Color(0.25, 0.16, 0.11)], [Color(0.20, 0.17, 0.17), Color(0.34, 0.30, 0.30), Color(0.08, 0.07, 0.07)],
			[Color(0.48, 0.38, 0.30), Color(0.62, 0.52, 0.42), Color(0.22, 0.17, 0.13)], [Color(0.22, 0.18, 0.28), Color(0.40, 0.34, 0.50), Color(0.10, 0.08, 0.14), "glow"]],
	},
}
const LOD_SEGS := [[12, 7, 12], [8, 5, 8], [6, 4, 6]]

static var _rigs := {}
static var _libs := {}


static func has_species(s: StringName) -> bool:
	return SPECIES.has(s)


static func rig(species: StringName) -> CLRig:
	if _rigs.has(species):
		return _rigs[species]
	var d: Dictionary = SPECIES[species]
	var r := CLRig.new(species)
	var L: float = d.L
	var br: Vector2 = d.br
	r.add(&"root", &"", Vector3.ZERO)
	r.add(&"hips", &"root", Vector3(0, d.hb, -L * 0.5))
	r.add(&"chest", &"hips", Vector3(0, float(d.cb) - float(d.hb), L))
	r.add(&"neck", &"chest", d.neck)
	r.add(&"head", &"neck", d.head)
	var hr: Vector3 = d.hr
	r.add(&"eye_l", &"head", Vector3(hr.x * 0.62, hr.y * 0.3, hr.z * 0.55))
	r.add(&"eye_r", &"head", Vector3(-hr.x * 0.62, hr.y * 0.3, hr.z * 0.55))
	r.add(&"ear_l", &"head", Vector3(hr.x * 0.55, hr.y * 0.7, -hr.z * 0.2))
	r.add(&"ear_r", &"head", Vector3(-hr.x * 0.55, hr.y * 0.7, -hr.z * 0.2))
	var t: Array = d.tail
	var tdir: Vector3 = (t[3] as Vector3).normalized()
	r.add(&"tail1", &"hips", Vector3(0, br.y * 0.35, -br.y * 0.5))
	r.add(&"tail2", &"tail1", tdir * float(t[1]) * 0.5)
	for leg in LEGS:
		var front: bool = leg[0] == "f"
		var sx := 1.0 if leg[1] == "l" else -1.0
		var parent := &"chest" if front else &"hips"
		var top := (float(d.cb) if front else float(d.hb)) - br.y * 0.35
		var a := top * 0.42
		var b := top * 0.4
		r.add(StringName(leg + "_upper"), parent, Vector3(br.x * 0.6 * sx, -br.y * 0.35, 0.02 if front else -0.02))
		r.add(StringName(leg + "_lower"), StringName(leg + "_upper"), Vector3(0, -a, 0))
		r.add(StringName(leg + "_foot"), StringName(leg + "_lower"), Vector3(0, -b, 0))
	r.meta = {"leg_len": float(d.hb) - br.y * 0.35}
	_rigs[species] = r
	return r


static func palette(species: StringName, variant: int) -> Array:
	var pals: Array = SPECIES[species].palettes
	return pals[variant % pals.size()]


static func build(species: StringName, variant: int, lod: int) -> CLMeshBuilder:
	var d: Dictionary = SPECIES[species]
	var r := rig(species)
	var b := CLMeshBuilder.new(r, hash(["cl_quad", species, variant, lod]))
	var rng := RandomNumberGenerator.new()
	rng.seed = hash(["cl_quad_shape", species, variant])
	var seg: Array = LOD_SEGS[clampi(lod, 0, 2)]
	var ss: int = seg[0]
	var sr: int = seg[1]
	var ts: int = seg[2]
	var pal := palette(species, variant)
	var base: Color = pal[0]
	var belly: Color = pal[1]
	var dark: Color = pal[2]
	var glow_eyes := pal.size() > 3
	var male := variant % 2 == 0
	var L: float = d.L
	var br: Vector2 = d.br
	var hips := r.pos(&"hips")
	var chest := r.pos(&"chest")
	var neck := r.pos(&"neck")
	var head := r.pos(&"head")
	var hr: Vector3 = d.hr

	# ---- body ----------------------------------------------------------------
	var bw := br.x
	var bh := br.y
	var mid := (hips + chest) * 0.5
	var pts := PackedVector3Array([hips + Vector3(0, -bh * 0.05, -bh * 0.8), hips + Vector3(0, 0, -bh * 0.45), hips + Vector3(0, 0, L * 0.05), mid + Vector3(0, -bh * 0.1, 0), chest + Vector3(0, 0, -L * 0.05), chest + Vector3(0, -bh * 0.02, bh * 0.3), chest + Vector3(0, -bh * 0.08, bh * 0.62)])
	var cb := 1.1 if species == &"boar" else 1.0  # boar: heavy shoulders
	var rad := [Vector2(bw * 0.4, bh * 0.4), Vector2(bw * 0.9, bh * 0.86), Vector2(bw * 0.94, bh * 0.92), Vector2(bw * 0.8, bh * 0.84), Vector2(bw * 0.98 * cb, bh * cb), Vector2(bw * 0.9 * cb, bh * 0.94 * cb), Vector2(bw * 0.45, bh * 0.5)]
	if species == &"rabbit":
		rad = [Vector2(bw * 0.55, bh * 0.55), Vector2(bw * 1.0, bh * 0.98), Vector2(bw * 1.05, bh), Vector2(bw, bh * 0.94), Vector2(bw * 0.9, bh * 0.88), Vector2(bw * 0.78, bh * 0.8), Vector2(bw * 0.45, bh * 0.5)]
	var c0 := base.darkened(0.05)
	b.tube(pts, rad, [c0, base, base, base, base, base.lightened(0.03), base], ts, true, true, [[&"hips", &"hips", 0.0], [&"hips", &"hips", 0.0], [&"hips", &"chest", 0.25], [&"hips", &"chest", 0.5], [&"hips", &"chest", 0.8], [&"chest", &"chest", 0.0], [&"chest", &"chest", 0.0]], Vector3.UP)
	# belly / chest patch (lighter), slightly inside so only the underside shows
	b.blend(&"hips", &"chest", 0.6)
	b.ellipsoid((hips + chest) * 0.5 + Vector3(0, -bh * 0.42, L * 0.08), Vector3(bw * 0.62, bh * 0.56, L * 0.42), ss, sr, belly, belly.lerp(base, 0.5))
	if species == &"fox" or species == &"wolf":
		b.bone(&"chest")
		b.ellipsoid(chest + Vector3(0, -bh * 0.15, bh * 0.45), Vector3(bw * 0.7, bh * 0.8, bh * 0.45), ss, sr, belly, belly)
	if species == &"wolf":
		b.blend(&"chest", &"neck", 0.4)
		b.ellipsoid(chest + Vector3(0, bh * 0.25, bh * 0.35), Vector3(bw * 1.15, bh * 1.05, bh * 0.75), ss, sr, base.lightened(0.08), base.lightened(0.12))
	if species == &"boar":
		# bristle ridge along the back
		var n := 11 if lod == 0 else (6 if lod == 1 else 0)
		for i in n:
			var t := float(i) / maxf(n - 1, 1)
			b.blend(&"hips", &"chest", t)
			var p := hips.lerp(chest + Vector3(0, 0, 0.04), t) + Vector3(0, bh * (0.95 + 0.12 * sin(t * PI)), 0)
			b.cone(p - Vector3(0, 0.025, 0), p + Vector3(0, 0.045, -0.025), 0.022, 4, dark, dark.darkened(0.2), false)
	if species == &"deer" and not male and lod == 0:
		# fawn-like spots on hinds
		for i in 6:
			b.blend(&"hips", &"chest", rng.randf_range(0.1, 0.7))
			var p := hips.lerp(chest, rng.randf_range(0.1, 0.7)) + Vector3(rng.randf_range(-1, 1) * bw * 0.7, bh * 0.82, 0)
			b.ellipsoid(p, Vector3(0.02, 0.012, 0.02), 5, 2, belly, belly)

	# ---- neck & head ---------------------------------------------------------
	var nr := bh * (0.5 if species != &"deer" else 0.36)
	b.tube(PackedVector3Array([chest + Vector3(0, bh * 0.2, bh * 0.2), neck, head]), [Vector2(bw * 0.72, nr), Vector2(nr * 0.95, nr * 0.95), Vector2(hr.x * 0.8, hr.y * 0.75)], [base, base, base], ts, false, false, [[&"chest", &"neck", 0.3], [&"neck", &"head", 0.3], [&"head", &"head", 0.0]])
	b.bone(&"head")
	var hc := head + Vector3(0, hr.y * 0.15, 0)
	b.ellipsoid(hc, hr, ss, sr, belly.lerp(base, 0.5), base)
	var sn: Array = d.snout
	var sl: float = sn[0]
	var srad: float = sn[1]
	var muzzle := belly if species in [&"fox", &"wolf", &"rabbit"] else base.lightened(0.08)
	var s0 := hc + Vector3(0, -hr.y * 0.15, hr.z * 0.6)
	var s1 := s0 + Vector3(0, -sl * 0.25, sl)
	if species == &"boar":
		b.tube(PackedVector3Array([s0, s1]), [Vector2(srad * 1.2, srad * 1.05), Vector2(srad, srad * 0.9)], [base, base.lightened(0.05)], ts, false, true)
		b.tube(PackedVector3Array([s1, s1 + Vector3(0, 0, 0.012)]), [Vector2(srad * 0.95, srad * 0.85), Vector2(srad * 0.95, srad * 0.85)], [Color(0.75, 0.55, 0.52)], ts, false, true)
		if lod < 2:
			for sx in [-1.0, 1.0]:
				var tb := s0 + Vector3(srad * 0.9 * sx, -srad * 0.35, sl * 0.55)
				b.cone(tb, tb + Vector3(0.03 * sx, 0.07 if male else 0.035, 0.03), 0.016, 4, Color(0.95, 0.92, 0.84), Color(1, 1, 0.96))
	else:
		b.tube(PackedVector3Array([s0, s1]), [Vector2(srad * 1.15, srad), Vector2(srad * 0.55, srad * 0.5)], [muzzle, muzzle], ts, false, true)
		b.ellipsoid(s1 + Vector3(0, srad * 0.25, 0.004), Vector3(srad * 0.42, srad * 0.32, srad * 0.3), 6, 3, Color(0.10, 0.08, 0.08), Color(0.18, 0.15, 0.15))
	# eyes (blink = eye bone scale)
	for e in [&"eye_l", &"eye_r"]:
		b.bone(e)
		var ep := r.pos(e)
		var er := hr.x * (0.2 if species != &"rabbit" else 0.26)
		if glow_eyes:
			b.glow = 1.0
		b.ellipsoid(ep, Vector3(er * 0.8, er, er * 0.7), 6, 3, Color(0.06, 0.05, 0.07) if not glow_eyes else Color(0.62, 0.40, 1.0), Color(0.1, 0.08, 0.1) if not glow_eyes else Color(0.8, 0.6, 1.0))
		b.glow = 0.0
	# ears
	var ear: Array = d.ear
	var el: float = ear[0]
	var ew: float = ear[1]
	var style: String = ear[2]
	for e in [[&"ear_l", 1.0], [&"ear_r", -1.0]]:
		b.bone(e[0])
		var sx: float = e[1]
		var p0 := r.pos(e[0])
		match style:
			"long":
				var ep := PackedVector3Array([p0, p0 + Vector3(0.015 * sx, el * 0.5, -0.02), p0 + Vector3(0.025 * sx, el, -0.035)])
				b.tube(ep, [Vector2(ew * 0.6, ew * 0.35), Vector2(ew, ew * 0.4), Vector2(ew * 0.25, ew * 0.2)], [base, base, base.darkened(0.15)], maxi(ts - 2, 4), true, true)
				if lod < 2:
					b.flat(PackedVector3Array([p0 + Vector3(0, 0.01, 0.012), p0 + Vector3(0.022 * sx, el * 0.5, 0.0), p0 + Vector3(0.022 * sx, el * 0.85, -0.022), p0 + Vector3(0.008 * sx, el * 0.5, -0.0)]), Color(0.92, 0.66, 0.66), base)
			"floppy":
				var tip := p0 + Vector3(ew * 0.9 * sx, el * 0.2, el * 0.65)
				b.flat(PackedVector3Array([p0 + Vector3(-ew * 0.4 * sx, 0, 0), p0 + Vector3(ew * 0.5 * sx, 0.01, 0), tip]), base.darkened(0.08), base.darkened(0.2))
			_:
				var side := Vector3(ew * 0.5, 0, 0)
				var up := Vector3(0.012 * sx, el, -el * 0.12) if style != "leaf" else Vector3(el * 0.75 * sx, el * 0.45, -el * 0.1)
				var tipc := dark if species == &"fox" else base
				var a0 := p0 - side if style != "leaf" else p0 + Vector3(0, -ew * 0.5, 0)
				var a1 := p0 + side if style != "leaf" else p0 + Vector3(0, ew * 0.5, 0)
				b.flat(PackedVector3Array([a0, a1, p0 + up]), base, base.darkened(0.1))
				if lod < 2:
					var f := Vector3(0, 0, 0.006)
					b.flat(PackedVector3Array([a0 * 0.85 + p0 * 0.15 + f, a1 * 0.85 + p0 * 0.15 + f, p0 + up * 0.8 + f]), belly.lerp(Color(0.9, 0.7, 0.68), 0.4), base)
				if species == &"fox":
					b.flat(PackedVector3Array([p0 + up * 0.7 - side * 0.3, p0 + up * 0.7 + side * 0.3, p0 + up * 1.02]), tipc, tipc)
	# antlers (male deer)
	if species == &"deer" and male:
		b.bone(&"head")
		var tines := 2 + variant % 3
		for sx in [-1.0, 1.0]:
			var a0 := hc + Vector3(hr.x * 0.4 * sx, hr.y * 0.85, -hr.z * 0.1)
			var a1 := a0 + Vector3(0.06 * sx, 0.1, -0.04)
			var a2 := a1 + Vector3(0.04 * sx, 0.1, 0.02)
			var a3 := a2 + Vector3(0.015 * sx, 0.07, 0.05)
			var ac := Color(0.62, 0.50, 0.36)
			b.tube(PackedVector3Array([a0, a1, a2, a3]), [0.018, 0.014, 0.011, 0.005], [ac.darkened(0.2), ac, ac, ac.lightened(0.1)], 4 if lod < 2 else 3, true, true)
			if lod < 2:
				for k in tines:
					var tp: Vector3 = [a1, a2, (a1 + a2) * 0.5, a3][k]
					b.tube(PackedVector3Array([tp, tp + Vector3(0.012 * sx, 0.06, 0.04)]), [0.009, 0.003], [ac.lightened(0.15)], 4, false, true)

	# ---- legs ------------------------------------------------------------------
	var lr: Array = d.lr
	for leg in LEGS:
		var front: bool = leg[0] == "f"
		var u := StringName(leg + "_upper")
		var lo := StringName(leg + "_lower")
		var ft := StringName(leg + "_foot")
		var p0 := r.pos(u)
		var p1 := r.pos(lo)
		var p2 := r.pos(ft)
		var p3 := Vector3(p2.x, 0.0, p2.z)
		var rr: float = lr[0] if front else lr[1]
		var top_r := rr * (1.9 if not front else 1.5)
		if species == &"rabbit" and not front:
			# big folded hind leg: thigh blob + long foot
			b.blend(&"hips", u, 0.6)
			b.ellipsoid(p0 + Vector3(0, -0.01, 0.0), Vector3(rr * 1.4, rr * 2.2, rr * 2.4), ss - 2, sr - 1, base, base)
		var leg_col := dark if species == &"fox" else base
		var cols := [base, base.lerp(leg_col, 0.4), leg_col, leg_col]
		b.tube(PackedVector3Array([p0 + Vector3(0, rr * 1.5, 0), p1, p2, p3 + Vector3(0, rr * 0.6, 0)]), [top_r, rr * 1.05, rr * 0.85, rr * 0.9], cols, maxi(ts - 2, 4), false, false, [[u, u, 0.0], [u, lo, 0.5], [lo, ft, 0.5], [ft, ft, 0.0]])
		b.bone(ft)
		var hooved := species in [&"deer", &"boar"]
		var foot_c := Color(0.16, 0.13, 0.12) if hooved else leg_col.darkened(0.1)
		var flen := rr * (1.6 if not (species == &"rabbit" and not front) else 3.2)
		b.ellipsoid(p3 + Vector3(0, rr * 0.55, rr * 0.5 + (flen * 0.4 if species == &"rabbit" and not front else 0.0)), Vector3(rr * 1.05, rr * 0.75, flen), maxi(ss - 4, 5), 3, foot_c, foot_c.lightened(0.1), Basis.IDENTITY, [], 0.4)

	# ---- tail ----------------------------------------------------------------
	var t: Array = d.tail
	var t1 := r.pos(&"tail1")
	var t2 := r.pos(&"tail2")
	var tdir: Vector3 = (t[3] as Vector3).normalized()
	var tl: float = t[1]
	var trad: float = t[2]
	match String(t[0]):
		"puff":
			b.bone(&"tail1")
			b.ellipsoid(t1 + tdir * 0.01, Vector3(trad, trad, trad), ss - 2, sr - 1, belly, belly)
		"bushy":
			var tip := t1 + tdir * tl
			b.tube(PackedVector3Array([t1, t2, tip]), [trad * 0.5, trad, trad * 0.35], [base, base, base], ts, true, true, [[&"tail1", &"tail1", 0.0], [&"tail1", &"tail2", 0.6], [&"tail2", &"tail2", 0.0]])
			if species == &"fox":
				b.bone(&"tail2")
				b.ellipsoid(tip - tdir * tl * 0.08, Vector3(trad * 0.6, trad * 0.6, trad * 0.9), maxi(ss - 4, 5), 3, Color(0.97, 0.96, 0.94), Color(1, 1, 1), Basis.looking_at(tdir, Vector3.UP))
		"short":
			b.bone(&"tail1")
			b.tube(PackedVector3Array([t1, t1 + tdir * tl]), [trad, trad * 0.6], [base, belly], maxi(ts - 2, 4), true, true)
		"thin":
			b.tube(PackedVector3Array([t1, t2, t1 + tdir * tl]), [trad * 1.5, trad, trad], [base, base, dark], 4, true, true, [[&"tail1", &"tail1", 0.0], [&"tail1", &"tail2", 0.5], [&"tail2", &"tail2", 0.0]])
	return b


## Size multiplier of a variant (applied as node scale, meshes stay shared).
static func variant_scale(species: StringName, variant: int) -> float:
	var rng := RandomNumberGenerator.new()
	rng.seed = hash(["cl_quad_size", species, variant])
	return rng.randf_range(0.88, 1.12)


# =========================================================================== animations

static func library(species: StringName) -> AnimationLibrary:
	if _libs.has(species):
		return _libs[species]
	var r := rig(species)
	var d: Dictionary = SPECIES[species]
	var lib := AnimationLibrary.new()
	lib.add_animation(&"idle", _idle(r, d))
	lib.add_animation(&"walk", _locomotion(r, d, false))
	lib.add_animation(&"run", _locomotion(r, d, true))
	lib.add_animation(&"eat", _eat(r, d))
	lib.add_animation(&"sleep", _sleep(r, d))
	lib.add_animation(&"alert", _alert(r, d))
	_libs[species] = lib
	return lib


static func _base(r: CLRig) -> Dictionary:
	var base := {}
	for bn in r.names:
		base[bn] = func(_p: float) -> Vector3: return Vector3.ZERO
	return base


static func _make(r: CLRig, length: float, loop: bool, keys: int, rot: Dictionary, pos: Dictionary = {}, scl: Dictionary = {}, events: Array = []) -> Animation:
	var base := _base(r)
	base.merge(rot, true)
	var bpos := {&"hips": func(_p: float) -> Vector3: return Vector3.ZERO}
	bpos.merge(pos, true)
	var bscl := {&"eye_l": func(_p: float) -> Vector3: return Vector3.ONE, &"eye_r": func(_p: float) -> Vector3: return Vector3.ONE, &"chest": func(_p: float) -> Vector3: return Vector3.ONE}
	bscl.merge(scl, true)
	return CLAnim.clip(r, length, loop, keys, base, bpos, bscl, events)


static func _blink(p0: float) -> Callable:
	return func(p: float) -> Vector3: return CLAnim.blink(p, p0, 0.03)


static func _idle(r: CLRig, d: Dictionary) -> Animation:
	var rot := {
		&"neck": func(p: float) -> Vector3: return Vector3(3 * CLAnim.wave(p, 1), _c(p, [[0, 0], [0.2, 0], [0.3, 25], [0.5, 25], [0.6, -15], [0.8, -15], [0.9, 0], [1, 0]]), 0),
		&"head": func(p: float) -> Vector3: return Vector3(2 * CLAnim.wave(p, 2), 0, _c(p, [[0, 0], [0.3, 0], [0.38, 10], [0.5, 10], [0.56, 0], [1, 0]])),
		&"ear_l": func(p: float) -> Vector3: return Vector3(0, 0, 18 * CLAnim.bump(p, 0.12, 0.17) + 4 * CLAnim.wave(p, 2)),
		&"ear_r": func(p: float) -> Vector3: return Vector3(0, 0, -18 * CLAnim.bump(p, 0.66, 0.71) - 4 * CLAnim.wave(p, 2, 0.2)),
		&"tail1": func(p: float) -> Vector3: return Vector3(0, 12 * CLAnim.wave(p, 2), 0),
		&"tail2": func(p: float) -> Vector3: return Vector3(0, 10 * CLAnim.wave(p, 2, -0.1), 0),
	}
	var scl := {&"eye_l": _blink(0.42), &"eye_r": _blink(0.42), &"chest": func(p: float) -> Vector3: return Vector3(1.0 + 0.015 * CLAnim.wave(p, 3), 1.0 + 0.01 * CLAnim.wave(p, 3), 1.0)}
	return _make(r, 4.0, true, 40, rot, {}, scl)


## CLAnim.curve on float keys (literal tables may mix ints and floats).
static func _c(p: float, keys: Array) -> float:
	var fk := []
	for k in keys:
		fk.append([float(k[0]), float(k[1])])
	return float(CLAnim.curve(p, fk))


## Gaits: walk = lateral 4-beat; run = gallop / trot / hop by species.
static func _locomotion(r: CLRig, d: Dictionary, fast: bool) -> Animation:
	var gait: String = d.gait
	var length: float = d.run_len if fast else d.walk_len
	var leg_len: float = r.meta.leg_len
	var phases := {"bl": 0.0, "fl": 0.25, "br": 0.5, "fr": 0.75}
	var duty := 0.65
	var amp := 16.0
	var lift := 38.0
	var bob := 0.03 * leg_len
	var flex := 0.0
	var hop := 0.0
	if fast:
		match gait:
			"gallop":
				phases = {"bl": 0.0, "br": 0.1, "fl": 0.5, "fr": 0.6}
				duty = 0.36
				amp = 30.0
				lift = 75.0
				bob = 0.08 * leg_len
				flex = 9.0
			"trot":
				phases = {"bl": 0.0, "fr": 0.0, "br": 0.5, "fl": 0.5}
				duty = 0.45
				amp = 26.0
				lift = 60.0
				bob = 0.05 * leg_len
			"hop":
				pass
	if gait == "hop":
		phases = {"bl": 0.0, "br": 0.02, "fl": 0.32, "fr": 0.36}
		duty = 0.5
		amp = 34.0 if fast else 20.0
		lift = 70.0 if fast else 40.0
		hop = (0.5 if fast else 0.22) * leg_len
		flex = 14.0 if fast else 8.0
		bob = 0.0
	var rot := {}
	for leg in LEGS:
		var ph: float = phases[leg]
		var hind: bool = leg[0] == "b"
		var la := amp * (1.0 if hind else 0.85)
		rot[StringName(leg + "_upper")] = func(p: float) -> Vector3: return Vector3(CLAnim.leg(p + ph, duty, la, lift).x, 0, 0)
		rot[StringName(leg + "_lower")] = func(p: float) -> Vector3: return Vector3(CLAnim.leg(p + ph, duty, la, lift).y * (1.0 if not hind else -0.8), 0, 0)
		rot[StringName(leg + "_foot")] = func(p: float) -> Vector3: return Vector3(-CLAnim.leg(p + ph, duty, la, lift).x * 0.7, 0, 0)
	var bobf := func(p: float) -> float: return bob * absf(sin(TAU * p * (1.0 if fast and gait != "trot" else 2.0)))
	rot[&"hips"] = func(p: float) -> Vector3: return Vector3(flex * CLAnim.wave(p, 1, 0.25), 3 * CLAnim.wave(p, 1), 0)
	rot[&"chest"] = func(p: float) -> Vector3: return Vector3(-flex * 1.6 * CLAnim.wave(p, 1, 0.25), -3 * CLAnim.wave(p, 1), 0)
	var nod := 6.0 if d.L > 0.6 and not fast else 3.0
	rot[&"neck"] = func(p: float) -> Vector3: return Vector3((8.0 if fast else 0.0) + nod * CLAnim.wave(p, 2), 0, 0)
	rot[&"head"] = func(p: float) -> Vector3: return Vector3(-nod * 0.6 * CLAnim.wave(p, 2), 0, 0)
	rot[&"ear_l"] = func(p: float) -> Vector3: return Vector3(-(20.0 if fast else 0.0) + 6 * CLAnim.wave(p, 2, 0.2), 0, 0)
	rot[&"ear_r"] = func(p: float) -> Vector3: return Vector3(-(20.0 if fast else 0.0) + 6 * CLAnim.wave(p, 2, 0.25), 0, 0)
	rot[&"tail1"] = func(p: float) -> Vector3: return Vector3((12.0 if fast else 0.0), 14 * CLAnim.wave(p, 1), 0)
	rot[&"tail2"] = func(p: float) -> Vector3: return Vector3(0, 12 * CLAnim.wave(p, 1, -0.15), 0)
	var pos := {&"hips": func(p: float) -> Vector3: return Vector3(0, bobf.call(p) - bob * 0.5 + hop * CLAnim.bump(p, 0.08, 0.62), 0)}
	return _make(r, length, true, 24 if fast else 28, rot, pos, {}, [[0.0, &"step"], [0.5, &"step"]])


static func _eat(r: CLRig, d: Dictionary) -> Animation:
	var down := 58.0 if d.L > 0.3 else 28.0
	var graze := [[0, 0], [0.08, down], [0.62, down], [0.7, 8], [0.86, 8], [0.94, down * 0.6], [1, 0]]
	var rot := {
		&"neck": func(p: float) -> Vector3: return Vector3(_c(p, graze), _c(p, [[0, 0], [0.7, 0], [0.76, 18], [0.86, 18], [0.92, 0], [1, 0]]), 0),
		&"head": func(p: float) -> Vector3: return Vector3(_c(p, graze) * 0.35 + 4 * CLAnim.wave(p, 14) * CLAnim.ramp(p, 0.1, 0.15) * (1.0 - CLAnim.ramp(p, 0.58, 0.62)), 0, 0),
		&"chest": func(p: float) -> Vector3: return Vector3(_c(p, graze) * 0.08, 0, 0),
		&"fl_upper": func(p: float) -> Vector3: return Vector3(-_c(p, graze) * 0.12, 0, 0),
		&"fr_upper": func(p: float) -> Vector3: return Vector3(-_c(p, graze) * 0.08, 0, 0),
		&"ear_l": func(p: float) -> Vector3: return Vector3(0, 0, 16 * CLAnim.bump(p, 0.3, 0.36)),
		&"ear_r": func(p: float) -> Vector3: return Vector3(0, 0, -16 * CLAnim.bump(p, 0.48, 0.54)),
		&"tail1": func(p: float) -> Vector3: return Vector3(0, 22 * CLAnim.bump(p, 0.2, 0.3) - 22 * CLAnim.bump(p, 0.5, 0.6), 0),
	}
	return _make(r, 5.0, true, 50, rot, {}, {&"eye_l": _blink(0.8), &"eye_r": _blink(0.8)}, [[0.2, &"bite"], [0.45, &"bite"]])


static func _sleep(r: CLRig, d: Dictionary) -> Animation:
	var leg_len: float = r.meta.leg_len
	var rot := {
		&"fl_upper": func(_p: float) -> Vector3: return Vector3(-70, 0, 0),
		&"fr_upper": func(_p: float) -> Vector3: return Vector3(-62, 0, 0),
		&"fl_lower": func(_p: float) -> Vector3: return Vector3(-40, 0, 0),
		&"fr_lower": func(_p: float) -> Vector3: return Vector3(-30, 0, 0),
		&"bl_upper": func(_p: float) -> Vector3: return Vector3(-75, 0, 10),
		&"br_upper": func(_p: float) -> Vector3: return Vector3(-70, 0, -10),
		&"bl_lower": func(_p: float) -> Vector3: return Vector3(140, 0, 0),
		&"br_lower": func(_p: float) -> Vector3: return Vector3(135, 0, 0),
		&"bl_foot": func(_p: float) -> Vector3: return Vector3(-50, 0, 0),
		&"br_foot": func(_p: float) -> Vector3: return Vector3(-50, 0, 0),
		&"neck": func(p: float) -> Vector3: return Vector3(38 + 2 * CLAnim.wave(p, 1), 48, 0),
		&"head": func(_p: float) -> Vector3: return Vector3(14, 12, 10),
		&"ear_l": func(_p: float) -> Vector3: return Vector3(25, 0, 25),
		&"ear_r": func(_p: float) -> Vector3: return Vector3(25, 0, -25),
		&"tail1": func(_p: float) -> Vector3: return Vector3(20, 60, 0),
		&"tail2": func(_p: float) -> Vector3: return Vector3(0, 50, 0),
	}
	var pos := {&"hips": func(_p: float) -> Vector3: return Vector3(0, -leg_len * 0.72, 0)}
	var closed := func(_p: float) -> Vector3: return Vector3(1, 0.1, 1)
	var scl := {&"eye_l": closed, &"eye_r": closed, &"chest": func(p: float) -> Vector3: return Vector3(1.0 + 0.035 * CLAnim.wave(p, 2), 1.0 + 0.025 * CLAnim.wave(p, 2), 1.0)}
	return _make(r, 5.0, true, 30, rot, pos, scl)


static func _alert(r: CLRig, d: Dictionary) -> Animation:
	var rot := {
		&"neck": func(p: float) -> Vector3: return Vector3(-14, 30 * CLAnim.wave(p, 1), 0),
		&"head": func(p: float) -> Vector3: return Vector3(-6, 10 * CLAnim.wave(p, 1, 0.1), 0),
		&"ear_l": func(p: float) -> Vector3: return Vector3(-10, 25 * CLAnim.wave(p, 1), 0),
		&"ear_r": func(p: float) -> Vector3: return Vector3(-10, 25 * CLAnim.wave(p, 1, 0.1), 0),
		&"tail1": func(_p: float) -> Vector3: return Vector3(-20, 0, 0),
		&"chest": func(_p: float) -> Vector3: return Vector3(-4, 0, 0),
	}
	return _make(r, 2.4, true, 24, rot, {}, {&"eye_l": _blink(0.5), &"eye_r": _blink(0.5)})
