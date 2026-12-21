class_name VLIcosphere
extends RefCounted
## Cached unit icospheres (subdivision 0..3). Triangles are counter-clockwise from outside.

static var _cache: Dictionary = {}


## Returns [PackedVector3Array unit_positions, PackedInt32Array indices].
static func get_sphere(subdiv: int) -> Array:
	subdiv = clampi(subdiv, 0, 3)
	if _cache.has(subdiv):
		return _cache[subdiv]
	var t := (1.0 + sqrt(5.0)) / 2.0
	var verts: Array[Vector3] = [
		Vector3(-1, t, 0), Vector3(1, t, 0), Vector3(-1, -t, 0), Vector3(1, -t, 0),
		Vector3(0, -1, t), Vector3(0, 1, t), Vector3(0, -1, -t), Vector3(0, 1, -t),
		Vector3(t, 0, -1), Vector3(t, 0, 1), Vector3(-t, 0, -1), Vector3(-t, 0, 1),
	]
	for i in verts.size():
		verts[i] = verts[i].normalized()
	var faces: Array = [
		[0, 11, 5], [0, 5, 1], [0, 1, 7], [0, 7, 10], [0, 10, 11],
		[1, 5, 9], [5, 11, 4], [11, 10, 2], [10, 7, 6], [7, 1, 8],
		[3, 9, 4], [3, 4, 2], [3, 2, 6], [3, 6, 8], [3, 8, 9],
		[4, 9, 5], [2, 4, 11], [6, 2, 10], [8, 6, 7], [9, 8, 1],
	]
	for _s in subdiv:
		var mid_cache := {}
		var nf: Array = []
		for f in faces:
			var a := _mid(verts, mid_cache, f[0], f[1])
			var b := _mid(verts, mid_cache, f[1], f[2])
			var c := _mid(verts, mid_cache, f[2], f[0])
			nf.append([f[0], a, c])
			nf.append([f[1], b, a])
			nf.append([f[2], c, b])
			nf.append([a, b, c])
		faces = nf
	var pv := PackedVector3Array(verts)
	var idx := PackedInt32Array()
	for f in faces:
		var a: Vector3 = pv[f[0]]
		var b: Vector3 = pv[f[1]]
		var c: Vector3 = pv[f[2]]
		var n := (b - a).cross(c - a)
		if n.dot(a + b + c) >= 0.0:
			idx.append_array([f[0], f[1], f[2]])
		else:
			idx.append_array([f[0], f[2], f[1]])
	_cache[subdiv] = [pv, idx]
	return _cache[subdiv]


static func _mid(verts: Array[Vector3], cache: Dictionary, a: int, b: int) -> int:
	var key := mini(a, b) * 100000 + maxi(a, b)
	if cache.has(key):
		return cache[key]
	verts.append(((verts[a] + verts[b]) * 0.5).normalized())
	cache[key] = verts.size() - 1
	return cache[key]
