class_name VDMesh
extends RefCounted
## Mesh builder of the visual-direction prototypes. Every model is built from code (no textures):
##   COLOR.rgb  albedo (authored sRGB, see vd_lit.gdshader)
##   COLOR.a    ambient occlusion baked into the vertex (1 = open, 0 = fully occluded)
##   UV.x       wind sway weight (0 = rigid, 1 = leaf tip)
##   UV.y       emission mask (0 = none, 1 = full glow in the material's glow colour)
## Shapes: noise-displaced blobs (canopies, bushes, moss), faceted rocks, tapered tubes
## (trunks, branches, roots), boxes (planks, beams, stones), cards (grass, leaves) and lathes.

var pos := PackedVector3Array()
var nrm := PackedVector3Array()
var col := PackedColorArray()
var uv := PackedVector2Array()
var idx := PackedInt32Array()
var rng := RandomNumberGenerator.new()
## Current transform applied to everything added (push/pop with set_xform).
var xf := Transform3D.IDENTITY

static var _spheres := {}


func _init(seed_value := 1) -> void:
	rng.seed = seed_value


func vcount() -> int:
	return pos.size()


func _add(p: Vector3, n: Vector3, c: Color, w := 0.0, e := 0.0) -> int:
	pos.append(xf * p)
	nrm.append((xf.basis * n).normalized())
	col.append(c)
	uv.append(Vector2(w, e))
	return pos.size() - 1


func tri(a: int, b: int, c: int) -> void:
	idx.append(a)
	idx.append(b)
	idx.append(c)


## Unit icosphere [positions, indices], cached per subdivision (0..4).
static func sphere(subdiv: int) -> Array:
	subdiv = clampi(subdiv, 0, 4)
	if _spheres.has(subdiv):
		return _spheres[subdiv]
	var t := (1.0 + sqrt(5.0)) / 2.0
	var v: Array[Vector3] = [Vector3(-1, t, 0), Vector3(1, t, 0), Vector3(-1, -t, 0), Vector3(1, -t, 0),
		Vector3(0, -1, t), Vector3(0, 1, t), Vector3(0, -1, -t), Vector3(0, 1, -t),
		Vector3(t, 0, -1), Vector3(t, 0, 1), Vector3(-t, 0, -1), Vector3(-t, 0, 1)]
	for i in v.size():
		v[i] = v[i].normalized()
	var f: Array = [[0, 11, 5], [0, 5, 1], [0, 1, 7], [0, 7, 10], [0, 10, 11], [1, 5, 9], [5, 11, 4], [11, 10, 2],
		[10, 7, 6], [7, 1, 8], [3, 9, 4], [3, 4, 2], [3, 2, 6], [3, 6, 8], [3, 8, 9], [4, 9, 5], [2, 4, 11],
		[6, 2, 10], [8, 6, 7], [9, 8, 1]]
	for _s in subdiv:
		var mids := {}
		var nf: Array = []
		for tr in f:
			var a: int = _mid(v, mids, tr[0], tr[1])
			var b: int = _mid(v, mids, tr[1], tr[2])
			var c: int = _mid(v, mids, tr[2], tr[0])
			nf.append([tr[0], a, c])
			nf.append([tr[1], b, a])
			nf.append([tr[2], c, b])
			nf.append([a, b, c])
		f = nf
	var pv := PackedVector3Array(v)
	var pi := PackedInt32Array()
	for tr in f:
		pi.append(tr[0])
		pi.append(tr[2])
		pi.append(tr[1])
	_spheres[subdiv] = [pv, pi]
	return _spheres[subdiv]


static func _mid(v: Array[Vector3], cache: Dictionary, a: int, b: int) -> int:
	var key := mini(a, b) * 100000 + maxi(a, b)
	if cache.has(key):
		return cache[key]
	v.append(((v[a] + v[b]) * 0.5).normalized())
	cache[key] = v.size() - 1
	return v.size() - 1


## Smooth value noise on the unit sphere direction (cheap, deterministic per seed).
static func noise3(p: Vector3, s: float) -> float:
	var q := p * s
	return (sin(q.x * 1.7 + q.y * 0.3) * cos(q.z * 1.3 - q.x * 0.6) + sin(q.y * 2.1 + q.z * 0.9) * 0.5 + sin((q.x + q.z) * 2.9 + q.y) * 0.25) / 1.75


## Noise-displaced, smooth-shaded blob (canopy lobe, bush, moss cushion, slime).
## cols: [bottom, top] gradient over the blob height; ao_bottom darkens the underside.
func blob(center: Vector3, radii: Vector3, subdiv: int, bumps: float, cols: Array, sway := 0.0, ao_bottom := 0.45, glow := 0.0, flat_bottom := -2.0) -> void:
	var sp: Array = sphere(subdiv)
	var sv: PackedVector3Array = sp[0]
	var si: PackedInt32Array = sp[1]
	var ph := Vector3(rng.randf() * 10.0, rng.randf() * 10.0, rng.randf() * 10.0)
	var jitter := rng.randf_range(-0.04, 0.04)
	var base := vcount()
	var ps := PackedVector3Array()
	ps.resize(sv.size())
	for i in sv.size():
		var d := sv[i]
		var r := 1.0 + bumps * noise3(d + ph, 2.3) + bumps * 0.45 * noise3(d * 2.0 + ph, 3.1)
		var p := d * r
		p.y = maxf(p.y, flat_bottom)
		ps[i] = p * radii
	# smooth normals from the displaced surface
	var ns := PackedVector3Array()
	ns.resize(sv.size())
	for t in range(0, si.size(), 3):
		var a := ps[si[t]]
		var b := ps[si[t + 1]]
		var c := ps[si[t + 2]]
		var n := (c - a).cross(b - a)
		ns[si[t]] += n
		ns[si[t + 1]] += n
		ns[si[t + 2]] += n
	var c0: Color = cols[0]
	var c1: Color = cols[1] if cols.size() > 1 else c0
	for i in sv.size():
		var h := sv[i].y * 0.5 + 0.5
		var c := c0.lerp(c1, smoothstep(0.1, 0.95, h))
		c = _shade(c, jitter + 0.05 * noise3(sv[i] + ph, 5.0))
		var n := ns[i].normalized()
		c.a = lerpf(1.0 - ao_bottom, 1.0, smoothstep(-0.6, 0.5, sv[i].y))
		_add(center + ps[i], n, c, sway * (0.4 + 0.6 * h), glow)
	for t in range(0, si.size(), 3):
		tri(base + si[t], base + si[t + 1], base + si[t + 2])


## Faceted rock: icosphere with flattened random planes (chunky, readable facets), flat normals.
## top: colour of up-facing facets (moss / grass), amount by slope.
func rock(center: Vector3, size: Vector3, subdiv: int, c_side: Color, c_top: Color, top_amount := 0.5, cuts := 7, sink := 0.25) -> void:
	var sp: Array = sphere(subdiv)
	var sv: PackedVector3Array = sp[0]
	var si: PackedInt32Array = sp[1]
	var planes := []
	for i in cuts:
		var n := Vector3(rng.randf_range(-1, 1), rng.randf_range(-0.4, 1.0), rng.randf_range(-1, 1)).normalized()
		planes.append([n, rng.randf_range(0.62, 0.86)])
	planes.append([Vector3.UP, rng.randf_range(0.55, 0.75)])
	var ps := PackedVector3Array()
	ps.resize(sv.size())
	for i in sv.size():
		var p := sv[i] * (1.0 + 0.08 * noise3(sv[i] * 3.0, 1.0))
		for pl in planes:
			var n: Vector3 = pl[0]
			var d := p.dot(n) - float(pl[1])
			if d > 0.0:
				p -= n * d
		p.y -= sink
		ps[i] = p * size
	var jitter := rng.randf_range(-0.05, 0.05)
	for t in range(0, si.size(), 3):
		var a := ps[si[t]]
		var b := ps[si[t + 1]]
		var c := ps[si[t + 2]]
		var n := (c - a).cross(b - a)
		if n.length_squared() < 1e-12:
			continue
		n = n.normalized()
		var up := smoothstep(0.55 - top_amount * 0.4, 0.95 - top_amount * 0.3, n.y)
		var cc := c_side.lerp(c_top, up)
		cc = _shade(cc, jitter + 0.06 * noise3(n * 2.0 + center, 3.0))
		var cy := (a.y + b.y + c.y) / 3.0
		cc.a = clampf(0.55 + 0.45 * smoothstep(-size.y * 0.3, size.y * 0.6, cy), 0.0, 1.0)
		var i0 := _add(center + a, n, cc)
		var i1 := _add(center + b, n, cc)
		var i2 := _add(center + c, n, cc)
		tri(i0, i1, i2)


## Tapered tube through points (trunks, branches, roots, poles). radii per point (or one value).
func tube(points: Array, radii: Variant, sides: int, c0: Color, c1: Color, cap_end := true, sway := 0.0, bend_noise := 0.0) -> void:
	var n := points.size()
	if n < 2:
		return
	var rs: Array = radii if radii is Array else []
	if rs.is_empty():
		for i in n:
			rs.append(float(radii))
	var rings := []
	var prev_side := Vector3.RIGHT
	for i in n:
		var p: Vector3 = points[i]
		var dir: Vector3 = ((points[mini(i + 1, n - 1)] as Vector3) - (points[maxi(i - 1, 0)] as Vector3)).normalized()
		var side := prev_side - dir * prev_side.dot(dir)
		if side.length_squared() < 1e-6:
			side = dir.cross(Vector3.FORWARD if absf(dir.z) < 0.9 else Vector3.RIGHT)
		side = side.normalized()
		prev_side = side
		var up := dir.cross(side).normalized()
		var t := float(i) / (n - 1)
		var ring := []
		for s in sides:
			var a := TAU * s / sides
			var off := side * cos(a) + up * sin(a)
			var rr := float(rs[i]) * (1.0 + bend_noise * noise3(off + p * 3.0, 2.0))
			var c := c0.lerp(c1, t)
			c = _shade(c, 0.04 * sin(a * 3.0 + t * 7.0))
			c.a = lerpf(0.7, 1.0, clampf(t * 3.0, 0.0, 1.0))
			ring.append(_add(p + off * rr, off, c, sway * t * t))
		rings.append(ring)
	for i in n - 1:
		for s in sides:
			var a: int = rings[i][s]
			var b: int = rings[i][(s + 1) % sides]
			var c: int = rings[i + 1][s]
			var d: int = rings[i + 1][(s + 1) % sides]
			tri(a, c, b)
			tri(b, c, d)
	if cap_end:
		var last: Vector3 = points[n - 1]
		var dir2: Vector3 = (last - (points[n - 2] as Vector3)).normalized()
		var cc := c1
		var ci := _add(last + dir2 * float(rs[n - 1]) * 0.3, dir2, cc, sway)
		for s in sides:
			tri(rings[n - 1][s], ci, rings[n - 1][(s + 1) % sides])


## Box (optionally bevelled look via darker edges baked in AO). t = transform of the box centre.
func box(t: Transform3D, size: Vector3, c: Color, ao_bottom := 0.25, sway := 0.0, glow := 0.0) -> void:
	var h := size * 0.5
	var faces := [
		[Vector3.RIGHT, Vector3.UP, Vector3.BACK], [Vector3.LEFT, Vector3.UP, Vector3.FORWARD],
		[Vector3.UP, Vector3.BACK, Vector3.RIGHT], [Vector3.DOWN, Vector3.FORWARD, Vector3.RIGHT],
		[Vector3.BACK, Vector3.UP, Vector3.LEFT], [Vector3.FORWARD, Vector3.UP, Vector3.RIGHT],
	]
	var cs := _shade(c, rng.randf_range(-0.035, 0.035))
	for f in faces:
		var n: Vector3 = f[0]
		var u: Vector3 = f[1]
		var r: Vector3 = f[2]
		var center := n * h
		var eu := u * h
		var er := r * h
		var corners := [center - er - eu, center + er - eu, center + er + eu, center - er + eu]
		var base := vcount()
		for k in 4:
			var p: Vector3 = corners[k]
			var cc := cs
			if n == Vector3.UP:
				cc = _shade(cs, 0.05)
			cc.a = lerpf(1.0 - ao_bottom, 1.0, clampf((p.y + h.y) / maxf(size.y, 0.001), 0.0, 1.0))
			pos.append(xf * (t * p))
			nrm.append((xf.basis * (t.basis * n)).normalized())
			col.append(cc)
			uv.append(Vector2(sway, glow))
		tri(base, base + 1, base + 2)
		tri(base, base + 2, base + 3)


## Double-sided vertical card: grass blade / leaf / flame-free decal. Returns nothing.
func blade(root: Vector3, dir: Vector3, height: float, width: float, c0: Color, c1: Color, bend := 0.25, segs := 2) -> void:
	var side := dir.cross(Vector3.UP).normalized()
	if side.length_squared() < 0.5:
		side = Vector3.RIGHT
	var fwd := Vector3.UP.cross(side).normalized()
	var prev_l := -1
	var prev_r := -1
	for s in segs + 1:
		var t := float(s) / segs
		var w := width * (1.0 - t * 0.85)
		var p := root + Vector3.UP * height * t + fwd * bend * height * t * t
		var c := c0.lerp(c1, t)
		c.a = lerpf(0.55, 1.0, t)
		var n := (fwd * -1.0 + Vector3.UP * 0.6).normalized()
		var l := _add(p - side * w * 0.5, n, c, t)
		var r := _add(p + side * w * 0.5, n, c, t)
		if prev_l >= 0:
			tri(prev_l, l, prev_r)
			tri(prev_r, l, r)
		prev_l = l
		prev_r = r


## Lathe around +Y: profile [[y, radius], ...] (barrels, pots, anvil horn, lantern glass).
func lathe(center: Vector3, profile: Array, sides: int, c0: Color, c1: Color, glow := 0.0) -> void:
	var rings := []
	var n := profile.size()
	for i in n:
		var y := float(profile[i][0])
		var r := float(profile[i][1])
		var y0 := float(profile[maxi(i - 1, 0)][0])
		var r0 := float(profile[maxi(i - 1, 0)][1])
		var y1 := float(profile[mini(i + 1, n - 1)][0])
		var r1 := float(profile[mini(i + 1, n - 1)][1])
		var slope := Vector2(r1 - r0, y1 - y0)
		var t := float(i) / maxf(n - 1, 1)
		var c := c0.lerp(c1, t)
		var ring := []
		for s in sides:
			var a := TAU * s / sides
			var d := Vector3(cos(a), 0, sin(a))
			var nn := (d * slope.y - Vector3.UP * slope.x).normalized()
			ring.append(_add(center + d * r + Vector3.UP * y, nn, c, 0.0, glow))
		rings.append(ring)
	for i in n - 1:
		for s in sides:
			var a: int = rings[i][s]
			var b: int = rings[i][(s + 1) % sides]
			var c: int = rings[i + 1][s]
			var d: int = rings[i + 1][(s + 1) % sides]
			tri(a, b, c)
			tri(b, d, c)


## Flat disc / polygon on XZ (ash, soil patch, puddle). Faces up.
func disc(center: Vector3, radius: float, sides: int, c_mid: Color, c_edge: Color, wobble := 0.15) -> void:
	var ci := _add(center, Vector3.UP, c_mid)
	var first := -1
	var prev := -1
	for s in sides:
		var a := TAU * s / sides
		var r := radius * (1.0 + wobble * noise3(Vector3(cos(a), 0, sin(a)) + center, 2.0))
		var i := _add(center + Vector3(cos(a) * r, 0, sin(a) * r), Vector3.UP, c_edge)
		if prev >= 0:
			tri(ci, prev, i)
		else:
			first = i
		prev = i
	tri(ci, prev, first)


## Appends another builder's geometry (with its transform applied).
func merge(o: VDMesh) -> void:
	var base := vcount()
	for i in o.pos.size():
		pos.append(xf * o.pos[i])
		nrm.append((xf.basis * o.nrm[i]).normalized())
	col.append_array(o.col)
	uv.append_array(o.uv)
	for i in o.idx:
		idx.append(base + i)


func commit(mesh: ArrayMesh = null, material: Material = null) -> ArrayMesh:
	if mesh == null:
		mesh = ArrayMesh.new()
	if pos.is_empty():
		return mesh
	dedupe()
	var arr := []
	arr.resize(Mesh.ARRAY_MAX)
	arr[Mesh.ARRAY_VERTEX] = pos
	arr[Mesh.ARRAY_NORMAL] = nrm
	arr[Mesh.ARRAY_COLOR] = col
	arr[Mesh.ARRAY_TEX_UV] = uv
	arr[Mesh.ARRAY_INDEX] = idx
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
	if material:
		mesh.surface_set_material(mesh.get_surface_count() - 1, material)
	return mesh


## Removes triangles that exactly repeat an earlier one (same three corners, any order, same
## facing): two parts generated on the same spot would otherwise z-fight. Returns the count.
func dedupe() -> int:
	var seen := {}
	var out := PackedInt32Array()
	var removed := 0
	for i in range(0, idx.size(), 3):
		var k := [pos[idx[i]].snapped(Vector3.ONE * 0.001), pos[idx[i + 1]].snapped(Vector3.ONE * 0.001), pos[idx[i + 2]].snapped(Vector3.ONE * 0.001)]
		# rotate so the smallest corner comes first (keeps the winding = facing)
		var m := 0
		for j in [1, 2]:
			if str(k[j]) < str(k[m]):
				m = j
		var key := "%s%s%s" % [k[m], k[(m + 1) % 3], k[(m + 2) % 3]]
		if seen.has(key):
			removed += 1
			continue
		seen[key] = true
		out.append(idx[i])
		out.append(idx[i + 1])
		out.append(idx[i + 2])
	if removed > 0:
		idx = out
	return removed


func tri_count() -> int:
	return idx.size() / 3


## Brightness / hue jitter in sRGB space (keeps alpha).
static func _shade(c: Color, amount: float) -> Color:
	var a := c.a
	var r := c.lightened(amount) if amount > 0.0 else c.darkened(-amount)
	r.a = a
	return r


static func hex(s: String) -> Color:
	return Color.html(s)
