class_name OLMeshBuilder
extends RefCounted
## Procedural static-mesh builder of the ocean library.
## Flat-shaded triangles with vertex colours; COLOR.a = 1 - glow (emission strength).
## Geometry is collected per surface (= shared material, see OLMaterials.SURFACES) and committed
## into one ArrayMesh with one surface per material used.
##
## Noise displacement is a pure function of the position, so shared vertices stay welded.

var xform := Transform3D.IDENTITY
var glow := 0.0               ## 0..1 emission of following geometry
var rng: RandomNumberGenerator
var noise: FastNoiseLite
var shade := 0.07              ## per-face brightness jitter
var anim := Vector2.ZERO      ## UV2 animation weights of following geometry (see shaders: sway / wiggle / pulse / flutter)
var anim_fn: Callable         ## optional per-vertex weights: anim_fn(local_pos) -> Vector2 (overrides anim; seamless gradients)
var lights: Array = []        ## [{pos, color, energy, range, priority}] attached point lights
var emitters: Array = []      ## [{kind, pos, extent}] particle hints (drip, ember, spore, snow, mote)
var _surf: StringName = &"solid"
var _data := {}


func _init(seed_value := 0) -> void:
	rng = RandomNumberGenerator.new()
	rng.seed = seed_value
	noise = FastNoiseLite.new()
	noise.seed = seed_value
	noise.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
	noise.frequency = 1.0
	use(&"solid")


## Switches the surface (material) following geometry goes to.
func use(surface: StringName) -> void:
	_surf = surface
	if not _data.has(surface):
		_data[surface] = {"pos": PackedVector3Array(), "nrm": PackedVector3Array(), "col": PackedColorArray(), "uv": PackedVector2Array(), "uv2": PackedVector2Array()}


func _push(p: Vector3, n: Vector3, c: Color) -> void:
	var d: Dictionary = _data[_surf]
	var wp := xform * p
	d.pos.append(wp)
	d.nrm.append((xform.basis * n).normalized())
	c.a = 1.0 - glow
	d.col.append(c)
	d.uv.append(Vector2(wp.x, wp.z))
	d.uv2.append(anim_fn.call(p) if anim_fn.is_valid() else anim)


## Triangle, counter-clockwise seen from outside.
func tri(a: Vector3, b: Vector3, c: Vector3, col: Color, cb: Variant = null, cc: Variant = null) -> void:
	var n := (b - a).cross(c - a)
	if n.length_squared() < 1e-14:
		return
	n = n.normalized()
	var k := 1.0 + (rng.randf_range(-shade, shade) if shade > 0.0 else 0.0)
	var c1 := Color(col.r * k, col.g * k, col.b * k)
	var c2: Color = (cb as Color) if cb != null else col
	var c3: Color = (cc as Color) if cc != null else col
	c2 = Color(c2.r * k, c2.g * k, c2.b * k)
	c3 = Color(c3.r * k, c3.g * k, c3.b * k)
	# Godot front faces are clockwise: emit a, c, b
	_push(a, n, c1)
	_push(c, n, c3)
	_push(b, n, c2)


## Triangle whose front faces away from `inside`.
func tri_out(a: Vector3, b: Vector3, c: Vector3, inside: Vector3, col: Color, cb: Variant = null, cc: Variant = null) -> void:
	if (b - a).cross(c - a).dot((a + b + c) / 3.0 - inside) < 0.0:
		tri(a, c, b, col, cc, cb)
	else:
		tri(a, b, c, col, cb, cc)


func quad(a: Vector3, b: Vector3, c: Vector3, d: Vector3, col: Color, col2: Variant = null) -> void:
	var c2: Color = (col2 as Color) if col2 != null else col
	tri(a, b, c, col, col, c2)
	tri(a, c, d, col, c2, c2)


## Double-sided polygon fan.
func flat(points: PackedVector3Array, col: Color, col_back: Variant = null) -> void:
	var cb: Color = (col_back as Color) if col_back != null else col
	for i in range(1, points.size() - 1):
		tri(points[0], points[i], points[i + 1], col)
		tri(points[0], points[i + 1], points[i], cb)


# ---------------------------------------------------------------- noise

## Scalar noise in [-1, 1] at p (deterministic per builder seed).
func n3(p: Vector3, freq := 1.0) -> float:
	return noise.get_noise_3d(p.x * freq * 10.0, p.y * freq * 10.0, p.z * freq * 10.0)


## Point pushed along dir by amp * noise (welded: depends only on p).
func bump(p: Vector3, dir: Vector3, amp: float, freq := 1.0) -> Vector3:
	return p + dir * amp * n3(p, freq)


# ---------------------------------------------------------------- primitives

## Noisy ellipsoid ("rock"). floor_cut: vertices below center.y - radii.y * floor_cut are flattened
## onto that plane (rocks sit flat). Colours blend bottom -> top.
func blob(center: Vector3, radii: Vector3, segs: int, rings: int, amp: float, freq: float, col_bottom: Color, col_top: Color, basis := Basis.IDENTITY, floor_y := -INF) -> void:
	var grid := []
	for r in rings + 1:
		var v := float(r) / rings
		var phi := PI * v
		var row := []
		for s in segs:
			var th := TAU * float(s) / segs
			var dir := Vector3(sin(phi) * cos(th), cos(phi), sin(phi) * sin(th))
			var p := Vector3(dir.x * radii.x, dir.y * radii.y, dir.z * radii.z)
			if r > 0 and r < rings:
				p = bump(p, dir, amp, freq)
			p = center + basis * p
			if p.y < floor_y:
				p.y = floor_y
			row.append(p)
		grid.append(row)
	for r in rings:
		var ca := col_top.lerp(col_bottom, float(r) / rings)
		var cb := col_top.lerp(col_bottom, float(r + 1) / rings)
		for s in segs:
			var s1 := (s + 1) % segs
			var a: Vector3 = grid[r][s]
			var b: Vector3 = grid[r][s1]
			var c: Vector3 = grid[r + 1][s1]
			var d: Vector3 = grid[r + 1][s]
			if r > 0:
				tri_out(a, b, c, center, ca, ca, cb)
			if r < rings - 1:
				tri_out(a, c, d, center, ca, cb, cb)


## Tapered noisy spike from base to tip (stalactites, stalagmites, icicles, spires).
## cols: colours from base to tip (any count). twist in radians over the length.
func spike(base: Vector3, tip: Vector3, r0: float, sides: int, rings: int, cols: Array, amp := 0.0, twist := 0.0, r_profile: Callable = Callable()) -> void:
	var axis := tip - base
	var len := axis.length()
	var dir := axis / maxf(len, 1e-5)
	var side := (Vector3.FORWARD if absf(dir.y) > 0.9 else Vector3.UP).cross(dir).normalized()
	var up := dir.cross(side)
	var prev := []
	var first := []
	for r in rings + 1:
		var t := float(r) / rings
		var rad: float = r0 * (float(r_profile.call(t)) if r_profile.is_valid() else (1.0 - t))
		var c := base + axis * t
		var ring := []
		for s in sides:
			var a := TAU * float(s) / sides + twist * t
			var off := side * cos(a) + up * sin(a)
			var p := c + off * rad
			if amp > 0.0 and r < rings:
				p = bump(p, off, amp * rad, 1.6)
			ring.append(p)
		var col: Color = _ramp(cols, t)
		var pcol: Color = _ramp(cols, float(r - 1) / rings)
		if r > 0:
			for s in sides:
				var s1 := (s + 1) % sides
				var mid := base + axis * ((float(r) - 0.5) / rings)
				tri_out(prev[s], prev[s1], ring[s1], mid, pcol, pcol, col)
				tri_out(prev[s], ring[s1], ring[s], mid, pcol, col, col)
		if r == 0:
			first = ring
		prev = ring
	_cap(first, base, base - dir, cols[0])
	if r_profile.is_valid() and float(r_profile.call(1.0)) > 0.01:
		_cap(prev, tip, tip + dir, cols[cols.size() - 1])


func _ramp(cols: Array, t: float) -> Color:
	if cols.size() == 1:
		return cols[0]
	t = clampf(t, 0.0, 1.0) * (cols.size() - 1)
	var i := mini(int(t), cols.size() - 2)
	return (cols[i] as Color).lerp(cols[i + 1], t - i)


## Crystal: hexagonal (or n-sided) prism with a pointed tip, along dir from base.
func prism(base: Vector3, dir: Vector3, r: float, length: float, sides: int, col: Color, col_tip: Color, tip_frac := 0.28, skew := 0.0) -> void:
	dir = dir.normalized()
	var side := (Vector3.FORWARD if absf(dir.y) > 0.9 else Vector3.UP).cross(dir).normalized()
	var up := dir.cross(side)
	var body := length * (1.0 - tip_frac)
	var tip := base + dir * length + side * skew * r
	var r0 := []
	var r1 := []
	for s in sides:
		var a := TAU * float(s) / sides + 0.3
		var off := side * cos(a) + up * sin(a)
		r0.append(base + off * r * 0.92)
		r1.append(base + dir * body + off * r)
	var mid := base + dir * body * 0.5
	for s in sides:
		var s1 := (s + 1) % sides
		tri_out(r0[s], r0[s1], r1[s1], mid, col, col, col.lerp(col_tip, 0.4))
		tri_out(r0[s], r1[s1], r1[s], mid, col, col.lerp(col_tip, 0.4), col.lerp(col_tip, 0.4))
		tri_out(r1[s], r1[s1], tip, mid, col.lerp(col_tip, 0.4), col.lerp(col_tip, 0.4), col_tip)
	_cap(r0, base, base - dir, col.darkened(0.3))


## Tube through points; radii float or Vector2; cols per point.
func tube(points: PackedVector3Array, radii: Array, cols: Array, sides: int, cap_start := true, cap_end := true, up_hint := Vector3.FORWARD) -> void:
	var n := points.size()
	var rings := []
	for i in n:
		var d: Vector3
		if i == 0:
			d = points[1] - points[0]
		elif i == n - 1:
			d = points[n - 1] - points[n - 2]
		else:
			d = points[i + 1] - points[i - 1]
		d = d.normalized()
		var side := up_hint.cross(d)
		if side.length_squared() < 1e-6:
			side = Vector3.RIGHT.cross(d)
		side = side.normalized()
		var up := d.cross(side).normalized()
		var rad: Variant = radii[mini(i, radii.size() - 1)]
		var rx: float = rad.x if rad is Vector2 else float(rad)
		var rz: float = rad.y if rad is Vector2 else float(rad)
		var ring := []
		for s in sides:
			var a := TAU * float(s) / sides
			ring.append(points[i] + side * cos(a) * rx + up * sin(a) * rz)
		rings.append(ring)
	for i in n - 1:
		var ca: Color = cols[mini(i, cols.size() - 1)]
		var cb: Color = cols[mini(i + 1, cols.size() - 1)]
		var mid := (points[i] + points[i + 1]) * 0.5
		for s in sides:
			var s1 := (s + 1) % sides
			tri_out(rings[i][s], rings[i][s1], rings[i + 1][s1], mid, ca, ca, cb)
			tri_out(rings[i][s], rings[i + 1][s1], rings[i + 1][s], mid, ca, cb, cb)
	if cap_start:
		_cap(rings[0], points[0], points[0] + (points[0] - points[1]).normalized(), cols[0])
	if cap_end:
		_cap(rings[n - 1], points[n - 1], points[n - 1] + (points[n - 1] - points[n - 2]).normalized(), cols[cols.size() - 1])


func cylinder(base: Vector3, top: Vector3, r0: float, r1: float, sides: int, col0: Color, col1: Color, caps := true) -> void:
	tube(PackedVector3Array([base, top]), [r0, r1], [col0, col1], sides, caps, caps, Vector3.FORWARD if absf((top - base).normalized().y) > 0.9 else Vector3.UP)


func _cap(ring: Array, center: Vector3, outward: Vector3, col: Color) -> void:
	for s in ring.size():
		var a: Vector3 = ring[s]
		var b: Vector3 = ring[(s + 1) % ring.size()]
		tri_out(a, b, center, center + (center - outward), col)


## Axis-aligned (then basis-rotated) box. col_top for the +Y face.
func box(center: Vector3, size: Vector3, col: Color, basis := Basis.IDENTITY, col_top: Variant = null) -> void:
	var h := size * 0.5
	var ct: Color = (col_top as Color) if col_top != null else col.lightened(0.06)
	var faces := [
		[Vector3(0, 1, 0), [Vector3(-1, 1, -1), Vector3(1, 1, -1), Vector3(1, 1, 1), Vector3(-1, 1, 1)], ct],
		[Vector3(0, -1, 0), [Vector3(-1, -1, -1), Vector3(-1, -1, 1), Vector3(1, -1, 1), Vector3(1, -1, -1)], col.darkened(0.25)],
		[Vector3(1, 0, 0), [Vector3(1, -1, -1), Vector3(1, -1, 1), Vector3(1, 1, 1), Vector3(1, 1, -1)], col],
		[Vector3(-1, 0, 0), [Vector3(-1, -1, -1), Vector3(-1, 1, -1), Vector3(-1, 1, 1), Vector3(-1, -1, 1)], col.darkened(0.06)],
		[Vector3(0, 0, 1), [Vector3(-1, -1, 1), Vector3(-1, 1, 1), Vector3(1, 1, 1), Vector3(1, -1, 1)], col.darkened(0.03)],
		[Vector3(0, 0, -1), [Vector3(-1, -1, -1), Vector3(1, -1, -1), Vector3(1, 1, -1), Vector3(-1, 1, -1)], col.darkened(0.09)],
	]
	for f in faces:
		var q := []
		for v in f[1]:
			q.append(center + basis * (Vector3(v.x * h.x, v.y * h.y, v.z * h.z)))
		var c: Color = f[2]
		tri_out(q[0], q[1], q[2], center, c)
		tri_out(q[0], q[2], q[3], center, c)


## Horizontal disc (top-facing, or bottom-facing when down).
func disc(center: Vector3, r: float, sides: int, col: Color, col_edge: Variant = null, down := false) -> void:
	var ce: Color = (col_edge as Color) if col_edge != null else col
	for s in sides:
		var a0 := TAU * float(s) / sides
		var a1 := TAU * float(s + 1) / sides
		var p0 := center + Vector3(cos(a0), 0, sin(a0)) * r
		var p1 := center + Vector3(cos(a1), 0, sin(a1)) * r
		tri_out(center, p0, p1, center + (Vector3.UP if down else Vector3.DOWN), col, ce, ce)


## Torus around `basis.y` axis (rings, wheels, portals).
func torus(center: Vector3, R: float, r: float, segs: int, sides: int, col: Color, basis := Basis.IDENTITY, col_in: Variant = null) -> void:
	var ci: Color = (col_in as Color) if col_in != null else col
	var grid := []
	for i in segs:
		var a := TAU * float(i) / segs
		var c := Vector3(cos(a), 0, sin(a)) * R
		var row := []
		for j in sides:
			var b := TAU * float(j) / sides
			var off := Vector3(cos(a), 0, sin(a)) * cos(b) * r + Vector3.UP * sin(b) * r
			row.append(center + basis * (c + off))
		grid.append(row)
	for i in segs:
		var i1 := (i + 1) % segs
		var ac := center + basis * (Vector3(cos(TAU * (i + 0.5) / segs), 0, sin(TAU * (i + 0.5) / segs)) * R)
		for j in sides:
			var j1 := (j + 1) % sides
			var outer := cos(TAU * (j + 0.5) / sides) > 0.0
			var c: Color = col if outer else ci
			tri_out(grid[i][j], grid[i1][j], grid[i1][j1], ac, c)
			tri_out(grid[i][j], grid[i1][j1], grid[i][j1], ac, c)


## Height-field grid over size (x, z) centred at center. hfunc(x, z) -> y,
## cfunc(x, z, y) -> Color, evaluated per vertex (colours blend smoothly across cells).
func grid(center: Vector3, size: Vector2, res: Vector2i, hfunc: Callable, cfunc: Callable) -> void:
	var pts := []
	var cols := []
	for i in res.x + 1:
		var row := []
		var crow := []
		for j in res.y + 1:
			var x := -size.x * 0.5 + size.x * i / res.x
			var z := -size.y * 0.5 + size.y * j / res.y
			var y := float(hfunc.call(x, z))
			row.append(center + Vector3(x, y, z))
			crow.append(cfunc.call(x, z, y))
		pts.append(row)
		cols.append(crow)
	var keep := shade
	shade = 0.0
	for i in res.x:
		for j in res.y:
			var a: Vector3 = pts[i][j]
			var b: Vector3 = pts[i + 1][j]
			var c: Vector3 = pts[i + 1][j + 1]
			var d: Vector3 = pts[i][j + 1]
			var m := (a + c) * 0.5
			tri_out(a, b, c, m + Vector3.DOWN, cols[i][j], cols[i + 1][j], cols[i + 1][j + 1])
			tri_out(a, c, d, m + Vector3.DOWN, cols[i][j], cols[i + 1][j + 1], cols[i][j + 1])
	shade = keep


# ---------------------------------------------------------------- extras

## Point light attached to the asset (spawned by UndergroundLibrary.create and budgeted by
## ULLightBudget). priority: 0 = decorative .. 2 = key light of the scene.
func light(pos: Vector3, color: Color, energy := 1.0, range_m := 4.0, priority := 1) -> void:
	lights.append({"pos": xform * pos, "color": color, "energy": energy, "range": range_m, "priority": priority})


## Particle hint (drip, ember, spore, snow, mote, bubble) spawned as a CPUParticles3D on MEDIUM+.
func emitter(kind: StringName, pos: Vector3, extent := Vector3(0.5, 0.5, 0.5)) -> void:
	emitters.append({"kind": kind, "pos": xform * pos, "extent": extent})


# ---------------------------------------------------------------- queries / commit

func surfaces() -> Array:
	var out := []
	for k in _data:
		if (_data[k].pos as PackedVector3Array).size() > 0:
			out.append(k)
	return out


func triangle_count() -> int:
	var n := 0
	for k in _data:
		n += (_data[k].pos as PackedVector3Array).size() / 3
	return n


func is_empty() -> bool:
	return triangle_count() == 0


func aabb() -> AABB:
	var first := true
	var bb := AABB()
	for k in _data:
		for p in _data[k].pos:
			if first:
				bb = AABB(p, Vector3.ZERO)
				first = false
			else:
				bb = bb.expand(p)
	return bb


func min_y() -> float:
	return aabb().position.y


func max_y() -> float:
	return aabb().end.y


func fingerprint() -> int:
	var h := 17
	for k in _data.keys():
		var pos: PackedVector3Array = _data[k].pos
		h = hash([h, k, pos.size()])
		var step := maxi(1, pos.size() / 64)
		for i in range(0, pos.size(), step):
			var c: Color = _data[k].col[i]
			h = hash([h, snappedf(pos[i].x, 0.0001), snappedf(pos[i].y, 0.0001), snappedf(pos[i].z, 0.0001), snappedf(c.r, 0.004), snappedf(c.g, 0.004), snappedf(c.b, 0.004), snappedf(c.a, 0.004)])
	return h


## One ArrayMesh, one surface per material used (materials from OLMaterials).
func commit() -> ArrayMesh:
	var mesh := ArrayMesh.new()
	for k in OLMaterials.SURFACES:
		if not _data.has(k):
			continue
		var d: Dictionary = _data[k]
		if (d.pos as PackedVector3Array).is_empty():
			continue
		var arrays := []
		arrays.resize(Mesh.ARRAY_MAX)
		arrays[Mesh.ARRAY_VERTEX] = d.pos
		arrays[Mesh.ARRAY_NORMAL] = d.nrm
		arrays[Mesh.ARRAY_COLOR] = d.col
		arrays[Mesh.ARRAY_TEX_UV] = d.uv
		arrays[Mesh.ARRAY_TEX_UV2] = d.uv2
		mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
		mesh.surface_set_material(mesh.get_surface_count() - 1, OLMaterials.get_material(k))
		mesh.surface_set_name(mesh.get_surface_count() - 1, String(k))
	return mesh
