class_name ULParticles
extends RefCounted
## Small CPU particle effects (Compatibility-safe): drips, embers, spores, snow, motes, bubbles.
## Amounts follow ULQuality "particles" (none on LOW). One shared billboard material.

const KINDS := [&"drip", &"ember", &"spore", &"snow", &"mote", &"bubble"]

static var _mat: StandardMaterial3D
static var _mesh: QuadMesh


static func material() -> StandardMaterial3D:
	if _mat == null:
		_mat = StandardMaterial3D.new()
		_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		_mat.vertex_color_use_as_albedo = true
		_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		_mat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
		_mat.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
		_mat.resource_name = "ul_particle"
	return _mat


static func _quad() -> QuadMesh:
	if _mesh == null:
		_mesh = QuadMesh.new()
		_mesh.size = Vector2(0.06, 0.06)
		_mesh.material = material()
	return _mesh


## Returns null when the quality tier disables particles.
static func make(kind: StringName, extent: Vector3, pal: ULPalette) -> CPUParticles3D:
	var mult: float = ULQuality.get_setting("particles")
	if mult <= 0.0:
		return null
	var p := CPUParticles3D.new()
	p.name = "Particles_" + String(kind)
	p.mesh = _quad()
	p.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	p.emission_box_extents = extent
	p.local_coords = false
	p.direction = Vector3.UP
	var amount := 8
	match kind:
		&"drip":
			amount = 4
			p.lifetime = 1.1
			p.gravity = Vector3(0, -9.0, 0)
			p.spread = 2.0
			p.initial_velocity_min = 0.0
			p.initial_velocity_max = 0.1
			p.color = pal.water.lightened(0.5)
			p.scale_amount_min = 0.4
			p.scale_amount_max = 0.6
		&"ember":
			amount = 14
			p.lifetime = 2.6
			p.gravity = Vector3(0, 0.5, 0)
			p.spread = 30.0
			p.initial_velocity_min = 0.3
			p.initial_velocity_max = 1.0
			p.color = pal.glow2
			p.scale_amount_min = 0.5
			p.scale_amount_max = 1.2
		&"spore", &"mote":
			amount = 12
			p.lifetime = 6.0
			p.gravity = Vector3(0, 0.06 if kind == &"spore" else 0.12, 0)
			p.spread = 180.0
			p.initial_velocity_min = 0.03
			p.initial_velocity_max = 0.15
			p.color = pal.plant_glow if kind == &"spore" else pal.glow
			p.scale_amount_min = 0.5
			p.scale_amount_max = 1.0
		&"snow":
			amount = 18
			p.lifetime = 6.0
			p.gravity = Vector3(0, -0.35, 0)
			p.spread = 180.0
			p.initial_velocity_min = 0.02
			p.initial_velocity_max = 0.1
			p.color = Color(0.9, 0.95, 1.0)
			p.scale_amount_min = 0.4
			p.scale_amount_max = 0.9
		&"bubble":
			amount = 5
			p.lifetime = 1.6
			p.gravity = Vector3(0, 0.8, 0)
			p.spread = 15.0
			p.initial_velocity_min = 0.1
			p.initial_velocity_max = 0.3
			p.color = pal.glow
			p.scale_amount_min = 0.8
			p.scale_amount_max = 1.6
		_:
			return null
	p.amount = maxi(1, int(round(amount * mult)))
	p.preprocess = p.lifetime
	p.visibility_range_end = 30.0
	return p
