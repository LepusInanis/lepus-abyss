class_name OLFloater
extends Node3D
## Visual bobbing for anything resting on the water (boats, buoys, rafts, flotsam): follows the
## wave height and tilts with the surface normal of an OLOcean. Not physics - game code can
## replace it with real buoyancy later. Put the asset (anchor "waterline") under this node.

@export var ocean: OLOcean
@export var tilt := 0.6            ## 0 = stay upright, 1 = follow the surface normal fully
@export var length := 3.0          ## hull length: longer hulls average the waves and bob less
@export var smooth := 4.0

var _base_y := 0.0
var _n := Vector3.UP


func _ready() -> void:
	_base_y = position.y


func _process(delta: float) -> void:
	if ocean == null:
		return
	var p := global_position
	var s := ocean.sample(p.x, p.z)
	var h: float = s.height
	var n: Vector3 = s.normal
	if length > 2.0:
		# average two samples along the hull: big ships pitch less
		var f := -global_basis.z * length * 0.35
		var a := ocean.sample(p.x + f.x, p.z + f.z)
		var b := ocean.sample(p.x - f.x, p.z - f.z)
		h = (h + float(a.height) + float(b.height)) / 3.0
		n = (n + a.normal + b.normal).normalized()
	var k := clampf(delta * smooth, 0.0, 1.0)
	global_position.y = lerpf(global_position.y, h, k)
	_n = _n.lerp(Vector3.UP.lerp(n, tilt), k).normalized()
	var yaw := global_basis.get_euler().y
	var up := _n
	var fwd := Vector3(-sin(yaw), 0, -cos(yaw))
	var right := fwd.cross(up).normalized()
	fwd = up.cross(right).normalized()
	global_basis = Basis(right, up, -fwd)
