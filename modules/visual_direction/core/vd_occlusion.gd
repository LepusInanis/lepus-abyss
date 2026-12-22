class_name VDOcclusion
extends Node
## Stable camera occlusion for buildings, trees and other large objects (TASK-ART-009C).
##
## Rules:
## * An object fades only while it really stands between the camera and the hero: rays from the
##   camera to the hero's chest and head are tested against the object's tight shape (an oriented
##   box of walls + roof, or a crown sphere + trunk), never against a box that includes props.
## * Only the part over the hero opens: a clean round cutaway that grows and closes (no dither
##   dots, no blending), and only in front of the hero (vd_cut in vd_common.gdshaderinc).
## * Shadows of an opened object stay: the shadow pass is never cut.
## * Hysteresis: "occluding" switches on after ON_DELAY s of continuous hits and off after
##   OFF_DELAY s without; the amount then eases at FADE_SPEED per second. No toggling at edges.
## * Inside a building's footprint its roof opens completely and comes back on leaving; walls keep
##   their lower 0.9 m, so a room stays a room. Floors, furniture and props are never registered.
## * Nothing is scaled. Small things (grass, resources, animals) are never registered.
##
## Works with perspective and orthogonal cameras (Codex's game camera is orthogonal).
##
##   var occ := VDOcclusion.new()
##   add_child(occ)
##   occ.camera = cam; occ.target = hero
##   occ.add_building(body_materials, roof_materials, shape_xf, half_extents, footprint_xf, footprint_half)
##   occ.add_tree(multimeshes, instance_index, crown_center, crown_radius, trunk_base, trunk_radius)
##   occ.add_materials([...])   # every shared material that uses vd_cut (receives the hole)
## Materials passed to add_building must be private copies (VDMaterials.copy_of).

signal occluding_changed(id: int, on: bool)

const ON_DELAY := 0.12
const OFF_DELAY := 0.35
const FADE_SPEED := 3.2
const HOLE_SCALE := 2.7    ## opening radius relative to the hero's on-screen height
const KEEP_BASE := 0.9     ## inside a building walls stay whole up to this height above the floor

var camera: Camera3D
var target: Node3D
var enabled := true
var objects: Array = []     ## {kind, mats|mms+index, shape..., on, timer, amount, roof_mats, roof}
var shared: Array = []      ## materials that receive the hole uniform every frame
var hole := Vector4(0.5, 0.5, 0.0, 0.0)
var keep_y := -1000.0
var stats := {"objects": 0, "occluding": 0, "toggles": 0}


func clear() -> void:
	objects.clear()
	shared.clear()


func add_materials(mats: Array) -> void:
	for m in mats:
		if m and m not in shared:
			shared.append(m)


## Building: body / roof are private material copies; shape = oriented box of walls and roof
## (no props); footprint = oriented box (xz) of the interior, for hiding the roof inside.
func add_building(body: Array, roof: Array, shape_xf: Transform3D, half: Vector3, footprint_xf := Transform3D(), footprint_half := Vector3.ZERO) -> int:
	objects.append({"kind": &"box", "mats": body, "roof_mats": roof, "xf_inv": shape_xf.affine_inverse(), "half": half,
		"fp_inv": footprint_xf.affine_inverse(), "fp_half": footprint_half, "on": false, "timer": 0.0, "amount": 0.0, "roof": 0.0})
	add_materials(body + roof)
	return objects.size() - 1


## Tree in a MultiMesh: the amount goes to INSTANCE_CUSTOM.x of every LOD MultiMesh.
func add_tree(mms: Array, index: int, crown: Vector3, crown_r: float, trunk_base: Vector3, trunk_r: float) -> int:
	objects.append({"kind": &"tree", "mms": mms, "index": index, "crown": crown, "r": crown_r, "base": trunk_base,
		"tr": trunk_r, "on": false, "timer": 0.0, "amount": 0.0})
	return objects.size() - 1


## Any other large object with private material copies, as a sphere.
func add_sphere(mats: Array, center: Vector3, radius: float) -> int:
	objects.append({"kind": &"sphere", "mats": mats, "crown": center, "r": radius, "on": false, "timer": 0.0, "amount": 0.0})
	add_materials(mats)
	return objects.size() - 1


func _process(delta: float) -> void:
	if not enabled or camera == null or target == null or not is_instance_valid(target) or not target.is_inside_tree():
		return
	update(delta)


func update(delta: float) -> void:
	if camera == null or target == null:
		return
	var hp := target.global_position
	var pts := [hp + Vector3(0, 0.75, 0), hp + Vector3(0, 1.35, 0)]
	var fwd := -camera.global_transform.basis.z
	var ortho := camera.projection == Camera3D.PROJECTION_ORTHOGONAL
	# screen hole around the hero
	var vs := camera.get_viewport().get_visible_rect().size
	var c := camera.unproject_position(hp + Vector3(0, 0.8, 0))
	var top := camera.unproject_position(hp + Vector3(0, 1.6, 0))
	var r := maxf(absf(c.y - top.y), 8.0) * HOLE_SCALE / maxf(vs.y, 1.0)
	var depth := -(camera.global_transform.affine_inverse() * (hp + Vector3(0, 0.8, 0))).z
	hole = Vector4(c.x / maxf(vs.x, 1.0), c.y / maxf(vs.y, 1.0), r, depth)
	keep_y = hp.y + KEEP_BASE if _is_inside(hp) else -1000.0
	for m: ShaderMaterial in shared:
		m.set_shader_parameter(&"vd_hole", hole)
		m.set_shader_parameter(&"vd_keep_y", keep_y)
	var count := 0
	for i in objects.size():
		var o: Dictionary = objects[i]
		var hit := false
		for p: Vector3 in pts:
			var a: Vector3 = p - fwd * 200.0 if ortho else camera.global_position
			if _hits(o, a, p):
				hit = true
				break
		# hysteresis
		if hit != bool(o.on):
			o.timer = float(o.timer) + delta
			if float(o.timer) >= (ON_DELAY if hit else OFF_DELAY):
				o.on = hit
				o.timer = 0.0
				stats.toggles += 1
				occluding_changed.emit(i, hit)
		else:
			o.timer = 0.0
		var goal := 1.0 if o.on else 0.0
		var amt: float = move_toward(float(o.amount), goal, delta * FADE_SPEED)
		if amt != float(o.amount):
			o.amount = amt
			_apply(o, smoothstep(0.0, 1.0, amt))
		if o.on:
			count += 1
		if o.kind == &"box" and not (o.roof_mats as Array).is_empty():
			var inside := _in_footprint(o, hp)
			var rg := move_toward(float(o.roof), 1.0 if inside else 0.0, delta * FADE_SPEED)
			if rg != float(o.roof):
				o.roof = rg
				for m: ShaderMaterial in o.roof_mats:
					m.set_shader_parameter(&"vd_full", smoothstep(0.0, 1.0, rg))
	stats.objects = objects.size()
	stats.occluding = count


func _in_footprint(o: Dictionary, p: Vector3) -> bool:
	var fh: Vector3 = o.get("fp_half", Vector3.ZERO)
	if fh == Vector3.ZERO:
		return false
	var local: Vector3 = (o.fp_inv as Transform3D) * p
	return absf(local.x) < fh.x and absf(local.z) < fh.z


func _is_inside(p: Vector3) -> bool:
	for o: Dictionary in objects:
		if _in_footprint(o, p):
			return true
	return false


func _hits(o: Dictionary, a: Vector3, b: Vector3) -> bool:
	match o.kind:
		&"box":
			var inv: Transform3D = o.xf_inv
			var h: Vector3 = o.half
			return AABB(-h, h * 2.0).intersects_segment(inv * a, inv * b) != null
		&"tree":
			if _seg_sphere(a, b, o.crown, float(o.r) * 0.92):
				return true
			var base: Vector3 = o.base
			return _seg_capsule(a, b, base, base.lerp(o.crown, 0.8), float(o.tr) * 1.4)
		&"sphere":
			return _seg_sphere(a, b, o.crown, o.r)
	return false


func _apply(o: Dictionary, v: float) -> void:
	if o.kind == &"tree":
		for mm: MultiMesh in o.mms:
			mm.set_instance_custom_data(o.index, Color(v, 0, 0, 0))
	else:
		for m: ShaderMaterial in o.mats + (o.get("roof_mats", []) as Array):
			m.set_shader_parameter(&"vd_fade", v)


## Occlusion amount of object i (0..1), for tests and debug overlays.
func amount(i: int) -> float:
	return float(objects[i].amount) if i >= 0 and i < objects.size() else 0.0


func is_occluding(i: int) -> bool:
	return i >= 0 and i < objects.size() and bool(objects[i].on)


static func _seg_sphere(a: Vector3, b: Vector3, c: Vector3, r: float) -> bool:
	var d := b - a
	var t := clampf((c - a).dot(d) / maxf(d.length_squared(), 1e-6), 0.0, 1.0)
	# the hero end itself is not "behind" the sphere: ignore hits at the very end of the ray
	return t < 0.985 and (a + d * t).distance_to(c) < r


static func _seg_capsule(a: Vector3, b: Vector3, p: Vector3, q: Vector3, r: float) -> bool:
	# closest points between segments ab and pq
	var d1 := b - a
	var d2 := q - p
	var rr := a - p
	var aa := d1.dot(d1)
	var e := d2.dot(d2)
	var f := d2.dot(rr)
	var s := 0.0
	var t := 0.0
	var cc := d1.dot(rr)
	var bb := d1.dot(d2)
	var den := aa * e - bb * bb
	if den > 1e-6:
		s = clampf((bb * f - cc * e) / den, 0.0, 1.0)
	t = clampf((bb * s + f) / maxf(e, 1e-6), 0.0, 1.0)
	s = clampf((bb * t - cc) / maxf(aa, 1e-6), 0.0, 1.0)
	return s < 0.985 and (a + d1 * s).distance_to(p + d2 * t) < r
