class_name VLWeather
extends Node3D
## Rain, storm, snow and fog around a followed node (camera focus or player).
## Drives VLMaterials (wetness, snow accumulation, wind) and an optional VLAtmosphere
## (fog, overcast). Particles are CPUParticles3D so they behave the same on the
## Compatibility, Mobile and Forward+ renderers; counts scale with VLQuality.

enum Kind { CLEAR, RAIN, STORM, SNOW, FOG }

@export var kind: Kind = Kind.CLEAR:
	set(v):
		kind = v
		if is_inside_tree():
			_rebuild()
@export_range(0.0, 1.0) var intensity := 1.0:
	set(v):
		intensity = clampf(v, 0.0, 1.0)
		if is_inside_tree():
			_rebuild()
## Node whose position the precipitation box follows (camera focus / player). Optional.
@export var follow: Node3D
## Optional atmosphere to fog / darken.
@export var atmosphere: Node3D
## Half extent of the precipitation volume (metres) around `follow`.
@export var area := 22.0
@export var height := 16.0
## How fast wetness / snow cover change (per second).
@export var accumulate_speed := 0.05
## Instantly jump to the target wetness / snow (useful for previews and screenshots).
@export var instant := false

var rain: CPUParticles3D
var snow: CPUParticles3D
var _wet := 0.0
var _snow := 0.0
var _flash_timer := 3.0
var _flash := 0.0


func _ready() -> void:
	_rebuild()


func _process(delta: float) -> void:
	if follow != null and is_instance_valid(follow):
		global_position = Vector3(follow.global_position.x, follow.global_position.y, follow.global_position.z)
	var target_wet := 0.0
	var target_snow := 0.0
	match kind:
		Kind.RAIN:
			target_wet = 0.75 * intensity
		Kind.STORM:
			target_wet = intensity
		Kind.SNOW:
			target_snow = intensity
		Kind.FOG:
			target_wet = 0.15 * intensity
	var k := 1.0 if instant else clampf(accumulate_speed * delta, 0.0, 1.0)
	var melt := 1.0 if instant else clampf(accumulate_speed * 0.35 * delta, 0.0, 1.0)
	_wet = move_toward(_wet, target_wet, k if target_wet > _wet else melt)
	_snow = move_toward(_snow, target_snow, k * 0.6 if target_snow > _snow else melt)
	VLMaterials.set_wetness(_wet)
	VLMaterials.set_snow(_snow)
	if kind == Kind.STORM and atmosphere != null:
		_flash_timer -= delta
		if _flash_timer <= 0.0:
			_flash = 1.0
			_flash_timer = randf_range(4.0, 11.0)
		if _flash > 0.0:
			_flash = maxf(0.0, _flash - delta * 4.0)
			var sun: DirectionalLight3D = atmosphere.get("sun")
			if sun != null:
				sun.light_energy = 0.5 + _flash * 3.0 * (0.5 + 0.5 * sin(_flash * 40.0))


func _rebuild() -> void:
	if rain:
		rain.queue_free()
		rain = null
	if snow:
		snow.queue_free()
		snow = null
	var ps := float(VLQuality.get_setting("particles_scale"))
	match kind:
		Kind.RAIN, Kind.STORM:
			var storm := kind == Kind.STORM
			rain = _make_rain(int((900 if storm else 600) * intensity * ps), storm)
			add_child(rain)
			VLMaterials.set_wind(Vector3(1, 0, 0.4), 2.6 if storm else 1.4)
		Kind.SNOW:
			snow = _make_snow(int(700 * intensity * ps))
			add_child(snow)
			VLMaterials.set_wind(Vector3(1, 0, 0.2), 0.6)
		_:
			VLMaterials.set_wind(Vector3(1, 0, 0.3), 1.0)
	if atmosphere != null:
		var fog := 0.0
		var overcast := 0.0
		match kind:
			Kind.RAIN:
				fog = 0.25 * intensity
				overcast = 0.6 * intensity
			Kind.STORM:
				fog = 0.4 * intensity
				overcast = 0.9 * intensity
			Kind.SNOW:
				fog = 0.35 * intensity
				overcast = 0.45 * intensity
			Kind.FOG:
				fog = 0.85 * intensity
				overcast = 0.3 * intensity
		atmosphere.set("fog_amount", fog)
		atmosphere.set("overcast", overcast)


func _box(p: CPUParticles3D) -> void:
	p.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	p.emission_box_extents = Vector3(area, 0.5, area)
	p.position = Vector3(0, height, 0)
	p.local_coords = false
	p.visibility_aabb = AABB(Vector3(-area, -height - 2.0, -area), Vector3(area * 2.0, height + 4.0, area * 2.0))


func _make_rain(amount: int, storm: bool) -> CPUParticles3D:
	var p := CPUParticles3D.new()
	p.name = "Rain"
	p.amount = maxi(amount, 16)
	p.lifetime = 0.9
	p.preprocess = 1.0
	_box(p)
	p.direction = Vector3(0.18 if storm else 0.08, -1, 0.05).normalized()
	p.spread = 3.0
	p.gravity = Vector3(0, -9.8, 0)
	p.initial_velocity_min = 16.0
	p.initial_velocity_max = 20.0
	p.particle_flag_align_y = true
	var quad := QuadMesh.new()
	quad.size = Vector2(0.025, 0.55)
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.albedo_color = Color(0.78, 0.84, 0.95, 0.45)
	m.billboard_mode = BaseMaterial3D.BILLBOARD_FIXED_Y
	m.billboard_keep_scale = true
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	quad.material = m
	p.mesh = quad
	return p


func _make_snow(amount: int) -> CPUParticles3D:
	var p := CPUParticles3D.new()
	p.name = "Snow"
	p.amount = maxi(amount, 16)
	p.lifetime = 7.0
	p.preprocess = 7.0
	_box(p)
	p.direction = Vector3(0.2, -1, 0.1).normalized()
	p.spread = 25.0
	p.gravity = Vector3(0.15, -0.6, 0.05)
	p.initial_velocity_min = 1.2
	p.initial_velocity_max = 2.2
	p.angular_velocity_min = -90.0
	p.angular_velocity_max = 90.0
	p.scale_amount_min = 0.6
	p.scale_amount_max = 1.3
	var quad := QuadMesh.new()
	quad.size = Vector2(0.07, 0.07)
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.albedo_color = Color(0.97, 0.98, 1.0, 0.9)
	m.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	quad.material = m
	p.mesh = quad
	return p


func get_wetness() -> float:
	return _wet


func get_snow() -> float:
	return _snow
