class_name CLFish
extends RefCounted
## Fish: perch, trout, carp, catfish, lanternfish (abyss, glowing lure). Facing +Z.
## Origin = body centre (fish float: the game sets the depth). Also used, unskinned, by CLFishSchool.
##
## Bones: root, head, spine1, spine2, tail (a chain bending around Y), fin_l, fin_r

## L length, H height, W width, palettes [back, belly, fin, pattern], pattern style.
const SPECIES := {
	&"perch": {"L": 0.26, "H": 0.085, "W": 0.04, "pattern": "bars", "dorsal": "spiny", "walk": 0.5, "run": 2.2,
		"palettes": [[Color(0.42, 0.52, 0.26), Color(0.92, 0.88, 0.70), Color(0.92, 0.42, 0.20), Color(0.20, 0.24, 0.14)],
			[Color(0.55, 0.56, 0.30), Color(0.95, 0.92, 0.76), Color(0.95, 0.55, 0.25), Color(0.25, 0.28, 0.16)]]},
	&"trout": {"L": 0.36, "H": 0.08, "W": 0.045, "pattern": "spots", "dorsal": "round", "walk": 0.6, "run": 3.0,
		"palettes": [[Color(0.42, 0.48, 0.40), Color(0.90, 0.90, 0.86), Color(0.55, 0.55, 0.48), Color(0.88, 0.48, 0.52)],
			[Color(0.50, 0.44, 0.32), Color(0.94, 0.88, 0.74), Color(0.62, 0.52, 0.38), Color(0.85, 0.35, 0.25)]]},
	&"carp": {"L": 0.42, "H": 0.14, "W": 0.07, "pattern": "scales", "dorsal": "long", "walk": 0.4, "run": 1.8,
		"palettes": [[Color(0.66, 0.52, 0.24), Color(0.95, 0.86, 0.58), Color(0.62, 0.44, 0.26), Color(0.48, 0.36, 0.16)],
			[Color(0.95, 0.45, 0.14), Color(1.0, 0.95, 0.88), Color(0.98, 0.62, 0.30), Color(1.0, 1.0, 1.0)],
			[Color(0.94, 0.94, 0.92), Color(1.0, 1.0, 1.0), Color(0.95, 0.90, 0.86), Color(0.85, 0.20, 0.14)]]},
	&"catfish": {"L": 0.55, "H": 0.11, "W": 0.1, "pattern": "mottle", "dorsal": "small", "walk": 0.3, "run": 1.6,
		"palettes": [[Color(0.30, 0.30, 0.28), Color(0.78, 0.76, 0.68), Color(0.24, 0.24, 0.22), Color(0.18, 0.18, 0.16)],
			[Color(0.42, 0.36, 0.26), Color(0.86, 0.80, 0.66), Color(0.34, 0.28, 0.20), Color(0.26, 0.22, 0.16)]]},
	&"lanternfish": {"L": 0.3, "H": 0.12, "W": 0.06, "pattern": "dots", "dorsal": "spiny", "walk": 0.4, "run": 2.0, "lure": true,
		"palettes": [[Color(0.16, 0.12, 0.24), Color(0.34, 0.26, 0.46), Color(0.24, 0.16, 0.36), Color(0.62, 0.40, 1.0)],
			[Color(0.06, 0.06, 0.08), Color(0.22, 0.22, 0.26), Color(0.12, 0.12, 0.16), Color(0.40, 0.95, 0.85)]]},
}
const LOD_SEGS := [8, 6, 4]

static var _rigs := {}
static var _libs := {}


static func rig(species: StringName) -> CLRig:
	if _rigs.has(species):
		return _rigs[species]
	var L: float = SPECIES[species].L
	var r := CLRig.new(species)
	r.add(&"root", &"", Vector3.ZERO)
	r.add(&"head", &"root", Vector3(0, 0, L * 0.18))
	r.add(&"spine1", &"head", Vector3(0, 0, -L * 0.24))
	r.add(&"spine2", &"spine1", Vector3(0, 0, -L * 0.2))
	r.add(&"tail", &"spine2", Vector3(0, 0, -L * 0.2))
	r.add(&"fin_l", &"head", Vector3(float(SPECIES[species].W) * 0.45, -float(SPECIES[species].H) * 0.2, -L * 0.05))
	r.add(&"fin_r", &"head", Vector3(-float(SPECIES[species].W) * 0.45, -float(SPECIES[species].H) * 0.2, -L * 0.05))
	_rigs[species] = r
	return r


static func palette(species: StringName, variant: int) -> Array:
	var pals: Array = SPECIES[species].palettes
	return pals[variant % pals.size()]


static func variant_scale(species: StringName, variant: int) -> float:
	var rng := RandomNumberGenerator.new()
	rng.seed = hash(["cl_fish_size", species, variant])
	return rng.randf_range(0.8, 1.25)


## Length of a species (m, unscaled) for schools and catch displays.
static func length(species: StringName) -> float:
	return SPECIES[species].L


static func build(species: StringName, variant: int, lod: int) -> CLMeshBuilder:
	var d: Dictionary = SPECIES[species]
	var r := rig(species)
	var b := CLMeshBuilder.new(r, hash(["cl_fish", species, variant, lod]))
	var rng := RandomNumberGenerator.new()
	rng.seed = hash(["cl_fish_pat", species, variant])
	var sides: int = LOD_SEGS[clampi(lod, 0, 2)]
	var pal := palette(species, variant)
	var back: Color = pal[0]
	var belly: Color = pal[1]
	var fin: Color = pal[2]
	var pat: Color = pal[3]
	var L: float = d.L
	var H: float = d.H
	var W: float = d.W
	var cat := species == &"catfish"
	# profile from snout (+Z) to tail root; (z, half width, half height, y offset)
	var prof := [[0.5, 0.15, 0.2, -0.05], [0.42, 0.55, 0.62, 0.0], [0.28, 0.9, 0.92, 0.02], [0.1, 1.0, 1.0, 0.02], [-0.1, 0.85, 0.88, 0.0], [-0.26, 0.55, 0.58, 0.0], [-0.38, 0.25, 0.3, 0.0]]
	if cat:
		prof = [[0.5, 0.6, 0.35, -0.15], [0.42, 0.9, 0.6, -0.08], [0.28, 1.0, 0.85, 0.0], [0.1, 0.9, 1.0, 0.02], [-0.1, 0.7, 0.9, 0.0], [-0.26, 0.45, 0.62, 0.0], [-0.38, 0.22, 0.32, 0.0]]
	var pts := PackedVector3Array()
	var rad := []
	var cols := []
	var binds := []
	for k in prof:
		var z: float = float(k[0]) * L
		pts.append(Vector3(0, float(k[3]) * H, z))
		rad.append(Vector2(W * 0.5 * float(k[1]), H * 0.5 * float(k[2])))
		cols.append(back.lerp(belly, 0.25))
		binds.append(_bind_at(r, z))
	# two passes: the tube gives the silhouette; the belly is a lighter, slightly inset ellipsoid
	b.tube(pts, rad, cols, sides, true, true, binds, Vector3.UP)
	b.blend(&"head", &"spine1", 0.4)
	b.ellipsoid(Vector3(0, -H * 0.16, L * 0.08), Vector3(W * 0.44, H * 0.34, L * 0.3), sides, 4, belly, belly.lerp(back, 0.3))
	b.blend(&"head", &"spine1", 0.3)
	b.ellipsoid(Vector3(0, H * 0.2, L * 0.06), Vector3(W * 0.4, H * 0.3, L * 0.32), sides, 4, back.lerp(belly, 0.2), back)
	# pattern
	match String(d.pattern):
		"bars":
			for i in (5 if lod < 2 else 3):
				var z := L * (0.25 - i * 0.12)
				_bind_v(b, r, z)
				b.ellipsoid(Vector3(0, H * 0.18, z), Vector3(W * 0.5 * _w_at(prof, z / L), H * 0.3, L * 0.03), sides, 3, pat, pat)
		"spots", "dots", "mottle":
			var n := 14 if lod == 0 else (7 if lod == 1 else 0)
			for i in n:
				var z := L * rng.randf_range(-0.3, 0.35)
				var a := rng.randf_range(0.2, 2.9)
				var sx := 1.0 if i % 2 == 0 else -1.0
				var w := W * 0.5 * _w_at(prof, z / L)
				var h := H * 0.5 * _h_at(prof, z / L)
				var p := Vector3(sx * w * sin(a) * 0.98, h * cos(a) * 0.98 + H * 0.02, z)
				_bind_v(b, r, z)
				var s := L * (0.016 if d.pattern != "mottle" else 0.04)
				if d.pattern == "dots":
					b.glow = 1.0
				b.ellipsoid(p, Vector3(s, s, s), 4, 2, pat, pat)
				b.glow = 0.0
		"scales":
			if lod < 2:
				for row in 2:
					for i in 5:
						var z := L * (0.24 - i * 0.11)
						var y := H * (0.12 - row * 0.2)
						_bind_v(b, r, z)
						for sx in [-1.0, 1.0]:
							var w := W * 0.5 * _w_at(prof, z / L)
							b.ellipsoid(Vector3(sx * w * 0.9, y, z), Vector3(W * 0.12, H * 0.09, L * 0.045), 4, 2, pat.lerp(back, 0.5), pat)
	# eyes
	b.bone(&"head")
	for sx in [-1.0, 1.0]:
		var ez := L * (0.36 if not cat else 0.38)
		var ew := W * 0.5 * _w_at(prof, ez / L)
		var er := H * (0.14 if not cat else 0.08)
		b.ellipsoid(Vector3(sx * ew * 0.9, H * 0.12, ez), Vector3(er * 0.6, er, er), 6, 3, Color(0.95, 0.85, 0.45) if species != &"lanternfish" else pat, Color(1, 0.95, 0.7) if species != &"lanternfish" else pat)
		b.ellipsoid(Vector3(sx * (ew * 0.9 + er * 0.35), H * 0.12, ez), Vector3(er * 0.35, er * 0.6, er * 0.6), 5, 3, Color(0.04, 0.04, 0.05), Color(0.04, 0.04, 0.05))
	# mouth
	b.ellipsoid(Vector3(0, -H * 0.08 if not cat else -H * 0.15, L * 0.5), Vector3(W * 0.18 if not cat else W * 0.4, H * 0.06, L * 0.015), 5, 2, back.darkened(0.4), back.darkened(0.4))
	if cat and lod < 2:
		for sx in [-1.0, 1.0]:
			b.tube(PackedVector3Array([Vector3(sx * W * 0.3, -H * 0.1, L * 0.5), Vector3(sx * W * 0.8, -H * 0.18, L * 0.48), Vector3(sx * W * 1.3, -H * 0.3, L * 0.38)]), [0.004, 0.003, 0.0015], [fin.darkened(0.3)], 3, false, true)
	# lure
	if d.get("lure", false):
		b.bone(&"head")
		var l0 := Vector3(0, H * 0.45, L * 0.3)
		var l1 := l0 + Vector3(0, H * 0.7, L * 0.12)
		var l2 := l1 + Vector3(0, -H * 0.1, L * 0.14)
		b.tube(PackedVector3Array([l0, l1, l2]), [0.004, 0.003, 0.002], [fin], 3, false, false)
		b.glow = 1.0
		b.ellipsoid(l2, Vector3.ONE * H * 0.16, 6, 3, pat, pat.lightened(0.3))
		b.glow = 0.0
	# fins (double-sided flats)
	var tz := -L * 0.38
	b.bone(&"tail")
	var spread := H * (0.75 if not cat else 0.5)
	b.flat(PackedVector3Array([Vector3(0, 0.0, tz + L * 0.02), Vector3(0, spread, tz - L * 0.2), Vector3(0, spread * 0.15, tz - L * 0.12), Vector3(0, -spread * 0.15, tz - L * 0.12), Vector3(0, -spread, tz - L * 0.2)]), fin, fin.darkened(0.1))
	var dorsal: String = d.dorsal
	var dz0 := L * 0.18
	var dz1 := L * (-0.12 if dorsal != "long" else -0.3)
	var dh := H * (0.55 if dorsal == "spiny" else (0.35 if dorsal != "small" else 0.2))
	_bind_v(b, r, (dz0 + dz1) * 0.5)
	var top0 := H * 0.42
	b.flat(PackedVector3Array([Vector3(0, top0, dz0), Vector3(0, top0 + dh, dz0 - L * 0.05), Vector3(0, top0 + dh * (0.6 if dorsal == "spiny" else 0.8), (dz0 + dz1) * 0.5), Vector3(0, top0 + dh * 0.3, dz1), Vector3(0, top0 - H * 0.08, dz1)]), fin, fin.darkened(0.1))
	_bind_v(b, r, -L * 0.24)
	b.flat(PackedVector3Array([Vector3(0, -H * 0.4, -L * 0.18), Vector3(0, -H * 0.4 - H * 0.25, -L * 0.28), Vector3(0, -H * 0.3, -L * 0.32)]), fin, fin.darkened(0.1))
	for f in [[&"fin_l", 1.0], [&"fin_r", -1.0]]:
		b.bone(f[0])
		var sx: float = f[1]
		var p0 := r.pos(f[0])
		b.flat(PackedVector3Array([p0, p0 + Vector3(sx * W * 0.7, -H * 0.15, -L * 0.1), p0 + Vector3(sx * W * 0.3, -H * 0.2, -L * 0.14)]), fin, fin.darkened(0.1))
	return b


static func _w_at(prof: Array, zn: float) -> float:
	return _prof_at(prof, zn, 1)


static func _h_at(prof: Array, zn: float) -> float:
	return _prof_at(prof, zn, 2)


static func _prof_at(prof: Array, zn: float, idx: int) -> float:
	for i in prof.size() - 1:
		var z0: float = prof[i][0]
		var z1: float = prof[i + 1][0]
		if zn <= z0 and zn >= z1:
			return lerpf(float(prof[i][idx]), float(prof[i + 1][idx]), (z0 - zn) / maxf(z0 - z1, 1e-4))
	return float(prof[prof.size() - 1][idx]) if zn < 0.0 else float(prof[0][idx])


## Smooth chain binding for a point at body position z: [a, b, w].
static func _bind_at(r: CLRig, z: float) -> Array:
	var chain := [&"head", &"spine1", &"spine2", &"tail"]
	var zs := []
	for c in chain:
		zs.append(r.pos(c).z)
	if z >= zs[1]:
		return [&"head", &"spine1", clampf((zs[0] - z) / (zs[0] - zs[1]) - 0.5, 0.0, 1.0) * 0.8]
	for i in range(1, 3):
		if z >= zs[i + 1]:
			return [chain[i], chain[i + 1], clampf((zs[i] - z) / (zs[i] - zs[i + 1]), 0.0, 1.0)]
	return [&"tail", &"tail", 0.0]


static func _bind_v(b: CLMeshBuilder, r: CLRig, z: float) -> void:
	var bb := _bind_at(r, z)
	b.blend(bb[0], bb[1], bb[2])


# =========================================================================== animations

static func library(species: StringName) -> AnimationLibrary:
	if _libs.has(species):
		return _libs[species]
	var r := rig(species)
	var lib := AnimationLibrary.new()
	lib.add_animation(&"idle", _swim(r, 2.4, 6.0, 0.15))
	lib.add_animation(&"walk", _swim(r, 1.0, 14.0, 0.0))
	lib.add_animation(&"run", _swim(r, 0.4, 24.0, 0.0))
	lib.add_animation(&"eat", _eat(r))
	lib.add_animation(&"flop", _flop(r))
	_libs[species] = lib
	return lib


static func _make(r: CLRig, length: float, loop: bool, keys: int, rot: Dictionary, pos: Dictionary = {}, events: Array = []) -> Animation:
	var base := {}
	for bn in r.names:
		base[bn] = func(_p: float) -> Vector3: return Vector3.ZERO
	base.merge(rot, true)
	var bpos := {&"head": func(_p: float) -> Vector3: return Vector3.ZERO}
	bpos.merge(pos, true)
	return CLAnim.clip(r, length, loop, keys, base, bpos, {}, events)


## Travelling body wave: each bone lags the previous one; amplitude grows to the tail.
static func _swim(r: CLRig, length: float, amp: float, drift: float) -> Animation:
	var rot := {
		&"head": func(p: float) -> Vector3: return Vector3(0, amp * 0.25 * CLAnim.wave(p, 1), 0),
		&"spine1": func(p: float) -> Vector3: return Vector3(0, -amp * 0.5 * CLAnim.wave(p, 1, -0.12), 0),
		&"spine2": func(p: float) -> Vector3: return Vector3(0, -amp * 0.8 * CLAnim.wave(p, 1, -0.24), 0),
		&"tail": func(p: float) -> Vector3: return Vector3(0, -amp * 1.3 * CLAnim.wave(p, 1, -0.36), 0),
		&"fin_l": func(p: float) -> Vector3: return Vector3(0, 0, 20 * CLAnim.wave(p, 2)),
		&"fin_r": func(p: float) -> Vector3: return Vector3(0, 0, -20 * CLAnim.wave(p, 2)),
	}
	var pos := {&"head": func(p: float) -> Vector3: return Vector3(0, drift * 0.04 * CLAnim.wave(p, 1, 0.25), 0)}
	return _make(r, length, true, 24, rot, pos)


static func _eat(r: CLRig) -> Animation:
	var lunge := func(p: float) -> float: return CLAnim.bump(p, 0.2, 0.35) + CLAnim.bump(p, 0.6, 0.75)
	var rot := {
		&"head": func(p: float) -> Vector3: return Vector3(10 * lunge.call(p), 4 * CLAnim.wave(p, 2), 0),
		&"spine1": func(p: float) -> Vector3: return Vector3(-4 * lunge.call(p), -4 * CLAnim.wave(p, 2, -0.1), 0),
		&"tail": func(p: float) -> Vector3: return Vector3(0, -12 * CLAnim.wave(p, 2, -0.3), 0),
		&"fin_l": func(p: float) -> Vector3: return Vector3(0, 0, 30 * CLAnim.wave(p, 4)),
		&"fin_r": func(p: float) -> Vector3: return Vector3(0, 0, -30 * CLAnim.wave(p, 4)),
	}
	var pos := {&"head": func(p: float) -> Vector3: return Vector3(0, 0, 0.04 * lunge.call(p))}
	return _make(r, 2.0, true, 40, rot, pos, [[0.3, &"bite"], [0.7, &"bite"]])


## Caught fish: lying on its side, flipping hard (for the catch display).
static func _flop(r: CLRig) -> Animation:
	var flip := func(p: float) -> float: return CLAnim.wave(p, 3) * (0.6 + 0.4 * CLAnim.wave(p, 1))
	var rot := {
		&"head": func(p: float) -> Vector3: return Vector3(0, 20 * flip.call(p), 90),
		&"spine1": func(p: float) -> Vector3: return Vector3(0, -25 * flip.call(p), 0),
		&"spine2": func(p: float) -> Vector3: return Vector3(0, -30 * flip.call(p), 0),
		&"tail": func(p: float) -> Vector3: return Vector3(0, -35 * flip.call(p), 0),
	}
	var pos := {&"head": func(p: float) -> Vector3: return Vector3(0, 0.03 * absf(flip.call(p)), 0)}
	return _make(r, 1.5, true, 36, rot, pos, [[0.0, &"flop"]])
