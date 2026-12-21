class_name VLFireFX
extends Node3D
## Stylised fire: billboard flame cards (shader, no textures) + optional embers + light.
## Cost scales with VLQuality: embers only from MEDIUM, light shadows only on ULTRA.

const FlickerLight := preload("res://modules/visual_library/nodes/vl_flicker_light.gd")

@export var size := 1.0
## Violet Lepus / abyss flame instead of the warm orange one.
@export var abyss := false
@export var light_energy := 1.0
@export var with_light := true
@export var with_embers := true

static var _flame_mesh: ArrayMesh = null
static var _abyss_material: ShaderMaterial = null

var flame: MeshInstance3D
var light: OmniLight3D
var embers: CPUParticles3D


static func flame_mesh() -> ArrayMesh:
	if _flame_mesh != null:
		return _flame_mesh
	var b := VLMeshBuilder.new()
	b.surface(&"fire")
	b.cover = 1.0
	# three cards: big centre, two smaller offset ones (all billboarded by the shader)
	var cards := [[0.0, 0.0, 0.62, 1.0, 0.13, 1.0], [-0.14, 0.02, 0.42, 0.75, 0.61, 0.8], [0.15, -0.02, 0.4, 0.68, 0.37, 0.8]]
	for c in cards:
		var x: float = c[0]
		var z: float = c[1]
		var w: float = c[2]
		var h: float = c[3]
		var col := Color(c[4], 0, 0, c[5])
		b.cover = c[5]
		var i0 := b.vertex(Vector3(x - w * 0.5, 0, z), Vector3.BACK, col, Vector2(0, 1))
		var i1 := b.vertex(Vector3(x + w * 0.5, 0, z), Vector3.BACK, col, Vector2(1, 1))
		var i2 := b.vertex(Vector3(x + w * 0.5, h, z), Vector3.BACK, col, Vector2(1, 0))
		var i3 := b.vertex(Vector3(x - w * 0.5, h, z), Vector3.BACK, col, Vector2(0, 0))
		b.tri_idx(i0, i1, i2)
		b.tri_idx(i0, i2, i3)
	_flame_mesh = b.commit({&"fire": VLMaterials.get_material(&"fire")})
	return _flame_mesh


func _ready() -> void:
	flame = MeshInstance3D.new()
	flame.name = "Flame"
	flame.mesh = flame_mesh()
	flame.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	flame.scale = Vector3.ONE * size
	if abyss:
		if _abyss_material == null:
			_abyss_material = (VLMaterials.get_material(&"fire") as ShaderMaterial).duplicate()
			VLMaterials.set_fire_colors(_abyss_material, true)
		flame.material_override = _abyss_material
	add_child(flame)
	if with_light and VLQuality.get_setting("max_lights") > 0:
		light = FlickerLight.new()
		light.name = "Light"
		light.position = Vector3(0, 0.45 * size, 0)
		light.light_color = Color(0.72, 0.5, 1.0) if abyss else Color(1.0, 0.62, 0.3)
		light.base_energy = light_energy
		light.omni_range = 4.0 + 3.0 * size
		light.flicker = 0.22
		add_child(light)
	if with_embers and VLQuality.get_setting("fire_embers"):
		embers = _make_embers()
		add_child(embers)


func _make_embers() -> CPUParticles3D:
	var p := CPUParticles3D.new()
	p.name = "Embers"
	p.amount = maxi(4, int(14 * float(VLQuality.get_setting("particles_scale")) * size))
	p.lifetime = 1.6
	p.preprocess = 1.0
	p.local_coords = false
	p.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
	p.emission_sphere_radius = 0.18 * size
	p.position = Vector3(0, 0.3 * size, 0)
	p.direction = Vector3.UP
	p.spread = 25.0
	p.gravity = Vector3(0, 0.6, 0)
	p.initial_velocity_min = 0.4 * size
	p.initial_velocity_max = 1.0 * size
	p.scale_amount_min = 0.5
	p.scale_amount_max = 1.0
	var curve := Curve.new()
	curve.add_point(Vector2(0, 1))
	curve.add_point(Vector2(1, 0))
	p.scale_amount_curve = curve
	var quad := QuadMesh.new()
	quad.size = Vector2(0.035, 0.035)
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	m.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	m.albedo_color = Color(0.8, 0.6, 1.0) if abyss else Color(1.0, 0.6, 0.2)
	quad.material = m
	p.mesh = quad
	return p


## Turns the fire on / off (keeps nodes, so it is cheap to toggle).
func set_lit(lit: bool) -> void:
	visible = lit
	if embers:
		embers.emitting = lit
	if light:
		light.visible = lit
