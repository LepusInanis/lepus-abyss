extends RefCounted

const Island := preload("res://modules/world/island.gd")
const Kit := preload("res://modules/art/field_kit.gd")
const Facets := Kit.Facets
const Water := preload("res://modules/art/lagoon.gdshader")
const Strata := preload("res://modules/art/strata.gd")
var strata := Strata.new()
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
	if island.version >= 2:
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
	if detailed:
		# Weights are evaluated once per shared vertex in field_mesh.
		return
	if minf(a.y, minf(b.y, c.y)) < 0:
		for p: Vector3 in [a, b, c]:
			water.vertices.append(Vector3(p.x, 0, p.z))
			water.colors.append(Color(clampf((1.0 - p.y) / 3.0, 0, 1), 0, 0))
			water.normals.append(Vector3.UP)

func scatter(m: Facets, x: int, z: int) -> void:
	var p := island.point(Vector2(x + island.sample(x, z, 10), z + island.sample(x, z, 11)))
	if p.y < 0.25 or p.length() < 1.0 or (island.version >= 2 and p.y > 2.4):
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

func zone(at: Vector2) -> StringName:
	return {"Лес":&"forest","Горы":&"highland","Побережье":&"coast"}.get(island.biome(at),&"meadow")

func field_mesh(land: Facets) -> ArrayMesh:
	var uv := PackedVector2Array()
	var uv2 := PackedVector2Array()
	var layers := {}
	for i in land.vertices.size():
		var v := land.vertices[i]
		var p := Vector2(v.x,v.z)
		if not layers.has(p):
			var patch := island.noise(p/3.4,40)
			var base := VDZone.floor_color(zone(p),patch)
			var color := base.lerp(Color("dae5ec"),smoothstep(4.4,5.8,v.y))
			var sand := 1.0-smoothstep(0.16,0.55,v.y)
			# Exposed stone and scree underneath the snow line.
			var rock := smoothstep(1.72,2.75,v.y)*(1.0-smoothstep(4.2,5.35,v.y))
			layers[p] = [color,Vector2(0.42*patch,sand),Vector2(rock,1.0-smoothstep(-0.08,0.22,v.y))]
		land.colors[i] = layers[p][0]
		uv.append(layers[p][1])
		uv2.append(layers[p][2])
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = land.vertices
	arrays[Mesh.ARRAY_NORMAL] = land.normals
	arrays[Mesh.ARRAY_COLOR] = land.colors
	arrays[Mesh.ARRAY_TEX_UV] = uv
	arrays[Mesh.ARRAY_TEX_UV2] = uv2
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arrays)
	return mesh

func sea_mesh(plane: PlaneMesh) -> ArrayMesh:
	var arrays := plane.get_mesh_arrays()
	var uv := PackedVector2Array()
	for v: Vector3 in arrays[Mesh.ARRAY_VERTEX]:
		var p := Vector2(v.x,v.z)
		# Approximate shore distance using the generator's 0.32 bank slope.
		var depth := maxf(0,-island.ground(p)) if p.length()<47 else 4.0
		uv.append(Vector2(minf(1.0,depth/2.4),depth/0.32))
	arrays[Mesh.ARRAY_TEX_UV] = uv
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arrays)
	mesh.surface_set_material(0,VDMaterials.get_set(&"B").water)
	return mesh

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
			var color := Color.WHITE if detailed else tint((a + c) / 2.0)
			tile(land, water, a, b, c, color)
			tile(land, water, a, c, d, color.darkened(0.018))
			if not detailed:
				scatter(land, x, z)
	var ground := kit.instance(field_mesh(land) if detailed else land.mesh())
	node.add_child(ground)
	if detailed:
		ground.material_override = VDMaterials.get_set(&"B").terrain
		vegetation(node,at,Vector2(start))
		if island.version>=2:
			var shelves := Strata.escarpment(island,start,VDQuality.get_preset(VLQuality.level).lod)
			if shelves:
				var cliff := MeshInstance3D.new()
				cliff.mesh = shelves
				cliff.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
				node.add_child(cliff)
	if not water.vertices.is_empty():
		var surface := kit.instance(water.mesh())
		surface.material_override = sea
		surface.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		node.add_child(surface)
	return node

func vegetation(node: Node3D, cell: Vector2i, origin: Vector2) -> void:
	var batch := VLScatter.new()
	batch.chunk = cell
	batch.world_seed = island.salt
	batch.size = Vector2.ONE * Island.SIDE
	batch.position = Vector3(origin.x,0,origin.y)
	var source := island
	var clearings: Array[Rect2] = []
	batch.set_meta("clearings",clearings)
	batch.height_fn = func(x: float, z: float) -> float:
		return source.ground(origin + Vector2(x,z))
	batch.mask_fn = func(x: float, z: float, species: StringName) -> float:
		var p := origin + Vector2(x,z)
		for rect in clearings:
			if rect.has_point(p):
				return 0.0
		var h := source.ground(p)
		if h < 0.25 or h > 2.5 or p.length_squared() < (9 if species == &"bush_round" else 1):
			return 0.0
		if source.version>=3:
			if source.prepared and p.length()<6:
				return 0.0 if species==&"bush_round" else 0.22
			return 0.45 if species==&"bush_round" else 0.74
		return 1.0
	batch.add_rule(&"grass_tuft",76,{"max_variants":1,"y_offset":-0.025})
	batch.add_rule(&"bush_round",4,{"max_variants":1,"scale_max":0.8,"scale_min":0.55})
	if VLQuality.level > VLQuality.Level.LOW:
		batch.add_rule(&"flower_daisy",9,{"max_variants":1})
	node.add_child(batch)
	batch.build()
