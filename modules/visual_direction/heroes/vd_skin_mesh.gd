class_name VDSkinMesh
extends RefCounted
## Smooth skinned mesh builder for the hero races (TASK-ART-010). Unlike the flat-shaded
## CLMeshBuilder of the character library, rings of lofts and ellipsoids share vertices, so the
## normals are averaged (soft skin, cloth, fur volumes). Every vertex has 4 bone indices and
## weights of a CLRig; colours are authored sRGB albedo, COLOR.a = baked occlusion.
## Winding is decided per primitive from an inside reference point, so parts cannot flip.

var rig: CLRig
var pos := PackedVector3Array()
var nrm := PackedVector3Array()
var col := PackedColorArray()
var bones := PackedInt32Array()
var wts := PackedFloat32Array()
var idx := PackedInt32Array()
var rng := RandomNumberGenerator.new()
var _hard := {}    ## vertex ids that keep their own normal (caps, flat parts)
var _b := PackedInt32Array([0, 0, 0, 0])
var _w := PackedFloat32Array([1, 0, 0, 0])


func _init(p_rig: CLRig, seed_value := 1) -> void:
	rig = p_rig
	rng.seed = seed_value


func bone(b: StringName) -> void:
	_b = PackedInt32Array([rig.index(b), 0, 0, 0])
	_w = PackedFloat32Array([1, 0, 0, 0])


func blend(a: StringName, b: StringName, w: float) -> void:
	_b = PackedInt32Array([rig.index(a), rig.index(b), 0, 0])
	_w = PackedFloat32Array([1.0 - w, w, 0, 0])


## Up to 4 bones from {bone: weight}; weights are normalised.
func weights(d: Dictionary) -> void:
	var items := []
	for k in d:
		if float(d[k]) > 0.0001:
			items.append([float(d[k]), k])
	items.sort_custom(func(a: Array, b: Array) -> bool: return a[0] > b[0])
	items = items.slice(0, 4)
	var sum := 0.0
	for it in items:
		sum += float(it[0])
	_b = PackedInt32Array([0, 0, 0, 0])
	_w = PackedFloat32Array([0, 0, 0, 0])
	for i in items.size():
		_b[i] = rig.index(items[i][1])
		_w[i] = float(items[i][0]) / maxf(sum, 0.0001)
	if items.is_empty():
		_w[0] = 1.0


## A bind ([a, b, w] or {bone: weight}) as a weight dictionary.
static func bind_dict(bd: Variant) -> Dictionary:
	if bd is Dictionary:
		return bd
	var a: Array = bd
	var d := {}
	d[a[0]] = 1.0 - float(a[2])
	d[a[1]] = float(d.get(a[1], 0.0)) + float(a[2])
	return d


## Resamples a loft path to n rings (Catmull-Rom through the points; radii and binds
## interpolated): denser rings give sharper colour bands and smoother silhouettes.
static func resample(points: Array, radii: Array, binds: Array, n: int) -> Array:
	var cnt := points.size()
	if n <= cnt:
		return [points, radii, binds]
	var np := []
	var nr := []
	var nb := []
	for i in n:
		var u := float(i) / (n - 1) * (cnt - 1)
		var k := mini(int(u), cnt - 2)
		var f := u - k
		var p0: Vector3 = points[maxi(k - 1, 0)]
		var p1: Vector3 = points[k]
		var p2: Vector3 = points[k + 1]
		var p3: Vector3 = points[mini(k + 2, cnt - 1)]
		var f2 := f * f
		var f3 := f2 * f
		np.append(0.5 * ((2.0 * p1) + (-p0 + p2) * f + (2.0 * p0 - 5.0 * p1 + 4.0 * p2 - p3) * f2 + (-p0 + 3.0 * p1 - 3.0 * p2 + p3) * f3))
		var r1: Variant = radii[k]
		var r2: Variant = radii[k + 1]
		var v1 := Vector2(r1, r1) if (r1 is float or r1 is int) else (r1 as Vector2)
		var v2 := Vector2(r2, r2) if (r2 is float or r2 is int) else (r2 as Vector2)
		var sm := f * f * (3.0 - 2.0 * f)
		nr.append(v1.lerp(v2, lerpf(f, sm, 0.5)))
		if not binds.is_empty():
			var d1 := bind_dict(binds[k])
			var d2 := bind_dict(binds[k + 1])
			var d := {}
			for b in d1:
				d[b] = float(d1[b]) * (1.0 - f)
			for b in d2:
				d[b] = float(d.get(b, 0.0)) + float(d2[b]) * f
			nb.append(d)
	return [np, nr, nb]


func add(p: Vector3, c: Color, n := Vector3.ZERO) -> int:
	pos.append(p)
	nrm.append(n)
	col.append(c)
	bones.append_array(_b)
	wts.append_array(_w)
	if n != Vector3.ZERO:
		_hard[pos.size() - 1] = true
	return pos.size() - 1


## Triangle with automatic winding: its front faces away from `inside`.
func tri(a: int, b: int, c: int, inside: Vector3) -> void:
	var n := (pos[c] - pos[a]).cross(pos[b] - pos[a])
	var mid := (pos[a] + pos[b] + pos[c]) / 3.0
	if n.dot(mid - inside) < 0.0:
		idx.append_array([a, c, b])
	else:
		idx.append_array([a, b, c])


func tri_count() -> int:
	return idx.size() / 3


## Loft through points. radii: float or Vector2 (x = side, y = front) per ring; cols per ring or
## a Callable(ring t, angle a) -> Color; binds per ring: [bone_a, bone_b, w] (or empty = current).
## shape: optional Callable(t, a) -> float radius factor (muscles, cloth folds, collars).
func loft(points: Array, radii: Array, cols: Variant, sides: int, binds: Array = [], cap0 := true, cap1 := true,
		shape: Variant = null, fwd_hint := Vector3.FORWARD) -> void:
	var n := points.size()
	var rings := []
	var prev_side := Vector3.ZERO
	for i in n:
		var p: Vector3 = points[i]
		var dir: Vector3 = ((points[mini(i + 1, n - 1)] as Vector3) - (points[maxi(i - 1, 0)] as Vector3)).normalized()
		var fwd := fwd_hint - dir * fwd_hint.dot(dir)
		if fwd.length_squared() < 1e-5:
			fwd = (Vector3.UP if absf(dir.y) < 0.9 else Vector3.BACK) - dir * dir.dot(Vector3.UP if absf(dir.y) < 0.9 else Vector3.BACK)
		fwd = fwd.normalized()
		var side := dir.cross(fwd).normalized()
		if prev_side != Vector3.ZERO and side.dot(prev_side) < 0.0:
			side = -side
		prev_side = side
		var t := float(i) / maxf(n - 1, 1)
		if i < binds.size():
			if binds[i] is Dictionary:
				weights(binds[i])
			elif not (binds[i] as Array).is_empty():
				blend(binds[i][0], binds[i][1], float(binds[i][2]))
		var rr: Variant = radii[i]
		var rv := Vector2(rr, rr) if (rr is float or rr is int) else (rr as Vector2)
		var ring := []
		for s in sides:
			var a := TAU * s / sides
			var f := 1.0
			if shape is Callable:
				f = (shape as Callable).call(t, a)
			var off := side * cos(a) * rv.x + fwd * sin(a) * rv.y
			var c: Color = (cols as Callable).call(t, a) if cols is Callable else cols[mini(i, (cols as Array).size() - 1)]
			ring.append(add(p + off * f, c))
		rings.append(ring)
	for i in n - 1:
		var mid: Vector3 = ((points[i] as Vector3) + (points[i + 1] as Vector3)) * 0.5
		for s in sides:
			var s1 := (s + 1) % sides
			tri(rings[i][s], rings[i + 1][s], rings[i][s1], mid)
			tri(rings[i][s1], rings[i + 1][s], rings[i + 1][s1], mid)
	if cap0:
		_cap(rings[0], points[0], points[1])
	if cap1:
		_cap(rings[n - 1], points[n - 1], points[n - 2])


func _cap(ring: Array, center: Vector3, inside_dir_point: Vector3) -> void:
	var cc := col[ring[0]]
	var c := add(center + (center - inside_dir_point).normalized() * 0.002, cc)
	for s in ring.size():
		tri(ring[s], ring[(s + 1) % ring.size()], c, inside_dir_point)


## Ellipsoid (UV sphere, shared vertices). basis orients it; cols: Color or Callable(dir) -> Color
## where dir is the unit direction in the ellipsoid's own frame; shape: Callable(dir) -> float.
func ellipsoid(center: Vector3, radii: Vector3, segs: int, rings: int, cols: Variant, basis := Basis.IDENTITY,
		shape: Variant = null) -> void:
	var top := -1
	var bottom := -1
	var grid := []
	for j in range(1, rings):
		var phi := PI * j / rings
		var row := []
		for s in segs:
			var th := TAU * s / segs
			var d := Vector3(sin(phi) * sin(th), cos(phi), sin(phi) * cos(th))
			var f := 1.0
			if shape is Callable:
				f = (shape as Callable).call(d)
			var c: Color = (cols as Callable).call(d) if cols is Callable else cols
			row.append(add(center + basis * (d * radii * f), c))
		grid.append(row)
	var dt := Vector3.UP
	var db := Vector3.DOWN
	var ft: float = (shape as Callable).call(dt) if shape is Callable else 1.0
	var fb: float = (shape as Callable).call(db) if shape is Callable else 1.0
	top = add(center + basis * (dt * radii * ft), (cols as Callable).call(dt) if cols is Callable else cols)
	bottom = add(center + basis * (db * radii * fb), (cols as Callable).call(db) if cols is Callable else cols)
	for s in segs:
		var s1 := (s + 1) % segs
		tri(top, grid[0][s], grid[0][s1], center)
		tri(bottom, grid[rings - 2][s1], grid[rings - 2][s], center)
	for j in rings - 2:
		for s in segs:
			var s1 := (s + 1) % segs
			tri(grid[j][s], grid[j + 1][s], grid[j][s1], center)
			tri(grid[j][s1], grid[j + 1][s], grid[j + 1][s1], center)


## Thin double-sided card (ears inner skin, frills, cloth flaps): quad strip along points with
## widths, facing normal n. Hard normals.
func card(points: Array, widths: Array, n: Vector3, c0: Color, c1: Color) -> void:
	var cnt := points.size()
	var prev := []
	for i in cnt:
		var p: Vector3 = points[i]
		var dir: Vector3 = ((points[mini(i + 1, cnt - 1)] as Vector3) - (points[maxi(i - 1, 0)] as Vector3)).normalized()
		var side := dir.cross(n).normalized()
		var t := float(i) / maxf(cnt - 1, 1)
		var c := c0.lerp(c1, t)
		var w: float = widths[i]
		var row := [add(p - side * w, c, n), add(p + side * w, c, n), add(p - side * w, c, -n), add(p + side * w, c, -n)]
		if i > 0:
			idx.append_array([prev[0], row[0], prev[1], prev[1], row[0], row[1]])
			idx.append_array([prev[2], prev[3], row[2], prev[3], row[3], row[2]])
		prev = row


func _smooth_normals() -> void:
	var acc := PackedVector3Array()
	acc.resize(pos.size())
	for t in range(0, idx.size(), 3):
		var a := idx[t]
		var b := idx[t + 1]
		var c := idx[t + 2]
		var n := (pos[c] - pos[a]).cross(pos[b] - pos[a])
		acc[a] += n
		acc[b] += n
		acc[c] += n
	for i in pos.size():
		if not _hard.has(i):
			nrm[i] = acc[i].normalized() if acc[i].length_squared() > 1e-14 else Vector3.UP


func commit(material: Material, mesh: ArrayMesh = null) -> ArrayMesh:
	if mesh == null:
		mesh = ArrayMesh.new()
	if idx.is_empty():
		return mesh
	_smooth_normals()
	var arr := []
	arr.resize(Mesh.ARRAY_MAX)
	arr[Mesh.ARRAY_VERTEX] = pos
	arr[Mesh.ARRAY_NORMAL] = nrm
	arr[Mesh.ARRAY_COLOR] = col
	arr[Mesh.ARRAY_BONES] = bones
	arr[Mesh.ARRAY_WEIGHTS] = wts
	arr[Mesh.ARRAY_INDEX] = idx
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
	mesh.surface_set_material(mesh.get_surface_count() - 1, material)
	return mesh


## Tests: every bone index valid and weights sum to 1.
func valid() -> bool:
	for i in pos.size():
		var s := 0.0
		for k in 4:
			if bones[i * 4 + k] < 0 or bones[i * 4 + k] >= rig.size():
				return false
			s += wts[i * 4 + k]
		if absf(s - 1.0) > 0.001:
			return false
	return true
