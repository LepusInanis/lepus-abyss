extends RefCounted

const Island := preload("res://modules/world/island.gd")
const Kit := preload("res://modules/art/field_kit.gd")
const Facets := Kit.Facets
const Water := preload("res://modules/art/lagoon.gdshader")
var detailed := false
var island: Island
var kit: Kit
var sea := ShaderMaterial.new()

func _init(source: Island, art: Kit) -> void:
	island = source
	kit = art
	sea.shader = Water

func tint(p: Vector3) -> Color:
	var pos := Vector2(p.x, p.z)
	var moss := island.noise(pos / 3.4, 40)
	var green := Color("569053").lerp(Color("aac75d"), moss)
	if island.version == 2:
		green = green.lerp(Color("397658"),0.56 * smoothstep(0.36,0.72,island.noise(pos / 9.0,21)))
		green = green.lerp(Color("efd48a"),0.48 * (1 - smoothstep(0.27,0.53,p.y)))
		var rock := Color("888b9c").lerp(Color("d7e3e2"),smoothstep(2.5,5.5,p.y))
		green = green.lerp(rock,smoothstep(1.9,2.85,p.y))
		return Color("f5d692").lerp(green,smoothstep(0.16,0.51,p.y))
	if p.y > 1.25:
		green = green.lerp(Color("418567"), 0.45)
	return Color("f5d692").lerp(green, smoothstep(0.16, 0.51, p.y))

func tile(land: Facets, water: Facets, a: Vector3, b: Vector3, c: Vector3, color: Color) -> void:
	land.face(a, b, c, color)
	if minf(a.y, minf(b.y, c.y)) < 0:
		for p: Vector3 in [a, b, c]:
			water.vertices.append(Vector3(p.x, 0, p.z))
			water.colors.append(Color(clampf((1.0 - p.y) / 3.0, 0, 1), 0, 0))
			water.normals.append(Vector3.UP)

func scatter(m: Facets, x: int, z: int) -> void:
	var p := island.point(Vector2(x + island.sample(x, z, 10), z + island.sample(x, z, 11)))
	if p.y < 0.25 or p.length() < 1.0 or (island.version == 2 and p.y > 2.4):
		return
	var t := island.sample(x, z, 12)
	if t < 0.078 and p.length() > 2.8:
		m.lump(p + Vector3.UP * 0.16, Vector3(0.5, 0.42, 0.45), Color("377754"), 5)
		m.lump(p + Vector3(0.23, 0.19, 0.17), Vector3(0.29, 0.26, 0.32), Color("78ab48"), 5)
	elif t < 0.88:
		for i in 4:
			var offset := Vector3(cos(2.1 * i), 0, sin(2.1 * i)) * (i * 0.08)
			var foot := p + offset - Vector3.UP * 0.055
			var tip := foot + Vector3(0.06 * i - 0.08, 0.14 + t * 0.18, -0.05)
			m.face(foot + Vector3.LEFT * 0.065, foot + Vector3.RIGHT * 0.065, tip, Color("68973c"))
			if t > 0.78 and i < 3:
				m.lump(tip, Vector3(0.087, 0.062, 0.087), Color("fff2cb") if t < 0.84 else Color("f37a31"), 4)

func chunk(at: Vector2i) -> Node3D:
	var node := Node3D.new()
	var land := Facets.new()
	var water := Facets.new()
	var start := at * Island.SIDE
	for x in range(start.x, start.x + Island.SIDE):
		for z in range(start.y, start.y + Island.SIDE):
			var a := island.point(Vector2(x, z))
			var b := island.point(Vector2(x + 1, z))
			var c := island.point(Vector2(x + 1, z + 1))
			var d := island.point(Vector2(x, z + 1))
			var color := tint((a + c) / 2.0)
			tile(land, water, a, b, c, color)
			tile(land, water, a, c, d, color.darkened(0.018))
			scatter(land, x, z)
	node.add_child(kit.instance(land.mesh()))
	if not water.vertices.is_empty():
		var surface := kit.instance(water.mesh())
		surface.material_override = sea
		surface.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		node.add_child(surface)
	return node
