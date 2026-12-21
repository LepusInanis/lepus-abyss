class_name OLParticles
extends RefCounted
## Small CPU particle effects (Compatibility-safe): bubbles, plankton, sea spray, embers (fires,
## lanterns), sparkles (treasure, relics), rain and spindrift (storm). Amounts follow OLQuality
## "particles" (none on LOW). One shared billboard material.

const KINDS := [&"bubble", &"plankton", &"spray", &"ember", &"sparkle", &"rain", &"spindrift"]

static var _mat: StandardMaterial3D
static var _mesh: QuadMesh
static var _rain_mesh: QuadMesh


static func material() -> StandardMaterial3D:
	if _mat == null:
		_mat = StandardMaterial3D.new()
		_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		_mat.vertex_color_use_as_albedo = true
		_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		_mat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
		_mat.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
		_mat.resource_name = "ol_particle"
	return _mat


static func _quad(rain := false) -> QuadMesh:
	if rain:
		if _rain_mesh == null:
			_rain_mesh = QuadMesh.new()
			_rain_mesh.size = Vector2(0.025, 0.5)
			_rain_mesh.material = material()
		return _rain_mesh
	if _mesh == null:
		_mesh = QuadMesh.new()
		_mesh.size = Vector2(0.07, 0.07)
		_mesh.material = material()
	return _mesh


## Returns null when the quality tier disables particles.
static func make(kind: StringName, extent: Vector3, pal: OLPalette) -> CPUParticles3D:
	var mult: float = OLQuality.get_setting("particles")
	if mult <= 0.0:
		return null
	var p := CPUParticles3D.new()
	p.name = "Particles_" + String(kind)
	p.mesh = _quad(kind == &"rain")
	p.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	p.emission_box_extents = extent
	p.local_coords = false
	p.direction = Vector3.UP
	var amount := 8
	match kind:
		&"bubble":
			amount = 8
			p.lifetime = 2.4
			p.gravity = Vector3(0, 0.9, 0)
			p.spread = 12.0
			p.initial_velocity_min = 0.1
			p.initial_velocity_max = 0.35
			p.color = pal.foam.lerp(pal.water_shallow, 0.3) * 0.7
			p.scale_amount_min = 0.5
			p.scale_amount_max = 1.4
		&"plankton":
			amount = 16
			p.lifetime = 7.0
			p.gravity = Vector3(0, 0.03, 0)
			p.spread = 180.0
			p.initial_velocity_min = 0.02
			p.initial_velocity_max = 0.12
			p.color = pal.glow2 * 0.6
			p.scale_amount_min = 0.3
			p.scale_amount_max = 0.8
		&"spray":
			amount = 14
			p.lifetime = 0.9
			p.gravity = Vector3(0, -6.0, 0)
			p.spread = 35.0
			p.initial_velocity_min = 1.5
			p.initial_velocity_max = 3.0
			p.color = pal.foam * 0.8
			p.scale_amount_min = 0.8
			p.scale_amount_max = 2.0
		&"ember":
			amount = 12
			p.lifetime = 2.0
			p.gravity = Vector3(0, 0.6, 0)
			p.spread = 25.0
			p.initial_velocity_min = 0.3
			p.initial_velocity_max = 0.9
			p.color = Color(1.0, 0.6, 0.25)
			p.scale_amount_min = 0.4
			p.scale_amount_max = 1.0
		&"sparkle":
			amount = 8
			p.lifetime = 1.6
			p.gravity = Vector3(0, 0.15, 0)
			p.spread = 180.0
			p.initial_velocity_min = 0.05
			p.initial_velocity_max = 0.2
			p.color = pal.glow
			p.scale_amount_min = 0.4
			p.scale_amount_max = 1.1
		&"rain":
			amount = 160
			p.lifetime = 0.9
			p.gravity = Vector3(1.5, -22.0, 0.8)
			p.direction = Vector3.DOWN
			p.spread = 4.0
			p.initial_velocity_min = 4.0
			p.initial_velocity_max = 6.0
			p.color = Color(0.55, 0.6, 0.68)
			p.scale_amount_min = 0.8
			p.scale_amount_max = 1.2
		&"spindrift":
			amount = 40
			p.lifetime = 1.4
			p.gravity = Vector3(4.0, -1.0, 2.0)
			p.spread = 40.0
			p.initial_velocity_min = 1.0
			p.initial_velocity_max = 3.0
			p.color = pal.foam * 0.5
			p.scale_amount_min = 1.0
			p.scale_amount_max = 2.5
		_:
			return null
	p.amount = maxi(1, int(round(amount * mult)))
	p.preprocess = p.lifetime
	p.visibility_range_end = 80.0 if kind == &"rain" else 40.0
	return p
