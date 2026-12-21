class_name VDHeroAnims
extends RefCounted
## Animation adapter for the race rigs (TASK-ART-010). The character library's clips
## (CLHumanoidAnims: idle, walk, run, chop, mine, dig, hoe, build, plant, water, fish_*, sit, rest,
## sleep, interact, wave) are rebuilt for each race rig, which has the same bone names. Rotations
## carry over unchanged; root / hips position keys were authored for the 0.5 m hips of the chibi
## traveller and are scaled by the race's hip height; the extra tail bones of long tails follow
## the tail with a delay-free falloff. modules/character_library is not modified.

const SOURCE_HIPS := 0.5
## Combat clips of the weapon library (if present) are added the same way later (gear stage).

static var _libs := {}


static func library(race: StringName) -> AnimationLibrary:
	if _libs.has(race):
		return _libs[race]
	var r := VDRaces.rig(race)
	var k := VDRaces.hips_height(race) / SOURCE_HIPS
	var lib := AnimationLibrary.new()
	for n: StringName in CLHumanoidAnims.CLIPS:
		var a := CLHumanoidAnims._clip_for(n, r)
		_retarget(a, r, k)
		lib.add_animation(n, a)
	_libs[race] = lib
	return lib


## Locomotion speed (m/s at playback speed 1) for the race: stride grows with leg length.
static func speed(race: StringName, clip: StringName) -> float:
	var base := float((CLHumanoidAnims.CLIPS.get(clip, {}) as Dictionary).get("speed", 0.0))
	return base * VDRaces.hips_height(race) / SOURCE_HIPS


static func _retarget(a: Animation, r: CLRig, k: float) -> void:
	var tail_track := -1
	for t in a.get_track_count():
		var path := String(a.track_get_path(t))
		if a.track_get_type(t) == Animation.TYPE_POSITION_3D and (path.ends_with(":hips") or path.ends_with(":root")):
			var rest := r.offsets[r.index(&"hips" if path.ends_with(":hips") else &"root")]
			for i in a.track_get_key_count(t):
				var v: Vector3 = a.track_get_key_value(t, i)
				a.track_set_key_value(t, i, rest + (v - rest) * k)
		if a.track_get_type(t) == Animation.TYPE_ROTATION_3D and path.ends_with(":tail"):
			tail_track = t
	if tail_track < 0:
		return
	var fall := 0.75
	for i in range(2, 9):
		var bn := StringName("tail_%d" % i)
		if not r.has(bn):
			break
		var nt := a.add_track(Animation.TYPE_ROTATION_3D)
		a.track_set_path(nt, NodePath("Skeleton3D:%s" % bn))
		for j in a.track_get_key_count(tail_track):
			var q: Quaternion = a.track_get_key_value(tail_track, j)
			a.rotation_track_insert_key(nt, a.track_get_key_time(tail_track, j), Quaternion.IDENTITY.slerp(q, fall))
		fall *= 0.8
