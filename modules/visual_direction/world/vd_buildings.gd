class_name VDBuildings
extends RefCounted
## Buildings and camp props of the prototype location, built from planks, beams, shingles and
## stones (no textures). A builder returns parts that share the style's materials:
##   {body, roof, glass, ember, plants: VDMesh, lights: [[pos, colour_key, energy, range, night_only]],
##    fires: [[pos, scale]], smoke: [pos]}
## "roof" is separate so the roof (and only it) can fade when it hides the hero.
## Model space: +Z is the front (door side), base at y = 0, metres.
##
##   var parts := VDBuildings.build(&"house", &"B", 0)   # lod 0..2

const KINDS := [&"house", &"forge", &"garden", &"dock", &"boat", &"campfire", &"campfire_out", &"lantern",
	&"woodpile", &"barrel", &"crate", &"fence"]

static var _cache := {}


static func get_parts(kind: StringName, style: StringName, lod := 0) -> Dictionary:
	var key := "%s|%s|%d" % [kind, style, lod]
	if not _cache.has(key):
		_cache[key] = build(kind, style, lod)
	return _cache[key]


static func clear_cache() -> void:
	_cache.clear()


static func build(kind: StringName, style: StringName, lod := 0) -> Dictionary:
	var seed_value := hash(String(kind))
	var p := {"body": VDMesh.new(seed_value), "roof": VDMesh.new(seed_value + 1), "glass": VDMesh.new(seed_value + 2),
		"ember": VDMesh.new(seed_value + 3), "plants": VDMesh.new(seed_value + 4), "lights": [], "fires": [], "smoke": []}
	match kind:
		&"house": _house(p, style, lod)
		&"forge": _forge(p, style, lod)
		&"garden": _garden(p, style, lod)
		&"dock": _dock(p, style, lod)
		&"boat": _boat(p.body, style, lod)
		&"campfire": _campfire(p, style, true, lod)
		&"campfire_out": _campfire(p, style, false, lod)
		&"lantern": _lantern(p, style, Vector3.ZERO, 1.9)
		&"woodpile": _woodpile(p.body, style, Transform3D.IDENTITY, lod)
		&"barrel": _barrel(p.body, style, Vector3.ZERO, false)
		&"crate": _crate(p.body, style, Transform3D.IDENTITY)
		&"fence": _fence_line(p.body, style, Vector3(-1.5, 0, 0), Vector3(1.5, 0, 0), lod)
		_:
			push_error("VDBuildings: unknown kind %s" % kind)
	return p


## Commits the parts into meshes with the style's materials: {mesh, roof (or null)}.
static func meshes(parts: Dictionary, style: StringName) -> Dictionary:
	var m := VDMaterials.get_set(style)
	var mesh := ArrayMesh.new()
	(parts.body as VDMesh).commit(mesh, m.lit)
	(parts.glass as VDMesh).commit(mesh, m.window)
	(parts.ember as VDMesh).commit(mesh, m.ember)
	(parts.plants as VDMesh).commit(mesh, m.foliage)
	var roof: ArrayMesh = null
	if (parts.roof as VDMesh).vcount() > 0:
		roof = (parts.roof as VDMesh).commit(null, m.lit)
	return {"mesh": mesh, "roof": roof}


static func tri_count(parts: Dictionary) -> int:
	var n := 0
	for k in ["body", "roof", "glass", "ember", "plants"]:
		n += (parts[k] as VDMesh).tri_count()
	return n


# ------------------------------------------------------------------ helpers

static func _beam(m: VDMesh, a: Vector3, b: Vector3, w: float, h: float, c: Color) -> void:
	var d := b - a
	var len := d.length()
	if len < 0.001:
		return
	var y := d / len
	var x := y.cross(Vector3.UP if absf(y.y) < 0.95 else Vector3.RIGHT).normalized()
	var z := x.cross(y).normalized()
	m.box(Transform3D(Basis(x, y, z), (a + b) * 0.5), Vector3(w, len, h), c, 0.15)


## Horizontal plank wall between x0..x1 (local, along `right`) and y0..y1, facing `normal`.
static func _plank_wall(m: VDMesh, origin: Vector3, right: Vector3, normal: Vector3, width: float, y0: float, y1: float, c0: Color, c1: Color, board := 0.24, holes := []) -> void:
	var r := m.rng
	var y := y0
	var row := 0
	var basis := Basis(right, Vector3.UP, normal)
	while y < y1 - 0.01:
		var hgt := minf(board, y1 - y)
		var c := c0.lerp(c1, r.randf())
		var segs := [[0.0, width]]
		for h in holes:   # [x0, x1, y0, y1] openings (doors / windows)
			if y + hgt > float(h[2]) and y < float(h[3]):
				var ns := []
				for s in segs:
					if float(h[1]) <= float(s[0]) or float(h[0]) >= float(s[1]):
						ns.append(s)
					else:
						if float(h[0]) > float(s[0]):
							ns.append([s[0], h[0]])
						if float(h[1]) < float(s[1]):
							ns.append([h[1], s[1]])
				segs = ns
		for s in segs:
			var x0 := float(s[0])
			var x1 := float(s[1])
			if x1 - x0 < 0.05:
				continue
			var center := origin + right * ((x0 + x1) * 0.5) + Vector3.UP * (y + hgt * 0.5) + normal * (0.012 * (row % 2))
			m.box(Transform3D(basis, center), Vector3(x1 - x0, hgt - 0.018, 0.07), c, 0.1)
		y += board
		row += 1


## Shingle roof side from the eave line (e0 -> e1) up to the ridge height, sloping towards `in_dir`.
static func _shingles(m: VDMesh, e0: Vector3, e1: Vector3, in_dir: Vector3, run: float, rise: float, c0: Color, c1: Color, lod: int, size := Vector2(0.48, 0.38)) -> void:
	var along := (e1 - e0)
	var length := along.length()
	var ax := along / length
	var slope := (in_dir * run + Vector3.UP * rise)
	var slen := slope.length()
	var sy := slope / slen
	var n := ax.cross(sy).normalized()
	if n.y < 0:
		n = -n
	if lod >= 1:
		var c := c0.lerp(c1, 0.5)
		var t := Transform3D(Basis(ax, n, sy), e0 + along * 0.5 + slope * 0.5 + n * 0.04)
		m.box(t, Vector3(length, 0.1, slen), c, 0.3)
		return
	var r := m.rng
	var rows := ceili(slen / (size.y * 0.8))
	for row in rows:
		var t0 := float(row) / rows
		var cols := ceili(length / size.x) + 1
		var shift := (0.5 if row % 2 == 1 else 0.0) * size.x
		for k in cols:
			var x := k * size.x - shift
			var x0 := clampf(x, 0.0, length)
			var x1 := clampf(x + size.x, 0.0, length)
			if x1 - x0 < 0.08:
				continue
			var center := e0 + ax * ((x0 + x1) * 0.5) + slope * (t0 + 0.5 / rows) + n * (0.05 + 0.012 * (row % 2))
			var tilt := Basis(ax, r.randf_range(-0.04, 0.04)) * Basis(sy, r.randf_range(-0.03, 0.03))
			var b := tilt * Basis(ax, n, sy)
			var c := c0.lerp(c1, r.randf())
			if r.randf() < 0.08:
				c = c.darkened(0.15)
			m.box(Transform3D(b, center - n * 0.02 * (1.0 - t0)), Vector3(x1 - x0 - 0.02, 0.05, slen / rows * 1.25), c, 0.0)


static func _stone_band(m: VDMesh, style: StringName, a: Vector3, b: Vector3, height: float, depth: float, lod: int) -> void:
	var r := m.rng
	var d := b - a
	var len := d.length()
	var x := d / len
	var z := x.cross(Vector3.UP).normalized()
	if lod >= 2:
		m.box(Transform3D(Basis(x, Vector3.UP, z), (a + b) * 0.5 + Vector3.UP * height * 0.5), Vector3(len, height, depth), VDStyle.c(style, "stone"), 0.3)
		return
	var n := ceili(len / 0.42)
	var rows := maxi(1, roundi(height / 0.26))
	for row in rows:
		for i in n + 1:
			var t := (i + (0.5 if row % 2 else 0.0)) / n
			if t > 1.0:
				continue
			var p := a + d * t + Vector3.UP * (row + 0.5) * (height / rows)
			var c := VDStyle.c(style, "stone").lerp(VDStyle.c(style, "stone_dark"), r.randf())
			m.rock(p, Vector3(0.3, height / rows * 0.75, depth * 0.6), 1, c, c.lightened(0.05), 0.1, 6, 0.0)


# ------------------------------------------------------------------ house

static func _house(p: Dictionary, style: StringName, lod: int) -> void:
	var m: VDMesh = p.body
	var W := 6.0
	var D := 4.6
	var H := 2.5
	var base := 0.42
	var pitch := 0.82   # rise per run
	var over := 0.45
	var c_post := VDStyle.c(style, "beam")
	var c0 := VDStyle.c(style, "plank")
	var c1 := VDStyle.c(style, "plank_dark")
	var hw := W * 0.5
	var hd := D * 0.5
	# stone foundation
	_stone_band(m, style, Vector3(-hw - 0.1, 0, hd + 0.1), Vector3(hw + 0.1, 0, hd + 0.1), base, 0.5, lod)
	_stone_band(m, style, Vector3(-hw - 0.1, 0, -hd - 0.1), Vector3(hw + 0.1, 0, -hd - 0.1), base, 0.5, lod)
	_stone_band(m, style, Vector3(-hw - 0.1, 0, -hd), Vector3(-hw - 0.1, 0, hd), base, 0.5, lod)
	_stone_band(m, style, Vector3(hw + 0.1, 0, -hd), Vector3(hw + 0.1, 0, hd), base, 0.5, lod)
	# core of the foundation, a little lower than the stone bands (no coplanar top faces)
	m.box(Transform3D(Basis.IDENTITY, Vector3(0, (base - 0.03) * 0.5, 0)), Vector3(W - 0.04, base - 0.03, D - 0.04), VDStyle.c(style, "stone_dark"), 0.3)
	var y0 := base
	var y1 := base + H
	# door and windows (front +Z): [x0, x1, y0, y1] in wall coordinates (0..W)
	var door := [1.0, 2.1, y0, y0 + 2.0]
	var win1 := [3.3, 4.4, y0 + 0.95, y0 + 1.85]
	var win_side := [1.7, 2.8, y0 + 0.95, y0 + 1.85]
	_plank_wall(m, Vector3(-hw, 0, hd), Vector3.RIGHT, Vector3.BACK, W, y0, y1, c0, c1, 0.24, [door, win1])
	_plank_wall(m, Vector3(hw, 0, -hd), Vector3.LEFT, Vector3.FORWARD, W, y0, y1, c0, c1)
	_plank_wall(m, Vector3(hw, 0, hd), Vector3.FORWARD, Vector3.RIGHT, D, y0, y1, c0, c1, 0.24, [win_side])
	_plank_wall(m, Vector3(-hw, 0, -hd), Vector3.BACK, Vector3.LEFT, D, y0, y1, c0, c1)
	# timber frame: corner posts, sill and top beams, door / window frames
	for sx in [-1, 1]:
		for sz in [-1, 1]:
			_beam(m, Vector3(sx * hw, y0 - 0.05, sz * hd), Vector3(sx * hw, y1 + 0.05, sz * hd), 0.24, 0.24, c_post)
	for z in [hd, -hd]:
		_beam(m, Vector3(-hw - 0.15, y1, z), Vector3(hw + 0.15, y1, z), 0.2, 0.22, c_post)
		_beam(m, Vector3(-hw, y0 + 0.05, z), Vector3(hw, y0 + 0.05, z), 0.16, 0.2, c_post)
	for x in [hw, -hw]:
		_beam(m, Vector3(x, y1, -hd), Vector3(x, y1, hd), 0.2, 0.22, c_post)
	# gable ends: vertical boards in a triangle
	var ridge := y1 + hd * pitch
	for z in [hd + 0.02, -hd - 0.02]:
		var n := 12
		for i in n:
			var x := -hw + (i + 0.5) * W / n
			var top := y1 + (hd - absf(x) / hw * hd) * pitch
			if top - y1 < 0.08:
				continue
			var c := c0.lerp(c1, m.rng.randf())
			m.box(Transform3D(Basis.IDENTITY, Vector3(x, (y1 + top) * 0.5, z)), Vector3(W / n - 0.02, top - y1, 0.07), c, 0.1)
		_beam(m, Vector3(-hw - over * 0.3, y1 - 0.02, z), Vector3(0, ridge, z), 0.16, 0.12, c_post)
		_beam(m, Vector3(hw + over * 0.3, y1 - 0.02, z), Vector3(0, ridge, z), 0.16, 0.12, c_post)
	# front door: planks, iron bands, handle, step
	var dx0 := -hw + float(door[0])
	var dx1 := -hw + float(door[1])
	for i in 5:
		var x := dx0 + (i + 0.5) * (dx1 - dx0) / 5.0
		m.box(Transform3D(Basis.IDENTITY, Vector3(x, y0 + 1.0, hd - 0.02)), Vector3((dx1 - dx0) / 5.0 - 0.015, 1.98, 0.06), c1.lerp(c0, 0.3 + 0.1 * (i % 2)), 0.2)
	for y in [y0 + 0.45, y0 + 1.55]:
		m.box(Transform3D(Basis.IDENTITY, Vector3((dx0 + dx1) * 0.5, y, hd + 0.02)), Vector3(dx1 - dx0 - 0.08, 0.06, 0.02), VDStyle.c(style, "metal"))
	m.box(Transform3D(Basis.IDENTITY, Vector3(dx1 - 0.18, y0 + 1.0, hd + 0.05)), Vector3(0.05, 0.16, 0.05), VDStyle.c(style, "metal_light"))
	_beam(m, Vector3(dx0 - 0.08, y0, hd + 0.03), Vector3(dx0 - 0.08, y0 + 2.1, hd + 0.03), 0.14, 0.12, c_post)
	_beam(m, Vector3(dx1 + 0.08, y0, hd + 0.03), Vector3(dx1 + 0.08, y0 + 2.1, hd + 0.03), 0.14, 0.12, c_post)
	_beam(m, Vector3(dx0 - 0.16, y0 + 2.08, hd + 0.03), Vector3(dx1 + 0.16, y0 + 2.08, hd + 0.03), 0.16, 0.14, c_post)
	m.rock(Vector3((dx0 + dx1) * 0.5, 0.18, hd + 0.45), Vector3(0.75, 0.22, 0.4), 1, VDStyle.c(style, "stone"), VDStyle.c(style, "stone"), 0.0, 6, 0.0)
	# windows: frame, mullions, glowing glass, shutters, flower box
	_window(p, style, Vector3(-hw + (float(win1[0]) + float(win1[1])) * 0.5, (float(win1[2]) + float(win1[3])) * 0.5, hd), Basis.IDENTITY, lod, true)
	_window(p, style, Vector3(hw, (float(win_side[2]) + float(win_side[3])) * 0.5, hd - (float(win_side[0]) + float(win_side[1])) * 0.5), Basis(Vector3.UP, PI * 0.5), lod, false)
	# roof: shingles on both sides + ridge beam + chimney
	var r: VDMesh = p.roof
	var c_r0 := VDStyle.c(style, "roof")
	var c_r1 := VDStyle.c(style, "roof_dark")
	var eave_y := y1 - over * pitch
	_shingles(r, Vector3(-hw - over, eave_y, hd + over), Vector3(hw + over, eave_y, hd + over), Vector3.FORWARD, hd + over, (hd + over) * pitch, c_r0, c_r1, lod)
	_shingles(r, Vector3(hw + over, eave_y, -hd - over), Vector3(-hw - over, eave_y, -hd - over), Vector3.BACK, hd + over, (hd + over) * pitch, c_r0, c_r1, lod)
	_beam(r, Vector3(-hw - over - 0.05, ridge + 0.08, 0), Vector3(hw + over + 0.05, ridge + 0.08, 0), 0.22, 0.2, c_r1.darkened(0.2))
	var chx := hw - 1.1
	if lod < 2:
		for i in 9:
			var y := y1 + 0.4 + i * 0.3
			var c := VDStyle.c(style, "stone").lerp(VDStyle.c(style, "stone_dark"), m.rng.randf())
			r.rock(Vector3(chx, y, -0.75), Vector3(0.36, 0.2, 0.36), 1, c, c, 0.0, 6, 0.0)
	else:
		r.box(Transform3D(Basis.IDENTITY, Vector3(chx, y1 + 1.6, -0.75)), Vector3(0.6, 2.4, 0.6), VDStyle.c(style, "stone"))
	r.box(Transform3D(Basis.IDENTITY, Vector3(chx, y1 + 3.0, -0.75)), Vector3(0.7, 0.12, 0.7), VDStyle.c(style, "stone_dark"))
	p.smoke.append(Vector3(chx, y1 + 3.15, -0.75))
	# props: lantern by the door, woodpile on the side, barrel
	_lantern(p, style, Vector3(dx1 + 0.45, 0, hd + 0.35), 1.75)
	_woodpile(m, style, Transform3D(Basis(Vector3.UP, PI * 0.5), Vector3(-hw - 0.55, 0, 0.4)), lod)
	_barrel(m, style, Vector3(hw + 0.45, 0, hd + 0.2), true)
	p.lights.append([Vector3(-hw + 3.85, y0 + 1.4, hd + 0.6), "window", 0.6, 4.0, true])
	# occlusion: walls + roof (no props), interior footprint
	p.shape = [Vector3(0, (ridge + 0.3) * 0.5, 0), Vector3(hw + over, (ridge + 0.3) * 0.5, hd + over)]
	p.footprint = [Vector3(0, 0, 0), Vector3(hw - 0.1, 2.0, hd - 0.1)]


static func _window(p: Dictionary, style: StringName, center: Vector3, b: Basis, lod: int, flower_box: bool) -> void:
	var m: VDMesh = p.body
	var w := 1.1
	var h := 0.9
	var cf := VDStyle.c(style, "beam")
	var t := Transform3D(b, center)
	var glass: VDMesh = p.glass
	glass.box(t * Transform3D(Basis.IDENTITY, Vector3(0, 0, -0.02)), Vector3(w - 0.1, h - 0.1, 0.03), VDStyle.c(style, "window").darkened(0.45), 0.0, 0.0, 1.0)
	m.box(t * Transform3D(Basis.IDENTITY, Vector3(0, h * 0.5, 0.04)), Vector3(w + 0.12, 0.1, 0.12), cf)
	m.box(t * Transform3D(Basis.IDENTITY, Vector3(0, -h * 0.5, 0.06)), Vector3(w + 0.25, 0.1, 0.18), cf)
	m.box(t * Transform3D(Basis.IDENTITY, Vector3(-w * 0.5, 0, 0.04)), Vector3(0.1, h, 0.12), cf)
	m.box(t * Transform3D(Basis.IDENTITY, Vector3(w * 0.5, 0, 0.04)), Vector3(0.1, h, 0.12), cf)
	if lod < 2:
		m.box(t * Transform3D(Basis.IDENTITY, Vector3(0, 0, 0.02)), Vector3(0.05, h, 0.05), cf)
		m.box(t * Transform3D(Basis.IDENTITY, Vector3(0, 0.05, 0.02)), Vector3(w, 0.05, 0.05), cf)
		# open shutters
		for s in [-1.0, 1.0]:
			var sc := VDStyle.c(style, "plank_dark")
			m.box(t * Transform3D(Basis(Vector3.UP, s * 0.35), Vector3(s * (w * 0.5 + 0.32), 0, 0.15)), Vector3(0.55, h, 0.05), sc, 0.1)
	if flower_box and lod < 2:
		m.box(t * Transform3D(Basis.IDENTITY, Vector3(0, -h * 0.5 - 0.16, 0.2)), Vector3(w, 0.2, 0.22), VDStyle.c(style, "plank_dark"))
		var pl: VDMesh = p.plants
		for i in 5:
			var x := -w * 0.4 + i * w * 0.2
			var key := "flower2" if i % 2 == 0 else "flower3"
			pl.xf = t
			pl.blob(Vector3(x, -h * 0.5 - 0.02, 0.22), Vector3(0.13, 0.1, 0.1), 1, 0.2, [VDStyle.c(style, "leaf_dark"), VDStyle.c(style, "leaf")], 0.4, 0.3)
			pl.blob(Vector3(x + 0.03, -h * 0.5 + 0.06, 0.25), Vector3(0.05, 0.04, 0.05), 0, 0.0, [VDStyle.c(style, key), VDStyle.c(style, key)], 0.4, 0.0)
			pl.xf = Transform3D.IDENTITY


# ------------------------------------------------------------------ forge

static func _forge(p: Dictionary, style: StringName, lod: int) -> void:
	var m: VDMesh = p.body
	var W := 4.4
	var D := 3.4
	var H := 2.4
	var hw := W * 0.5
	var hd := D * 0.5
	var c_post := VDStyle.c(style, "beam")
	# packed floor slab of flat stones
	m.box(Transform3D(Basis.IDENTITY, Vector3(0, 0.06, 0)), Vector3(W + 0.4, 0.12, D + 0.4), VDStyle.c(style, "dirt").darkened(0.35), 0.2)
	# posts and beams (mono-pitch roof, high at the back)
	for sx in [-1, 1]:
		_beam(m, Vector3(sx * hw, 0, hd), Vector3(sx * hw, H, hd), 0.22, 0.22, c_post)
		_beam(m, Vector3(sx * hw, 0, -hd), Vector3(sx * hw, H + 0.8, -hd), 0.22, 0.22, c_post)
		_beam(m, Vector3(sx * hw, H, hd + 0.3), Vector3(sx * hw, H + 0.8, -hd - 0.3), 0.18, 0.18, c_post)
		_beam(m, Vector3(sx * hw, 1.2, hd), Vector3(sx * hw * 0.6, H - 0.05, hd), 0.12, 0.12, c_post)
	_beam(m, Vector3(-hw - 0.2, H, hd), Vector3(hw + 0.2, H, hd), 0.2, 0.22, c_post)
	_beam(m, Vector3(-hw - 0.2, H + 0.8, -hd), Vector3(hw + 0.2, H + 0.8, -hd), 0.2, 0.22, c_post)
	# back wall (lower half planks) for the tool rack
	_plank_wall(m, Vector3(hw, 0.12, -hd + 0.05), Vector3.LEFT, Vector3.BACK, W, 0.12, 1.5, VDStyle.c(style, "plank"), VDStyle.c(style, "plank_dark"))
	p.shape = [Vector3(0, (H + 1.0) * 0.5, 0), Vector3(hw + 0.4, (H + 1.0) * 0.5, hd + 0.45)]
	p.footprint = [Vector3(0, 0, 0), Vector3(hw - 0.1, 2.0, hd - 0.1)]
	var r: VDMesh = p.roof
	_shingles(r, Vector3(-hw - 0.4, H - 0.1, hd + 0.45), Vector3(hw + 0.4, H - 0.1, hd + 0.45), Vector3.FORWARD, D + 0.9, 1.0, VDStyle.c(style, "roof"), VDStyle.c(style, "roof_dark"), lod)
	# hearth: stone block with a glowing coal bed, chimney through the roof
	var hx := -hw + 1.0
	var hz := -hd + 0.75
	if lod < 2:
		for i in 14:
			var a := TAU * i / 14.0
			var c := VDStyle.c(style, "stone").lerp(VDStyle.c(style, "stone_dark"), m.rng.randf())
			m.rock(Vector3(hx + cos(a) * 0.62, 0.42, hz + sin(a) * 0.5), Vector3(0.3, 0.42, 0.3), 1, c, c, 0.0, 6, 0.0)
	m.box(Transform3D(Basis.IDENTITY, Vector3(hx, 0.4, hz)), Vector3(1.2, 0.8, 1.0), VDStyle.c(style, "stone_dark"), 0.4)
	var e: VDMesh = p.ember
	for i in 9:
		var q := Vector3(hx + m.rng.randf_range(-0.38, 0.38), 0.84, hz + m.rng.randf_range(-0.3, 0.3))
		e.blob(q, Vector3(0.14, 0.07, 0.12), 0, 0.2, [VDStyle.c(style, "ember").darkened(0.5), VDStyle.c(style, "ember")], 0.0, 0.2, 1.0)
	p.fires.append([Vector3(hx, 0.86, hz), 0.55])
	p.lights.append([Vector3(hx, 1.4, hz + 0.3), "ember", 1.4, 5.0, false])
	for i in 11:
		var y := 1.0 + i * 0.32
		var s := lerpf(0.42, 0.3, float(i) / 10.0)
		var c := VDStyle.c(style, "stone").lerp(VDStyle.c(style, "stone_dark"), m.rng.randf())
		if lod < 2:
			r.rock(Vector3(hx, y, hz - 0.2), Vector3(s, 0.22, s), 1, c, c, 0.0, 6, 0.0)
	if lod >= 2:
		r.box(Transform3D(Basis.IDENTITY, Vector3(hx, 2.6, hz - 0.2)), Vector3(0.6, 3.4, 0.6), VDStyle.c(style, "stone"))
	p.smoke.append(Vector3(hx, 4.4, hz - 0.2))
	# anvil on a stump
	var ax := 0.4
	var az := 0.2
	m.tube([Vector3(ax, 0, az), Vector3(ax, 0.55, az)], [0.28, 0.25], 8, VDStyle.c(style, "bark_dark"), VDStyle.c(style, "bark"), false)
	m.disc(Vector3(ax, 0.55, az), 0.25, 8, VDStyle.c(style, "plank"), VDStyle.c(style, "plank_dark"), 0.02)
	var cm := VDStyle.c(style, "metal")
	m.box(Transform3D(Basis.IDENTITY, Vector3(ax, 0.62, az)), Vector3(0.34, 0.14, 0.24), cm, 0.2)
	m.box(Transform3D(Basis.IDENTITY, Vector3(ax, 0.73, az)), Vector3(0.2, 0.1, 0.16), cm, 0.2)
	m.box(Transform3D(Basis.IDENTITY, Vector3(ax, 0.84, az)), Vector3(0.6, 0.12, 0.22), VDStyle.c(style, "metal_light").darkened(0.2), 0.1)
	m.tube([Vector3(ax + 0.3, 0.84, az), Vector3(ax + 0.48, 0.82, az)], [0.08, 0.01], 6, cm, cm, true)
	# hammer on the anvil, quench barrel, bellows, tool rack, ingots
	m.box(Transform3D(Basis(Vector3.UP, 0.5), Vector3(ax - 0.05, 0.93, az + 0.02)), Vector3(0.36, 0.04, 0.04), VDStyle.c(style, "beam"))
	m.box(Transform3D(Basis(Vector3.UP, 0.5), Vector3(ax - 0.17, 0.94, az - 0.06)), Vector3(0.08, 0.07, 0.13), VDStyle.c(style, "metal_light"))
	_barrel(m, style, Vector3(hw - 0.55, 0, 0.6), true)
	m.box(Transform3D(Basis(Vector3.BACK, -0.25), Vector3(hx + 0.95, 0.55, hz + 0.1)), Vector3(0.65, 0.22, 0.45), Color.html("6b4a33"), 0.3)
	m.box(Transform3D(Basis(Vector3.BACK, -0.25), Vector3(hx + 0.95, 0.68, hz + 0.1)), Vector3(0.6, 0.05, 0.42), VDStyle.c(style, "beam"))
	_beam(m, Vector3(0.1, 1.15, -hd + 0.12), Vector3(1.9, 1.15, -hd + 0.12), 0.08, 0.08, VDStyle.c(style, "beam"))
	for i in 4:
		var x := 0.35 + i * 0.42
		m.box(Transform3D(Basis.IDENTITY, Vector3(x, 0.92, -hd + 0.16)), Vector3(0.04, 0.42, 0.03), VDStyle.c(style, "beam"))
		m.box(Transform3D(Basis.IDENTITY, Vector3(x, 0.68, -hd + 0.17)), Vector3(0.14 if i % 2 == 0 else 0.06, 0.1, 0.05), VDStyle.c(style, "metal_light").darkened(0.15))
	for i in 3:
		m.box(Transform3D(Basis(Vector3.UP, 0.1 * i), Vector3(hw - 0.6, 0.18 + i * 0.07, -hd + 0.5)), Vector3(0.3, 0.06, 0.12), Color.html("c98a52") if i < 2 else VDStyle.c(style, "metal_light"))
	# grindstone
	m.xf = Transform3D(Basis(Vector3.BACK, PI * 0.5), Vector3(hw + 0.6, 0.55, -0.5))
	m.lathe(Vector3.ZERO, [[-0.08, 0.0], [-0.08, 0.38], [0.08, 0.38], [0.08, 0.0]], 12, VDStyle.c(style, "stone"), VDStyle.c(style, "stone_dark"))
	m.xf = Transform3D.IDENTITY
	_beam(m, Vector3(hw + 0.6, 0, -0.75), Vector3(hw + 0.6, 0.6, -0.75), 0.1, 0.1, VDStyle.c(style, "beam"))
	_beam(m, Vector3(hw + 0.6, 0, -0.25), Vector3(hw + 0.6, 0.6, -0.25), 0.1, 0.1, VDStyle.c(style, "beam"))


# ------------------------------------------------------------------ garden

static func _garden(p: Dictionary, style: StringName, lod: int) -> void:
	var m: VDMesh = p.body
	var pl: VDMesh = p.plants
	var W := 5.0
	var D := 3.8
	var hw := W * 0.5
	var hd := D * 0.5
	_fence_line(m, style, Vector3(-hw, 0, -hd), Vector3(hw, 0, -hd), lod)
	_fence_line(m, style, Vector3(-hw, 0, hd), Vector3(-0.6, 0, hd), lod)
	_fence_line(m, style, Vector3(0.6, 0, hd), Vector3(hw, 0, hd), lod)
	_fence_line(m, style, Vector3(-hw, 0, -hd), Vector3(-hw, 0, hd), lod)
	_fence_line(m, style, Vector3(hw, 0, -hd), Vector3(hw, 0, hd), lod)
	# three raised beds: seedlings, growing radish (wet soil), ripe wheat
	var r := m.rng
	for b in 3:
		var z := -hd + 0.75 + b * 1.15
		var wet := b == 1
		var cs := VDStyle.c(style, "soil_wet" if wet else "soil")
		m.box(Transform3D(Basis.IDENTITY, Vector3(0, 0.08, z)), Vector3(W - 0.8, 0.16, 0.8), VDStyle.c(style, "plank_dark"), 0.3)
		for f in 2:
			var fz := z - 0.18 + f * 0.36
			m.tube([Vector3(-hw + 0.45, 0.16, fz), Vector3(hw - 0.45, 0.16, fz)], [0.17, 0.17], 6, cs.darkened(0.05), cs, false)
			if lod >= 2:
				continue
			var n := 9
			for k in n:
				var x := -hw + 0.65 + k * (W - 1.3) / (n - 1)
				var q := Vector3(x + r.randf_range(-0.05, 0.05), 0.28, fz)
				match b:
					0:
						for leaf in 2:
							var a := leaf * PI + r.randf()
							pl.blob(q + Vector3(cos(a) * 0.05, 0.03, sin(a) * 0.05), Vector3(0.06, 0.02, 0.035), 0, 0.0, [VDStyle.c(style, "crop"), VDStyle.c(style, "crop").lightened(0.15)], 0.8, 0.1)
					1:
						for leaf in 4:
							var a := leaf * TAU / 4.0 + r.randf()
							var d := Vector3(cos(a), 0, sin(a))
							pl.blade(q, d, 0.28, 0.1, VDStyle.c(style, "crop").darkened(0.2), VDStyle.c(style, "crop").lightened(0.1), 0.6, 2)
						pl.blob(q + Vector3(0, -0.02, 0), Vector3(0.06, 0.05, 0.06), 0, 0.0, [VDStyle.c(style, "radish"), VDStyle.c(style, "radish").lightened(0.15)], 0.0, 0.0)
					2:
						for s in 3:
							var off := Vector3(r.randf_range(-0.06, 0.06), 0, r.randf_range(-0.06, 0.06))
							var hgt := r.randf_range(0.55, 0.75)
							pl.blade(q + off, Vector3(1, 0, 0.3), hgt, 0.035, VDStyle.c(style, "crop_ripe").darkened(0.25), VDStyle.c(style, "crop_ripe"), 0.15, 2)
							pl.blob(q + off + Vector3(0.02, hgt, 0.01), Vector3(0.03, 0.09, 0.03), 0, 0.0, [VDStyle.c(style, "crop_ripe"), VDStyle.c(style, "crop_ripe").lightened(0.2)], 1.0, 0.0)
	# watering can, basket of radish, sign post
	var cw := VDStyle.c(style, "metal_light").darkened(0.1)
	m.lathe(Vector3(hw - 0.6, 0, hd + 0.5), [[0, 0.0], [0.0, 0.14], [0.24, 0.13], [0.26, 0.0]], 10, cw, cw.lightened(0.1))
	m.tube([Vector3(hw - 0.48, 0.08, hd + 0.5), Vector3(hw - 0.25, 0.3, hd + 0.5)], [0.03, 0.02], 5, cw, cw, true)
	m.tube([Vector3(hw - 0.7, 0.25, hd + 0.5), Vector3(hw - 0.6, 0.36, hd + 0.5), Vector3(hw - 0.5, 0.25, hd + 0.5)], 0.015, 4, cw, cw)
	m.lathe(Vector3(-hw + 0.7, 0, hd + 0.5), [[0, 0.0], [0.0, 0.18], [0.2, 0.24], [0.21, 0.0]], 10, VDStyle.c(style, "rope").darkened(0.1), VDStyle.c(style, "rope"))
	for i in 5:
		pl.blob(Vector3(-hw + 0.7 + r.randf_range(-0.1, 0.1), 0.22, hd + 0.5 + r.randf_range(-0.1, 0.1)), Vector3.ONE * 0.06, 0, 0.0, [VDStyle.c(style, "radish"), VDStyle.c(style, "radish")], 0.0, 0.0)
	_beam(m, Vector3(-0.9, 0, hd + 0.15), Vector3(-0.9, 1.1, hd + 0.15), 0.08, 0.08, VDStyle.c(style, "beam"))
	m.box(Transform3D(Basis.IDENTITY, Vector3(-0.9, 1.0, hd + 0.2)), Vector3(0.5, 0.3, 0.04), VDStyle.c(style, "plank"))


static func _fence_line(m: VDMesh, style: StringName, a: Vector3, b: Vector3, lod: int) -> void:
	var d := b - a
	var len := d.length()
	var n := maxi(1, ceili(len / 1.25))
	var c := VDStyle.c(style, "beam")
	for i in n + 1:
		var q := a + d * (float(i) / n)
		var tilt := Basis(Vector3.BACK, m.rng.randf_range(-0.05, 0.05))
		m.box(Transform3D(tilt, q + Vector3(0, 0.45, 0)), Vector3(0.1, 0.9, 0.1), c.darkened(0.05), 0.4)
	for y in [0.35, 0.72]:
		_beam(m, a + Vector3(0, y, 0), b + Vector3(0, y + m.rng.randf_range(-0.03, 0.03), 0), 0.06, 0.09, VDStyle.c(style, "plank").lerp(c, 0.4))
	if lod >= 2:
		return


# ------------------------------------------------------------------ dock and boat

static func _dock(p: Dictionary, style: StringName, lod: int) -> void:
	var m: VDMesh = p.body
	var L := 6.0   # along +X from the shore at x = 0
	var W := 1.5
	var deck := 0.35
	var c_post := VDStyle.c(style, "beam")
	var r := m.rng
	for i in 4:
		var x := 0.6 + i * (L - 0.8) / 3.0
		for s in [-1.0, 1.0]:
			m.tube([Vector3(x, -1.4, s * (W * 0.5 - 0.05)), Vector3(x, deck + (0.45 if i == 3 else 0.05), s * (W * 0.5 - 0.05))], [0.11, 0.1], 7 if lod == 0 else 5, VDStyle.c(style, "bark_dark").darkened(0.3), c_post, true)
	for s in [-1.0, 1.0]:
		_beam(m, Vector3(0, deck - 0.12, s * (W * 0.5 - 0.05)), Vector3(L, deck - 0.12, s * (W * 0.5 - 0.05)), 0.12, 0.16, c_post)
	var nb := int(L / 0.24)
	for i in nb:
		var x := 0.12 + i * 0.24
		var c := VDStyle.c(style, "plank").lerp(VDStyle.c(style, "plank_dark"), r.randf() * 0.8)
		m.box(Transform3D(Basis(Vector3.RIGHT, r.randf_range(-0.01, 0.01)), Vector3(x, deck, r.randf_range(-0.03, 0.03))), Vector3(0.21, 0.05, W + r.randf_range(-0.05, 0.1)), c, 0.1)
	# rope on the end posts, ladder, crates, bucket, fishing rod and the lantern
	for s in [-1.0, 1.0]:
		m.tube([Vector3(L - 0.2 + 0.0, deck + 0.35, s * (W * 0.5 - 0.05) - 0.12), Vector3(L - 0.2, deck + 0.35, s * (W * 0.5 - 0.05) + 0.12)], 0.035, 5, VDStyle.c(style, "rope"), VDStyle.c(style, "rope"))
	for k in 4:
		m.box(Transform3D(Basis.IDENTITY, Vector3(L + 0.05, deck - 0.3 - k * 0.3, 0.0)), Vector3(0.06, 0.05, 0.5), c_post)
	_crate(m, style, Transform3D(Basis(Vector3.UP, 0.2), Vector3(1.0, deck + 0.28, -0.35)))
	_crate(m, style, Transform3D(Basis(Vector3.UP, -0.15), Vector3(1.05, deck + 0.78, -0.33)).scaled_local(Vector3.ONE * 0.75))
	m.lathe(Vector3(1.9, deck + 0.03, 0.4), [[0, 0.0], [0.0, 0.14], [0.28, 0.17], [0.29, 0.0]], 10, VDStyle.c(style, "plank_dark"), VDStyle.c(style, "plank"))
	m.tube([Vector3(1.6, deck + 0.05, 0.55), Vector3(2.4, deck + 1.3, 0.62), Vector3(3.3, deck + 2.0, 0.66)], [0.025, 0.018, 0.008], 4, VDStyle.c(style, "bark"), VDStyle.c(style, "bark_dark"))
	_lantern(p, style, Vector3(L - 0.3, deck, -W * 0.5 + 0.12), 1.4)


static func _boat(m: VDMesh, style: StringName, lod: int) -> void:
	# hull lofted from U-shaped sections along X (bow at +X), inner surface + thwarts
	var stations := 9 if lod == 0 else 6
	var L := 3.2
	var pts_per := 7
	var outer := []
	var inner := []
	var c0 := VDStyle.c(style, "plank")
	var c1 := VDStyle.c(style, "plank_dark")
	var cin := VDStyle.c(style, "plank").darkened(0.15)
	for i in stations:
		var t := float(i) / (stations - 1)
		var x := (t - 0.5) * L
		var bw := 0.72 * sin(PI * clampf(t * 0.95 + 0.03, 0.0, 1.0)) ** 0.7
		var depth := 0.48 - 0.1 * absf(t - 0.4)
		var top := 0.55 + 0.16 * pow(absf(t - 0.45) * 2.0, 2.0)
		var ro := []
		var ri := []
		for k in pts_per:
			var a := PI * k / (pts_per - 1)   # 0 = port top, PI = starboard top
			var z := cos(a) * bw
			var y := top - sin(a) * depth - (1.0 - absf(cos(a))) * 0.05
			var n := Vector3(0, -sin(a), cos(a)).normalized()
			var band := (k % 2 == 0)
			var co := c0 if band else c1
			co.a = 0.8 + 0.2 * absf(cos(a))
			ro.append(m._add(Vector3(x, y, z), n, co))
			var ci := cin
			ci.a = 0.6
			ri.append(m._add(Vector3(x, y + 0.04, z * 0.9), -n, ci))
		outer.append(ro)
		inner.append(ri)
	for i in stations - 1:
		for k in pts_per - 1:
			m.tri(outer[i][k], outer[i + 1][k], outer[i][k + 1])
			m.tri(outer[i][k + 1], outer[i + 1][k], outer[i + 1][k + 1])
			m.tri(inner[i][k], inner[i][k + 1], inner[i + 1][k])
			m.tri(inner[i][k + 1], inner[i + 1][k + 1], inner[i + 1][k])
	# gunwale rims, thwarts, oars
	for s in [-1.0, 1.0]:
		var rim := []
		for i in stations:
			var t := float(i) / (stations - 1)
			var x := (t - 0.5) * L
			var bw := 0.72 * sin(PI * clampf(t * 0.95 + 0.03, 0.0, 1.0)) ** 0.7
			rim.append(Vector3(x, 0.57 + 0.16 * pow(absf(t - 0.45) * 2.0, 2.0), s * bw))
		m.tube(rim, 0.04, 5, c1, c1, false)
	for x in [-0.5, 0.45]:
		m.box(Transform3D(Basis.IDENTITY, Vector3(x, 0.42, 0)), Vector3(0.26, 0.05, 1.3), c0, 0.2)
	m.box(Transform3D(Basis(Vector3.UP, 0.12), Vector3(0.1, 0.5, 0.25)), Vector3(2.2, 0.04, 0.09), VDStyle.c(style, "beam"))


# ------------------------------------------------------------------ camp props

static func _campfire(p: Dictionary, style: StringName, burning: bool, lod: int) -> void:
	var m: VDMesh = p.body
	var r := m.rng
	var n := 9 if lod < 2 else 7
	for i in n:
		var a := TAU * i / n + r.randf_range(-0.1, 0.1)
		var c := VDStyle.c(style, "stone").lerp(VDStyle.c(style, "stone_dark"), r.randf())
		if not burning:
			c = c.darkened(0.15)
		m.rock(Vector3(cos(a) * 0.62, 0.1, sin(a) * 0.62), Vector3(0.24, 0.2, 0.22), 1, c, c.darkened(0.1), 0.0, 6, 0.0)
	m.disc(Vector3(0, 0.02, 0), 0.55, 10, Color.html("3a3634") if burning else Color.html("8f8a86"), Color.html("5a5450"), 0.1)
	var cb := VDStyle.c(style, "bark_dark") if burning else Color.html("2b2624")
	var ct := VDStyle.c(style, "bark") if burning else Color.html("3e3632")
	if burning:
		for i in 5:
			var a := TAU * i / 5.0 + 0.3
			var d := Vector3(cos(a), 0, sin(a))
			m.tube([d * 0.45 + Vector3(0, 0.05, 0), d * 0.08 + Vector3(0, 0.55, 0)], [0.07, 0.05], 6, cb, ct, true)
		var e: VDMesh = p.ember
		for i in 8:
			e.blob(Vector3(r.randf_range(-0.25, 0.25), 0.06, r.randf_range(-0.25, 0.25)), Vector3(0.12, 0.05, 0.1), 0, 0.2, [VDStyle.c(style, "ember").darkened(0.4), VDStyle.c(style, "ember")], 0.0, 0.2, 1.0)
		p.fires.append([Vector3(0, 0.08, 0), 1.0])
		p.lights.append([Vector3(0, 0.9, 0), "ember", 1.8, 7.0, false])
	else:
		for i in 4:
			var a := TAU * i / 4.0 + 0.7
			var d := Vector3(cos(a), 0, sin(a))
			m.tube([d * 0.4 + Vector3(0, 0.06, 0), d * -0.15 + Vector3(0, 0.1, 0)], [0.07, 0.05], 6, cb, ct, true)
		p.smoke.append(Vector3(0, 0.2, 0))
	# log seats
	for k in 2:
		var a := 2.3 + k * 1.6
		var q := Vector3(cos(a) * 1.5, 0.2, sin(a) * 1.5)
		var t := Vector3(-sin(a), 0, cos(a)) * 0.55
		m.tube([q - t, q + t], [0.2, 0.19], 8, VDStyle.c(style, "bark_dark"), VDStyle.c(style, "bark"), false)
		m.xf = Transform3D(Basis.looking_at(t.normalized()), q + t)
		m.disc(Vector3.ZERO, 0.17, 8, VDStyle.c(style, "plank").lightened(0.15), VDStyle.c(style, "plank"), 0.02)
		m.xf = Transform3D.IDENTITY


static func _lantern(p: Dictionary, style: StringName, at: Vector3, height: float) -> void:
	var m: VDMesh = p.body
	var c := VDStyle.c(style, "beam")
	var top := at + Vector3(0, height, 0)
	m.box(Transform3D(Basis.IDENTITY, at + Vector3(0, height * 0.5, 0)), Vector3(0.1, height, 0.1), c, 0.3)
	m.box(Transform3D(Basis.IDENTITY, top + Vector3(0.18, 0.0, 0)), Vector3(0.42, 0.07, 0.07), c)
	var lp := top + Vector3(0.32, -0.25, 0)
	var cm := VDStyle.c(style, "metal")
	m.lathe(lp, [[0.2, 0.0], [0.18, 0.1], [0.12, 0.13], [0.11, 0.0]], 6, cm, cm.lightened(0.1))
	m.lathe(lp, [[-0.02, 0.0], [-0.02, 0.1], [0.0, 0.1], [0.0, 0.0]], 6, cm, cm)
	(p.glass as VDMesh).lathe(lp, [[0.0, 0.075], [0.06, 0.09], [0.12, 0.075]], 6, VDStyle.c(style, "window").darkened(0.3), VDStyle.c(style, "window").darkened(0.3), 1.0)
	m.tube([top + Vector3(0.32, 0, 0), lp + Vector3(0, 0.2, 0)], 0.01, 4, cm, cm)
	p.lights.append([lp + Vector3(0, 0.05, 0), "window", 0.9, 5.0, true])


static func _woodpile(m: VDMesh, style: StringName, t: Transform3D, lod: int) -> void:
	var old := m.xf
	m.xf = t
	var rows := [5, 4, 3]
	var sides := 6 if lod == 0 else 5
	for row in 3:
		for k in rows[row]:
			var z: float = (k - (rows[row] - 1) * 0.5) * 0.26
			var y := 0.13 + row * 0.22
			m.tube([Vector3(-0.55, y, z), Vector3(0.55, y, z)], [0.12, 0.12], sides, VDStyle.c(style, "bark_dark"), VDStyle.c(style, "bark"), false)
			m.xf = t * Transform3D(Basis(Vector3.BACK, -PI * 0.5), Vector3(0.55, y, z))
			m.disc(Vector3.ZERO, 0.11, sides, VDStyle.c(style, "plank").lightened(0.25), VDStyle.c(style, "plank"), 0.02)
			m.xf = t
	m.xf = old


static func _barrel(m: VDMesh, style: StringName, at: Vector3, water: bool) -> void:
	var c0 := VDStyle.c(style, "plank_dark")
	var c1 := VDStyle.c(style, "plank")
	m.lathe(at, [[0.0, 0.0], [0.0, 0.27], [0.15, 0.31], [0.4, 0.33], [0.65, 0.31], [0.8, 0.27], [0.8, 0.0]], 12, c0, c1)
	for y in [0.12, 0.68]:
		m.lathe(at + Vector3(0, y, 0), [[-0.03, 0.305], [0.03, 0.305]], 12, VDStyle.c(style, "metal"), VDStyle.c(style, "metal"))
	if water:
		m.disc(at + Vector3(0, 0.74, 0), 0.25, 10, VDStyle.c(style, "water_deep"), VDStyle.c(style, "water_shallow").darkened(0.3), 0.0)


static func _crate(m: VDMesh, style: StringName, t: Transform3D) -> void:
	var c := VDStyle.c(style, "plank")
	m.box(t, Vector3(0.55, 0.55, 0.55), c, 0.25)
	var b := VDStyle.c(style, "beam")
	for s in [-1.0, 1.0]:
		m.box(t * Transform3D(Basis.IDENTITY, Vector3(0, 0, s * 0.285)), Vector3(0.58, 0.08, 0.02), b)
		m.box(t * Transform3D(Basis(Vector3.BACK, 0.78), Vector3(0, 0, s * 0.285)), Vector3(0.7, 0.07, 0.02), b)
