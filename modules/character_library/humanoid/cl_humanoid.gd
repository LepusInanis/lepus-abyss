class_name CLHumanoid
extends RefCounted
## Lepus traveller: rig definition and procedural mesh (body, clothes, headwear) for 3 LODs.
## Model space: 1 unit = 1 m, feet on y = 0, facing +Z, character's left = +X.
## Rest height to the ear tips is ~1.7 m (game contract "traveler").

const LOD_SEGS := [[12, 8, 9], [9, 6, 7], [6, 4, 5]]  # [sphere segs, sphere rings, tube sides]
const HEIGHT := 1.7

static var _rig: CLRig


static func rig() -> CLRig:
	if _rig:
		return _rig
	var r := CLRig.new(&"humanoid")
	r.add(&"root", &"", Vector3.ZERO)
	r.add(&"hips", &"root", Vector3(0, 0.50, 0))
	r.add(&"spine", &"hips", Vector3(0, 0.11, 0))
	r.add(&"chest", &"spine", Vector3(0, 0.15, 0))
	r.add(&"neck", &"chest", Vector3(0, 0.16, 0))
	r.add(&"head", &"neck", Vector3(0, 0.05, 0))
	r.add(&"eye_l", &"head", Vector3(0.075, 0.20, 0.158))
	r.add(&"eye_r", &"head", Vector3(-0.075, 0.20, 0.158))
	r.add(&"ear_l", &"head", Vector3(0.075, 0.33, -0.02))
	r.add(&"ear_r", &"head", Vector3(-0.075, 0.33, -0.02))
	for s in [["l", 1.0], ["r", -1.0]]:
		var n: String = s[0]
		var x: float = s[1]
		r.add(StringName("upper_arm_" + n), &"chest", Vector3(0.165 * x, 0.12, 0))
		r.add(StringName("lower_arm_" + n), StringName("upper_arm_" + n), Vector3(0, -0.19, 0))
		r.add(StringName("hand_" + n), StringName("lower_arm_" + n), Vector3(0, -0.17, 0))
		r.add(StringName("upper_leg_" + n), &"hips", Vector3(0.085 * x, -0.03, 0))
		r.add(StringName("lower_leg_" + n), StringName("upper_leg_" + n), Vector3(0, -0.22, 0))
		r.add(StringName("foot_" + n), StringName("lower_leg_" + n), Vector3(0, -0.19, 0))
	r.add(&"tail", &"hips", Vector3(0, 0.0, -0.15))
	_rig = r
	return r


## Builds the skinned mesh geometry for an appearance and LOD (0 = finest).
static func build(app: CLAppearance, lod: int) -> CLMeshBuilder:
	var r := rig()
	var b := CLMeshBuilder.new(r, hash(["cl_humanoid", app.cache_key(), lod]))
	var seg: Array = LOD_SEGS[clampi(lod, 0, 2)]
	var ss: int = seg[0]
	var sr: int = seg[1]
	var ts: int = seg[2]
	var g := app.girth
	var fur := app.fur
	var light := app.fur_light
	var main := app.cloth_main
	var second := app.cloth_second
	var accent := app.cloth_accent
	var hips := r.pos(&"hips")
	var chest := r.pos(&"chest")
	var head := r.pos(&"head")

	# ---- torso (tunic) -------------------------------------------------------
	var tunic_pts := PackedVector3Array([Vector3(0, 0.40, 0), Vector3(0, 0.47, 0), Vector3(0, 0.58, 0), Vector3(0, 0.74, 0), Vector3(0, 0.86, 0), Vector3(0, 0.94, 0)])
	var tunic_r := [Vector2(0.19, 0.165) * g, Vector2(0.185, 0.16) * g, Vector2(0.165, 0.14) * g, Vector2(0.175, 0.145) * g, Vector2(0.15, 0.125) * g, Vector2(0.075, 0.07)]
	var tunic_c := [main.darkened(0.12), main.darkened(0.05), main, main.lightened(0.04), main.lightened(0.06), main]
	var tunic_b := [[&"hips", &"hips", 0.0], [&"hips", &"hips", 0.0], [&"hips", &"spine", 0.6], [&"spine", &"chest", 0.75], [&"chest", &"chest", 0.0], [&"chest", &"chest", 0.0]]  # per ring
	if app.overalls:
		tunic_c = [second, second, second.lightened(0.03), main, main, main]
	b.tube(tunic_pts, tunic_r, tunic_c, ts + 1, true, false, tunic_b)
	# belt
	if lod < 2:
		b.blend(&"hips", &"spine", 0.4)
		b.tube(PackedVector3Array([Vector3(0, 0.535, 0), Vector3(0, 0.575, 0)]), [Vector2(0.172, 0.148) * g, Vector2(0.17, 0.146) * g], [accent], ts + 1, false, false)
		b.bone(&"hips")
		b.box(Vector3(0, 0.555, 0.148 * g), Vector3(0.05, 0.045, 0.02), Color(0.85, 0.72, 0.35))
	if app.overalls and lod < 2:
		b.bone(&"chest")
		for sx in [-1.0, 1.0]:
			b.box(Vector3(0.07 * sx, 0.8, 0.0), Vector3(0.035, 0.26, 0.3 * g), second, Basis(Vector3.RIGHT, 0.0))
		b.box(Vector3(0, 0.72, 0.135 * g), Vector3(0.14, 0.12, 0.02), second)
	if app.apron:
		b.blend(&"hips", &"spine", 0.5)
		b.flat(PackedVector3Array([Vector3(-0.13, 0.78, 0.15 * g), Vector3(0.13, 0.78, 0.15 * g), Vector3(0.15, 0.40, 0.19 * g), Vector3(-0.15, 0.40, 0.19 * g)]), Color(0.42, 0.30, 0.20))
	# neck (fur)
	b.bone(&"neck")
	b.tube(PackedVector3Array([chest + Vector3(0, 0.12, 0), head + Vector3(0, 0.06, 0)]), [0.07, 0.065], [fur], ts, false, false)

	# ---- head ----------------------------------------------------------------
	b.bone(&"head")
	var hc := head + Vector3(0, 0.19, 0)
	b.ellipsoid(hc, Vector3(0.2, 0.18, 0.18), ss, sr, light, fur)
	b.ellipsoid(head + Vector3(0, 0.125, 0.135), Vector3(0.095, 0.07, 0.065), maxi(ss - 2, 5), maxi(sr - 2, 3), light, light)
	if lod < 2:
		b.ellipsoid(head + Vector3(0, 0.165, 0.198), Vector3(0.026, 0.019, 0.016), 6, 3, Color(0.86, 0.50, 0.56), Color(0.92, 0.58, 0.62))
		b.box(Vector3(0, 0.105, 0.196) + head, Vector3(0.04, 0.008, 0.01), Color(0.35, 0.22, 0.25))
	if lod == 0:
		for sx in [-1.0, 1.0]:
			b.ellipsoid(head + Vector3(0.125 * sx, 0.13, 0.115), Vector3(0.032, 0.02, 0.012), 6, 3, Color(0.95, 0.62, 0.64), Color(0.95, 0.62, 0.64), Basis(Vector3.UP, 0.6 * sx))
	# eyes on their own bones (blink = scale Y)
	for e in [[&"eye_l", 1.0], [&"eye_r", -1.0]]:
		b.bone(e[0])
		var ep := r.pos(e[0])
		b.ellipsoid(ep, Vector3(0.032, 0.046, 0.022), maxi(ss - 4, 5), maxi(sr - 3, 3), app.eye, app.eye.lightened(0.15))
		if lod == 0:
			b.ellipsoid(ep + Vector3(0.008 * float(e[1]), 0.016, 0.017), Vector3(0.011, 0.012, 0.006), 5, 3, Color.WHITE, Color.WHITE)

	# ---- ears ----------------------------------------------------------------
	var el := 0.34 * app.ear_length
	for e in [[&"ear_l", 1.0], [&"ear_r", -1.0]]:
		var sx: float = e[1]
		b.bone(e[0])
		var base := r.pos(e[0])
		var style := app.ears
		var pts: PackedVector3Array
		if style == &"lop" or (style == &"split" and sx < 0.0):
			if style == &"lop":
				pts = PackedVector3Array([base, base + Vector3(0.07 * sx, 0.05, 0), base + Vector3(0.16 * sx, -0.06, 0.01), base + Vector3(0.19 * sx, -0.22 * app.ear_length, 0.02)])
			else:
				pts = PackedVector3Array([base, base + Vector3(0.03 * sx, el * 0.45, -0.01), base + Vector3(0.06 * sx, el * 0.62, 0.05), base + Vector3(0.08 * sx, el * 0.5, 0.15)])
		else:
			pts = PackedVector3Array([base, base + Vector3(0.025 * sx, el * 0.45, -0.012), base + Vector3(0.045 * sx, el * 0.82, 0.0), base + Vector3(0.05 * sx, el, 0.01)])
		var rads := [Vector2(0.045, 0.024), Vector2(0.062, 0.026), Vector2(0.05, 0.022), Vector2(0.012, 0.01)]
		b.tube(pts, rads, [fur, fur, fur.lightened(0.04), fur.lightened(0.06)], maxi(ts - 1, 4), true, true)
		if lod < 2:
			# inner ear: a flat leaf just in front of the ear surface
			var fwd := Vector3(0, 0, 0.026)
			var inner := PackedVector3Array()
			for i in pts.size():
				var w: float = [0.022, 0.04, 0.032, 0.004][i]
				var side := Vector3(1, 0, 0) * w
				if i == 0:
					inner.append(pts[0] + fwd + Vector3(0, 0.03, 0))
				inner.append(pts[i] + fwd + side)
			for i in range(pts.size() - 1, 0, -1):
				var w2: float = [0.022, 0.04, 0.032, 0.004][i]
				inner.append(pts[i] + fwd - Vector3(1, 0, 0) * w2)
			b.flat(inner, app.inner_ear, fur)

	# ---- arms ----------------------------------------------------------------
	for s in [["l", 1.0], ["r", -1.0]]:
		var n: String = s[0]
		var ua := StringName("upper_arm_" + n)
		var la := StringName("lower_arm_" + n)
		var hd := StringName("hand_" + n)
		var p0 := r.pos(ua) + Vector3(0, 0.02, 0)
		var p1 := r.pos(la)
		var p2 := r.pos(hd)
		var sleeve := main if not app.overalls else main.darkened(0.05)
		b.tube(PackedVector3Array([p0, p1, p2]), [0.058 * g, 0.048 * g, 0.043], [sleeve, sleeve, sleeve.darkened(0.08)], ts, true, true, [[ua, ua, 0.0], [ua, la, 0.5], [la, la, 0.0]])
		b.bone(hd)
		b.ellipsoid(p2 + Vector3(0, -0.04, 0.005), Vector3(0.045, 0.05, 0.042), maxi(ss - 4, 5), maxi(sr - 3, 3), light, fur)

	# ---- legs ----------------------------------------------------------------
	for s in [["l", 1.0], ["r", -1.0]]:
		var n: String = s[0]
		var ul := StringName("upper_leg_" + n)
		var ll := StringName("lower_leg_" + n)
		var ft := StringName("foot_" + n)
		var q0 := r.pos(ul) + Vector3(0, 0.03, 0)
		var q1 := r.pos(ll)
		var q2 := r.pos(ft) + Vector3(0, 0.04, 0)
		b.tube(PackedVector3Array([q0, q1, q2]), [0.078 * g, 0.06 * g, 0.052], [second, second.darkened(0.05), second.darkened(0.1)], ts, false, true, [[ul, ul, 0.0], [ul, ll, 0.5], [ll, ll, 0.0]])
		# boots
		b.bone(ft)
		var fp := r.pos(ft)
		var boot := Color(0.30, 0.20, 0.14) if app.outfit != &"abyss" else Color(0.08, 0.07, 0.1)
		b.ellipsoid(fp + Vector3(0, 0.05, 0.035), Vector3(0.062, 0.058, 0.1), maxi(ss - 4, 5), maxi(sr - 3, 3), boot.darkened(0.2), boot.lightened(0.1), Basis.IDENTITY, [], 0.65)
		b.box(fp + Vector3(0, -0.045, 0.035), Vector3(0.11, 0.03, 0.19), boot.darkened(0.45))

	# ---- tail ----------------------------------------------------------------
	b.bone(&"tail")
	b.ellipsoid(r.pos(&"tail") + Vector3(0, 0.02, -0.03), Vector3(0.07, 0.065, 0.06), maxi(ss - 4, 5), maxi(sr - 3, 3), light, light)

	# ---- accessories ---------------------------------------------------------
	if app.scarf:
		_scarf(b, app, lod, ts)
	if app.cloak:
		_cloak(b, app, lod)
	if app.backpack:
		_backpack(b, app, lod)
	if app.pouch and lod < 2:
		b.bone(&"hips")
		b.box(Vector3(0.17 * g, 0.5, 0.06), Vector3(0.05, 0.09, 0.09), accent.lightened(0.15), Basis(Vector3.FORWARD, 0.15))
	_headwear(b, app, lod, ss, sr, ts)
	return b


static func _scarf(b: CLMeshBuilder, app: CLAppearance, lod: int, ts: int) -> void:
	b.blend(&"chest", &"neck", 0.5)
	var loop := PackedVector3Array()
	var n := 10 if lod == 0 else 7
	for i in n + 1:
		var a := TAU * float(i) / n
		loop.append(Vector3(sin(a) * 0.115, 0.93 - 0.02 * cos(a), cos(a) * 0.1))
	var cols := []
	for i in n + 1:
		cols.append(app.scarf_colors[i % app.scarf_colors.size()])
	b.tube(loop, [0.04, 0.04, 0.04, 0.04, 0.04, 0.04, 0.04, 0.04, 0.04, 0.04, 0.04], cols, maxi(ts - 3, 4), false, false)
	# hanging end over the left chest
	b.bone(&"chest")
	var c0: Color = app.scarf_colors[0]
	var c1: Color = app.scarf_colors[1 % app.scarf_colors.size()]
	b.box(Vector3(0.07, 0.83, 0.15), Vector3(0.06, 0.14, 0.02), c0, Basis(Vector3.FORWARD, -0.15))
	if lod < 2:
		b.box(Vector3(0.078, 0.75, 0.152), Vector3(0.058, 0.04, 0.021), c1, Basis(Vector3.FORWARD, -0.15))


static func _cloak(b: CLMeshBuilder, app: CLAppearance, lod: int) -> void:
	var outer := app.cloth_accent.darkened(0.25) if app.outfit != &"abyss" else CLAppearance.LEPUS_INK
	var lining := CLAppearance.LEPUS_VIOLET.darkened(0.15)
	var rows := [[0.92, 0.13, -0.10, &"chest", &"chest", 0.0], [0.70, 0.2, -0.16, &"spine", &"chest", 0.6], [0.44, 0.24, -0.19, &"hips", &"spine", 0.2]]
	for i in rows.size() - 1:
		var r0: Array = rows[i]
		var r1: Array = rows[i + 1]
		b.blend(r1[3], r1[4], r1[5])
		var a := Vector3(-r0[1], r0[0], r0[2])
		var bb := Vector3(r0[1], r0[0], r0[2])
		var c := Vector3(r1[1], r1[0], r1[2])
		var d := Vector3(-r1[1], r1[0], r1[2])
		# outside faces -Z (the back), lining faces the body
		b.tri(a, bb, c, outer)
		b.tri(a, c, d, outer)
		b.tri(a, c, bb, lining)
		b.tri(a, d, c, lining)


static func _backpack(b: CLMeshBuilder, app: CLAppearance, lod: int) -> void:
	b.bone(&"chest")
	var leather := app.cloth_second.darkened(0.1)
	var z := -0.2 * app.girth - (0.03 if app.cloak else 0.0)
	b.box(Vector3(0, 0.73, z), Vector3(0.26, 0.28, 0.13), leather, Basis.IDENTITY, leather.lightened(0.1))
	b.box(Vector3(0, 0.83, z - 0.002), Vector3(0.27, 0.09, 0.14), leather.darkened(0.15))
	if lod < 2:
		b.box(Vector3(0, 0.67, z - 0.07), Vector3(0.16, 0.1, 0.03), leather.lightened(0.05))
		b.box(Vector3(0, 0.74, z - 0.066), Vector3(0.025, 0.03, 0.01), Color(0.85, 0.72, 0.35))
	# bedroll on top
	b.tube(PackedVector3Array([Vector3(-0.17, 0.91, z), Vector3(0.17, 0.91, z)]), [0.055, 0.055], [CLAppearance.LEPUS_BONE.darkened(0.08)], 6 if lod < 2 else 4, true, true)
	if lod == 0:
		for sx in [-0.09, 0.09]:
			b.tube(PackedVector3Array([Vector3(sx - 0.01, 0.91, z), Vector3(sx + 0.01, 0.91, z)]), [0.06, 0.06], [CLAppearance.LEPUS_VIOLET], 6, true, true)


static func _headwear(b: CLMeshBuilder, app: CLAppearance, lod: int, ss: int, sr: int, ts: int) -> void:
	var head := rig().pos(&"head")
	b.bone(&"head")
	var acc := app.cloth_accent
	match app.headwear:
		&"straw_hat":
			var straw := Color(0.90, 0.78, 0.46)
			b.tube(PackedVector3Array([head + Vector3(0, 0.295, 0), head + Vector3(0, 0.305, 0)]), [0.33, 0.33], [straw.darkened(0.08)], ss, true, true)
			b.tube(PackedVector3Array([head + Vector3(0, 0.29, 0), head + Vector3(0, 0.40, 0)]), [0.19, 0.16], [straw, straw.lightened(0.05)], ss, false, true)
			b.tube(PackedVector3Array([head + Vector3(0, 0.31, 0), head + Vector3(0, 0.34, 0)]), [0.193, 0.188], [Color(0.75, 0.25, 0.2)], ss, false, false)
		&"miner_helmet":
			var hat := Color(0.85, 0.66, 0.22)
			b.ellipsoid(head + Vector3(0, 0.26, -0.01), Vector3(0.215, 0.15, 0.21), ss, maxi(sr - 2, 3), hat, hat.lightened(0.1), Basis.IDENTITY, [], 0.05)
			b.tube(PackedVector3Array([head + Vector3(0, 0.255, -0.01), head + Vector3(0, 0.265, -0.01)]), [Vector2(0.25, 0.25), Vector2(0.25, 0.25)], [hat.darkened(0.1)], ss, true, true)
			b.box(head + Vector3(0, 0.33, 0.2), Vector3(0.08, 0.07, 0.04), Color(0.25, 0.25, 0.28))
			b.glow = 1.0
			b.ellipsoid(head + Vector3(0, 0.33, 0.225), Vector3(0.03, 0.03, 0.012), 6, 3, Color(1.0, 0.92, 0.6), Color(1.0, 0.95, 0.75))
			b.glow = 0.0
		&"bucket_hat":
			var hat2 := app.cloth_second.lightened(0.15)
			b.tube(PackedVector3Array([head + Vector3(0, 0.24, 0), head + Vector3(0, 0.29, 0), head + Vector3(0, 0.40, 0)]), [0.29, 0.2, 0.17], [hat2.darkened(0.1), hat2, hat2.lightened(0.05)], ss, false, true)
		&"band":
			b.tube(PackedVector3Array([head + Vector3(0, 0.26, -0.005), head + Vector3(0, 0.3, -0.005)]), [Vector2(0.192, 0.172), Vector2(0.188, 0.168)], [CLAppearance.LEPUS_VIOLET if app.outfit != &"farmer" else acc], ss, false, false)
		&"hood":
			# hood: a shell around the back of the head, open face, ears through slits
			var col := CLAppearance.LEPUS_INK if app.outfit == &"abyss" else app.cloth_accent.darkened(0.2)
			var hc := head + Vector3(0, 0.19, -0.015)
			var rad := Vector3(0.225, 0.205, 0.205)
			var segs := ss
			var rings := sr
			for ri in rings:
				for si in segs:
					var lon0 := PI * (0.15 + 0.7 * float(si) / segs) + PI   # back half (z < 0) + sides
					var lon1 := PI * (0.15 + 0.7 * float(si + 1) / segs) + PI
					var lat0 := -PI * 0.5 + PI * float(ri) / rings
					var lat1 := -PI * 0.5 + PI * float(ri + 1) / rings
					var pa := hc + Vector3(cos(lon0) * cos(lat0) * rad.x, sin(lat0) * rad.y, sin(lon0) * cos(lat0) * rad.z)
					var pb := hc + Vector3(cos(lon1) * cos(lat0) * rad.x, sin(lat0) * rad.y, sin(lon1) * cos(lat0) * rad.z)
					var pc := hc + Vector3(cos(lon1) * cos(lat1) * rad.x, sin(lat1) * rad.y, sin(lon1) * cos(lat1) * rad.z)
					var pd := hc + Vector3(cos(lon0) * cos(lat1) * rad.x, sin(lat1) * rad.y, sin(lon0) * cos(lat1) * rad.z)
					b.quad_out(pa, pb, pc, pd, hc, col)
					b.quad_out(pa, pd, pc, pb, hc + (pa - hc) * 2.0, CLAppearance.LEPUS_VIOLET.darkened(0.3))
			# hood rim around the face
			b.blend(&"neck", &"chest", 0.5)
			b.tube(PackedVector3Array([Vector3(0, 0.94, -0.02), Vector3(0, 0.98, -0.02)]), [Vector2(0.15, 0.13), Vector2(0.13, 0.11)], [col], ts, false, false)
