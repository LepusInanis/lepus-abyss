class_name OLLightRays
extends MeshInstance3D
## Underwater light shafts ("god rays"): slanted additive ribbons hanging from the surface that
## shimmer and fade with depth. One mesh / one draw call, built from the shared glow material.
## Visible only on HIGH and ULTRA (OLQuality "rays"); costs nothing on LOW/MEDIUM.
## Place the node at the water level above the area to light.

@export var count := 14
@export var area := Vector2(24, 24)
@export var depth := 14.0
@export var sea: StringName = &"tropical"
@export var seed_value := 7


func _ready() -> void:
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	rebuild()
	OLQuality.listen(_on_quality)
	_on_quality(OLQuality.level)


func _exit_tree() -> void:
	OLQuality.unlisten(_on_quality)


func _on_quality(_l: int) -> void:
	visible = bool(OLQuality.get_setting("rays"))


func rebuild() -> void:
	mesh = build(count, area, depth, OLPalette.preset(sea), seed_value)


## Static builder (testable without a scene).
static func build(n: int, size: Vector2, d: float, pal: OLPalette, seed_v := 7) -> ArrayMesh:
	var b := OLMeshBuilder.new(seed_v)
	b.use(&"glow")
	b.shade = 0.0
	var slant := Vector3(0.35, -1.0, 0.2).normalized()
	var col := pal.sun_color.lerp(pal.water_shallow, 0.35) * Color(0.22, 0.22, 0.22)
	for i in n:
		var top := Vector3(b.rng.randf_range(-0.5, 0.5) * size.x, 0.0, b.rng.randf_range(-0.5, 0.5) * size.y)
		var w := b.rng.randf_range(0.6, 1.8)
		var l := d * b.rng.randf_range(0.6, 1.0)
		var side := Vector3(1, 0, -1).normalized().rotated(Vector3.UP, b.rng.randf_range(-0.5, 0.5)) * w
		var bot := top + slant * l
		var c := col * b.rng.randf_range(0.6, 1.2)
		b.anim_fn = func(p: Vector3) -> Vector2: return Vector2(0.8, clampf(-p.y / l, 0.0, 1.0) * 0.95 + 0.05)
		b.quad(top - side, top + side, bot + side * 1.6, bot - side * 1.6, c)
	b.anim_fn = Callable()
	return b.commit()
