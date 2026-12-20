class_name VLMeshBuilder
extends RefCounted
## Procedural geometry accumulator used by every Lepus: Abyss visual-library generator.
##
## Geometry is written into named surfaces (one surface == one shared material ==
## one draw call per mesh instance). Conventions (see README "Vertex data"):
##   COLOR.rgb  albedo (vertex colours, no textures needed)
##   COLOR.a    "cover" mask: 1 = moss/snow/sand may cover this vertex, 0 = never
##   UV2.x      wind sway weight (0 at the root, 1 at the top)
##   UV2.y      flutter weight (leaf / blade tip jitter)
## Triangles are given counter-clockwise when seen from the front (maths convention);
## the builder flips them to Godot's clockwise front-face order.

const SURF_ORDER: Array[StringName] = [&"terrain", &"prop", &"metal", &"glass", &"foliage", &"leaf", &"grass", &"glow", &"water", &"fire"]

class Surf:
	var verts := PackedVector3Array()
	var normals := PackedVector3Array()
	var colors := PackedColorArray()
	var uvs := PackedVector2Array()
	var uv2s := PackedVector2Array()
	var indices := PackedInt32Array()

var _surfs: Dictionary = {}
var _cur: Surf = null
var _cur_key: StringName = &""
var _nbasis := Basis.IDENTITY
var _xform := Transform3D.IDENTITY

## Transform applied to every vertex added from now on.
var xform: Transform3D:
	get:
		return _xform
	set(value):
		_xform = value
		_nbasis = value.basis.inverse().transposed()

## Wind sway weight is derived from the transformed vertex height: (y / wind_height)^wind_curve.
## Set wind_height <= 0 to write `sway` verbatim instead.
var wind_height := 0.0
var wind_curve := 1.6
var sway := 0.0
var flutter := 0.0
## Default cover mask written into COLOR.a.
var cover := 1.0

## Named sub-meshes (animated parts such as a chest lid or a door leaf).
var parts: Dictionary = {}
## Attachment markers: Array of {name, kind, transform, data}.
var attachments: Array = []


func _init() -> void:
	surface(&"prop")


func surface(key: StringName) -> VLMeshBuilder:
	if not _surfs.has(key):
		_surfs[key] = Surf.new()
	_cur = _surfs[key]
	_cur_key = key
	return self


func current_surface() -> StringName:
	return _cur_key


## Creates (or returns) a named sub-builder. `pivot` is the part's transform relative to the asset root.
func part(part_name: StringName, pivot: Transform3D = Transform3D.IDENTITY) -> VLMeshBuilder:
	if parts.has(part_name):
		return parts[part_name].builder
	var b := VLMeshBuilder.new()
	parts[part_name] = {"builder": b, "pivot": pivot}
	return b


func attach(attach_name: StringName, kind: StringName, t: Transform3D, data: Dictionary = {}) -> void:
	attachments.append({"name": attach_name, "kind": kind, "transform": t, "data": data})


func push() -> Transform3D:
	return _xform


func pop(saved: Transform3D) -> void:
	xform = saved


func triangle_count() -> int:
	var n := 0
	for k in _surfs:
		n += (_surfs[k] as Surf).indices.size() / 3
	return n


func is_empty() -> bool:
	for k in _surfs:
		if (_surfs[k] as Surf).indices.size() > 0:
			return false
	return true


# --------------------------------------------------------------------------- low level

func vertex(p: Vector3, n: Vector3, c: Color, uv := Vector2.ZERO) -> int:
	var s := _cur
	var wp := _xform * p
	var idx := s.verts.size()
	s.verts.append(wp)
	s.normals.append((_nbasis * n).normalized())
	c.a = cover
	s.colors.append(c)
	s.uvs.append(uv)
	var w := sway
	if wind_height > 0.0:
		w = pow(clampf(wp.y / wind_height, 0.0, 1.0), wind_curve)
	s.uv2s.append(Vector2(w, flutter))
	return idx


## Indices given counter-clockwise (front = side the normal points to).
func tri_idx(i0: int, i1: int, i2: int) -> void:
	_cur.indices.append(i0)
	_cur.indices.append(i2)
	_cur.indices.append(i1)


func tri(a: Vector3, b: Vector3, c: Vector3, ca: Color, cb := Color(-1, 0, 0), cc := Color(-1, 0, 0)) -> void:
	if cb.r < 0.0:
		cb = ca
	if cc.r < 0.0:
		cc = ca
	var n := (b - a).cross(c - a)
	if n.length_squared() < 1e-14:
		return
	n = n.normalized()
	var i0 := vertex(a, n, ca)
	var i1 := vertex(b, n, cb)
	var i2 := vertex(c, n, cc)
	tri_idx(i0, i1, i2)


## Flat quad a-b-c-d counter-clockwise from the front.
func quad(a: Vector3, b: Vector3, c: Vector3, d: Vector3, col: Color, col_top := Color(-1, 0, 0)) -> void:
	var ct := col if col_top.r < 0.0 else col_top
	var n := (b - a).cross(d - a)
	if n.length_squared() < 1e-14:
		n = (c - b).cross(a - b)
	n = n.normalized()
	var i0 := vertex(a, n, col)
	var i1 := vertex(b, n, col)
	var i2 := vertex(c, n, ct)
	var i3 := vertex(d, n, ct)
	tri_idx(i0, i1, i2)
	tri_idx(i0, i2, i3)


func quad_double(a: Vector3, b: Vector3, c: Vector3, d: Vector3, col: Color, col_top := Color(-1, 0, 0)) -> void:
	quad(a, b, c, d, col, col_top)
	quad(d, c, b, a, col_top if col_top.r >= 0.0 else col, col)


# --------------------------------------------------------------------------- primitives

## Axis-aligned (in local basis `rot`) box. `shade` darkens the sides / bottom slightly for readability.
func box(center: Vector3, size: Vector3, col: Color, rot: Basis = Basis.IDENTITY, shade := 0.12) -> void:
	var h := size * 0.5
	var x := rot.x * h.x
	var y := rot.y * h.y
	var z := rot.z * h.z
	var c_top := col.lightened(shade * 0.4)
	var c_side := col
	var c_side2 := col.darkened(shade * 0.5)
	var c_bot := col.darkened(shade * 1.5)
	var p000 := center - x - y - z
	var p100 := center + x - y - z
	var p010 := center - x + y - z
	var p110 := center + x + y - z
	var p001 := center - x - y + z
	var p101 := center + x - y + z
	var p011 := center - x + y + z
	var p111 := center + x + y + z
	quad(p011, p111, p110, p010, c_top)      # +Y
	quad(p000, p100, p101, p001, c_bot)      # -Y
	quad(p001, p101, p111, p011, c_side)     # +Z
	quad(p100, p000, p010, p110, c_side2)    # -Z
	quad(p101, p100, p110, p111, c_side2)    # +X
	quad(p000, p001, p011, p010, c_side)     # -X


## Box with jittered corners (hand-made look for planks, stones and bricks).
func rough_box(center: Vector3, size: Vector3, col: Color, rng: RandomNumberGenerator, jitter := 0.08, rot: Basis = Basis.IDENTITY, shade := 0.12) -> void:
	var h := size * 0.5
	var corners: Array[Vector3] = []
	for i in 8:
		var sx := -1.0 if (i & 1) == 0 else 1.0
		var sy := -1.0 if (i & 2) == 0 else 1.0
		var sz := -1.0 if (i & 4) == 0 else 1.0
		var j := Vector3(rng.randf_range(-1, 1) * size.x, rng.randf_range(-1, 1) * size.y, rng.randf_range(-1, 1) * size.z) * jitter * 0.5
		corners.append(center + rot * (Vector3(sx * h.x, sy * h.y, sz * h.z) + j))
	var c_top := col.lightened(shade * 0.4)
	var c_side2 := col.darkened(shade * 0.5)
	var c_bot := col.darkened(shade * 1.5)
	# indices: bit0 x, bit1 y, bit2 z
	quad(corners[6], corners[7], corners[3], corners[2], c_top)
	quad(corners[0], corners[1], corners[5], corners[4], c_bot)
	quad(corners[4], corners[5], corners[7], corners[6], col)
	quad(corners[1], corners[0], corners[2], corners[3], c_side2)
	quad(corners[5], corners[1], corners[3], corners[7], c_side2)
	quad(corners[0], corners[4], corners[6], corners[2], col)


## Generalised tube along a poly-line. radii/colors per path point. Smooth radial normals.
## A radius of 0 at the end produces a cone tip. Caps are flat discs.
func tube(path: PackedVector3Array, radii: PackedFloat32Array, cols: PackedColorArray, sides: int, cap_start := false, cap_end := true, rng: RandomNumberGenerator = null, wobble := 0.0, flat := false) -> void:
	var n := path.size()
	if n < 2:
		return
	sides = maxi(sides, 3)
	var rings: Array = []
	var ring_normals: Array = []
	var up := Vector3.UP
	var prev_side := Vector3.ZERO
	for i in n:
		var t: Vector3
		if i == 0:
			t = path[1] - path[0]
		elif i == n - 1:
			t = path[n - 1] - path[n - 2]
		else:
			t = path[i + 1] - path[i - 1]
		t = t.normalized()
		var side: Vector3
		if i == 0:
			side = t.cross(up)
			if side.length_squared() < 1e-6:
				side = t.cross(Vector3.RIGHT)
			side = side.normalized()
		else:
			# parallel transport
			side = (prev_side - t * prev_side.dot(t)).normalized()
		prev_side = side
		var fwd := side.cross(t).normalized()
		var ring := PackedVector3Array()
		var rn := PackedVector3Array()
		for s in sides:
			var a := TAU * float(s) / float(sides)
			var dir := side * cos(a) + fwd * sin(a)
			var r := radii[i]
			if rng != null and wobble > 0.0 and r > 0.0:
				r *= 1.0 + rng.randf_range(-wobble, wobble)
			ring.append(path[i] + dir * r)
			rn.append(dir)
		rings.append(ring)
		ring_normals.append(rn)
	if flat:
		for i in n - 1:
			var r0: PackedVector3Array = rings[i]
			var r1: PackedVector3Array = rings[i + 1]
			for s in sides:
				var s2 := (s + 1) % sides
				quad(r0[s2], r0[s], r1[s], r1[s2], cols[i], cols[i + 1])
	else:
		var base_idx: Array = []
		for i in n:
			var r: PackedVector3Array = rings[i]
			var rn: PackedVector3Array = ring_normals[i]
			var first := -1
			for s in sides:
				var nn := rn[s]
				if radii[i] <= 0.0001 and i == n - 1:
					nn = (path[n - 1] - path[n - 2]).normalized()
				var idx := vertex(r[s], nn, cols[i], Vector2(float(s) / sides, float(i) / (n - 1)))
				if s == 0:
					first = idx
			base_idx.append(first)
		for i in n - 1:
			var b0: int = base_idx[i]
			var b1: int = base_idx[i + 1]
			for s in sides:
				var s2 := (s + 1) % sides
				# ring direction is counter-clockwise around t, so this order faces outward
				tri_idx(b0 + s, b1 + s, b1 + s2)
				tri_idx(b0 + s, b1 + s2, b0 + s2)
	if cap_end and radii[n - 1] > 0.0001:
		_cap(rings[n - 1], path[n - 1], (path[n - 1] - path[n - 2]).normalized(), cols[n - 1])
	if cap_start and radii[0] > 0.0001:
		_cap(rings[0], path[0], (path[0] - path[1]).normalized(), cols[0])


func _cap(ring: PackedVector3Array, center: Vector3, normal: Vector3, col: Color) -> void:
	var ci := vertex(center, normal, col)
	var first := -1
	for s in ring.size():
		var idx := vertex(ring[s], normal, col)
		if s == 0:
			first = idx
	var cnt := ring.size()
	for s in cnt:
		var a := first + s
		var b := first + (s + 1) % cnt
		var nrm := (ring[s] - center).cross(ring[(s + 1) % cnt] - center)
		if nrm.dot(normal) >= 0.0:
			tri_idx(ci, a, b)
		else:
			tri_idx(ci, b, a)


## Simple straight cylinder / cone helper.
func cylinder(base: Vector3, top: Vector3, r0: float, r1: float, sides: int, c0: Color, c1: Color, cap_top := true, cap_bottom := false) -> void:
	tube(PackedVector3Array([base, top]), PackedFloat32Array([r0, r1]), PackedColorArray([c0, c1]), sides, cap_bottom, cap_top)


## Deformed icosphere. `normal_center` lets canopies use soft "cloud" normals pointing away
## from the cluster centre instead of the blob centre.
func blob(center: Vector3, radii: Vector3, subdiv: int, c_bottom: Color, c_top: Color, rng: RandomNumberGenerator = null, jitter := 0.0, flat := false, normal_center: Variant = null, normal_bend := 0.0) -> void:
	var ico := VLIcosphere.get_sphere(subdiv)
	var uv: PackedVector3Array = ico[0]
	var ids: PackedInt32Array = ico[1]
	var pos := PackedVector3Array()
	pos.resize(uv.size())
	for i in uv.size():
		var d := uv[i]
		var j := 1.0
		if rng != null and jitter > 0.0:
			j += rng.randf_range(-jitter, jitter)
		pos[i] = center + Vector3(d.x * radii.x, d.y * radii.y, d.z * radii.z) * j
	if flat:
		for t in range(0, ids.size(), 3):
			var a := pos[ids[t]]
			var b := pos[ids[t + 1]]
			var c := pos[ids[t + 2]]
			tri(a, b, c, _grad(c_bottom, c_top, uv[ids[t]].y), _grad(c_bottom, c_top, uv[ids[t + 1]].y), _grad(c_bottom, c_top, uv[ids[t + 2]].y))
	else:
		var first := -1
		for i in uv.size():
			var nrm := uv[i]
			if normal_center != null:
				var nc: Vector3 = normal_center
				nrm = nrm.lerp((pos[i] - nc).normalized(), normal_bend).normalized()
			var idx := vertex(pos[i], nrm, _grad(c_bottom, c_top, uv[i].y))
			if i == 0:
				first = idx
		for t in range(0, ids.size(), 3):
			tri_idx(first + ids[t], first + ids[t + 1], first + ids[t + 2])


static func _grad(c_bottom: Color, c_top: Color, y: float) -> Color:
	return c_bottom.lerp(c_top, clampf(y * 0.5 + 0.5, 0.0, 1.0))


## Tapered, bent blade (grass, leaves, reeds). `segments` >= 1. Double sided via the material.
func blade(base: Vector3, up_dir: Vector3, side_dir: Vector3, width: float, height: float, bend: Vector3, segments: int, c_root: Color, c_tip: Color, tip_point := true) -> void:
	segments = maxi(segments, 1)
	var normal := side_dir.cross(up_dir).normalized()
	var prev_l := -1
	var prev_r := -1
	for s in segments + 1:
		var t := float(s) / float(segments)
		var p := base + up_dir * height * t + bend * t * t
		var w := width * (1.0 - t * (0.85 if tip_point else 0.4))
		var col := c_root.lerp(c_tip, t)
		if s == segments and tip_point:
			var ti := vertex(p, normal, col)
			tri_idx(prev_l, prev_r, ti)
			return
		var li := vertex(p - side_dir * w * 0.5, normal, col)
		var ri := vertex(p + side_dir * w * 0.5, normal, col)
		if prev_l >= 0:
			tri_idx(prev_l, prev_r, ri)
			tri_idx(prev_l, ri, li)
		prev_l = li
		prev_r = ri


## Flat disc / polygon fan lying in the plane given by `normal`.
func disc(center: Vector3, normal: Vector3, radius: float, sides: int, col_center: Color, col_edge: Color, rng: RandomNumberGenerator = null, jitter := 0.0, start_angle := 0.0, arc := TAU) -> void:
	normal = normal.normalized()
	var side := normal.cross(Vector3.FORWARD if absf(normal.dot(Vector3.FORWARD)) < 0.9 else Vector3.RIGHT).normalized()
	var fwd := normal.cross(side).normalized()
	var ci := vertex(center, normal, col_center)
	var full := is_equal_approx(arc, TAU)
	var count := sides if full else sides + 1
	var first := -1
	for s in count:
		var a := start_angle + arc * float(s) / float(sides)
		var r := radius
		if rng != null:
			r *= 1.0 + rng.randf_range(-jitter, jitter)
		var idx := vertex(center + (side * cos(a) + fwd * sin(a)) * r, normal, col_edge)
		if s == 0:
			first = idx
	var segs := sides
	for s in segs:
		var a := first + s
		var b := first + ((s + 1) % count if full else s + 1)
		tri_idx(ci, a, b)


# --------------------------------------------------------------------------- output

## Multiplies the cover mask of every vertex (and of all parts). VisualLibrary uses 0.5 for
## man-made assets: they get snow but never moss.
func scale_cover(factor: float) -> void:
	for k in _surfs:
		var s: Surf = _surfs[k]
		for i in s.colors.size():
			var c := s.colors[i]
			c.a *= factor
			s.colors[i] = c
	for pname in parts:
		(parts[pname].builder as VLMeshBuilder).scale_cover(factor)


## Merges another builder's surfaces into this one (transform applied).
func merge(other: VLMeshBuilder, t: Transform3D = Transform3D.IDENTITY) -> void:
	var nb := t.basis.inverse().transposed()
	for key in other._surfs:
		var src: Surf = other._surfs[key]
		surface(key)
		var off := _cur.verts.size()
		for i in src.verts.size():
			_cur.verts.append(t * src.verts[i])
			_cur.normals.append((nb * src.normals[i]).normalized())
			_cur.colors.append(src.colors[i])
			_cur.uvs.append(src.uvs[i])
			_cur.uv2s.append(src.uv2s[i])
		for idx in src.indices:
			_cur.indices.append(idx + off)


## Builds an ArrayMesh. `materials` maps surface key -> Material (missing keys get no material).
func commit(materials: Dictionary = {}, mesh: ArrayMesh = null) -> ArrayMesh:
	if mesh == null:
		mesh = ArrayMesh.new()
	var keys: Array = []
	for k in SURF_ORDER:
		if _surfs.has(k):
			keys.append(k)
	for k in _surfs:
		if not keys.has(k):
			keys.append(k)
	for k in keys:
		var s: Surf = _surfs[k]
		if s.indices.is_empty():
			continue
		var arrays := []
		arrays.resize(Mesh.ARRAY_MAX)
		arrays[Mesh.ARRAY_VERTEX] = s.verts
		arrays[Mesh.ARRAY_NORMAL] = s.normals
		arrays[Mesh.ARRAY_COLOR] = s.colors
		arrays[Mesh.ARRAY_TEX_UV] = s.uvs
		arrays[Mesh.ARRAY_TEX_UV2] = s.uv2s
		arrays[Mesh.ARRAY_INDEX] = s.indices
		mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
		var si := mesh.get_surface_count() - 1
		mesh.surface_set_name(si, String(k))
		if materials.has(k) and materials[k] != null:
			mesh.surface_set_material(si, materials[k])
	return mesh


## Order-independent-ish fingerprint used by the determinism test.
func fingerprint() -> int:
	var h := 1469598103
	for k in _surfs:
		var s: Surf = _surfs[k]
		h = (h * 31 + s.verts.size()) & 0x7fffffff
		var step := maxi(1, s.verts.size() / 64)
		for i in range(0, s.verts.size(), step):
			var v := s.verts[i]
			h = (h * 31 + int(v.x * 1000.0)) & 0x7fffffff
			h = (h * 31 + int(v.y * 1000.0)) & 0x7fffffff
			h = (h * 31 + int(v.z * 1000.0)) & 0x7fffffff
			var c := s.colors[i]
			h = (h * 31 + int(c.r * 255.0) + int(c.g * 255.0) * 7 + int(c.b * 255.0) * 13) & 0x7fffffff
	return h
