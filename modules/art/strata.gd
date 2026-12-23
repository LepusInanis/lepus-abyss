extends RefCounted
## Outcrops follow the island height field. Boulders retain the resource ID, drop
## table, collision and interaction radius. Only this mesh cache is visual.
const Island := preload("res://modules/world/island.gd")
const FAMILIES := [
	# base, cleavage shadow, mineral edge
	["7a8291","37374a","c6d4db"], # blue slate
	["998775","584d48","e2c49d"], # sandstone
	["82838b","474354","dad5c5"], # granite
	["666378","353044","beb1ca"]] # basalt

var cache := {}

func boulder(zone: StringName, variant: int, lod: int) -> ArrayMesh:
	var key := "%s.%d.%d"%[zone,variant,lod]
	if cache.has(key):
		return cache[key]
	var family := variant%4
	if zone==&"coast" and family!=2:
		family = 1
	elif zone==&"highland" and family==1:
		family = 3
	var m := VDMesh.new(1033+variant*73+family)
	var r := m.rng
	var style := VDZone.style(zone)
	var patina := VDStyle.c(style,"moss")
	var mineral: Array = FAMILIES[family]
	var base := Color(mineral[0]).lerp(VDStyle.c(style,"rock"),0.18)
	var shadow := Color(mineral[1])
	var bright := Color(mineral[2])
	var moss := zone==&"forest" or (zone!=&"coast" and variant%3==2)
	var elevation: float = [0.93,0.74,1.02,1.16][family]
	var slope := Vector2(r.randf_range(-0.11,0.17),r.randf_range(-0.15,0.2))
	# Disjoint planes with steep faces, receding mineral seams and an
	# asymmetric crown. A tilted fissure between the two main blocks.
	var beds: int = [3,3,2,1][family]
	var sides: int = [9,10,9,7][family]
	var radius := Vector3(0.69, elevation*r.randf_range(0.94,1.1), 0.7)
	if variant%2:
		radius *= Vector3(1.1,0.96,0.88)
	var wet := patina if moss else base
	# Flatter, interrupted bedding in slate. Granite has an off-centre
	# cleavage plane and a broader secondary block.
	if family==0:
		radius *= Vector3(1.1,0.92,0.83)
	elif family==2:
		slope.y -= 0.17
		radius *= Vector3(0.86,1.0,1.04)
	elif family==3:
		radius *= Vector3(0.76,1.08,0.92)
	_block(m,Vector3(-0.18,-0.2,0),radius,sides,beds,slope,base,shadow,bright,wet,lod)
	_block(m,Vector3(0.43,-0.19,0.14),radius*Vector3(0.73,0.89,0.81),
		6,mini(2,beds),slope+Vector2(0.13,-0.24),base.darkened(0.06),shadow,bright,wet,lod)
	# _face emits one triangle per consecutive triple. Keep the primary
	# surfaces on CPU once per cached variant, before adding loose scree.
	var faces := m.pos
	# Broken spurs at the foot cushion the join to sloped terrain.
	for i in 5-lod:
		var a := i*1.256+0.25
		var ratio := r.randf_range(0.19,0.39)
		var center := Vector3(cos(a)*0.68,-0.135,sin(a)*0.63)
		_block(m,center,Vector3(ratio,0.17+ratio*0.58,ratio*0.74),5,1,slope,
			base.lerp(shadow,0.25),shadow,bright,base,2)
	if lod==0:
		for i in 8:
			var a := r.randf()*TAU
			var where := Vector3(cos(a),0,sin(a))*r.randf_range(0.72,1.03)
			m.rock(where,Vector3(0.14,0.1,0.13)*r.randf_range(0.6,1.2),0,shadow,base)
	var mesh := m.commit(null,VDMaterials.get_set(&"B").lit)
	mesh.set_meta("strike_faces",faces)
	cache[key] = mesh
	return mesh

# Approach from above and in front of the near lip. Return the first
# intersection, not a buried point on the second block of a split rock.
static func strike_face(mesh: Mesh, toward: Vector3) -> Vector3:
	if not mesh or not mesh.has_meta("strike_faces"):
		return Vector3.INF
	var verts: PackedVector3Array = mesh.get_meta("strike_faces")
	var start := toward*1.35+Vector3.UP*1.18
	var end := Vector3.UP*.12
	var closest := Vector3.INF
	for i in range(0,verts.size(),3):
		var point: Variant = Geometry3D.segment_intersects_triangle(start,end,verts[i],verts[i+1],verts[i+2])
		if point!=null and (not closest.is_finite() or point.y>closest.y):
			closest = point
	return closest

static func _face(m: VDMesh,a: Vector3,b: Vector3,c: Vector3,tint: Color) -> void:
	var n := (c-a).cross(b-a)
	if n.length_squared()<0.000000001:
		return
	n = n.normalized()
	m.tri(m._add(a,n,tint),m._add(b,n,tint),m._add(c,n,tint))

static func _block(m: VDMesh,center: Vector3,size: Vector3,n: int,beds: int,slope: Vector2,
		base: Color,shadow: Color,light: Color,top: Color,lod: int) -> void:
	var r := m.rng
	var outline := PackedVector3Array()
	var start := r.randf_range(0.0,0.75)
	for i in n:
		var a := start+TAU*(i+r.randf_range(-0.18,0.18))/n
		var point := Vector3(cos(a),0,sin(a))*r.randf_range(0.83,1.12)
		point.y = slope.dot(Vector2(point.x,point.z))+r.randf_range(-0.067,0.067)
		outline.append(point)
	var profile := [Vector2(0,0.83),Vector2(0.25,1)]
	var bands := [base.lerp(shadow,0.42)]
	for i in range(1,beds):
		var h := 0.22+0.7*(i+r.randf_range(-0.18,0.2))/beds
		var w := 1.08-h*0.25
		profile.append(Vector2(h-0.023,w))
		bands.append(base.lerp(shadow,0.16 if i==1 else 0.05))
		if lod<2:
			profile.append(Vector2(h,w-0.061))
			bands.append(shadow.lerp(base,0.28))
		profile.append(Vector2(h+0.043,w+0.01))
		bands.append(shadow.lerp(base,0.52))
		if lod==0 and i==1:
			profile.append(Vector2(h+0.059,w+0.011))
			bands.append(light.lerp(base,0.32))
	profile.append(Vector2(0.9,0.78))
	bands.append(base)
	profile.append(Vector2(1.0,r.randf_range(0.48,0.69)))
	bands.append(base.lerp(light,0.27))
	var old := PackedVector3Array()
	var lean := Vector3(r.randf_range(-0.22,0.22),0,r.randf_range(-0.16,0.18))
	for j in profile.size():
		var layer: Vector2 = profile[j]
		var ring := PackedVector3Array()
		for i in n:
			var p := outline[i]
			var w := layer.y+0.077*sin(i*9.0+layer.x*7.0)
			var uplift := layer.x+p.y*layer.x
			ring.append(center+size*(Vector3(p.x*w,uplift,p.z*w)+lean*layer.x))
		if j:
			for i in n:
				var k := (i+1)%n
				var col: Color = bands[j-1].darkened(r.randf_range(0.0,0.1))
				_face(m,old[i],old[k],ring[i],col)
				_face(m,ring[i],old[k],ring[k],col.lightened(r.randf_range(0,0.035)))
		old = ring
	var peak := center+size*(Vector3.UP*1.04+lean)
	for i in n:
		var a := old[i]
		var b := old[(i+1)%n]
		var exposed := base.lerp(light,r.randf_range(0.14,0.27))
		if top!=base and i%5<3:
			exposed = exposed.lerp(top,0.75)
		if i%4==1 and lod<2:
			# Split the face itself to avoid decal z-fighting.
			var l := a.lerp(b,0.42)
			var h := a.lerp(b,0.51)
			var tip := peak.lerp(b,0.2)
			_face(m,peak,a,tip,exposed)
			_face(m,tip,a,l,exposed)
			_face(m,tip,l,h,shadow)
			_face(m,tip,h,b,exposed)
		else:
			_face(m,peak,a,b,exposed)
		if top!=base and i%3==0 and lod==0:
			m.blob(a.lerp(peak,0.23),size*Vector3(0.16,0.054,0.18),0,0.17,
				[top.darkened(0.24),top,top.lightened(0.14)])

# Contour-aligned shallow shelves embedded in steep slopes. Each sample
# follows the same triangulation as the player, overhangs stay below 16 cm.
static func escarpment(source: Island, origin: Vector2i, lod: int) -> ArrayMesh:
	var m := VDMesh.new(hash(origin)^source.salt)
	var r := m.rng
	for ix in range(0,Island.SIDE,2):
		for iz in range(0,Island.SIDE,2):
			var cell := origin+Vector2i(ix,iz)
			var p := Vector2(cell)+Vector2(0.4,0.4)+Vector2(source.sample(cell.x,cell.y,53),source.sample(cell.x,cell.y,54))
			var h := source.ground(p)
			if h<1.85:
				continue
			var grad := Vector2(source.ground(p+Vector2.RIGHT)-source.ground(p-Vector2.RIGHT),
				source.ground(p+Vector2.DOWN)-source.ground(p-Vector2.DOWN))*0.5
			if grad.length()<0.31:
				continue
			var up := grad.normalized()
			var across := Vector2(up.y,-up.x)
			var half := r.randf_range(0.54,1.28)
			var rise := r.randf_range(0.075,0.155)
			var tint := Color("717285").lerp(Color("94919c"),r.randf())
			var snow := smoothstep(3.9,5.8,h)
			var prev := PackedVector3Array()
			for i in 6:
				var t := i*0.4-1.0
				var c := p+across*half*t+up*r.randf_range(-0.18,0.18)
				var offset := rise*(1.0-t*t)
				var end := source.point(c+up*r.randf_range(0.21,0.72))-Vector3.UP*0.06
				var lip := source.point(c)+Vector3.UP*(offset-0.01)
				var edge := source.point(c-up*0.055)+Vector3.UP*(offset-0.046)
				var base := source.point(c-up*0.17)-Vector3.UP*0.115
				var profile := PackedVector3Array([base,edge,lip,end])
				if i>0:
					var shade := tint.lerp(Color("cbd6da"),snow)
					for j in 3:
						var col: Color = [shade.darkened(0.34),shade.lightened(0.15),shade][j]
						_face(m,prev[j],profile[j],prev[j+1],col)
						_face(m,profile[j],profile[j+1],prev[j+1],col)
				prev = profile
			if lod<2 and h<4.5:
				for i in 4-lod:
					var where := source.point(p-up*r.randf_range(0.25,0.86)+across*r.randf_range(-0.68,0.68))
					m.rock(where,Vector3(0.26,0.13,0.22)*r.randf_range(0.45,1),0,tint.darkened(0.2),tint)
	return m.commit(null,VDMaterials.get_set(&"B").lit) if m.vcount() else null
