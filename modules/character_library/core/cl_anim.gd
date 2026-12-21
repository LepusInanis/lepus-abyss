class_name CLAnim
extends RefCounted
## Procedural animation authoring. A clip is described by functions of the normalised time
## p in [0, 1); they are sampled into an Animation resource (rotation / position / scale tracks
## on "Skeleton3D:<bone>"), so playback is pure engine work (AnimationPlayer), no GDScript per frame.
##
## rot:   {bone: Callable(p) -> Vector3 euler degrees (X pitch, Y yaw, Z roll, order YXZ)}
## pos:   {bone: Callable(p) -> Vector3 offset added to the rest position}
## scl:   {bone: Callable(p) -> Vector3 scale}
## events: [[p, &"name"], ...] -> method track calling _anim_event(name) on the actor node.

const SKELETON := "Skeleton3D"


static func clip(rig: CLRig, length: float, loop: bool, keys: int, rot: Dictionary, pos: Dictionary = {}, scl: Dictionary = {}, events: Array = []) -> Animation:
	var a := Animation.new()
	a.length = length
	a.loop_mode = Animation.LOOP_LINEAR if loop else Animation.LOOP_NONE
	var count := keys + 1
	for bone_name in rot:
		var t := a.add_track(Animation.TYPE_ROTATION_3D)
		a.track_set_path(t, "%s:%s" % [SKELETON, bone_name])
		a.track_set_interpolation_type(t, Animation.INTERPOLATION_LINEAR)
		var f: Callable = rot[bone_name]
		for k in count:
			var p := float(k) / keys
			var e: Vector3 = f.call(fposmod(p, 1.0) if loop else p)
			a.rotation_track_insert_key(t, p * length, quat(e))
	for bone_name in pos:
		var t := a.add_track(Animation.TYPE_POSITION_3D)
		a.track_set_path(t, "%s:%s" % [SKELETON, bone_name])
		var f: Callable = pos[bone_name]
		var rest := rig.offsets[rig.index(StringName(bone_name))]
		for k in count:
			var p := float(k) / keys
			a.position_track_insert_key(t, p * length, rest + (f.call(fposmod(p, 1.0) if loop else p) as Vector3))
	for bone_name in scl:
		var t := a.add_track(Animation.TYPE_SCALE_3D)
		a.track_set_path(t, "%s:%s" % [SKELETON, bone_name])
		var f: Callable = scl[bone_name]
		for k in count:
			var p := float(k) / keys
			a.scale_track_insert_key(t, p * length, f.call(fposmod(p, 1.0) if loop else p))
	if not events.is_empty():
		var t := a.add_track(Animation.TYPE_METHOD)
		a.track_set_path(t, ".")
		for ev in events:
			a.track_insert_key(t, float(ev[0]) * length, {"method": &"_anim_event", "args": [ev[1]]})
	return a


static func quat(euler_deg: Vector3) -> Quaternion:
	return Quaternion.from_euler(Vector3(deg_to_rad(euler_deg.x), deg_to_rad(euler_deg.y), deg_to_rad(euler_deg.z)))


# ---------------------------------------------------------------- shaping helpers

static func wave(p: float, freq := 1.0, phase := 0.0) -> float:
	return sin(TAU * (p * freq + phase))


static func wave01(p: float, freq := 1.0, phase := 0.0) -> float:
	return 0.5 + 0.5 * sin(TAU * (p * freq + phase))


## Smooth 0 -> 1 -> 0 bump between a and b (peak in the middle).
static func bump(p: float, a: float, b: float) -> float:
	if p <= a or p >= b:
		return 0.0
	return sin(PI * (p - a) / (b - a))


## Smooth step from 0 to 1 between a and b.
static func ramp(p: float, a: float, b: float) -> float:
	return smoothstep(a, b, p)


## Piecewise-smooth keyframe curve: keys = [[p, value], ...] sorted, values float or Vector3.
static func curve(p: float, keys: Array) -> Variant:
	if p <= float(keys[0][0]):
		return keys[0][1]
	for i in range(1, keys.size()):
		if p <= float(keys[i][0]):
			var p0 := float(keys[i - 1][0])
			var p1 := float(keys[i][0])
			var t := smoothstep(0.0, 1.0, (p - p0) / maxf(p1 - p0, 1e-5))
			return lerp(keys[i - 1][1], keys[i][1], t)
	return keys[keys.size() - 1][1]


## Blink: eye scale Y closes briefly around p0 (returns scale vector).
static func blink(p: float, p0: float, width := 0.04) -> Vector3:
	var c := 1.0 - 0.92 * bump(p, p0 - width, p0 + width)
	return Vector3(1.0, c, 1.0)


## Leg swing for a gait. Returns [thigh_pitch, shin_pitch] in degrees for leg phase q in [0,1).
## duty = stance fraction; amp = thigh swing; lift = knee flex in the swing phase.
static func leg(q: float, duty: float, amp: float, lift: float, hind := false) -> Vector2:
	q = fposmod(q, 1.0)
	var thigh: float
	var shin := 0.0
	if q < duty:
		# stance: foot on the ground moves from front (-amp) to back (+amp)
		thigh = lerpf(-amp, amp, q / duty)
		shin = 0.0
	else:
		var s := (q - duty) / (1.0 - duty)
		thigh = lerpf(amp, -amp, smoothstep(0.0, 1.0, s))
		shin = lift * sin(PI * s)
	if hind:
		return Vector2(thigh, shin)
	return Vector2(thigh, shin)
