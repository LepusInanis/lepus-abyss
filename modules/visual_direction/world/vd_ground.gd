class_name VDGround
extends RefCounted
## Ground meshes for vd_terrain.gdshader. The game supplies the shape and what lies where; the
## colours, borders and detail come from the material, so one chunk is one draw call.
##
##   var b := VDGround.new(Rect2(0, 0, 32, 32), 0.5)
##   b.build(height, paint)                # height(x, z) -> float
##   mesh_instance.mesh = b.mesh(VDMaterials.get_set(VDZone.style(&"autumn")).terrain)
##
## paint(x, z, y, slope) -> [Color base, Vector4(earth, sand, rock, wetness), float ao]
##   base  grass / forest floor / snow colour of the zone (VDZone.floor_color)
##   slope 0 flat .. 1 vertical; weights 0..1, a border lies where a weight crosses 0.5

var rect: Rect2
var step: float
var heights := PackedFloat32Array()
var nx := 0
var nz := 0
var _arr := []
var _tris := 0


func _init(p_rect: Rect2, p_step: float) -> void:
	rect = p_rect
	nx = maxi(1, roundi(rect.size.x / p_step))
	nz = maxi(1, roundi(rect.size.y / p_step))
	step = rect.size.x / nx


func build(height: Callable, paint: Callable) -> void:
	var sx := rect.size.x / nx
	var sz := rect.size.y / nz
	var w := nx + 1
	var count := w * (nz + 1)
	var pos := PackedVector3Array()
	var nrm := PackedVector3Array()
	var col := PackedColorArray()
	var uv := PackedVector2Array()
	var uv2 := PackedVector2Array()
	var idx := PackedInt32Array()
	pos.resize(count)
	nrm.resize(count)
	col.resize(count)
	uv.resize(count)
	uv2.resize(count)
	idx.resize(nx * nz * 6)
	heights.resize(count)
	for j in nz + 1:
		for i in w:
			heights[j * w + i] = height.call(rect.position.x + i * sx, rect.position.y + j * sz)
	for j in nz + 1:
		for i in w:
			var k := j * w + i
			var x := rect.position.x + i * sx
			var z := rect.position.y + j * sz
			var h := heights[k]
			# the neighbour outside the chunk comes from the height function: no seams between chunks
			var x0: float = heights[k - 1] if i > 0 else height.call(x - sx, z)
			var x1: float = heights[k + 1] if i < nx else height.call(x + sx, z)
			var z0: float = heights[k - w] if j > 0 else height.call(x, z - sz)
			var z1: float = heights[k + w] if j < nz else height.call(x, z + sz)
			var n := Vector3((x0 - x1) / (2.0 * sx), 1.0, (z0 - z1) / (2.0 * sz)).normalized()
			var p: Array = paint.call(x, z, h, 1.0 - n.y)
			var c: Color = p[0]
			c.a = p[2]
			var q: Vector4 = p[1]
			pos[k] = Vector3(x, h, z)
			nrm[k] = n
			col[k] = c
			uv[k] = Vector2(q.x, q.y)
			uv2[k] = Vector2(q.z, q.w)
	var t := 0
	for j in nz:
		for i in nx:
			var a := j * w + i
			for v: int in [a, a + 1, a + w, a + 1, a + w + 1, a + w]:
				idx[t] = v
				t += 1
	_tris = nx * nz * 2
	_arr.resize(Mesh.ARRAY_MAX)
	_arr[Mesh.ARRAY_VERTEX] = pos
	_arr[Mesh.ARRAY_NORMAL] = nrm
	_arr[Mesh.ARRAY_COLOR] = col
	_arr[Mesh.ARRAY_TEX_UV] = uv
	_arr[Mesh.ARRAY_TEX_UV2] = uv2
	_arr[Mesh.ARRAY_INDEX] = idx


func mesh(material: Material) -> ArrayMesh:
	var m := ArrayMesh.new()
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, _arr)
	m.surface_set_material(0, material)
	return m


func tri_count() -> int:
	return _tris
