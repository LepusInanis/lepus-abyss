class_name WLWeapon
extends Node3D
## A weapon instance: LOD meshes with visibility ranges, the bow string (pulled by
## `nock_target` while drawing) and the tip marker for trails / hit tests.
##
##   var w := WeaponLibrary.create(&"sword", &"iron", 1)
##   w.kind, w.material, w.variant, w.tip_node.global_position

@export var kind: StringName = &"sword"
@export var material: StringName = &"iron"
@export var variant := 0

var lod_meshes: Array[MeshInstance3D] = []
var tip_node: Marker3D
var nock_target: Node3D       ## bows: the string follows this node (the drawing hand)
var _string: Array[MeshInstance3D] = []
var _tips: Array = []
static var _string_meshes := {}
static var lod_camera_offset := 0.0


func setup(p_kind: StringName, p_material: StringName, p_variant := 0) -> void:
	kind = p_kind
	material = p_material
	variant = p_variant
	name = "%s_%s_%d" % [kind, material, variant]
	for m in lod_meshes:
		m.queue_free()
	lod_meshes.clear()
	var begin := 0.0
	for lod in 2:
		var mi := MeshInstance3D.new()
		mi.name = "LOD%d" % lod
		mi.mesh = WeaponLibrary.get_mesh(kind, material, variant, lod)
		mi.visibility_range_begin = begin + (lod_camera_offset if lod > 0 else 0.0)
		mi.visibility_range_end = WeaponLibrary.LOD_RANGES[lod] + lod_camera_offset
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if lod == 0 else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		begin = WeaponLibrary.LOD_RANGES[lod]
		add_child(mi)
		lod_meshes.append(mi)
	if tip_node == null:
		tip_node = Marker3D.new()
		tip_node.name = "Tip"
		add_child(tip_node)
	tip_node.position = WeaponLibrary.tip(kind, variant)
	for s in _string:
		s.queue_free()
	_string.clear()
	if kind == &"bow":
		_tips = WLGeo.bow_tips(variant)
		var glow := material == &"abyssite"
		if not _string_meshes.has(glow):
			var cm := CylinderMesh.new()
			cm.top_radius = 0.0035
			cm.bottom_radius = 0.0035
			cm.height = 1.0
			cm.radial_segments = 4
			cm.rings = 1
			var sm := StandardMaterial3D.new()
			sm.albedo_color = Color(0.92, 0.90, 0.86) if not glow else Color(0.78, 0.6, 1.0)
			sm.emission_enabled = glow
			sm.emission = Color(0.6, 0.4, 1.0)
			cm.material = sm
			_string_meshes[glow] = cm
		for i in 2:
			var s := MeshInstance3D.new()
			s.name = "String%d" % i
			s.mesh = _string_meshes[glow]
			s.visibility_range_end = WeaponLibrary.LOD_RANGES[0] + lod_camera_offset
			s.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			add_child(s)
			_string.append(s)
		_update_string()
		set_process(true)
	else:
		set_process(false)


func _ready() -> void:
	if lod_meshes.is_empty():
		setup(kind, material, variant)


## Local position of the nock: the middle of the string, or the drawing hand.
func nock_position() -> Vector3:
	if _tips.is_empty():
		return Vector3.ZERO
	var mid: Vector3 = (_tips[0] + _tips[1]) * 0.5
	if is_instance_valid(nock_target) and is_inside_tree():
		var p := to_local(nock_target.global_position)
		if p.z < mid.z:
			return Vector3(0, 0, p.z)  # the string bends back towards the hand, never forward
	return mid


func _process(_delta: float) -> void:
	_update_string()


func _update_string() -> void:
	if _string.size() != 2 or _tips.is_empty():
		return
	var n := nock_position()
	for i in 2:
		var a: Vector3 = _tips[i]
		var d := n - a
		var l := d.length()
		var s := _string[i]
		if l < 0.001:
			s.visible = false
			continue
		s.visible = true
		var y := d / l
		var x := y.cross(Vector3.FORWARD if absf(y.z) < 0.9 else Vector3.RIGHT).normalized()
		var z := x.cross(y)
		s.transform = Transform3D(Basis(x, y * l, z), a + d * 0.5)
