class_name OLSchool
extends MultiMeshInstance3D
## A school of fish drawn with one MultiMesh (one draw call per surface). The fish circle a centre
## on wobbling orbits; the tail wiggle comes from the creature shader, phased per instance.
## Purely visual - no AI or avoidance. Count scales with OLQuality "density".

@export var species: StringName = &"striped_fish"
@export var variant := 0
@export var sea: StringName = &""
@export var count := 24
@export var radius := 4.0
@export var height := 1.2
@export var speed := 0.6           ## rad/s along the orbit
@export var seed_value := 3

var _phase := PackedFloat32Array()
var _rad := PackedFloat32Array()
var _yoff := PackedFloat32Array()
var _t := 0.0


func _ready() -> void:
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	OLQuality.listen(_on_quality)
	rebuild()


func _exit_tree() -> void:
	OLQuality.unlisten(_on_quality)


func _on_quality(_l: int) -> void:
	rebuild()


func active_count() -> int:
	return maxi(3, int(round(count * float(OLQuality.get_setting("density")))))


func rebuild() -> void:
	var n := active_count()
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_colors = true       # Compatibility needs per-instance colours to keep vertex colours
	mm.mesh = OceanLibrary.get_mesh(species, variant, 1, sea)
	mm.instance_count = n
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_value
	_phase.resize(n)
	_rad.resize(n)
	_yoff.resize(n)
	for i in n:
		_phase[i] = rng.randf() * TAU
		_rad[i] = radius * rng.randf_range(0.6, 1.15)
		_yoff[i] = rng.randf_range(-0.5, 0.5) * height
		mm.set_instance_color(i, Color.WHITE)
	multimesh = mm
	_update()


func _process(delta: float) -> void:
	_t += delta * speed
	_update()


func _update() -> void:
	if multimesh == null:
		return
	for i in multimesh.instance_count:
		var a := _t + _phase[i]
		var r := _rad[i] * (1.0 + 0.08 * sin(a * 2.3 + _phase[i]))
		var p := Vector3(cos(a) * r, _yoff[i] + 0.25 * sin(a * 1.7 + _phase[i]), sin(a) * r)
		# tangent direction of the orbit: fish face -Z, so look along it
		var fwd := Vector3(-sin(a), 0.1 * cos(a * 1.7 + _phase[i]), cos(a)).normalized() * signf(speed)
		var basis := Basis.looking_at(fwd, Vector3.UP)
		multimesh.set_instance_transform(i, Transform3D(basis, p))
