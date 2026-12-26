extends RefCounted

const Island := preload("res://modules/world/island.gd")
const Kit := preload("res://modules/art/field_kit.gd")
const Facets := Kit.Facets
const Water := preload("res://modules/art/lagoon.gdshader")
const Strata := preload("res://modules/art/strata.gd")
var strata := Strata.new()
var detailed := false
var detail_tier := 1

# Counts are decorative instances per 100 m², before the biome/clearance mask.
# The GPU light cap on Android is independent from this scene detail tier.
const TUFTS := [22,49,76,112]
const FLOWERS := [0,5,9,15]
const SHRUBS := [1.8,2.8,4.0,4.5]

func grass_distance() -> float:
	return [12.0,18.0,25.0,34.0][detail_tier]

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
	if island.land.road(pos)<1.4:return Color("be945d")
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
	if island.land.PORT.has_point(Vector2(x+.5,z+.5)): return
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
			# Derive boundary normals from the world, not just this chunk.
			var x:=roundi(v.x)
			var z:=roundi(v.z)
			var dx:=island.vertex(Vector2i(x-1,z))-island.vertex(Vector2i(x+1,z))
			var dz:=island.vertex(Vector2i(x,z-1))-island.vertex(Vector2i(x,z+1))
			var normal:=Vector3(dx,2.,dz).normalized()
			var slope:=1.-normal.y
			var belt:=smoothstep(1.65,4.8,v.y+patch*.65)
			var snow:=smoothstep(5.25,7.6,v.y+patch*1.14-slope*7.)
			var color := base.lerp(Color("75836e"),belt*.71).lerp(Color("d4e4ed"),snow)
			color=color.lerp(Color("b9a875"),.32*(1.-smoothstep(.2,.82,v.y)))
			var sand := 1.0-smoothstep(0.16,0.55,v.y)
			# Exposed stone and scree underneath the snow line.
			var rock := smoothstep(1.72,4.4,v.y+patch*.8)*(1.-snow)
			rock=clampf(rock*(.41+patch*.29)+slope*2.,0.,1.)
			color = color.lerp(Color("b6885b"),1.0-smoothstep(0.85,1.95,island.land.road(p)))
			layers[p] = [color,Vector2(0.42*patch,sand),Vector2(rock,1.0-smoothstep(-0.10,0.28,v.y)),normal]
		land.colors[i] = layers[p][0]
		land.normals[i]=land.normals[i].lerp(layers[p][3],.84).normalized()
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
	var vertices:PackedVector3Array=arrays[Mesh.ARRAY_VERTEX]
	for i in vertices.size():
		vertices[i].x=maxf(vertices[i].x,-48)
		vertices[i].z=maxf(vertices[i].z,-72)
	arrays[Mesh.ARRAY_VERTEX]=vertices
	for v: Vector3 in vertices:
		var p := Vector2(v.x,v.z)
		# Approximate shore distance using the generator's 0.32 bank slope.
		var depth := maxf(0,-island.ground(p)) if p.length()<47 else 4.0
		uv.append(Vector2(minf(1.0,depth/2.4),depth/0.32))
	arrays[Mesh.ARRAY_TEX_UV] = uv
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arrays)
	mesh.surface_set_material(0,VDMaterials.get_set(&"B").water)
	return mesh

func terrain_point(p:Vector2)->Vector3:
	var point:=island.point(p)
	# The port already has C02 paving. Recess only the terrain underneath
	# to avoid coplanar flicker without changing the player's walk height.
	if island.land.PORT.grow(.01).has_point(p):point.y-=.15
	return point

func chunk(at: Vector2i) -> Node3D:
	var node := Node3D.new()
	var land := Facets.new()
	var water := Facets.new()
	var start := at * Island.SIDE
	# All vertices of an inner quay cell are coplanar. The city owns the
	# opaque surface, decoration and collision. Keep a two-triangle fallback
	# for a distant camera before the port has streamed in. Never simplify
	# the embankment, bridge or terrain cells crossing the mainland seam.
	var area:=Rect2(Vector2(start),Vector2.ONE*Island.SIDE)
	if start.x>=-48 and (area.position.y>=48 or area.end.y<=-48) and island.land.PORT.grow(-1.6).encloses(area):
		var a:=terrain_point(area.position)
		var b:=terrain_point(area.position+Vector2.RIGHT*Island.SIDE)
		var c:=terrain_point(area.end)
		var d:=terrain_point(area.position+Vector2.DOWN*Island.SIDE)
		if a.y==b.y and b.y==c.y and c.y==d.y:
			var slate:=Color("65565c")
			land.face(a,b,c,slate)
			land.face(a,c,d,slate)
			node.add_child(kit.instance(land.mesh()))
			node.set_meta("quay_base",true)
			return node
	for x in range(start.x, start.x + Island.SIDE):
		for z in range(start.y, start.y + Island.SIDE):
			var a := terrain_point(Vector2(x, z))
			var b := terrain_point(Vector2(x + 1, z))
			var c := terrain_point(Vector2(x + 1, z + 1))
			var d := terrain_point(Vector2(x, z + 1))
			var color := Color.WHITE if detailed else tint((a + c) / 2.0)
			tile(land, water, a, b, c, color)
			tile(land, water, a, c, d, color.darkened(0.018))
			if not detailed:
				scatter(land, x, z)
	var ground := kit.instance(field_mesh(land) if detailed else land.mesh())
	node.add_child(ground)
	if detailed:
		ground.material_override = VDMaterials.get_set(&"B").terrain
		if at.x< -4 or at.y< -6 or at.y>=4:western_water(node,land)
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
	if at.x<0 or absi(at.y)>=4:landmarks(node,at)
	return node

# Same shader and shore depth convention as the island. Use absolute XZ and
# the terrain's own triangles, so foam cannot move with the player.
func western_water(node:Node3D, ground:Facets)->void:
	var sea_points:=PackedVector3Array()
	var normals:=PackedVector3Array()
	var coords:=PackedVector2Array()
	for i in range(0,ground.vertices.size(),3):
		if minf(ground.vertices[i].y,minf(ground.vertices[i+1].y,ground.vertices[i+2].y))>0.05:continue
		for k in range(i,i+3):
			var p:=ground.vertices[k]
			sea_points.append(Vector3(p.x,0,p.z))
			normals.append(Vector3.UP)
			var depth:=maxf(0,-p.y)
			coords.append(Vector2(minf(depth/2.4,1),depth/0.32))
	if sea_points.is_empty():return
	var arrays:=[]
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX]=sea_points
	arrays[Mesh.ARRAY_NORMAL]=normals
	arrays[Mesh.ARRAY_TEX_UV]=coords
	var mesh:=ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arrays)
	var surface:=kit.instance(mesh)
	surface.material_override=VDMaterials.get_set(&"B").water
	surface.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	node.add_child(surface)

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
		if island.land.road(p)<1.6 or island.land.bridge(p) or island.land.PORT.has_point(p):return 0.0
		for rect in clearings:
			if rect.has_point(p):
				return 0.0
		var h := source.ground(p)
		if island.land.covered(p) or (h>2.45 and island.land.obstruction(p,.12)):return 0.
		if h < 0.23 or h > 6.2 or p.length_squared() < (9 if species == &"bush_round" else 1):
			return 0.0
		if source.version>=3:
			if source.prepared and p.length()<6:
				return 0.0 if species==&"bush_round" else 0.22
			var density:=.45 if species==&"bush_round" else .74
			if h>2.45:
				if species!=&"grass_tuft":density*=.53
				density*=1.-smoothstep(2.6,6.2,h)
			return density
		return 1.0
	batch.fixed_density = true
	batch.add_rule(&"grass_tuft",TUFTS[detail_tier],{"max_variants":1,"y_offset":-0.025})
	batch.add_rule(&"bush_round",SHRUBS[detail_tier],{"max_variants":1,"scale_max":0.8,"scale_min":0.55})
	if FLOWERS[detail_tier]>0:
		# Alternate species by patch on Ultra, keeping one flower batch per chunk.
		var species := &"flower_tulip" if detail_tier==3 and island.sample(cell.x,cell.y,65)<0.45 else &"flower_daisy"
		batch.add_rule(species,FLOWERS[detail_tier],{"max_variants":1})
	node.set_meta("plants",batch)
	node.add_child(batch)
	batch.build()

const Land := Island.Land

func mark_material(node:Node3D, key:String) -> void:
	var tones := {"ore":"a44f31","copper_ore":"30c5a1","moonstone":"bfa4ff","ash":"e2d690"}
	if not key in tones:return
	# Deposits vary by their parent transform. Markers share four local meshes.
	var cache_id := "deposit_"+key
	if kit.cache.has(cache_id):
		node.add_child(kit.instance(kit.cache[cache_id]))
		return
	var m:=Facets.new()
	var c:=Color(tones[key])
	if key=="ash":
		for i in 3:m.lump(Vector3(0,1.7+i*0.22,0),Vector3(0.31,0.11,0.31),c)
	else:
		# Roots start inside the smallest rock variant. Previously long,
		# evenly spaced vertical crystals visibly floated beside some rocks.
		for i in 7:
			var dir:=Vector3.RIGHT.rotated(Vector3.UP,i*2.38)
			var root:=dir*.17+Vector3.UP*.17
			var end:=dir*(.49+.07*(i%3))+Vector3.UP*(.33+.14*(i%4))
			var width:=.16 if i%2 else .105
			m.taper(root,end,Vector2.ONE*width*1.45,Vector2(width,width*.81),c.darkened(.13 if i%2 else 0.),5)
			if key=="moonstone":
				m.taper(end,end+(end-root)*.35,Vector2(width,width*.81),Vector2.ZERO,c.lightened(.42),5)
			else:
				m.lump(end,Vector3(width,width*.82,width*.94),c.lightened(.17),5)
	kit.cache[cache_id] = m.mesh()
	if key!="ash":
		kit.cache[cache_id].set_meta("strike_faces",m.vertices)
	node.add_child(kit.instance(kit.cache[cache_id]))

func landmarks(node:Node3D, cell:Vector2i) -> void:
	var m:=Facets.new()
	var wood:=Color("8c5231")
	var stone:=Color("7b7889")
	# The crossing and quay each own their entire intersection. The
	# connecting span ends at the *edges* of both decks, never beneath
	# a coplanar board. A recessed bed fills the narrow plank seams.
	var coast:=island.land
	if coast.grottos.has(cell):vault(m,cell)
	for z:float in [0.,coast.TURN.y]:
		if cell.y!=floori(z/12.):continue
		var limit:=coast.WEST.x if z else -16.
		for i in range(maxi(cell.x*24,-128),mini(cell.x*24+24,int(limit*2))):
			var x:=i*.5+.25
			if island.ground(Vector2(x,z))>.43:continue
			m.box(Vector3(x,.13,z),Vector3(.5,.18,2.7),wood.darkened(.3))
			m.box(Vector3(x,.27,z),Vector3(.489,.1,2.7),wood.lightened(.12+.16*island.sample(i,1,779)))
			for side:int in [-1,1]:
				var direction:=coast.route_sign if not z else -coast.route_sign
				if side==direction and absf(x-coast.JUNCTION.x)<1.6:continue
				m.box(Vector3(x,.77,z+1.32*side),Vector3(.5,.083,.085),wood)
				if i%4==0:
					m.box(Vector3(x,-.12,z+1.32*side),Vector3(.19,2.34,.19),wood)
					m.box(Vector3(x,1.02,z+1.32*side),Vector3(.22,.12,.22),Color("d4a450"))
	if cell.x==island.chunk_at(coast.JUNCTION).x:
		var length:=absf(coast.TURN.y)-2.7
		var boards:=ceili(length*2)
		var pitch:=length/boards
		for i in boards:
			var z:=coast.route_sign*(1.35+(i+.5)*pitch)
			if floori(z/12.)!=cell.y:continue
			m.box(Vector3(coast.JUNCTION.x,.13,z),Vector3(2.7,.18,pitch),wood.darkened(.3))
			m.box(Vector3(coast.JUNCTION.x,.27,z),Vector3(2.7,.1,pitch-.011),wood.lightened(.12+.16*island.sample(i,1,779)))
			if i%5==1:
				for side:int in [-1,1]:
					var post:=Vector3(coast.JUNCTION.x+1.35*side,.28,z)
					m.box(post,Vector3(.23,1.85,.23),wood)
					m.box(post+Vector3.UP*.93,Vector3(.27,.1,.27),Color("d4a450"))
	# Chunk-owned stone embankments with regularly spaced capstones.
	if coast.PORT.intersects(Rect2(Vector2(cell)*12.,Vector2(12,12))):
		for i in range(-33,34,2):
			for side:int in [-1,1]:
				for east in [false,true]:
					if east and side<0 and absi(i)<3:continue
					var q:=island.land.CITY+Vector2(33.5*side,i) if east else island.land.CITY+Vector2(i,33.5*side)
					if island.chunk_at(q)!=cell:continue
					var foot:=Vector3(q.x,0,q.y)
					var size:=Vector3(.85,2.22,1.99) if east else Vector3(1.99,2.22,.85)
					m.box(foot,size,stone.lerp(Color("aca09f"),island.sample(i,side,931)))
					m.box(foot+Vector3.UP*1.16,size*Vector3(1.05,.09,1.05),stone.lightened(.28))
					if (i+33)%6==0:m.box(foot+Vector3.UP*1.33,Vector3(.94,.6,.95),stone.darkened(.14))
	if island.chunk_at(island.land.GATE)==cell or island.chunk_at(island.land.WEST)==cell:
		var foot:=island.point(island.land.GATE if island.chunk_at(island.land.GATE)==cell else island.land.WEST)
		for k in [-1,1]:
			var base:=foot+Vector3(0,0,2*k)
			var tower:=Facets.new()
			for i in 8:
				var course:=base+Vector3.UP*(i*0.46+0.21)
				var shade:=stone.lerp(Color("ceb198"),0.12+i*0.022)
				var half:=0.35 if i%2 else 0.56
				for side:int in [-1,1]:
					var width:=1.61*(half if side<0 else 1-half)
					(m if i<2 else tower).box(course+Vector3(0,0,side*(1.63-width)*0.5),Vector3(1.55,0.448,width),shade.darkened(0.03 if side<0 else 0.0))
			for h:float in [0.16,1.12,3.6]:
				(m if h<.9 else tower).box(base+Vector3.UP*h,Vector3(1.74,0.16,1.82),stone.darkened(0.2))
			for sign_z in [-1,1]:
				tower.box(base+Vector3(0.81,2.04,0.64*sign_z),Vector3(0.13,2.94,0.155),wood)
			for h:float in [3.72,3.92,4.12]:
				tower.taper(base+Vector3.UP*h,base+Vector3.UP*(h+0.25),Vector2.ONE*(1.84-(h-3.72)),Vector2.ONE*(1.51-(h-3.72)),Color("333954"),4)
			tower.taper(base+Vector3.UP*5.22,base+Vector3.UP*5.72,Vector2.ONE*0.14,Vector2.ZERO,Color("d4a450"))
			tower.taper(base+Vector3.UP*3.76,base+Vector3.UP*5.3,Vector2.ONE*1.73,Vector2.ONE*0.04,Color("44456a"),4)
			tower.box(base+Vector3(0.86,2.3,0),Vector3(0.06,2,0.75),Color("76468d"))
			tower.lump(base+Vector3(0.92,2.56,0),Vector3(0.08,0.34,0.24),Color("f3bf60"),4)
			register_gate(node,tower,base,Vector3(1.87,4.84,1.9),.91)
		var lintel:=Facets.new()
		lantern(lintel,node,foot,island.chunk_at(coast.GATE)==cell)
		lintel.box(foot+Vector3.UP*3.12,Vector3(1.05,0.63,3.26),wood)
		lintel.box(foot+Vector3.UP*3.41,Vector3(1.37,0.14,3.3),Color("dbac60"))
		for i in 5:
			lintel.box(foot+Vector3(0.535,3.08,(i-2)*0.49),Vector3(0.06,0.16,0.17),Color("d5bc86"))
		register_gate(node,lintel,foot,Vector3(1.42,1.65,3.3),1.96,posts[island.chunk_at(coast.GATE)==cell])
	if island.chunk_at(island.land.RUIN)==cell:
		var center:=island.point(island.land.RUIN)
		for i in 3:
			var p:=island.land.RUIN+Vector2((i-1)*1.3,-1.7+.35*absf(i-1))
			slab(m,island.point(p),posmod(island.land.sign_index()+2-i,3))
		for i in 32:
			var dir:=Vector3.RIGHT.rotated(Vector3.UP,i*TAU/32.0)
			var hue:=Color("6d6c83").lerp(Color("c3b4b2"),island.sample(i,3,733))
			if i%5:m.lump(center+dir*3.7,Vector3(0.56,0.11,0.56),hue,6)
			if i%4==0:
				m.taper(center+dir*4.5,center+dir*4.5+Vector3.UP*0.28,Vector2.ONE*0.19,Vector2.ONE*0.08,Color("93cace"))
		for i in 5:
			m.lump(center+Vector3(0,0,4.6+i*0.77),Vector3(1.03,0.078,0.43),stone.lightened(0.13*i),7)
		for side in [-1,1]:
			var arch:=center+Vector3(2.09*side,-0.05,7.5)
			m.box(arch+Vector3.UP*0.76,Vector3(1.26,1.52,1.04),stone)
			m.box(arch+Vector3.UP*1.56,Vector3(1.38,0.19,1.16),stone.darkened(0.18))
			m.taper(arch+Vector3.UP*1.63,arch+Vector3.UP*2.37,Vector2.ONE*0.55,Vector2.ONE*0.26,stone,5)
			m.lump(arch+Vector3.UP*2.66,Vector3(0.18,0.52,0.21),Color("a498e7"),5)
	for wall:Rect2 in island.land.WALLS:
		if island.chunk_at(wall.get_center())!=cell:continue
		var long_x:=wall.size.x>wall.size.y
		var span:=maxf(wall.size.x,wall.size.y)
		var count:=ceili(span/1.5)
		for j in count:
			var p:=wall.get_center()+(Vector2.RIGHT if long_x else Vector2.DOWN)*((j+0.5)*span/count-span*0.5)
			var level:=2+int(island.sample(roundi(p.x),roundi(p.y),772)*5)
			var base:=island.point(p)
			for i in level:
				var size:=Vector3(span/count-0.023,0.45,0.81)
				m.box(base+Vector3.UP*(0.46*i+0.19),size if long_x else Vector3(size.z,size.y,size.x),stone.lerp(Color("507957") if i==level-1 else Color("b6ada6"),0.32))
			if j==0 and wall.position.y< -20:m.taper(base,base+Vector3.UP*3.9,Vector2.ONE*0.71,Vector2.ONE*0.43,stone,8)
	if not m.vertices.is_empty():node.add_child(kit.instance(m.mesh()))

# Face the opening along +Z. One shared draw surface with local landmarks;
# dark undersides and overlapping eroded courses, never a light or alpha pass.
func vault(m:Facets,cell:Vector2i)->void:
	var base:=island.point(island.land.grottos[cell])
	var palette:=[Color("5b6373"),Color("796c68"),Color("766782")]
	var tint:Color=palette[posmod(cell.x+cell.y,3)]
	m.box(base+Vector3(0,1.43,-1.69),Vector3(5.89,3.55,.61),tint.darkened(.68))
	for k in island.land.PARTS.size():
		var bed:Rect2=island.land.PARTS[k]
		var count:=6 if not k else 2
		for i in count:
			var x:=bed.position.x+bed.size.x*(i+.5)/count
			var axis:=base+Vector3(x,-.44,bed.get_center().y)
			var r0:=Vector2(.67 if not k else .62,bed.size.y*.62)
			var step:=.73+island.sample(cell.x*7+k,cell.y-i,2644)*.19
			for layer in 5:
				var seed:=island.sample(cell.x*6+i,cell.y*5+layer,2645)
				var end:=axis+Vector3(seed*.29-.146,step,-.085)
				if k and layer<3:
					var direction:=Vector3(0,0,1.19)
					var lip:=axis.lerp(end,.53)+direction*(.64+.24*seed)
					m.lump(lip,Vector3(.58+seed*.19,.45+seed*.19,.61+seed*.22),tint.darkened(.06+.31*(1.-seed)),6)
				if layer==0 and k:
					for j in 5:
						var offset:=Vector3(0,.52,1.62)+Vector3(cos(j)*.41,0,sin(j)*.25)
						var r:=.29+.17*cos(j*2.4)
						m.lump(axis+offset,Vector3(r,.8*r,r*.91),tint.lerp(Color("a9aba3"),.17*j),6)
				var color:=tint.lerp(Color("d4d7de"),seed*.22)
				if layer==4:color=color.lerp(Color("91a069") if base.y<4.3 else Color("d0e7eb"),.58)
				if not k and layer<4:color=color.darkened(.42)
				m.taper(axis,end,r0*(.92+seed*.12),r0*(1.-seed*.14),color,7)
				axis=end-Vector3.UP*.042
	# Tilted lintel beds leave the entrance and its mineral vein in view.
	for i in 4:
		var x:=(i-1.5)*1.32
		var c:=base+Vector3(x,3.39+.32*cos(i*2.),-1.11)
		m.lump(c,Vector3(1.27+.12*(i%2),.49,1.68),tint.lerp(Color("dad7da"),.04*i))
		m.lump(c+Vector3.UP*.46,Vector3(1.05,.46+.24*(i%2),1.31),Color("95a486") if base.y<4.3 else Color("c6d9df"))
	# Small quartz fans flank the seam on the shaded back wall.
	for i in 10:
		var a:=base+Vector3(-1.3+i*.27,.33+sin(i*1.1)*.21,-1.13)
		var b:=a+Vector3(.32*cos(i),1.2,.6)*(.25+.26*island.sample(cell.y,i,2652))
		m.taper(a,b,Vector2(.11,.12),Vector2(.074,.08),Color("638baf"),5)
		m.taper(b,b+(b-a)*.44,Vector2(.074,.08),Vector2.ZERO,Color("afe9ea"),5)

# Only the small glass is separate from the existing gate surface. No new
# point lights, transparency, animation players, timers or shadow casters.
var posts:Dictionary[bool,WeakRef]={}

func lantern(m:Facets,node:Node3D,foot:Vector3,far:bool)->void:
	var brass:=Color("d89b44")
	var iron:=Color("392f43")
	var stem:=foot+Vector3(.62,2.25,-.92)
	m.box(stem+Vector3.UP*.38,Vector3(.09,.62,.09),iron)
	for y:float in [.19,-.19]:
		m.box(stem+Vector3.UP*y,Vector3(.47,.071,.47),brass)
	m.taper(stem+Vector3.UP*.21,stem+Vector3.UP*.38,Vector2.ONE*.38,Vector2.ONE*.067,iron,4)
	for side:int in [-1,1]:
		for edge:int in [-1,1]:
			m.box(stem+Vector3(side*.174,0,edge*.174),Vector3(.041,.37,.041),iron)
	var lens:=Facets.new()
	lens.box(stem,Vector3(.315,.32,.315),Color.WHITE)
	var model:=kit.instance(lens.mesh())
	model.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	model.name="WatchGlass"
	var surface:=StandardMaterial3D.new()
	surface.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
	surface.albedo_color=Color("4b5864")
	model.material_override=surface
	node.add_child(model)
	posts[far]=weakref(model)

func update_glass(board:RefCounted)->void:
	if not posts:return
	var row:Dictionary=board.rows.get("lantern",{})
	for far:bool in posts:
		var model:MeshInstance3D=posts[far].get_ref()
		if not model:continue
		var active:bool=row.get("stage",0)==2 and row.get("far",false)==far
		var color:=Color("ffe07b") if active else Color("4b5864")
		if model.material_override.albedo_color!=color:model.material_override.albedo_color=color

# Three ground plaques read from left to right when entering from the south.
# Their relief fits the existing open floor without raising a physical step.
static func slab(m:Facets,at:Vector3,mark:int)->void:
	var top:=at+Vector3.UP*.122
	var gold:=Color("ffcc79")
	m.taper(at-Vector3.UP*.17,top,Vector2.ONE*.63,Vector2.ONE*.56,Color("52485e"),8)
	m.taper(top,top+Vector3.UP*.012,Vector2.ONE*.49,Vector2.ONE*.49,Color("25384d"),8)
	top+=Vector3.UP*.03
	if mark==0:
		for i in 3:
			var a:=top+Vector3(-.32+i*.22,0,-.112 if i%2 else .112)
			var b:=a+Vector3(.22,0,.224 if i%2 else -.224)
			var side:=Vector3.BACK*.104
			m.face(a,b,b+side,gold)
			m.face(a,b+side,a+side,gold)
		return
	var count:=10 if mark==2 else 8
	for i in count:
		var v:=[top,top]
		for j in 2:
			var angle:=TAU*(i+j)/count-PI*.5
			var r:=.398 if mark==1 or (i+j)%2==0 else .19
			v[j]+=Vector3(cos(angle)*(.58 if mark==1 else 1.),0,sin(angle))*r
		m.face(top,v[0],v[1],gold if mark==2 else Color("97d390"))
	if mark==1:m.box(top+Vector3.UP*.014,Vector3(.044,.014,.74),Color("45775d"))

# Cut a single complete architectural panel, retaining its shadow, collision
# and two lower masonry courses. The other tower and the bridge stay opaque.
var relief:=ShaderMaterial.new()
var gate_parts:Dictionary={}
func register_gate(node:Node3D,surface:Facets,base:Vector3,size:Vector3,lift:float,glass:WeakRef=null)->void:
	var part:=kit.instance(surface.mesh())
	node.add_child(part)
	var corner:=base+Vector3(-size.x*.5,lift,-size.z*.5)
	gate_parts[base]=[weakref(part),part.cast_shadow,AABB(corner,size),false,glass]

func gate_view(player:Vector3,towards_camera:Vector3)->void:
	var chest:=player+Vector3.UP*.94
	if not relief.shader:relief.shader=preload("res://modules/world/gate.gdshader")
	relief.set_shader_parameter("subject",chest)
	var far:=chest+towards_camera*13.
	for base:Vector3 in gate_parts:
		var data:Array=gate_parts[base]
		if not data[3] and player.distance_squared_to(base)>196:continue
		var part:MeshInstance3D=data[0].get_ref()
		if not part:continue
		var box:AABB=data[2]
		var cut:=box.grow(.24 if data[3] else .09).intersects_segment(chest,far)!=null
		if cut==data[3]:continue
		data[3]=cut
		preload("res://modules/world/veil.gd").set_cut(part,cut,relief,data[1])
		if data[4]:
			var light:MeshInstance3D=data[4].get_ref()
			if light:light.visible=not cut
