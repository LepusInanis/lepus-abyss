class_name VDHeroBuilder
extends RefCounted
## Procedural hero meshes for the three races (TASK-ART-010): smooth skinned lofts and
## ellipsoids (VDSkinMesh) on the race rigs of VDRaces. Faces with eyelids, irises and catch-
## lights; hands with fingers (LOD 0), mittens (LOD 1); hair / fur / scales by colour pattern
## and shape; demo clothing (tunic, belt, trousers, boots or wraps). One surface, the character
## library's shared body material (one draw call per visible LOD).
##
##   var mesh := VDHeroBuilder.build(VDRaces.default_appearance(&"human"), 0)
##
## Triangle budgets (LOD 0 / 1 / 2) are checked by the tests: see BUDGET.

const BUDGET := [12000, 4800, 1800]
const SIDES := [[14, 10, 18, 12, 8], [10, 7, 12, 8, 6], [7, 5, 8, 6, 4]]   ## torso, limb, head segs, head rings, small
const RINGS := [[20, 12, 6, 9, 12], [12, 8, 4, 6, 8], [8, 5, 3, 4, 5]]      ## torso, limb, neck, ear, tail

static var _cache := {}


static func key(app: Dictionary, lod: int) -> String:
	var k := []
	for n in ["race", "build", "face", "eyes", "covering", "hair", "hair_color", "ears", "horns", "crest", "markings", "outfit", "seed"]:
		k.append(str(app.get(n, "")))
	return "%s|%d" % ["/".join(k), lod]


## Cached per appearance and LOD (heroes in a gallery share meshes when identical).
static func build(app: Dictionary, lod: int) -> ArrayMesh:
	var k := key(app, lod)
	if _cache.has(k):
		return _cache[k]
	var b := _Build.new(app, clampi(lod, 0, 2))
	var mesh := b.run()
	if _cache.size() > 48:
		_cache.clear()
	_cache[k] = mesh
	return mesh


static func triangles(mesh: ArrayMesh) -> int:
	var t := 0
	for s in mesh.get_surface_count():
		t += (mesh.surface_get_arrays(s)[Mesh.ARRAY_INDEX] as PackedInt32Array).size() / 3
	return t


static func hx(s: String) -> Color:
	return Color.html(s)


class _Build:
	var app: Dictionary
	var lod: int
	var id: StringName
	var d: Dictionary
	var r: CLRig
	var m: VDSkinMesh
	var tk := 1.0         ## build: limb / torso thickness
	var skin: Color       ## main covering (skin, fur, scales)
	var skin2: Color      ## light covering (belly, muzzle, palms)
	var eye: Color
	var hair: Color
	var tunic: Color
	var pants: Color
	var boots: Color
	var trim: Color
	var S: Array          ## sides for this LOD
	var R: Array          ## rings for this LOD
	var sk: Vector3
	var head_c: Vector3

	func _init(p_app: Dictionary, p_lod: int) -> void:
		app = p_app
		lod = p_lod
		id = StringName(app.get("race", "human"))
		d = VDRaces.get_def(id)
		r = VDRaces.rig(id)
		m = VDSkinMesh.new(r, int(app.get("seed", 1)))
		tk = lerpf(0.88, 1.17, float(app.get("build", 0.5)))
		var o: Dictionary = VDRaces.OPTIONS[id]
		var cv: Array = o.covering[int(app.get("covering", 0)) % (o.covering as Array).size()]
		skin = VDHeroBuilder.hx(cv[1])
		skin2 = VDHeroBuilder.hx(cv[2])
		eye = VDHeroBuilder.hx((o.eyes[int(app.get("eyes", 0)) % (o.eyes as Array).size()] as Array)[1])
		if o.has("hair_color"):
			hair = VDHeroBuilder.hx((o.hair_color[int(app.get("hair_color", 0)) % (o.hair_color as Array).size()] as Array)[1])
		else:
			hair = skin.darkened(0.12)
		var of: Array = VDRaces.OUTFITS[int(app.get("outfit", 0)) % VDRaces.OUTFITS.size()]
		tunic = VDHeroBuilder.hx(of[1])
		pants = VDHeroBuilder.hx(of[2])
		boots = VDHeroBuilder.hx(of[3])
		trim = VDHeroBuilder.hx(of[4])
		S = VDHeroBuilder.SIDES[lod]
		R = VDHeroBuilder.RINGS[lod]
		sk = d.skull
		sk.x *= [1.0, 1.05, 0.95][int(app.get("face", 0)) % 3]
		head_c = r.pos(&"head") + Vector3(0, float(d.skull_up), 0)

	func P(b: StringName) -> Vector3:
		return r.pos(b)

	## Loft resampled to n rings (smooth path, sharper colour bands).
	func lf(points: Array, radii: Array, cols: Variant, sides: int, binds: Array, n: int, cap0 := true, cap1 := true, shape: Variant = null, fwd := Vector3.BACK) -> void:
		var rs := VDSkinMesh.resample(points, radii, binds, n)
		m.loft(rs[0], rs[1], cols, sides, rs[2] if not binds.is_empty() else [], cap0, cap1, shape, fwd)

	func run() -> ArrayMesh:
		_torso()
		_neck_head()
		_face()
		match id:
			&"lepus": _lepus_head()
			&"human": _human_head()
			&"draconid": _draconid_head()
		for side in [1.0, -1.0]:
			_arm(side)
			_hand(side)
			_leg(side)
			_foot(side)
		_tail()
		return m.commit(CLMaterials.body())

	# ------------------------------------------------------------ colour helpers

	static func n3(p: Vector3) -> float:
		var v := sin(p.dot(Vector3(127.1, 311.7, 74.7))) * 43758.5453
		return v - floorf(v)

	func cover(p: Vector3, belly: float) -> Color:
		# fur / scales / skin with a light belly side and a little tone noise
		var c := skin.lerp(skin2, clampf(belly, 0.0, 1.0))
		var mk := int(app.get("markings", 0))
		if id == &"draconid":
			var band := absf(sin(p.y * 38.0 + p.x * 9.0))
			c = c.darkened(0.06 * band)      # scale rows
			if mk == 1:
				c = c.darkened(0.25 * smoothstep(0.55, 0.85, sin(p.y * 11.0 - p.z * 7.0)))
		elif id == &"lepus":
			if mk == 2 and n3((p * 9.0).floor()) > 0.72:
				c = c.darkened(0.28)
		return c.darkened(0.05 * n3(p * 40.0))

	# ------------------------------------------------------------ body

	func _torso() -> void:
		var hy := P(&"hips").y
		var sy := P(&"spine").y
		var cy := P(&"chest").y
		var ny := P(&"neck").y
		var shy := P(&"upper_arm_l").y
		var shx := P(&"upper_arm_l").x
		var w := {&"lepus": 0.92, &"human": 1.0, &"draconid": 1.13}[id] as float
		var ys := [hy - 0.1, hy - 0.02, sy + 0.03, sy + 0.1, cy + 0.03, shy - 0.06, shy - 0.02, ny - 0.006, ny + 0.03]
		var rr := [Vector2(0.15, 0.115), Vector2(0.158, 0.118), Vector2(0.133, 0.098), Vector2(0.142, 0.104),
			Vector2(0.165, 0.115), Vector2(0.178, 0.108), Vector2(shx / w * 0.9, 0.098), Vector2(0.13, 0.078), Vector2(0.064, 0.058)]
		var zs := [-0.012, -0.008, 0.0, 0.006, 0.014, 0.01, -0.012, -0.016, -0.004]
		if id == &"lepus":
			rr[3] = Vector2(0.15, 0.115)      # rounder belly
		if id == &"draconid":
			rr[8] = Vector2(0.075, 0.068)
		var pts := []
		var radii := []
		for i in ys.size():
			pts.append(Vector3(0, ys[i], zs[i]))
			var k := tk if i < 7 else lerpf(1.0, tk, 0.5)
			radii.append((rr[i] as Vector2) * Vector2(w * k if i != 6 else w * lerpf(1.0, tk, 0.4), k))
		var binds := [[&"hips", &"hips", 0.0], [&"hips", &"hips", 0.0], [&"hips", &"spine", 0.5], [&"spine", &"chest", 0.2],
			[&"spine", &"chest", 0.75], [&"chest", &"chest", 0.0], [&"chest", &"chest", 0.0], [&"chest", &"neck", 0.3], [&"chest", &"neck", 0.7]]
		var lepus := id == &"lepus"
		var drac := id == &"draconid"
		var belt_t: float = (sy + 0.03 - float(ys[0])) / (float(ys[8]) - float(ys[0]))
		var collar_t: float = (ny + 0.006 - float(ys[0])) / (float(ys[8]) - float(ys[0]))
		var cols := func(t: float, a: float) -> Color:
			var front := sin(a)
			var p := Vector3(cos(a), t * 3.0, front)
			if t > collar_t + (0.04 if front < 0.0 else -0.02 * maxf(0.0, front)):
				return cover(p, 0.3)                     # neck above the collar
			if absf(t - belt_t) < 0.03:
				return boots.lightened(0.06)             # leather belt
			var c := tunic
			if lepus and t > 0.55 and front > 0.8 - 0.4 * (t - 0.55):
				return cover(p, 1.0)                     # vest opening: chest fur
			if drac and t > 0.55 and front > 0.85:
				return cover(p, 0.9)
			if front > 0.985 and t > belt_t + 0.03 and t < collar_t - 0.06:
				c = trim                                 # placket / lacing
			if absf(t - collar_t) < 0.022:
				c = trim.darkened(0.1)                   # collar hem
			return c.darkened(0.03 + 0.07 * (1.0 - t)).lerp(c.lightened(0.04), maxf(0.0, front) * 0.3)
		var shape := func(t: float, a: float) -> float:
			var front := sin(a)
			var f := 1.0
			if t > 0.45 and t < 0.75 and front > 0.2:
				f += 0.04 * front                        # chest
			if t < 0.2 and front < -0.3:
				f += 0.05 * -front                       # seat
			if absf(t - belt_t) < 0.03:
				f += 0.025                               # belt
			return f
		lf(pts, radii, cols, S[0], binds, R[0], true, false, shape)
		# tunic hem (short skirt over the hips, open below)
		var hem_c := func(t: float, _a: float) -> Color: return tunic.darkened(0.08 + 0.1 * t) if t < 0.85 else trim.darkened(0.15)
		var hp := [Vector3(0, hy + 0.01, -0.01), Vector3(0, hy - 0.08, -0.01), Vector3(0, hy - 0.15, -0.005)]
		var hr := [Vector2(0.168, 0.124) * Vector2(w * tk, tk), Vector2(0.186, 0.136) * Vector2(w * tk, tk), Vector2(0.196, 0.144) * Vector2(w * tk, tk)]
		m.loft(hp, hr, hem_c, S[0], [[&"hips", &"hips", 0.0], [&"hips", &"hips", 0.0], [&"hips", &"hips", 0.0]], false, false, null, Vector3.BACK)
		if lod < 2:
			# belt buckle and pouch strap hint
			m.bone(&"hips")
			m.ellipsoid(Vector3(0, float(ys[2]), 0.1 * tk + 0.004), Vector3(0.018, 0.014, 0.006), 6, 4, Color("9c8a62"))

	func _neck_head() -> void:
		var nb := P(&"neck")
		var hd := P(&"head")
		var rad := {&"lepus": 0.052, &"human": 0.061, &"draconid": 0.07}[id] as float
		var pts := [nb + Vector3(0, -0.01, -0.01), nb.lerp(hd, 0.5) + Vector3(0, 0, 0.002), hd + Vector3(0, 0.045, 0.004)]
		var cols := func(t: float, a: float) -> Color: return cover(Vector3(cos(a), t, sin(a)), maxf(0.0, sin(a)) * 0.6)
		lf(pts, [rad * tk * 1.15, rad * lerpf(1.0, tk, 0.5), rad * 0.95], cols, S[1], [[&"chest", &"neck", 0.6], [&"neck", &"neck", 0.0], [&"neck", &"head", 0.7]], R[2], false, false)
		# skull
		m.bone(&"head")
		var face := int(app.get("face", 0)) % 3
		var shape := func(dd: Vector3) -> float:
			var f := 1.0
			var low := smoothstep(-0.1, -0.85, dd.y)
			if id == &"human":
				var jaw := [0.12, 0.05, 0.17][face] as float
				f -= jaw * low * pow(absf(dd.x), 1.3)    # jaw narrows at the sides, chin stays
				f += 0.05 * low * maxf(0.0, dd.z) * (1.0 if face == 1 else 0.6)
				if dd.z > 0.7:
					f -= 0.04 * (dd.z - 0.7)              # flatter face plane
			else:
				f -= 0.1 * low * absf(dd.x)
			if dd.z < -0.2 and dd.y > -0.2:
				f += 0.04 * -dd.z                         # occiput
			return f
		var hcols := func(dd: Vector3) -> Color:
			var c := cover(head_c + dd * 0.1, maxf(0.0, -dd.y) * 0.5 + (0.5 if dd.z > 0.6 and dd.y < 0.0 else 0.0))
			var mk := int(app.get("markings", 0))
			if id == &"human" and mk == 1 and dd.z > 0.55 and dd.y > -0.35 and dd.y < 0.05 and absf(dd.x) > 0.2:
				if n3((dd * 30.0).floor()) > 0.7:
					c = c.darkened(0.2)                   # freckles
			if id == &"human" and mk == 2 and dd.x > 0.3 and dd.x < 0.5 and dd.z > 0.6 and dd.y > -0.3 and dd.y < 0.25:
				c = c.lerp(Color("d79b8c"), 0.5)          # scar
			if id == &"lepus" and mk == 1 and dd.z > 0.45 and dd.y > -0.05 and dd.y < 0.4:
				c = skin.darkened(0.45)                   # mask
			if id == &"human":
				c = c.lerp(Color("e08a7a"), 0.1 * smoothstep(0.5, 0.9, dd.z) * smoothstep(0.1, 0.5, absf(dd.x)) * smoothstep(0.1, -0.3, dd.y))   # cheeks
			return c
		m.ellipsoid(head_c, sk, S[2], S[3], hcols, Basis.IDENTITY, shape)
		if id == &"human":
			# jaw and chin volume: a fuller lower face that meets the neck
			var jw := [1.0, 1.1, 0.9][face] as float
			var jc := head_c + Vector3(0, -sk.y * 0.6, sk.z * 0.12)
			m.ellipsoid(jc, Vector3(sk.x * 0.7 * jw, sk.y * 0.36, sk.z * 0.6), S[2] - 4, S[3] - 3,
				func(dd: Vector3) -> Color: return cover(jc + dd * 0.05, 0.1))

	func _face() -> void:
		var small: int = S[4]
		for side in [1.0, -1.0]:
			var eb: StringName = &"eye_l" if side > 0 else &"eye_r"
			var e := P(eb)
			var yaw := {&"lepus": 0.62, &"human": 0.12, &"draconid": 0.32}[id] as float
			var bas := Basis(Vector3.UP, yaw * side)
			var er := {&"lepus": 0.021, &"human": 0.0145, &"draconid": 0.017}[id] as float
			m.bone(eb)
			# eyeball (white / dark sclera), iris, pupil, catch-light (a < 1: glossy)
			var white := Color("f1ece6") if id != &"draconid" else Color("e9dcb4")
			if id == &"lepus":
				white = Color("2a221e")                    # hare eyes: dark, large iris
			m.ellipsoid(e, Vector3(er, er * 0.8, er * 0.62), small + 2, small, white, bas)
			var fw := bas * Vector3(0, 0, 1)
			var ir := er * (0.72 if id == &"lepus" else 0.56)
			m.ellipsoid(e + fw * er * 0.5, Vector3(ir, ir * (0.95 if id != &"draconid" else 1.0), er * 0.22), small + 2, small, eye, bas)
			if lod < 2:
				var pw := ir * (0.32 if id != &"draconid" else 0.14)
				m.ellipsoid(e + fw * er * 0.62, Vector3(pw, ir * (0.42 if id != &"draconid" else 0.78), er * 0.18), small, maxi(4, small - 2), Color("121014"), bas)
				var hl := Color(1, 1, 1, 0.45)
				m.ellipsoid(e + fw * er * 0.7 + bas * Vector3(-0.3 * ir * side, 0.35 * ir, 0), Vector3.ONE * er * 0.13, 4, 3, hl, bas)
			# upper eyelid (skin, on the head): stays when the eye bone blinks
			m.bone(&"head")
			var lid_c := cover(e * 3.0, 0.2).darkened(0.08)
			m.ellipsoid(e + Vector3(0, er * 0.42, -er * 0.12) + fw * er * 0.05, Vector3(er * 1.12, er * 0.55, er * 0.72), small + 2, small, lid_c, bas)
			if id == &"human":
				# brows: expressive, hair coloured
				var bp := e + Vector3(0.002 * side, er * 1.25, er * 0.25)
				m.loft([bp + Vector3(-0.011 * side, -0.003, 0.004), bp + Vector3(0.004 * side, 0.002, 0.0), bp + Vector3(0.016 * side, -0.002, -0.006)],
					[Vector2(0.0034, 0.0022), Vector2(0.004, 0.0026), Vector2(0.0025, 0.0018)], [hair, hair, hair], 4, [], true, true, null, Vector3.BACK)
			elif id == &"draconid":
				m.ellipsoid(e + Vector3(0.003 * side, er * 1.05, er * 0.1), Vector3(er * 1.25, er * 0.42, er * 0.8), small, maxi(3, small - 2), skin.darkened(0.2), bas)

	func _human_head() -> void:
		var small: int = S[4]
		var f := head_c + Vector3(0, 0, sk.z)
		m.bone(&"head")
		# nose: bridge -> tip -> under
		var nc := cover(f, 0.35).darkened(0.03)
		m.loft([f + Vector3(0, -0.005, -0.012), f + Vector3(0, -0.03, 0.006), f + Vector3(0, -0.048, 0.016), f + Vector3(0, -0.056, 0.004)],
			[Vector2(0.0055, 0.005), Vector2(0.007, 0.0065), Vector2(0.009, 0.008), Vector2(0.007, 0.004)], [nc, nc, nc, nc.darkened(0.05)], small, [], true, true, null, Vector3.UP)
		for side in [1.0, -1.0]:
			m.ellipsoid(f + Vector3(0.009 * side, -0.05, 0.003), Vector3(0.006, 0.0055, 0.007), small, maxi(3, small - 3), nc.darkened(0.04))
		# mouth: upper lip line and lower lip
		var lip := cover(f, 0.2).lerp(Color("b5655c"), 0.45)
		m.ellipsoid(f + Vector3(0, -0.073, -0.01), Vector3(0.019, 0.0035, 0.008), small + 2, 4, lip.darkened(0.3))
		m.ellipsoid(f + Vector3(0, -0.08, -0.012), Vector3(0.016, 0.0055, 0.009), small + 2, 4, lip)
		# ears
		for side in [1.0, -1.0]:
			var ep := head_c + Vector3(sk.x * 0.97 * side, -0.005, -0.01)
			m.ellipsoid(ep, Vector3(0.011, 0.027, 0.018), small + 2, small, cover(ep, 0.1).darkened(0.05), Basis(Vector3.FORWARD, 0.15 * side))
		_human_hair()
		if int(app.get("markings", 0)) == 3 and lod < 2:
			# abyss tattoo on the left forearm drawn in _arm (colour); here a small brow rune
			m.ellipsoid(head_c + Vector3(sk.x * 0.45, sk.y * 0.45, sk.z * 0.8), Vector3(0.006, 0.006, 0.003), 4, 3, Color(0.61, 0.42, 0.94, 0.55))

	func _human_hair() -> void:
		var style := int(app.get("hair", 0)) % 4
		m.bone(&"head")
		var seed_v := int(app.get("seed", 1))
		var hshape := func(dd: Vector3) -> float:
			var level := lerpf(-0.55, 0.5, clampf((dd.z + 1.0) * 0.5, 0.0, 1.0))
			if style == 1:
				level -= 0.12 * (1.0 - clampf(dd.z + 0.4, 0.0, 1.0))
			var mask := smoothstep(level - 0.08, level + 0.08, dd.y)
			var lumps := 0.025 * sin(dd.x * 17.0 + float(seed_v)) * sin(dd.z * 13.0 + dd.y * 7.0)
			var thick := 1.075 if style != 3 else 1.012
			return lerpf(0.9, thick + lumps * (0.0 if style == 3 else 1.0), mask)
		var hc := func(dd: Vector3) -> Color:
			var c := hair if style != 3 else cover(head_c + dd, 0.0).lerp(hair, 0.35)
			return c.darkened(0.12 * (0.5 + 0.5 * sin(dd.x * 40.0 + dd.z * 25.0))).lightened(0.08 * maxf(0.0, dd.y))
		m.ellipsoid(head_c + Vector3(0, 0.004, -0.004), sk, S[2], S[3], hc, Basis.IDENTITY, hshape)
		if style == 1:
			# long hair falling to the shoulders (two locks and the back)
			var back := head_c + Vector3(0, -0.02, -sk.z * 0.9)
			m.loft([back + Vector3(0, 0.05, 0.02), back + Vector3(0, -0.06, -0.01), back + Vector3(0, -0.16, -0.025), back + Vector3(0, -0.24, -0.01)],
				[Vector2(0.075, 0.035), Vector2(0.085, 0.032), Vector2(0.08, 0.026), Vector2(0.06, 0.016)], [hair, hair.darkened(0.05), hair.darkened(0.1), hair.darkened(0.15)],
				S[1], [[&"head", &"head", 0.0], [&"head", &"neck", 0.5], [&"neck", &"chest", 0.5], [&"chest", &"chest", 0.0]], true, true, null, Vector3.BACK)
		elif style == 2:
			var tie := head_c + Vector3(0, 0.02, -sk.z * 1.02)
			m.ellipsoid(tie, Vector3(0.022, 0.022, 0.02), S[4] + 2, S[4], trim.darkened(0.2))
			m.loft([tie + Vector3(0, 0, -0.01), tie + Vector3(0, -0.06, -0.04), tie + Vector3(0, -0.14, -0.045), tie + Vector3(0, -0.2, -0.03)],
				[0.022, 0.024, 0.018, 0.006], [hair, hair, hair.darkened(0.08), hair.darkened(0.15)], S[4] + 1,
				[[&"head", &"head", 0.0], [&"head", &"neck", 0.4], [&"neck", &"neck", 0.0], [&"neck", &"chest", 0.5]], true, true, null, Vector3.UP)

	func _lepus_head() -> void:
		var small: int = S[4]
		m.bone(&"head")
		var mz := head_c + Vector3(0, -0.035, sk.z * 0.78)
		var muz := func(dd: Vector3) -> Color: return cover(mz + dd * 0.05, 0.85 - 0.3 * maxf(0.0, dd.y))
		m.ellipsoid(mz, Vector3(0.046, 0.037, 0.046) * Vector3(lerpf(1.0, tk, 0.3), 1, 1), S[2] - 2, S[3] - 2, muz)
		# split upper lip, nose pad, whisker pads
		m.ellipsoid(mz + Vector3(0, 0.014, 0.041), Vector3(0.011, 0.008, 0.007), small + 2, small, Color("c98e94"))
		m.ellipsoid(mz + Vector3(0, -0.012, 0.042), Vector3(0.0022, 0.011, 0.003), 4, 3, skin.darkened(0.45))
		for side in [1.0, -1.0]:
			m.ellipsoid(mz + Vector3(0.018 * side, -0.006, 0.03), Vector3(0.017, 0.014, 0.012), small + 2, small, cover(mz, 1.0))
			if lod == 0:
				for k in 3:
					var wp := mz + Vector3(0.026 * side, -0.004 + k * 0.006, 0.03)
					m.card([wp, wp + Vector3(0.05 * side, 0.004 - k * 0.006, -0.01)], [0.0012, 0.0004], Vector3(0, 1, 0.2).normalized(), Color("f4efe6"), Color("d8d0c4"))
			# cheek fluff
			var ck := head_c + Vector3(sk.x * 0.8 * side, -0.045, 0.0)
			m.ellipsoid(ck, Vector3(0.022, 0.026, 0.028), small + 2, small, cover(ck, 0.6), Basis(Vector3.UP, 0.3 * side))
		_lepus_ears()
		var style := int(app.get("hair", 0)) % 4
		if style == 1:
			for k in 3:
				var tp := head_c + Vector3((k - 1) * 0.028, sk.y * 0.8, sk.z * 0.6)
				m.ellipsoid(tp, Vector3(0.022, 0.03, 0.02), small + 1, small, cover(tp, 0.4), Basis(Vector3.RIGHT, 0.5))
		elif style == 2 or style == 3:
			var pts := [head_c + Vector3(0, sk.y * 0.6, -sk.z * 0.5), P(&"neck") + Vector3(0, 0.02, -0.06), P(&"chest") + Vector3(0, 0.12, -0.11)]
			m.loft(pts, [0.03, 0.035, 0.02], [cover(pts[0], 0.6), cover(pts[1], 0.6), cover(pts[2], 0.6)], S[4] + 1,
				[[&"head", &"head", 0.0], [&"neck", &"neck", 0.0], [&"chest", &"chest", 0.0]], true, true, null, Vector3.UP)
			if style == 3:
				m.ellipsoid(pts[2] + Vector3(0, -0.03, -0.01), Vector3(0.018, 0.022, 0.018), small + 1, small, trim.darkened(0.15))

	func _lepus_ears() -> void:
		var variant := int(app.get("ears", 0)) % 4
		var length: float = float(d.ears) * (0.62 if variant == 3 else 1.0)
		var small: int = S[4]
		for side in [1.0, -1.0]:
			var eb: StringName = &"ear_l" if side > 0 else &"ear_r"
			var base := P(eb)
			m.bone(eb)
			var pts := []
			var radii := []
			var n := 5
			for i in n:
				var t := float(i) / (n - 1)
				var p := base + Vector3(0.025 * side * t, length * t, -0.03 * t * t)
				if variant == 1:
					# lop ears: rise a little, then fall to the sides
					var a := smoothstep(0.15, 1.0, t) * 2.3
					p = base + Vector3(side * (0.02 + sin(a) * length * 0.42), length * (0.25 * t + 0.3 * cos(a) - 0.3 + 0.3 * (1.0 - smoothstep(0.0, 0.3, t))), -0.02 - 0.04 * t)
				elif variant == 2 and side < 0 and t > 0.55:
					# one ear folded forward at two thirds
					var k := (t - 0.55) / 0.45
					p = base + Vector3(0.025 * side * 0.55, length * (0.55 + 0.18 * sin(k * 1.4)), -0.016 + 0.17 * k * length)
				pts.append(p)
				var wdt := length * (0.05 + 0.075 * sin(PI * minf(1.0, t * 1.0 + 0.1)))
				radii.append(Vector2(wdt, length * 0.03 * (1.0 - 0.6 * t) + 0.003))
			var ec := func(t: float, a: float) -> Color:
				var inner := sin(a) > 0.35
				var c := cover(base + Vector3(0, t, 0), 0.0)
				if inner:
					c = Color("d9a0a4").lerp(skin2, 0.35 + 0.3 * t)   # inner ear skin
				if t > 0.82 and int(app.get("markings", 0)) != 3:
					c = c.darkened(0.25)                              # darker tips
				return c
			lf(pts, radii, ec, S[1] + 2, [], R[3], false, true, null, Vector3(0, 0, 1))

	func _draconid_head() -> void:
		var small: int = S[4]
		m.bone(&"head")
		var face := int(app.get("face", 0)) % 3
		var sl := [0.13, 0.15, 0.1][face] as float
		var sw := [0.06, 0.048, 0.064][face] as float
		var root := head_c + Vector3(0, -0.035, sk.z * 0.55)
		var sc := func(t: float, a: float) -> Color: return cover(root + Vector3(cos(a), 0, t), 0.7 if sin(a) < -0.3 else 0.0)
		# snout (upper) and jaw (lower)
		m.loft([root, root + Vector3(0, 0.0, sl * 0.55), root + Vector3(0, -0.006, sl)],
			[Vector2(sw, 0.05), Vector2(sw * 0.82, 0.04), Vector2(sw * 0.6, 0.028)], sc, S[1] + 2, [], false, true, null, Vector3.UP)
		m.loft([root + Vector3(0, -0.045, -0.02), root + Vector3(0, -0.05, sl * 0.6), root + Vector3(0, -0.04, sl * 0.9)],
			[Vector2(sw * 0.88, 0.03), Vector2(sw * 0.7, 0.022), Vector2(sw * 0.48, 0.016)], sc, S[1], [], false, true, null, Vector3.UP)
		# mouth line, nostrils, teeth hint
		m.ellipsoid(root + Vector3(0, -0.03, sl * 0.55), Vector3(sw * 0.8, 0.003, sl * 0.42), small + 2, 3, skin.darkened(0.55))
		for side in [1.0, -1.0]:
			m.ellipsoid(root + Vector3(0.016 * side, 0.012, sl * 0.98), Vector3(0.005, 0.004, 0.004), 4, 3, Color("1a1416"))
		_horns()
		_crest()

	func _horns() -> void:
		var v := int(app.get("horns", 0)) % 4
		var hc := Color("d9ccb0")
		var small: int = S[4]
		for side in [1.0, -1.0]:
			var base := head_c + Vector3(sk.x * 0.55 * side, sk.y * 0.62, -sk.z * 0.25)
			var pts := []
			var n := 5 if lod < 2 else 3
			var length := 0.2 if v != 2 else 0.08
			if v == 3 and side < 0:
				length *= 0.45
			for i in n:
				var t := float(i) / (n - 1)
				var p := base
				match v:
					0: p += Vector3(0.05 * side * t, 0.09 * t - 0.04 * t * t, -0.2 * t) * (length / 0.2)
					1: p += Vector3(0.035 * side * t, 0.12 * t, -0.15 * t) * (length / 0.2)
					_: p += Vector3(0.02 * side * t, length * t, -0.04 * t)
				pts.append(p)
			var radii := []
			for i in n:
				radii.append(0.022 * (1.0 - float(i) / (n - 1)) + 0.002)
			var hcol := func(t: float, _a: float) -> Color: return hc.darkened(0.08 + 0.35 * t)
			m.loft(pts, radii, hcol, small + 1, [], true, true, null, Vector3.UP)
			if v == 2 and lod < 2:
				for k in 2:
					var bp := head_c + Vector3(sk.x * (0.2 + 0.3 * k) * side, sk.y * (0.85 - 0.15 * k), -sk.z * (0.55 + 0.1 * k))
					m.loft([bp, bp + Vector3(0.01 * side, 0.05, -0.03)], [0.012, 0.002], [hc.darkened(0.1), hc.darkened(0.4)], small, [], true, true, null, Vector3.UP)

	func _crest() -> void:
		var v := int(app.get("crest", 0)) % 3
		if v == 2 or lod == 2:
			return
		var spikes := 6 if v == 0 else 4
		var a := head_c + Vector3(0, sk.y * 0.85, -sk.z * 0.4)
		var b := P(&"chest") + Vector3(0, 0.16, -0.1)
		for i in spikes:
			var t := float(i) / (spikes - 1)
			var p := a.lerp(b, t) + Vector3(0, 0, -0.02 * sin(t * PI))
			var bn: StringName = &"head" if t < 0.35 else (&"neck" if t < 0.75 else &"chest")
			m.bone(bn)
			var h := (0.05 if v == 0 else 0.07) * (1.0 - 0.5 * t)
			m.loft([p, p + Vector3(0, h * 0.6, -h)], [Vector2(0.004, 0.014 if v == 0 else 0.008), 0.001], [skin.darkened(0.25), skin2.darkened(0.2)], 4, [], true, true, null, Vector3.RIGHT)

	# ------------------------------------------------------------ limbs

	func _arm(side: float) -> void:
		var s := "l" if side > 0 else "r"
		var ua := StringName("upper_arm_" + s)
		var la := StringName("lower_arm_" + s)
		var hb := StringName("hand_" + s)
		var sh := P(ua)
		var el := P(la)
		var wr := P(hb)
		var w := {&"lepus": 0.9, &"human": 1.0, &"draconid": 1.16}[id] as float
		var pts := [sh + Vector3(-0.035 * side, -0.005, -0.004), sh + Vector3(0.004 * side, -0.04, 0), sh.lerp(el, 0.45), el + Vector3(0, 0.01, 0), el.lerp(wr, 0.4), wr + Vector3(0, 0.012, 0)]
		var radii := [0.042, 0.056, 0.049, 0.039, 0.041, 0.031]
		for i in radii.size():
			radii[i] = float(radii[i]) * w * (tk if i < 4 else lerpf(1.0, tk, 0.6))
		var binds := [[&"chest", ua, 0.55], [&"chest", ua, 0.85], [ua, ua, 0.0], [ua, la, 0.5], [la, la, 0.0], [la, hb, 0.35]]
		var tattoo := id == &"human" and int(app.get("markings", 0)) == 3 and side > 0
		var runes := id == &"draconid" and int(app.get("markings", 0)) == 3
		var cols := func(t: float, a: float) -> Color:
			if t < 0.47:
				return tunic.darkened(0.05 + 0.05 * t)                       # sleeve
			if t < 0.53:
				return trim.darkened(0.2)                                   # cuff
			var p := Vector3(cos(a) * side, t, sin(a))
			var c := cover(p * 0.3 + sh, 0.0)
			if id == &"draconid" and t > 0.62 and t < 0.92:
				c = boots.lightened(0.1)                                    # leather bracer
			if (tattoo or runes) and t > 0.62 and t < 0.9 and absf(sin(t * 60.0 + a * 2.0)) < 0.25:
				c = Color(0.6, 0.42, 0.95, 0.6)                             # abyss marks (faint glow)
			return c
		var shape := func(t: float, a: float) -> float:
			var f := 1.0
			if t > 0.15 and t < 0.4:
				f += 0.07 * maxf(0.0, sin(a))                                # biceps
			if t > 0.47 and t < 0.53:
				f += 0.12                                                    # cuff
			if t > 0.55 and t < 0.75:
				f += 0.06 * maxf(0.0, -cos(a) * side)                        # forearm
			return f
		lf(pts, radii, cols, S[1], binds, R[1], true, false, shape)


	func _hand(side: float) -> void:
		var hb := StringName("hand_" + ("l" if side > 0 else "r"))
		var h := P(hb)
		var hs := {&"lepus": 0.85, &"human": 1.0, &"draconid": 1.15}[id] as float
		var palm_c := cover(h, 0.25) if id != &"lepus" else cover(h, 0.6)
		m.bone(hb)
		# palm faces the thigh (inward), back of the hand outward
		var pc := h + Vector3(0, -0.045 * hs, 0.004)
		m.ellipsoid(pc, Vector3(0.016, 0.042, 0.032) * hs, S[1], maxi(4, S[1] - 2), palm_c)
		var claws := id == &"draconid"
		if lod == 0:
			for k in 4:
				var z := (0.021 - k * 0.014) * hs
				var flen := [0.062, 0.07, 0.066, 0.054][k] as float
				if id == &"lepus":
					flen *= 0.7
				flen *= hs
				var b0 := pc + Vector3(-0.002 * side, -0.036 * hs, z)
				var b1 := b0 + Vector3(-0.006 * side, -flen * 0.5, 0.004)
				var b2 := b1 + Vector3(-0.012 * side, -flen * 0.45, 0.006)
				var fr := (0.0082 if k != 3 else 0.0072) * hs * (1.15 if id == &"lepus" else 1.0)
				m.loft([b0, b1, b2], [fr, fr * 0.92, fr * 0.78], [palm_c, palm_c, palm_c.darkened(0.04)], 5, [], false, true, null, Vector3(side, 0, 0))
				if claws:
					m.loft([b2, b2 + Vector3(-0.008 * side, -0.016, 0.003)], [fr * 0.7, 0.0008], [Color("2a2422"), Color("15110f")], 4, [], false, true, null, Vector3(side, 0, 0))
			var t0 := pc + Vector3(-0.012 * side, -0.006, 0.03 * hs)
			m.loft([t0, t0 + Vector3(-0.012 * side, -0.028, 0.014), t0 + Vector3(-0.018 * side, -0.05, 0.016)], [0.01 * hs, 0.009 * hs, 0.0075 * hs],
				[palm_c, palm_c, palm_c], 5, [], false, true, null, Vector3(side, 0, 0))
		else:
			m.ellipsoid(pc + Vector3(-0.004 * side, -0.055 * hs, 0.0), Vector3(0.015, 0.04, 0.03) * hs, S[1], maxi(3, S[1] - 3), palm_c, Basis(Vector3.BACK, 0.2 * side))
			if lod == 1:
				m.ellipsoid(pc + Vector3(-0.012 * side, -0.022, 0.032 * hs), Vector3(0.01, 0.024, 0.01) * hs, 5, 4, palm_c)

	func _leg(side: float) -> void:
		var s := "l" if side > 0 else "r"
		var ul := StringName("upper_leg_" + s)
		var ll := StringName("lower_leg_" + s)
		var fb := StringName("foot_" + s)
		var hp := P(ul)
		var kn := P(ll)
		var an := P(fb)
		var w := {&"lepus": 1.05, &"human": 1.0, &"draconid": 1.14}[id] as float
		var pts := [hp + Vector3(-0.02 * side, 0.04, -0.005), hp.lerp(kn, 0.4), kn + Vector3(0, 0.01, 0.006), kn.lerp(an, 0.35) + Vector3(0, 0, -0.012), an + Vector3(0, 0.03, 0)]
		var radii := [0.082, 0.072, 0.052, 0.054, 0.037]
		if id == &"lepus":
			radii = [0.095, 0.08, 0.05, 0.045, 0.03]                          # strong haunches
		for i in radii.size():
			radii[i] = float(radii[i]) * w * (tk if i < 2 else lerpf(1.0, tk, 0.6))
		var binds := [[&"hips", ul, 0.6], [ul, ul, 0.0], [ul, ll, 0.5], [ll, ll, 0.0], [ll, fb, 0.3]]
		var boot_top := 0.62 if id == &"human" else 2.0
		var wraps := id == &"lepus"
		var cols := func(t: float, a: float) -> Color:
			if t > boot_top:
				return boots.darkened(0.05 * sin(a * 3.0))
			if wraps and t > 0.58:
				return (cover(hp, 0.3) if fmod(t * 14.0, 1.0) > 0.35 else trim.darkened(0.25))   # foot wraps over fur
			if id == &"draconid" and t > 0.5:
				return cover(Vector3(cos(a), t, sin(a)) + hp, 0.0)          # scaled shins, no boots
			var c := pants.darkened(0.03 + 0.08 * t)
			if absf(sin(a)) > 0.96:
				c = c.darkened(0.12)                                        # seams
			return c
		var shape := func(t: float, a: float) -> float:
			var f := 1.0
			if t > 0.6 and t < 0.8:
				f += 0.08 * maxf(0.0, -sin(a))                               # calf
			if t > boot_top and t < boot_top + 0.06:
				f += 0.1                                                     # boot rim
			return f
		lf(pts, radii, cols, S[1], binds, R[1], false, false, shape)

	func _foot(side: float) -> void:
		var fb := StringName("foot_" + ("l" if side > 0 else "r"))
		var a := P(fb)
		m.bone(fb)
		var small: int = S[4]
		match id:
			&"human":
				var fc := a + Vector3(0, -0.036, 0.05)
				var bc := func(dd: Vector3) -> Color: return boots.darkened(0.35) if dd.y < -0.55 else boots.lightened(0.04 * maxf(0.0, dd.y))
				m.ellipsoid(fc, Vector3(0.046, 0.042, 0.125) * Vector3(lerpf(1.0, tk, 0.4), 1, 1), S[1] + 1, maxi(4, S[1] - 2), bc, Basis.IDENTITY,
					func(dd: Vector3) -> float: return 1.0 - 0.25 * maxf(0.0, -dd.y) * maxf(0.0, -dd.y))
				m.ellipsoid(a + Vector3(0, -0.005, -0.005), Vector3(0.044, 0.05, 0.052), S[1], maxi(4, S[1] - 3), boots)
			&"lepus":
				# long hare foot, fur with a pale sole and toe tufts
				var fc := a + Vector3(0, -0.06, 0.07)
				var lc := func(dd: Vector3) -> Color: return cover(a, 0.9) if dd.y < -0.5 else cover(a + dd * 0.1, 0.25)
				m.ellipsoid(fc, Vector3(0.05, 0.036, 0.15) * Vector3(lerpf(1.0, tk, 0.4), 1, 1), S[1] + 1, maxi(4, S[1] - 2), lc, Basis.IDENTITY,
					func(dd: Vector3) -> float: return 1.0 - 0.3 * maxf(0.0, -dd.y) * maxf(0.0, -dd.y))
				m.ellipsoid(a + Vector3(0, -0.02, -0.01), Vector3(0.04, 0.05, 0.045), S[1], maxi(4, S[1] - 3), cover(a, 0.3))
				if lod < 2:
					for k in 3:
						var tp := fc + Vector3((k - 1) * 0.022, -0.008, 0.135)
						m.ellipsoid(tp, Vector3(0.014, 0.014, 0.022), small + 1, small, cover(tp, 0.6))
			&"draconid":
				m.ellipsoid(a + Vector3(0, -0.045, 0.03), Vector3(0.05, 0.05, 0.09), S[1] + 1, maxi(4, S[1] - 2), cover(a, 0.0))
				for k in 3:
					var dz := Vector3((k - 1) * 0.034, 0, 1).normalized()
					var t0 := a + Vector3((k - 1) * 0.024, -0.075, 0.08)
					m.loft([t0, t0 + dz * 0.05 + Vector3(0, -0.012, 0)], [0.016, 0.011], [cover(t0, 0.2), cover(t0, 0.2)], small, [], true, false, null, Vector3.UP)
					if lod < 2:
						var tip := t0 + dz * 0.05 + Vector3(0, -0.012, 0)
						m.loft([tip, tip + dz * 0.025 + Vector3(0, -0.012, 0)], [0.009, 0.0008], [Color("2a2422"), Color("120f0e")], 4, [], false, true, null, Vector3.UP)

	func _tail() -> void:
		var tb := P(&"tail")
		match id:
			&"lepus":
				m.bone(&"tail")
				m.ellipsoid(tb + Vector3(0, 0.03, -0.035), Vector3(0.05, 0.048, 0.045), S[1] + 1, maxi(4, S[1] - 2), func(dd: Vector3) -> Color: return cover(tb + dd * 0.05, 0.85 + 0.15 * dd.y))
			&"draconid":
				var n: int = d.tail
				var bones := [&"tail"]
				for i in range(1, n):
					bones.append(StringName("tail_%d" % (i + 1)))
				var pts := [tb + Vector3(0, 0.06, 0.04)]
				var radii := [Vector2(0.09, 0.085)]
				var binds := [[&"hips", &"tail", 0.5]]
				var last := tb
				for i in n:
					var bp := P(bones[i])
					pts.append(bp)
					var t := float(i + 1) / (n + 1)
					radii.append(Vector2(0.085, 0.078) * (1.0 - 0.8 * t) * tk)
					binds.append([bones[i], bones[i], 0.0])
					last = bp
				var dir := (last - P(bones[n - 2])).normalized() if n > 1 else Vector3.BACK
				pts.append(last + dir * float(d.tail_len) / n)
				radii.append(Vector2(0.008, 0.008))
				binds.append([bones[n - 1], bones[n - 1], 0.0])
				var stripes := int(app.get("markings", 0)) == 1
				var tc := func(t: float, a: float) -> Color:
					var under := sin(a) < -0.35
					var c := cover(Vector3(cos(a), t * 4.0, sin(a)), 0.85 if under else 0.0)
					if stripes and not under and fmod(t * 6.0, 1.0) < 0.3:
						c = c.darkened(0.25)
					return c
				lf(pts, radii, tc, S[1] + 1, binds, R[4], false, true, null, Vector3.UP)
				if lod == 0 and int(app.get("crest", 0)) != 2:
					for i in n:
						var bp2 := P(bones[i])
						m.bone(bones[i])
						var h := 0.045 * (1.0 - float(i) / n)
						var top := bp2 + Vector3(0, radii[i + 1].y * 0.9, 0)
						m.loft([top, top + Vector3(0, h, -h * 0.8)], [Vector2(0.004, 0.012), 0.001], [skin.darkened(0.25), skin2.darkened(0.2)], 4, [], true, true, null, Vector3.RIGHT)
