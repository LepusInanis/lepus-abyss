extends RefCounted

const Facets := preload("res://modules/art/facets.gd")
var cache: Dictionary[String, ArrayMesh] = {}
var matte := StandardMaterial3D.new()

func _init() -> void:
	matte.vertex_color_use_as_albedo = true
	matte.roughness = 1.0
	matte.cull_mode = BaseMaterial3D.CULL_DISABLED

func instance(geometry: ArrayMesh) -> MeshInstance3D:
	var model := MeshInstance3D.new()
	model.mesh = geometry
	model.material_override = matte
	return model

# Alternate providers may return any Node3D for a supported kind, null otherwise.
func create_visual(kind: String, style: float) -> Node3D:
	var index := mini(int(style * 8), 7)
	var key := kind + str(index)
	if not cache.has(key):
		var m := Facets.new()
		match kind:
			"tree": tree(m, index)
			"stone": stone(m, index)
			"traveler": traveler(m)
			"camp": camp(m)
			_: preload("res://modules/art/workshop.gd").make(m, kind)
		cache[key] = m.mesh()
	var node := instance(cache[key])
	if kind in ["camp", "fire"]:
		var fire := OmniLight3D.new()
		fire.position = Vector3.UP * 0.6 if kind == "fire" else Vector3(0.88, 0.56, 0.18)
		fire.light_color = Color("ff9a46")
		fire.light_energy = 1.55
		fire.omni_range = 4.5
		node.add_child(fire)
	return node

func tree(m: Facets, index: int) -> void:
	var wood := Color("794637")
	m.taper(Vector3.DOWN * 0.25, Vector3(0.08, 2.1, 0), Vector2.ONE * 0.23, Vector2.ONE * 0.1, wood)
	if index < 5:
		var palette := ["19545a", "286b5e", "27615a", "1f5c5b", "468561"]
		for i in 3:
			var p := Vector3(0.02 * i, 0.9 + i * 0.64, 0)
			var size := (1.06 - 0.18 * i) * (0.92 + index * 0.04)
			var tint := Color(palette[index]).lerp(Color("91ca6d"), i * 0.16)
			m.taper(p, p + Vector3.UP * 1.56, Vector2.ONE * size, Vector2.ZERO, tint, 9)
	else:
		var leaf := Color(["ed9242", "acbf48", "6ba64e"][index - 5])
		for i in 3:
			var p := Vector3(cos(i * 2.1), 0, sin(i * 2.1)) * 0.66 + Vector3.UP * (1.8 + i * 0.19)
			m.taper(Vector3.UP, p, Vector2.ONE * 0.12, Vector2.ONE * 0.08, wood)
			m.lump(p, Vector3(0.89, 0.82, 0.87), leaf.darkened(0.09 * i))
		m.lump(Vector3.UP * 2.78, Vector3(0.98, 0.85, 0.93), leaf.lightened(0.12))

func stone(m: Facets, index: int) -> void:
	var h := 0.4 + 0.04 * index
	m.lump(Vector3.UP * 0.19, Vector3(0.58, h, 0.47), Color("82949e"), 6)
	m.lump(Vector3(0.4, 0.09, 0.22), Vector3(0.3, 0.26, 0.29), Color("abb7ac"), 5)
	m.lump(Vector3(-0.16, 0.19 + h, 0.08), Vector3(0.22, 0.04, 0.14), Color("92ae63"))

func traveler(m: Facets) -> void:
	var cream := Color("fff2d6")
	var ink := Color("182237")
	var red := Color("ed5428")
	m.taper(Vector3.UP * 0.15, Vector3.UP * 0.71, Vector2(0.31, 0.26), Vector2.ONE * 0.21, Color("254c65"))
	m.lump(Vector3(0, 0.65, 0), Vector3(0.34, 0.105, 0.32), red)
	m.lump(Vector3(0, 0.93, 0.025), Vector3(0.36, 0.32, 0.34), cream, 10)
	for side: float in [-1.0, 1.0]:
		var x := side * 0.14
		m.taper(Vector3(x, 1.12, 0), Vector3(x * 1.55, 1.68, -0.09), Vector2(0.105, 0.08), Vector2(0.065, 0.04), cream)
		m.lump(Vector3(x * 1.24, 1.39, 0.025), Vector3(0.043, 0.19, 0.04), Color("f39a84"))
		m.lump(Vector3(x, 0.95, 0.325), Vector3(0.039, 0.056, 0.035), ink)
		m.lump(Vector3(side * 0.17, 0.1, 0.05), Vector3(0.115, 0.105, 0.16), Color("553738"))
		m.lump(Vector3(side * 0.31, 0.43, 0.02), Vector3(0.088, 0.17, 0.105), cream)
	m.lump(Vector3(0, 0.86, 0.365), Vector3(0.04, 0.027, 0.029), ink)
	m.lump(Vector3(0, 0.42, -0.28), Vector3(0.224, 0.23, 0.135), Color("a55529"))
	m.lump(Vector3(0, 0.5, -0.31), Vector3(0.235, 0.085, 0.143), Color("e59336"))
	m.taper(Vector3(0.35, 0.31, -0.27), Vector3(0.19, 0.68, -0.12), Vector2(0.1, 0.05), Vector2.ONE * 0.085, red)

func camp(m: Facets) -> void:
	var base := Vector3(-0.15, -0.12, -0.12)
	m.taper(base, base + Vector3.UP * 1.55, Vector2.ONE * 0.93, Vector2.ONE * 0.04, Color("e79345"), 8)
	m.face(base + Vector3(-0.43, 0, 0.9), base + Vector3(0, 1.02, 0.38), base + Vector3(0.43, 0, 0.9), Color("48303a"))
	var fire := Vector3(0.88, 0, 0.18)
	for i in 7:
		m.lump(fire + Vector3(cos(i * 0.9), 0.05, sin(i * 0.9)) * 0.3, Vector3.ONE * 0.116, Color("665e60"))
	m.taper(fire, fire + Vector3.UP * 0.55, Vector2.ONE * 0.2, Vector2.ZERO, Color("ffb231"))
