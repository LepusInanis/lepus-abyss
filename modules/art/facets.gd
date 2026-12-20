extends RefCounted

# Append flat shaded faces to a single draw surface.
var vertices := PackedVector3Array()
var colors := PackedColorArray()
var normals := PackedVector3Array()

func face(a: Vector3, b: Vector3, c: Vector3, color: Color) -> void:
	var n := (c - a).cross(b - a).normalized()
	for v: Vector3 in [a, b, c]:
		vertices.append(v)
		normals.append(n)
		colors.append(color)

func ring(base: Vector3, radius: Vector2, angle: float) -> Vector3:
	return base + Vector3(cos(angle) * radius.x, 0.0, sin(angle) * radius.y)

func taper(base: Vector3, top: Vector3, bottom: Vector2, end: Vector2, color: Color, sides: int = 7) -> void:
	for i in sides:
		var a := TAU * i / sides
		var b := TAU * (i + 1) / sides
		var left := ring(base, bottom, a)
		var right := ring(base, bottom, b)
		var high := ring(top, end, a)
		var next := ring(top, end, b)
		face(left, right, high, color)
		if end != Vector2.ZERO:
			face(right, next, high, color)
			face(top, high, next, color)

func lump(p: Vector3, r: Vector3, color: Color, sides: int = 7) -> void:
	var radius := Vector2(r.x, r.z)
	var center := p + Vector3.UP * r.y * 0.16
	taper(p - Vector3.UP * r.y, center, radius * 0.53, radius, color.darkened(0.1), sides)
	taper(center, p + Vector3.UP * r.y, radius, radius * 0.56, color, sides)

func mesh() -> ArrayMesh:
	var result := ArrayMesh.new()
	if not vertices.is_empty():
		var arrays := []
		arrays.resize(Mesh.ARRAY_MAX)
		arrays[Mesh.ARRAY_VERTEX] = vertices
		arrays[Mesh.ARRAY_NORMAL] = normals
		arrays[Mesh.ARRAY_COLOR] = colors
		result.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	return result
