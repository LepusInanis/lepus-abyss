class_name VDCreature
extends Node3D
## A concept creature: static meshes animated by a light procedural idle (transform only, no
## skeleton): squash (slimes), breathe, head turn, arm sway, tail wag, segment wave, floating ring.

@export var creature_id: StringName = &"slime"
@export var style: StringName = &"A"
@export var speed := 1.0

var _parts: Array[MeshInstance3D] = []
var _rest: Array[Transform3D] = []
var _anims: Array[String] = []
var _t := 0.0


func setup(id: StringName, p_style: StringName) -> void:
	creature_id = id
	style = p_style
	for p in _parts:
		p.queue_free()
	_parts.clear()
	_rest.clear()
	_anims.clear()
	for part: Dictionary in VDCreatures.parts(id, p_style):
		var mi := MeshInstance3D.new()
		mi.mesh = part.mesh
		mi.transform = part.transform
		add_child(mi)
		_parts.append(mi)
		_rest.append(part.transform)
		_anims.append(part.anim)
	_t = float(hash(name) % 100) * 0.1


func _process(delta: float) -> void:
	_t += delta * speed
	for i in _parts.size():
		var r := _rest[i]
		var a := _anims[i]
		var t := Transform3D.IDENTITY
		match a:
			"squash":
				var s := sin(_t * 3.2)
				var hop := maxf(0.0, sin(_t * 1.6)) * 0.0
				t = Transform3D(Basis.from_scale(Vector3(1.0 + s * 0.05, 1.0 - s * 0.07, 1.0 + s * 0.05)), Vector3(0, hop, 0))
			"breathe":
				var s := sin(_t * 1.3)
				t = Transform3D(Basis.from_scale(Vector3(1.0 + s * 0.012, 1.0 + s * 0.02, 1.0 + s * 0.012)), Vector3.ZERO)
			"head":
				t = Transform3D(Basis.from_euler(Vector3(sin(_t * 0.9) * 0.05, sin(_t * 0.45) * 0.28, 0)), Vector3(0, sin(_t * 1.3) * 0.01, 0))
			"arm_l", "arm_r":
				var ph := 0.0 if a == "arm_l" else 1.4
				t = Transform3D(Basis.from_euler(Vector3(sin(_t * 1.1 + ph) * 0.08, 0, 0)), Vector3.ZERO)
			"tail":
				t = Transform3D(Basis.from_euler(Vector3(0, sin(_t * 2.2) * 0.35, 0)), Vector3.ZERO)
			"ring":
				t = Transform3D(Basis(Vector3.UP, _t * 0.25), Vector3(0, sin(_t * 0.8) * 0.12, 0))
			_:
				if a.begins_with("segment_"):
					var k := int(a.substr(8))
					t = Transform3D(Basis(Vector3.UP, sin(_t * 2.0 - k * 0.7) * 0.12), Vector3(sin(_t * 2.0 - k * 0.7) * 0.05, absf(sin(_t * 4.0 - k)) * 0.02, 0))
		_parts[i].transform = r * t
