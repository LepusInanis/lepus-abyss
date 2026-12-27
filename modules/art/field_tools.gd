extends RefCounted
## Original tier profiles in C03 socket coordinates. The positive-X working
## points and handle radius match the work solver at every tier and LOD.
static var cache: Dictionary[String,ArrayMesh] = {}
static var surface: StandardMaterial3D
var mesh := SurfaceTool.new()

func band(first: Vector3, last: Vector3, radius: Vector2, cap: Vector2, c: Color, horizontal: bool=false) -> void:
	var count := 8
	for i in count:
		var here := Vector2.RIGHT.rotated(TAU*i/count)
		var there := Vector2.RIGHT.rotated(TAU*(i+1)/count)
		var a := Vector3(here.x,0,here.y)
		var b := Vector3(there.x,0,there.y)
		if horizontal:
			a = Vector3(0,-here.x,here.y)
			b = Vector3(0,-there.x,there.y)
		var pa := first+a*Vector3(radius.x,radius.x,radius.y)
		var pb := first+b*Vector3(radius.x,radius.x,radius.y)
		var qa := last+a*Vector3(cap.x,cap.x,cap.y)
		var qb := last+b*Vector3(cap.x,cap.x,cap.y)
		mesh.set_color(c)
		for p: Vector3 in [pa,pb,qa,pb,qb,qa]:
			mesh.add_vertex(p)
		mesh.set_color(c.darkened(.16))
		for p: Vector3 in [first,pb,pa,last,qa,qb]:
			mesh.add_vertex(p)

func shaft(y: float, end: float, r: float, radius: float, ink: Color) -> void:
	band(Vector3.UP*y,Vector3.UP*end,Vector2.ONE*r,Vector2.ONE*radius,ink)

func head(profile: Array, ink: Color, edge: Color) -> void:
	for i in range(1,profile.size()):
		var lo: Vector4 = profile[i-1]
		var hi: Vector4 = profile[i]
		band(Vector3(lo.x,lo.y,0),Vector3(hi.x,hi.y,0),Vector2(lo.z,lo.w),Vector2(hi.z,hi.w),edge if i==profile.size()-1 else ink,true)

func create(id: String, tier: int) -> ArrayMesh:
	mesh.begin(Mesh.PRIMITIVE_TRIANGLES)
	mesh.set_smooth_group(-1)
	var wood: Color = [Color("bf8449"),Color("985330"),Color("624239")][tier]
	var head_tone: Color = [Color("d19457"),Color("807583"),Color("627496")][tier]
	var edge: Color = [Color("f2c883"),Color("c4b9a7"),Color("d2f2ff")][tier]
	var strap: Color = [Color("68412a"),Color("dfb579"),Color("dd9046")][tier]
	shaft(-.198,-.137,.031,.023,strap)
	shaft(-.137,.854,.021,.024,wood)
	for i in range(2+tier):
		shaft(.617+i*.021,.632+i*.021,.028,.029,strap)
	if tier==2:
		shaft(-.11,.018,.022,.022,Color("353043"))
		shaft(.01,.03,.024,.024,strap)
		shaft(.859,.906,.035,.024,strap)
	if id=="axe":
		match tier:
			0: head([Vector4(-.041,.78,.048,.04),Vector4(.102,.78,.056,.029),Vector4(.228,.77,.091,.006)],head_tone,edge)
			1: head([Vector4(-.06,.782,.031,.023),Vector4(.06,.789,.077,.055),Vector4(.165,.802,.088,.034),Vector4(.228,.77,.112,.007)],head_tone,edge)
			2: head([Vector4(-.062,.78,.052,.048),Vector4(.05,.784,.042,.04),Vector4(.098,.81,.037,.029),Vector4(.173,.759,.133,.023),Vector4(.228,.77,.126,.004)],head_tone,edge)
	else:
		match tier:
			0: head([Vector4(-.09,.788,.067,.045),Vector4(.075,.787,.054,.038),Vector4(.314,.718,.011,.012)],head_tone,edge)
			1: head([Vector4(-.215,.766,.064,.022),Vector4(-.126,.808,.035,.038),Vector4(.055,.796,.065,.052),Vector4(.23,.768,.031,.026),Vector4(.314,.718,.005,.009)],head_tone,edge)
			2: head([Vector4(-.30,.712,.005,.006),Vector4(-.20,.799,.032,.036),Vector4(0,.825,.055,.057),Vector4(.21,.799,.04,.032),Vector4(.314,.718,.006,.006)],head_tone,edge)
	shaft(.718,.849,.046,.043,strap)
	mesh.generate_normals()
	mesh.index()
	mesh.set_material(surface)
	return mesh.commit()

static func model(id: String, tier: int) -> ArrayMesh:
	var stamp := id+str(tier)
	if not surface:
		surface = StandardMaterial3D.new()
		surface.vertex_color_use_as_albedo = true
		surface.vertex_color_is_srgb = true
		surface.roughness = .65
	if not cache.has(stamp):
		cache[stamp] = new().create(id,tier)
	return cache[stamp]

static func fit(prop: Node3D, id: String, tier: int) -> void:
	if id not in ["axe","pick"] or tier not in [0,1,2] or prop.get_meta("tier",-1)==tier:
		return
	var part := prop.find_children("*","MeshInstance3D",true,false)[0] as MeshInstance3D
	part.mesh = model(id,tier)
	part.material_override = null
	part.set_surface_override_material(0,null)
	prop.set_meta("tier",tier)
