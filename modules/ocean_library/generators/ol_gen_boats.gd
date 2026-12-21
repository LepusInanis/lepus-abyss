class_name OLGenBoats
extends RefCounted
## Rafts, rowing and fishing boats, an outrigger canoe and a three-masted sailing ship.
## Anchor "waterline": the origin sits on the water surface, the hull reaches below it (draft).
## Boats face -Z (bow). Sails and flags use the cloth surface (flutter). Visual only: no physics.
## hull() is shared with OLGenWrecks.

static func register(r: Callable) -> void:
	r.call(&"raft", "boat", OLGenBoats.raft, 2, [30.0, 70.0], &"waterline", &"tropical", 2.6)
	r.call(&"rowboat", "boat", OLGenBoats.rowboat, 3, [30.0, 70.0], &"waterline", &"temperate", 0.6)
	r.call(&"fishing_boat", "boat", OLGenBoats.fishing_boat, 3, [45.0, 100.0], &"waterline", &"temperate", 5.5)
	r.call(&"outrigger_canoe", "boat", OLGenBoats.outrigger_canoe, 2, [30.0, 70.0], &"waterline", &"tropical", 3.0)
	r.call(&"sailing_ship", "boat", OLGenBoats.sailing_ship, 3, [70.0, 160.0], &"waterline", &"temperate", 14.0)


static func D(lod: int, a: int, b: int, c: int) -> int:
	return [a, b, c][clampi(lod, 0, 2)]


## Plank hull from bow (z = -L/2) to stern (z = +L/2). Returns {"stations": [...], "deck_y": y}.
## opts: freeboard, draft, sheer, transom (0 pointed .. 1 square), open (inner walls instead of a deck),
## cut (0..1: hull stops at this fraction from the bow, jagged: wrecks), holes (dark patches).
static func hull(b: OLMeshBuilder, L: float, beam: float, cols: Array, lod: int, o: Dictionary = {}) -> Dictionary:
	var fb: float = float(o.get("freeboard", beam * 0.3))
	var draft: float = float(o.get("draft", beam * 0.25))
	var sheer: float = float(o.get("sheer", beam * 0.12))
	var transom: float = float(o.get("transom", 0.5))
	var open: bool = bool(o.get("open", true))
	var cut: float = float(o.get("cut", 1.0))
	var holes: float = float(o.get("holes", 0.0))
	var st := D(lod, 14, 8, 5)
	var m := D(lod, 4, 3, 2)   # points per side from keel to gunwale
	var c_plank: Color = cols[0]
	var c_plank2: Color = cols[1]
	var c_keel: Color = cols[2]
	var c_in: Color = c_plank.darkened(0.3)
	var stations := []
	var n := maxi(2, int(ceil(st * cut)))
	for i in n + 1:
		var u := minf(float(i) / st, cut)
		var z := -L * 0.5 + L * u
		var w := beam * 0.5 * pow(maxf(sin(PI * (0.03 + (0.97 - 0.62 * transom) * u)), 0.0), 0.55)
		if i == 0:
			w = beam * 0.02
		var gun := fb + sheer * pow(2.0 * u - 1.0, 2.0) * (1.6 if u < 0.5 else 1.0)
		var keel := -draft * (0.35 + 0.65 * pow(sin(PI * clampf(u * 0.92 + 0.04, 0.0, 1.0)), 0.5))
		var jag := 0.0
		if cut < 1.0 and i == n:
			jag = 1.0
		var row := []
		for k in range(-m, m + 1):
			var th := PI * 0.5 * float(k) / m
			var x := w * sin(th)
			var y := keel + (gun - keel) * (1.0 - cos(th)) * 1.0
			y = lerpf(keel, gun, pow(absf(sin(th)), 1.6)) if k != 0 else keel
			x = w * pow(absf(sin(th)), 0.6) * signf(th)
			if jag > 0.0:
				y = minf(y, lerpf(keel, gun, 0.3 + 0.6 * absf(sin(k * 2.7))))
			row.append(Vector3(x, y, z))
		stations.append(row)
	var keep := b.shade
	b.shade = 0.0
	for i in n:
		var zc: float = (stations[i][m].z + stations[i + 1][m].z) * 0.5
		var cin := Vector3(0, fb * 0.6, zc)
		for k in 2 * m:
			var a: Vector3 = stations[i][k]
			var bb: Vector3 = stations[i][k + 1]
			var c: Vector3 = stations[i + 1][k + 1]
			var d: Vector3 = stations[i + 1][k]
			var band := c_plank if (k + i / 3) % 2 == 0 else c_plank2
			if k == m - 1 or k == m:
				band = c_keel
			var hole := holes > 0.0 and absf(sin(i * 3.1 + k * 1.7)) < holes * 0.35
			var oc := band.darkened(0.75) if hole else band
			b.tri_out(a, bb, c, cin, oc, oc, oc.lightened(0.05))
			b.tri_out(a, c, d, cin, oc, oc.lightened(0.05), oc)
			if open or hole:
				# inner hull faces (visible from above)
				# inner faces point towards the hull's centre line: use a point beyond the panel
				var ic := c_in.lightened(0.15 * (1.0 - float(absi(k - m)) / m))
				var pc := (a + c) * 0.5
				var outside := pc + (pc - cin)
				b.tri_out(a, c, bb, outside, ic)
				b.tri_out(a, d, c, outside, ic)
	# gunwale rails
	if lod < 2:
		for sgn in [0, 2 * m]:
			var pts := PackedVector3Array()
			for i in n + 1:
				pts.append(stations[i][sgn] + Vector3(0, 0.02, 0))
			b.tube(pts, [beam * 0.025], [c_keel], 3, true, true, Vector3.UP)
	# transom
	if cut >= 1.0 and transom > 0.05:
		var last: Array = stations[n]
		var poly := PackedVector3Array()
		for k in 2 * m + 1:
			poly.append(last[k])
		var cc := Vector3(0, (last[0].y + last[m].y) * 0.5, last[m].z)
		for k in 2 * m:
			b.tri_out(cc, poly[k], poly[k + 1], cc + Vector3(0, 0, -1), c_plank2, c_plank2, c_plank2)
			if open:
				b.tri_out(cc, poly[k], poly[k + 1], cc + Vector3(0, 0, 1), c_in)
	var deck_y := fb - beam * 0.12
	if not open:
		# flat deck between the sides
		var dc: Color = cols[3] if cols.size() > 3 else c_plank.lightened(0.1)
		for i in n:
			var w0: float = absf(stations[i][0].x) * 0.98
			var w1: float = absf(stations[i + 1][0].x) * 0.98
			var z0: float = stations[i][m].z
			var z1: float = stations[i + 1][m].z
			var y0 := minf(deck_y, stations[i][0].y - 0.05)
			var y1 := minf(deck_y, stations[i + 1][0].y - 0.05)
			var plank := dc if i % 2 == 0 else dc.darkened(0.06)
			b.tri_out(Vector3(-w0, y0, z0), Vector3(w0, y0, z0), Vector3(w1, y1, z1), Vector3(0, -1, (z0 + z1) * 0.5), plank)
			b.tri_out(Vector3(-w0, y0, z0), Vector3(w1, y1, z1), Vector3(-w1, y1, z1), Vector3(0, -1, (z0 + z1) * 0.5), plank)
			if open == false and lod < 2:
				# inner bulwark faces above the deck
				var ic := c_in
				for sgn: float in [-1.0, 1.0]:
					var ka := 0 if sgn < 0 else 2 * m
					b.tri_out(stations[i][ka], stations[i + 1][ka], Vector3(sgn * w1, y1, z1), Vector3(0, deck_y + 0.5, (z0 + z1) * 0.5) * Vector3(0, 1, 1), ic)
					b.tri_out(stations[i][ka], Vector3(sgn * w1, y1, z1), Vector3(sgn * w0, y0, z0), Vector3(0, deck_y + 0.5, (z0 + z1) * 0.5), ic)
	b.shade = keep
	return {"stations": stations, "deck_y": deck_y, "m": m}


## Square or triangular sail on the cloth surface; flutter weight grows away from the spar.
## Corners a (spar start), b (spar end), c, d (foot); billow pushes the centre along `belly`.
static func sail(b: OLMeshBuilder, a: Vector3, bb: Vector3, c: Vector3, d: Vector3, belly: Vector3, col: Color, col2: Color, res: int, stripes := 0) -> void:
	b.use(&"cloth")
	var rows := []
	for i in res + 1:
		var v := float(i) / res
		var row := []
		for j in res + 1:
			var u := float(j) / res
			var top := a.lerp(bb, u)
			var bot := d.lerp(c, u)
			var p := top.lerp(bot, v) + belly * sin(PI * u) * sin(PI * clampf(v * 0.9 + 0.1, 0.0, 1.0))
			row.append(p)
		rows.append(row)
	b.anim_fn = func(p: Vector3) -> Vector2:
		var dist := (p - a).cross(bb - a).length() / maxf((bb - a).length(), 0.01)
		return Vector2(clampf(dist / maxf((d - a).length(), 0.01), 0.0, 1.0), 0.0)
	for i in res:
		for j in res:
			var cc := col if stripes == 0 or (j * stripes / res) % 2 == 0 else col2
			b.tri(rows[i][j], rows[i][j + 1], rows[i + 1][j + 1], cc, cc, cc.darkened(0.06))
			b.tri(rows[i][j], rows[i + 1][j + 1], rows[i + 1][j], cc, cc.darkened(0.06), cc.darkened(0.06))
	b.anim_fn = Callable()


static func flag(b: OLMeshBuilder, pole_top: Vector3, w: float, h: float, col: Color, col2: Color) -> void:
	b.use(&"cloth")
	b.anim_fn = func(p: Vector3) -> Vector2: return Vector2(clampf((p.z - pole_top.z) / w, 0.0, 1.0) * 2.0, 0.0)
	var a := pole_top
	var n := 4
	for i in n:
		var u0 := float(i) / n
		var u1 := float(i + 1) / n
		var c0 := col if i < n / 2 else col2
		var p0 := a + Vector3(0, 0, w * u0)
		var p1 := a + Vector3(0, 0, w * u1)
		b.quad(p0, p1, p1 + Vector3(0, -h, 0), p0 + Vector3(0, -h, 0), c0)
		b.quad(p0, p0 + Vector3(0, -h, 0), p1 + Vector3(0, -h, 0), p1, c0.darkened(0.1))
	b.anim_fn = Callable()


static func raft(b: OLMeshBuilder, pal: OLPalette, lod: int, v: int, _o: Dictionary) -> void:
	b.use(&"solid")
	var logs := 6 + v
	var w := 0.32
	var L := 3.0 + v * 0.4
	for i in logs:
		var x := (i - (logs - 1) * 0.5) * w
		var l := L * b.rng.randf_range(0.92, 1.05)
		var c := pal.wood.lerp(pal.wood_dark, b.rng.randf() * 0.5)
		b.cylinder(Vector3(x, 0.05, -l * 0.5), Vector3(x, 0.05, l * 0.5), w * 0.5, w * 0.48, D(lod, 7, 5, 4), c, c.lightened(0.08))
	# lashings and cross beams
	for z: float in [-L * 0.35, L * 0.35]:
		b.box(Vector3(0, 0.22, z), Vector3(logs * w, 0.08, 0.16), pal.wood_dark)
	if lod < 2:
		for z: float in [-L * 0.35, L * 0.35]:
			for i in logs:
				var x := (i - (logs - 1) * 0.5) * w
				b.torus(Vector3(x, 0.08, z + 0.12), w * 0.5, 0.02, 6, 3, pal.cloth.darkened(0.2), Basis(Vector3.FORWARD, PI * 0.5))
	# mast and square sail (v1: no mast, cargo instead)
	if v == 0:
		b.cylinder(Vector3(0, 0.2, -0.2), Vector3(0, 2.6, -0.2), 0.06, 0.04, 5, pal.wood_dark, pal.wood)
		b.cylinder(Vector3(-0.9, 2.45, -0.2), Vector3(0.9, 2.45, -0.2), 0.035, 0.035, 4, pal.wood_dark, pal.wood_dark)
		sail(b, Vector3(-0.85, 2.4, -0.2), Vector3(0.85, 2.4, -0.2), Vector3(0.75, 0.8, -0.2), Vector3(-0.75, 0.8, -0.2), Vector3(0, 0, -0.25), pal.cloth, pal.cloth2, D(lod, 4, 3, 1))
	else:
		b.box(Vector3(0.3, 0.42, 0.5), Vector3(0.5, 0.35, 0.45), pal.wood, Basis(Vector3.UP, 0.3))
		b.cylinder(Vector3(-0.4, 0.25, -0.3), Vector3(-0.4, 0.75, -0.3), 0.2, 0.2, 7, pal.wood_dark, pal.wood)
	b.use(&"solid")


## Small rowing boat with seats and a pair of oars (v2: painted).
static func rowboat(b: OLMeshBuilder, pal: OLPalette, lod: int, v: int, _o: Dictionary) -> void:
	b.use(&"solid")
	var L := 3.6 + v * 0.3
	var B := 1.35
	var c1: Color = pal.paint if v == 2 else pal.wood
	var c2: Color = pal.paint.lightened(0.15) if v == 2 else pal.wood.lightened(0.08)
	var h := hull(b, L, B, [c1, c2, pal.wood_dark], lod, {"freeboard": 0.38, "draft": 0.22, "sheer": 0.12, "transom": 0.6, "open": true})
	for z: float in [-0.6, 0.35]:
		b.box(Vector3(0, 0.18, z), Vector3(B * 0.8, 0.05, 0.25), pal.wood.lightened(0.1))
	if lod < 2:
		for sgn: float in [-1.0, 1.0]:
			var p0 := Vector3(sgn * 0.3, 0.3, 0.1)
			var p1 := Vector3(sgn * 1.7, -0.05, 0.6)
			b.cylinder(p0, p1, 0.025, 0.025, 4, pal.wood, pal.wood)
			b.box(p1 + (p1 - p0).normalized() * 0.15, Vector3(0.08, 0.02, 0.35), pal.wood, Basis.looking_at((p1 - p0).normalized(), Vector3.UP).rotated(Vector3.UP, PI * 0.5))
	if v == 1 and lod < 2:
		# lantern on a short pole at the bow
		b.cylinder(Vector3(0, 0.3, -1.4), Vector3(0, 1.0, -1.4), 0.025, 0.02, 4, pal.wood_dark, pal.wood_dark)
		b.glow = 0.9
		b.box(Vector3(0, 0.95, -1.47), Vector3(0.1, 0.14, 0.1), pal.glow)
		b.glow = 0.0
		b.light(Vector3(0, 1.0, -1.5), pal.glow, 0.7, 4.0, 0)
	h.clear()


## Fishing boat with a wheelhouse, a mast with a fore sail, nets and floats.
static func fishing_boat(b: OLMeshBuilder, pal: OLPalette, lod: int, v: int, _o: Dictionary) -> void:
	b.use(&"solid")
	var L := 7.0 + v * 0.8
	var B := 2.4
	var paint: Color = [pal.paint, pal.cloth2, pal.water_deep.lerp(Color(0.95, 0.95, 0.95), 0.5)][v % 3]
	var hh := hull(b, L, B, [paint, paint.lightened(0.12), pal.wood_dark, pal.wood.lightened(0.15)], lod, {"freeboard": 0.75, "draft": 0.6, "sheer": 0.25, "transom": 0.7, "open": false})
	var dy: float = hh.deck_y
	# wheelhouse
	b.box(Vector3(0, dy + 0.75, L * 0.18), Vector3(1.5, 1.5, 1.6), Color(0.94, 0.92, 0.86), Basis.IDENTITY, Color(0.94, 0.92, 0.86))
	b.box(Vector3(0, dy + 1.58, L * 0.18), Vector3(1.75, 0.16, 1.85), paint.darkened(0.2))
	if lod < 2:
		b.use(&"glass")
		for sgn: float in [-1.0, 1.0]:
			b.box(Vector3(sgn * 0.76, dy + 1.0, L * 0.18), Vector3(0.02, 0.45, 1.0), pal.water_deep.lerp(Color(0.8, 0.9, 1.0), 0.5))
		b.box(Vector3(0, dy + 1.0, L * 0.18 - 0.81), Vector3(1.1, 0.45, 0.02), pal.water_deep.lerp(Color(0.8, 0.9, 1.0), 0.5))
		b.use(&"solid")
	# mast, boom and sail
	var mz := -L * 0.15
	b.cylinder(Vector3(0, dy, mz), Vector3(0, dy + 4.6, mz), 0.08, 0.05, 5, pal.wood_dark, pal.wood)
	b.cylinder(Vector3(0, dy + 0.9, mz), Vector3(0, dy + 0.9, mz + 2.4), 0.04, 0.04, 4, pal.wood_dark, pal.wood_dark)
	sail(b, Vector3(0, dy + 4.4, mz + 0.05), Vector3(0, dy + 4.4, mz + 0.1), Vector3(0, dy + 0.95, mz + 2.3), Vector3(0, dy + 0.95, mz + 0.1), Vector3(0.25, 0, 0), pal.cloth, pal.cloth2, D(lod, 5, 3, 1), 0)
	flag(b, Vector3(0, dy + 4.7, mz), 0.5, 0.3, pal.cloth2, Color(0.12, 0.1, 0.14))
	b.use(&"solid")
	b.cylinder(Vector3(0, dy + 4.4, mz), Vector3(0, dy + 4.7, mz), 0.02, 0.02, 3, pal.wood_dark, pal.wood_dark, false)
	if lod < 2:
		# net pile, fish crates and floats on the deck
		b.use(&"cloth")
		b.blob(Vector3(0.3, dy + 0.15, -L * 0.36), Vector3(0.6, 0.25, 0.5), 8, 4, 0.3, 3.0, pal.cloth.darkened(0.4), pal.cloth.darkened(0.2), Basis.IDENTITY, dy)
		b.use(&"solid")
		b.box(Vector3(-0.5, dy + 0.18, L * 0.38), Vector3(0.6, 0.36, 0.45), pal.wood)
		b.box(Vector3(0.35, dy + 0.18, L * 0.4), Vector3(0.5, 0.36, 0.4), pal.wood.darkened(0.1))
		for i in 4:
			b.blob(Vector3(B * 0.48 * (1 if i % 2 == 0 else -1), dy + 0.25, -L * 0.1 + i * 0.6), Vector3.ONE * 0.12, 6, 4, 0.0, 1.0, pal.cloth2.darkened(0.1), pal.cloth2)
		b.glow = 0.9
		b.box(Vector3(0, dy + 1.8, L * 0.18 - 0.7), Vector3(0.12, 0.16, 0.12), pal.glow)
		b.glow = 0.0
		b.light(Vector3(0, dy + 2.0, L * 0.18 - 0.9), pal.glow, 0.8, 6.0, 0)


## Outrigger canoe: slim dugout hull, a float on two bent booms, a crab-claw sail (v0) or paddles (v1).
static func outrigger_canoe(b: OLMeshBuilder, pal: OLPalette, lod: int, v: int, _o: Dictionary) -> void:
	b.use(&"solid")
	var L := 5.5
	hull(b, L, 0.7, [pal.wood, pal.wood.lightened(0.1), pal.wood_dark], lod, {"freeboard": 0.32, "draft": 0.25, "sheer": 0.15, "transom": 0.0, "open": true})
	var fx := 1.8
	b.cylinder(Vector3(fx, 0.02, -1.8), Vector3(fx, 0.02, 1.8), 0.11, 0.11, D(lod, 6, 5, 4), pal.wood_dark, pal.wood)
	b.spike(Vector3(fx, 0.02, -1.8), Vector3(fx, 0.1, -2.3), 0.11, D(lod, 6, 5, 4), 1, [pal.wood_dark])
	for z: float in [-0.9, 0.9]:
		b.tube(PackedVector3Array([Vector3(-0.3, 0.35, z), Vector3(fx * 0.6, 0.45, z), Vector3(fx, 0.12, z)]), [0.04], [pal.wood_dark], 4)
	if v == 0:
		b.cylinder(Vector3(0, 0.1, -0.5), Vector3(0.2, 3.4, -0.4), 0.05, 0.035, 4, pal.wood_dark, pal.wood)
		sail(b, Vector3(0.2, 3.3, -0.4), Vector3(0.15, 2.0, 1.4), Vector3(0.05, 0.6, 0.6), Vector3(0.05, 0.5, -0.4), Vector3(0.35, 0, 0), pal.cloth.lerp(pal.sand, 0.4), pal.cloth2, D(lod, 4, 3, 1), 3)
	elif lod < 2:
		for z: float in [-0.8, 0.8]:
			b.cylinder(Vector3(-0.2, 0.4, z), Vector3(-0.9, -0.2, z + 0.3), 0.025, 0.025, 4, pal.wood, pal.wood)
	b.use(&"solid")


## Three-masted sailing ship with square sails, a raised stern castle, cannons ports and lanterns.
## v0: merchant (cream sails), v1: explorer (striped sails), v2: dark Lepus ship (black hull, violet trim).
static func sailing_ship(b: OLMeshBuilder, pal: OLPalette, lod: int, v: int, _o: Dictionary) -> void:
	b.use(&"solid")
	var L := 16.0
	var B := 4.6
	var hc: Color = [pal.wood, pal.wood.darkened(0.15), Color(0.1, 0.09, 0.11)][v % 3]
	var trim: Color = [pal.paint, pal.cloth2, Color(0.55, 0.32, 0.85)][v % 3]
	var sc: Color = [pal.cloth, pal.cloth, Color(0.16, 0.14, 0.18)][v % 3]
	var sc2: Color = [pal.cloth, pal.cloth2, Color(0.55, 0.32, 0.85)][v % 3]
	var h := hull(b, L, B, [hc, hc.lightened(0.08), trim, pal.wood.lightened(0.18)], lod, {"freeboard": 1.6, "draft": 1.7, "sheer": 0.55, "transom": 0.75, "open": false})
	var dy: float = h.deck_y
	# stern castle and bow deck
	b.box(Vector3(0, dy + 0.7, L * 0.36), Vector3(B * 0.82, 1.4, L * 0.2), hc.lightened(0.05), Basis.IDENTITY, pal.wood.lightened(0.18))
	b.box(Vector3(0, dy + 1.45, L * 0.36), Vector3(B * 0.86, 0.12, L * 0.22), trim)
	if lod < 2:
		# stern windows (glow at night via lantern colour) and gun ports
		b.glow = 0.5
		for i in 3:
			b.box(Vector3((i - 1) * 0.9, dy + 0.75, L * 0.46 + 0.02), Vector3(0.45, 0.4, 0.05), pal.glow.darkened(0.2))
		b.glow = 0.0
		var st: Array = h.stations
		var m: int = h.m
		for i in range(4, st.size() - 4, 2):
			for k: int in [1, 2 * m - 1]:
				var p: Vector3 = st[i][k].lerp(st[i][0 if k < m else 2 * m], 0.6)
				b.box(p + Vector3(signf(p.x) * 0.03, 0, 0), Vector3(0.06, 0.32, 0.4), Color(0.06, 0.05, 0.06))
	# bowsprit
	b.cylinder(Vector3(0, dy + 0.8, -L * 0.42), Vector3(0, dy + 2.4, -L * 0.72), 0.12, 0.06, 5, pal.wood_dark, pal.wood)
	# masts with yards and sails
	var masts := [[-L * 0.22, 11.5], [L * 0.02, 13.5], [L * 0.26, 9.5]]
	var rs := D(lod, 4, 3, 1)
	for mi in masts.size():
		var mz: float = masts[mi][0]
		var mh: float = masts[mi][1]
		b.use(&"solid")
		b.cylinder(Vector3(0, dy, mz), Vector3(0, dy + mh, mz), 0.2, 0.1, D(lod, 7, 5, 4), pal.wood_dark, pal.wood)
		var tiers := 2 if mi != 1 else 3
		for t in tiers:
			var y_top := dy + mh * (0.45 + 0.27 * t) + (0.0 if t == 0 else 0.1)
			var y_bot := dy + mh * (0.45 + 0.27 * t) - mh * 0.26 * (1.0 - 0.15 * t) + 0.1
			if t == 0:
				y_bot = dy + 2.0
				y_top = dy + mh * 0.45
			var half := B * (0.95 - 0.2 * t)
			b.use(&"solid")
			b.cylinder(Vector3(-half, y_top, mz - 0.25), Vector3(half, y_top, mz - 0.25), 0.07, 0.07, 4, pal.wood_dark, pal.wood_dark)
			sail(b, Vector3(-half * 0.95, y_top - 0.05, mz - 0.3), Vector3(half * 0.95, y_top - 0.05, mz - 0.3), Vector3(half * 0.9, y_bot, mz - 0.3), Vector3(-half * 0.9, y_bot, mz - 0.3), Vector3(0, 0, -0.9 + 0.2 * t), sc, sc2, rs, 3 if v == 1 else 0)
		# crow's nest on the main mast and a pennant on each mast
		b.use(&"solid")
		if mi == 1 and lod < 2:
			b.cylinder(Vector3(0, dy + mh * 0.7, mz), Vector3(0, dy + mh * 0.7 + 0.5, mz), 0.6, 0.65, 8, pal.wood_dark, pal.wood, true)
		flag(b, Vector3(0, dy + mh, mz), 1.2 if mi == 1 else 0.8, 0.4, trim, sc2 if v != 2 else Color(0.95, 0.95, 0.95))
	# rigging lines (thin tubes) from the mast tops to the rails
	b.use(&"solid")
	if lod == 0:
		for mi in masts.size():
			var mz: float = masts[mi][0]
			var mh: float = masts[mi][1]
			for sgn: float in [-1.0, 1.0]:
				b.cylinder(Vector3(0, dy + mh * 0.95, mz), Vector3(sgn * B * 0.48, dy + 0.4, mz + 1.2), 0.025, 0.025, 3, pal.wood_dark, pal.wood_dark, false)
		b.cylinder(Vector3(0, dy + masts[0][1] * 0.95, masts[0][0]), Vector3(0, dy + 2.4, -L * 0.72), 0.025, 0.025, 3, pal.wood_dark, pal.wood_dark, false)
	# stern lanterns
	b.glow = 0.95
	for sgn: float in [-1.0, 1.0]:
		b.box(Vector3(sgn * B * 0.35, dy + 1.9, L * 0.47), Vector3(0.18, 0.28, 0.18), pal.glow)
	b.glow = 0.0
	b.light(Vector3(0, dy + 2.2, L * 0.5), pal.glow, 1.4, 9.0, 1)
