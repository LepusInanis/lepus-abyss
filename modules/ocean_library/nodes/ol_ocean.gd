class_name OLOcean
extends Node3D
## Animated ocean surface: one mesh, one draw call. A rectilinear grid with a fine uniform centre
## (OLQuality "ocean_step" / "ocean_size") whose spacing grows geometrically to the horizon, so
## there are no LOD cracks. The patch follows `follow` (snapped to the grid step); waves are
## evaluated in world space, so moving the patch never changes the sea.
##
## Colour, transparency and shore foam come from a seabed depth map (set_depth_function or
## set_depth_image); without one the sea is deep everywhere. The node's global Y is the water level.
## height_at() mirrors the GPU waves on the CPU (floating props, splash spawns; no physics here).
##
##   var ocean := OLOcean.new()
##   ocean.sea = &"tropical"; ocean.weather = &"breezy"; ocean.follow = camera
##   add_child(ocean)
##   ocean.set_depth_function(func(x, z): return island_seabed_depth(x, z), Rect2(-128, -128, 256, 256))

const WEATHER := {
	&"calm": {"amplitude": 0.35, "speed": 0.75, "crest": 0.0, "clarity": 1.0},
	&"breezy": {"amplitude": 1.0, "speed": 1.0, "crest": 0.12, "clarity": 1.0},
	&"foggy": {"amplitude": 0.55, "speed": 0.8, "crest": 0.0, "clarity": 0.8},
	&"storm": {"amplitude": 2.4, "speed": 1.35, "crest": 0.95, "clarity": 0.45},
}
## (dir.x, dir.z, steepness, wavelength m) of the four Gerstner components.
const WAVES := [Vector4(1.0, 0.3, 0.11, 21.0), Vector4(0.55, 1.0, 0.09, 12.5), Vector4(-0.45, 1.0, 0.07, 7.3), Vector4(0.9, -0.55, 0.05, 4.1)]
const GRAVITY := 9.8
const HORIZON := 1600.0

@export var sea: StringName = &"tropical":
	set(v):
		sea = v
		if is_inside_tree():
			apply_sea()
@export var weather: StringName = &"breezy":
	set(v):
		weather = v
		if is_inside_tree():
			apply_weather()
@export var follow: Node3D
@export var depth_scale := 40.0        ## metres represented by the depth map's full range
@export var default_depth := 40.0      ## depth outside the depth map
## 1 = normal sea; lower values fade the surface for a see-through "dive" view from above.
@export_range(0.0, 1.0) var surface_alpha := 1.0:
	set(v):
		surface_alpha = v
		OLMaterials.ocean_material().set_shader_parameter(&"surface_alpha", v)

var time := 0.0
var mesh_instance: MeshInstance3D
var _depth_img: Image
var _depth_rect := Rect2()
var _amplitude := 1.0
var _speed := 1.0
var _step := 2.0


func _ready() -> void:
	mesh_instance = MeshInstance3D.new()
	mesh_instance.name = "Surface"
	mesh_instance.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mesh_instance.material_override = OLMaterials.ocean_material()
	add_child(mesh_instance)
	OLQuality.listen(_on_quality)
	_rebuild()
	apply_sea()
	apply_weather()


func _exit_tree() -> void:
	OLQuality.unlisten(_on_quality)


func _on_quality(_l: int) -> void:
	_rebuild()


func _process(delta: float) -> void:
	time += delta * _speed
	var m := OLMaterials.ocean_material()
	m.set_shader_parameter(&"ocean_time", time)
	if follow and mesh_instance:
		var p := follow.global_position
		mesh_instance.global_position = Vector3(snappedf(p.x, _step * 4.0), global_position.y, snappedf(p.z, _step * 4.0))


## Grid coordinates along one axis: uniform step inside +-size/2, then geometric growth.
static func axis_coords(size: float, step: float, horizon := HORIZON) -> PackedFloat32Array:
	var half := PackedFloat32Array()
	var x := 0.0
	half.append(0.0)
	while x < size * 0.5:
		x += step
		half.append(x)
	var s := step
	while x < horizon:
		s *= 1.35
		x += s
		half.append(x)
	var out := PackedFloat32Array()
	for i in range(half.size() - 1, 0, -1):
		out.append(-half[i])
	for v in half:
		out.append(v)
	return out


func _rebuild() -> void:
	_step = float(OLQuality.get_setting("ocean_step"))
	mesh_instance.mesh = build_mesh(float(OLQuality.get_setting("ocean_size")), _step)


## Flat grid mesh (y = 0); the shader does all the motion.
static func build_mesh(size: float, step: float) -> ArrayMesh:
	var xs := axis_coords(size, step)
	var n := xs.size()
	var verts := PackedVector3Array()
	verts.resize(n * n)
	var nrm := PackedVector3Array()
	nrm.resize(n * n)
	for j in n:
		for i in n:
			verts[j * n + i] = Vector3(xs[i], 0.0, xs[j])
			nrm[j * n + i] = Vector3.UP
	var idx := PackedInt32Array()
	idx.resize((n - 1) * (n - 1) * 6)
	var k := 0
	for j in n - 1:
		for i in n - 1:
			var a := j * n + i
			# clockwise front faces seen from above (Godot convention)
			idx[k] = a; idx[k + 1] = a + 1; idx[k + 2] = a + n
			idx[k + 3] = a + 1; idx[k + 4] = a + n + 1; idx[k + 5] = a + n
			k += 6
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = verts
	arrays[Mesh.ARRAY_NORMAL] = nrm
	arrays[Mesh.ARRAY_INDEX] = idx
	var m := ArrayMesh.new()
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	m.custom_aabb = AABB(Vector3(-HORIZON, -6.0, -HORIZON), Vector3(HORIZON * 2.0, 12.0, HORIZON * 2.0))
	m.resource_name = "ol_ocean_%d_%.1f" % [int(size), step]
	return m


func triangle_count() -> int:
	return mesh_instance.mesh.surface_get_array_index_len(0) / 3 if mesh_instance and mesh_instance.mesh else 0


func apply_sea() -> void:
	var pal := OLPalette.preset(sea)
	var m := OLMaterials.ocean_material()
	m.set_shader_parameter(&"shallow", pal.water_shallow)
	m.set_shader_parameter(&"deep", pal.water_deep)
	m.set_shader_parameter(&"abyss", pal.water_abyss)
	m.set_shader_parameter(&"foam_color", pal.foam)
	m.set_shader_parameter(&"sky", pal.sky_horizon)
	OLMaterials.set_sea(pal, global_position.y if is_inside_tree() else 0.0)
	apply_weather()


func apply_weather() -> void:
	var w: Dictionary = WEATHER.get(weather, WEATHER[&"breezy"])
	_amplitude = w.amplitude
	_speed = w.speed
	var pal := OLPalette.preset(sea)
	var m := OLMaterials.ocean_material()
	m.set_shader_parameter(&"amplitude", _amplitude)
	m.set_shader_parameter(&"crest_foam", w.crest)
	# clear seas (low underwater density) stay see-through deeper
	m.set_shader_parameter(&"clarity", clampf(0.45 / maxf(pal.underwater_density, 0.01), 3.0, 12.0) * float(w.clarity))
	m.set_shader_parameter(&"wave_a", WAVES[0])
	m.set_shader_parameter(&"wave_b", WAVES[1])
	m.set_shader_parameter(&"wave_c", WAVES[2])
	m.set_shader_parameter(&"wave_d", WAVES[3])
	m.set_shader_parameter(&"gravity", GRAVITY)
	m.set_shader_parameter(&"default_depth", default_depth)
	m.set_shader_parameter(&"depth_scale", depth_scale)


## Bakes a seabed depth map from depth_func(x, z) -> metres below the water level (<= 0 on land)
## over rect (world x, z). res: texels per side. Call again after moving islands.
func set_depth_function(depth_func: Callable, rect: Rect2, res := 256) -> void:
	var img := Image.create(res, res, false, Image.FORMAT_R8)
	for j in res:
		for i in res:
			var x := rect.position.x + (i + 0.5) / res * rect.size.x
			var z := rect.position.y + (j + 0.5) / res * rect.size.y
			var d := clampf(float(depth_func.call(x, z)) / depth_scale, 0.0, 1.0)
			img.set_pixel(i, j, Color(sqrt(d), 0, 0))
	set_depth_image(img, rect)


## img: FORMAT_R8 (or any), R = sqrt(depth / depth_scale).
func set_depth_image(img: Image, rect: Rect2) -> void:
	_depth_img = img
	_depth_rect = rect
	var m := OLMaterials.ocean_material()
	m.set_shader_parameter(&"depth_map", ImageTexture.create_from_image(img))
	m.set_shader_parameter(&"depth_rect", Vector4(rect.position.x, rect.position.y, rect.size.x, rect.size.y))
	m.set_shader_parameter(&"use_depth_map", true)


## Seabed depth (m) at a world position, from the depth map (default_depth outside).
func depth_at(x: float, z: float) -> float:
	if _depth_img == null or not _depth_rect.has_point(Vector2(x, z)):
		return default_depth
	var u := (x - _depth_rect.position.x) / _depth_rect.size.x * _depth_img.get_width()
	var v := (z - _depth_rect.position.y) / _depth_rect.size.y * _depth_img.get_height()
	var r := _depth_img.get_pixel(clampi(int(u), 0, _depth_img.get_width() - 1), clampi(int(v), 0, _depth_img.get_height() - 1)).r
	return r * r * depth_scale


## CPU mirror of the shader waves: world-space displaced surface point near (x, z) and its normal.
## Returns {"height": world y, "normal": Vector3, "offset": Vector3 (horizontal drift)}.
func sample(x: float, z: float) -> Dictionary:
	var att := clampf(depth_at(x, z) / 5.0, 0.12, 1.0)
	var disp := Vector3.ZERO
	var tang := Vector3(1, 0, 0)
	var bin := Vector3(0, 0, 1)
	var count: int = OLQuality.get_setting("waves")
	for i in count:
		var w: Vector4 = WAVES[i]
		var k := TAU / w.w
		var c := sqrt(GRAVITY / k)
		var d := Vector2(w.x, w.y).normalized()
		var f := k * (d.dot(Vector2(x, z)) - c * time)
		var st := w.z * _amplitude * att
		var a := st / k
		disp += Vector3(d.x * a * cos(f), a * sin(f), d.y * a * cos(f))
		tang += Vector3(-d.x * d.x * st * sin(f), d.x * st * cos(f), -d.x * d.y * st * sin(f))
		bin += Vector3(-d.x * d.y * st * sin(f), d.y * st * cos(f), -d.y * d.y * st * sin(f))
	return {"height": global_position.y + disp.y, "normal": bin.cross(tang).normalized(), "offset": Vector3(disp.x, 0, disp.z)}


func height_at(x: float, z: float) -> float:
	return sample(x, z).height
