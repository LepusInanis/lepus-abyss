class_name CLMeshBuilder
extends RefCounted
## Low-poly, flat-shaded, skinned mesh builder for characters and animals.
##
## Vertex data: COLOR.rgb = albedo (authored sRGB), COLOR.a = 1 - glow (0 = fully emissive,
## used for eyes of abyss creatures, lamps, lures). Every vertex carries 4 bone indices/weights.
## Triangles are given counter-clockwise seen from outside; shapes orient themselves from a
## reference point, so winding mistakes are impossible for convex parts.

var rig: CLRig
var xform := Transform3D.IDENTITY
var _pos := PackedVector3Array()
var _nrm := PackedVector3Array()
var _col := PackedColorArray()
var _bones := PackedInt32Array()
var _wts := PackedFloat32Array()
var _cur_b := PackedInt32Array([0, 0, 0, 0])
var _cur_w := PackedFloat32Array([1.0, 0.0, 0.0, 0.0])
var glow := 0.0  ## 0..1 emission for following geometry
var _vbind: Array = []  # optional per-vertex [bones, weights] x3 for the next tri (tube rings)
var rng: RandomNumberGenerator
var shade := 0.06  ## per-face brightness jitter (needs rng)


func _init(p_rig: CLRig = null, seed_value := 0) -> void:
	rig = p_rig
	rng = RandomNumberGenerator.new()
	rng.seed = seed_value


func _bi(b: Variant) -> int:
	if b is int:
		return b
	return rig.index(StringName(b)) if rig else 0


## Rigid binding of the following geometry to one bone (name or index).
func bone(b: Variant) -> void:
	_cur_b = PackedInt32Array([_bi(b), 0, 0, 0])
	_cur_w = PackedFloat32Array([1.0, 0.0, 0.0, 0.0])


func _binding() -> Array:
	return [_cur_b, _cur_w]


## Smooth binding between two bones (w = weight of b).
func blend(a: Variant, b: Variant, w: float) -> void:
	w = clampf(w, 0.0, 1.0)
	_cur_b = PackedInt32Array([_bi(a), _bi(b), 0, 0])
	_cur_w = PackedFloat32Array([1.0 - w, w, 0.0, 0.0])


func _push(p: Vector3, n: Vector3, c: Color, b: PackedInt32Array, w: PackedFloat32Array) -> void:
	_pos.append(xform * p)
	_nrm.append((xform.basis * n).normalized())
	c.a = 1.0 - glow
	_col.append(c)
	_bones.append_array(b)
	_wts.append_array(w)


## Triangle, CCW from outside. Optional per-vertex colours.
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
	if _vbind.size() == 3:
		_push(a, n, c1, _vbind[0][0], _vbind[0][1])
		_push(c, n, c3, _vbind[2][0], _vbind[2][1])
		_push(b, n, c2, _vbind[1][0], _vbind[1][1])
		return
	_push(a, n, c1, _cur_b, _cur_w)
	_push(c, n, c3, _cur_b, _cur_w)
	_push(b, n, c2, _cur_b, _cur_w)


## Triangle whose front faces away from `inside` (automatic winding).
func tri_out(a: Vector3, b: Vector3, c: Vector3, inside: Vector3, col: Color, cb: Variant = null, cc: Variant = null) -> void:
	var n := (b - a).cross(c - a)
	if n.dot((a + b + c) / 3.0 - inside) < 0.0:
		if _vbind.size() == 3:
			_vbind = [_vbind[0], _vbind[2], _vbind[1]]
		tri(a, c, b, col, cc, cb)
	else:
		tri(a, b, c, col, cb, cc)


func quad_out(a: Vector3, b: Vector3, c: Vector3, d: Vector3, inside: Vector3, col: Color, col2: Variant = null) -> void:
	var c2: Color = (col2 as Color) if col2 != null else col
	tri_out(a, b, c, inside, col, col, c2)
	tri_out(a, c, d, inside, col, c2, c2)


## Double-sided flat polygon (fan) - ears, fins, wings, leaves of clothing.
func flat(points: PackedVector3Array, col: Color, col_back: Variant = null) -> void:
	var cb: Color = (col_back as Color) if col_back != null else col.darkened(0.15)
	for i in range(1, points.size() - 1):
		tri(points[0], points[i], points[i + 1], col)
		tri(points[0], points[i + 1], points[i], cb)


func box(center: Vector3, size: Vector3, col: Color, basis := Basis.IDENTITY, col_top: Variant = null) -> void:
	var h := size * 0.5
	var ct: Color = (col_top as Color) if col_top != null else col
	var p := []
	for i in 8:
		var v := Vector3(h.x if i & 1 else -h.x, h.y if i & 2 else -h.y, h.z if i & 4 else -h.z)
		p.append(center + basis * v)
	var faces := [[0, 1, 3, 2], [4, 6, 7, 5], [0, 4, 5, 1], [2, 3, 7, 6], [0, 2, 6, 4], [1, 5, 7, 3]]
	for f in faces:
		var top: bool = f == [2, 3, 7, 6]
		quad_out(p[f[0]], p[f[1]], p[f[2]], p[f[3]], center, ct if top else col)


## Low-poly ellipsoid. `bend` tilts its frame; colours blend bottom -> top.
## ring_bones (optional): Array of [bone_a, bone_b, w] per latitude ring (bottom..top).
func ellipsoid(center: Vector3, radii: Vector3, segs: int, rings: int, col_bottom: Color, col_top: Color, basis := Basis.IDENTITY, ring_bones: Array = [], squash_bottom := 1.0) -> void:
	var grid := []
	for r in rings + 1:
		var lat := -PI * 0.5 + PI * float(r) / rings
		var row := []
		for s in segs:
			var lon := TAU * float(s) / segs
			var y := sin(lat)
			var rr := cos(lat)
			if y < 0.0:
				y *= squash_bottom
			row.append(center + basis * Vector3(cos(lon) * rr * radii.x, y * radii.y, sin(lon) * rr * radii.z))
		grid.append(row)
	for r in rings:
		var t0 := float(r) / rings
		var t1 := float(r + 1) / rings
		var c0 := col_bottom.lerp(col_top, t0)
		var c1 := col_bottom.lerp(col_top, t1)
		if not ring_bones.is_empty():
			var rb: Array = ring_bones[mini(r, ring_bones.size() - 1)]
			blend(rb[0], rb[1], rb[2])
		for s in segs:
			var s1 := (s + 1) % segs
			var a: Vector3 = grid[r][s]
			var b: Vector3 = grid[r][s1]
			var c: Vector3 = grid[r + 1][s1]
			var d: Vector3 = grid[r + 1][s]
			if r == 0:
				tri_out(a, c, d, center, c0, c1, c1)
			elif r == rings - 1:
				tri_out(a, b, c, center, c0, c0, c1)
			else:
				quad_out(a, b, c, d, center, c0, c1)


## Tube through `points` with per-ring radii (Vector2 = elliptic x/z in the ring frame or float),
## colours, optional caps and optional per-ring bone weights [bone_a, bone_b, w].
func tube(points: PackedVector3Array, radii: Array, cols: Array, sides: int, cap_start := true, cap_end := true, ring_bones: Array = [], up_hint := Vector3.FORWARD) -> void:
	var n := points.size()
	var rings := []
	for i in n:
		var dir: Vector3
		if i == 0:
			dir = points[1] - points[0]
		elif i == n - 1:
			dir = points[n - 1] - points[n - 2]
		else:
			dir = points[i + 1] - points[i - 1]
		dir = dir.normalized()
		var side := up_hint.cross(dir)
		if side.length_squared() < 1e-6:
			side = Vector3.RIGHT.cross(dir)
		side = side.normalized()
		var up := dir.cross(side).normalized()
		var rad: Variant = radii[i]
		var rx: float = rad.x if rad is Vector2 else float(rad)
		var rz: float = rad.y if rad is Vector2 else float(rad)
		var ring := []
		for s in sides:
			var a := TAU * float(s) / sides
			ring.append(points[i] + side * cos(a) * rx + up * sin(a) * rz)
		rings.append(ring)
	# ring_bones: one [bone_a, bone_b, weight_b] per RING (point); each ring is skinned on its own
	# so neighbouring segments stay connected when joints bend.
	var binds := []
	var keep := _binding()
	for i in n:
		if ring_bones.is_empty():
			binds.append(keep)
		else:
			var rb: Array = ring_bones[mini(i, ring_bones.size() - 1)]
			blend(rb[0], rb[1], rb[2])
			binds.append(_binding())
	for i in n - 1:
		var axis_mid := (points[i] + points[i + 1]) * 0.5
		for s in sides:
			var s1 := (s + 1) % sides
			var ca: Color = cols[mini(i, cols.size() - 1)]
			var cb: Color = cols[mini(i + 1, cols.size() - 1)]
			# orient each quad away from the local axis point
			var a: Vector3 = rings[i][s]
			var b: Vector3 = rings[i][s1]
			var c: Vector3 = rings[i + 1][s1]
			var d: Vector3 = rings[i + 1][s]
			var inside := axis_mid
			_vbind = [binds[i], binds[i], binds[i + 1]]
			tri_out(a, b, c, inside, ca, ca, cb)
			_vbind = [binds[i], binds[i + 1], binds[i + 1]]
			tri_out(a, c, d, inside, ca, cb, cb)
	_vbind = []
	if cap_start:
		_cur_b = binds[0][0]
		_cur_w = binds[0][1]
		_cap(rings[0], points[0], points[0] + (points[0] - points[1]).normalized(), cols[0])
	if cap_end:
		_cur_b = binds[n - 1][0]
		_cur_w = binds[n - 1][1]
		_cap(rings[n - 1], points[n - 1], points[n - 1] + (points[n - 1] - points[n - 2]).normalized(), cols[cols.size() - 1])
	_cur_b = binds[n - 1][0]
	_cur_w = binds[n - 1][1]


func _cap(ring: Array, center: Vector3, outward: Vector3, col: Color) -> void:
	for s in ring.size():
		var a: Vector3 = ring[s]
		var b: Vector3 = ring[(s + 1) % ring.size()]
		var n := (b - a).cross(center - a)
		if n.dot(outward - center) < 0.0:
			tri(a, center, b, col)
		else:
			tri(a, b, center, col)


func cone(base: Vector3, tip: Vector3, r: float, sides: int, col_base: Color, col_tip: Color, cap := true) -> void:
	var dir := (tip - base).normalized()
	var side := Vector3.UP.cross(dir)
	if side.length_squared() < 1e-6:
		side = Vector3.RIGHT
	side = side.normalized()
	var up := dir.cross(side).normalized()
	var ring := []
	for s in sides:
		var a := TAU * float(s) / sides
		ring.append(base + side * cos(a) * r + up * sin(a) * r)
	var mid := base + (tip - base) * 0.3
	for s in sides:
		tri_out(ring[s], ring[(s + 1) % sides], tip, mid, col_base, col_base, col_tip)
	if cap:
		_cap(ring, base, base - dir, col_base)


func triangle_count() -> int:
	return _pos.size() / 3


func is_empty() -> bool:
	return _pos.is_empty()


func min_y() -> float:
	var m := INF
	for p in _pos:
		m = minf(m, p.y)
	return m


func aabb() -> AABB:
	if _pos.is_empty():
		return AABB()
	var a := AABB(_pos[0], Vector3.ZERO)
	for p in _pos:
		a = a.expand(p)
	return a


func fingerprint() -> int:
	var h := _pos.size()
	var step := maxi(1, _pos.size() / 64)
	for i in range(0, _pos.size(), step):
		h = hash([h, snappedf(_pos[i].x, 0.0001), snappedf(_pos[i].y, 0.0001), snappedf(_pos[i].z, 0.0001), _col[i].to_html(), _bones[i * 4]])
	return h


## Builds the ArrayMesh. skinned = false drops bone data (MultiMesh crowds, static display).
func commit(material: Material, skinned := true, mesh: ArrayMesh = null) -> ArrayMesh:
	if mesh == null:
		mesh = ArrayMesh.new()
	if _pos.is_empty():
		return mesh
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = _pos
	arrays[Mesh.ARRAY_NORMAL] = _nrm
	arrays[Mesh.ARRAY_COLOR] = _col
	if skinned:
		arrays[Mesh.ARRAY_BONES] = _bones
		arrays[Mesh.ARRAY_WEIGHTS] = _wts
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	mesh.surface_set_material(mesh.get_surface_count() - 1, material)
	return mesh


## Validation helper for tests: every bone index valid, weights sum to 1.
func check_skin(bone_count: int) -> String:
	for i in _bones.size():
		if _bones[i] < 0 or _bones[i] >= bone_count:
			return "bone index %d out of range at %d" % [_bones[i], i / 4]
	for v in _pos.size():
		var s := _wts[v * 4] + _wts[v * 4 + 1] + _wts[v * 4 + 2] + _wts[v * 4 + 3]
		if absf(s - 1.0) > 0.001:
			return "weights sum %.3f at vertex %d" % [s, v]
	return ""
