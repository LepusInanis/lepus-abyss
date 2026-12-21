class_name CLHumanoidAnims
extends RefCounted
## Procedural animation library of the lepus traveller (shared by every humanoid instance).
##
## Angle conventions (degrees, bone-local, rest = identity):
##   limbs hanging down: +X swings backward, -X forward;
##   spine / neck / head / ears (pointing up): +X leans forward;
##   +Y turns to the character's left; left arm outward = +Z (right arm mirrored, see _m()).
##
## Each clip writes every bone, so cross-fades never leave stale poses behind.

## name -> {loop, tool (default prop), events, speed (m/s at speed_scale 1, locomotion only)}
const CLIPS := {
	&"idle": {"loop": true},
	&"walk": {"loop": true, "speed": 1.45},
	&"run": {"loop": true, "speed": 3.6},
	&"chop": {"loop": true, "tool": &"axe", "events": [&"hit"]},
	&"mine": {"loop": true, "tool": &"pickaxe", "events": [&"hit"]},
	&"dig": {"loop": true, "tool": &"shovel", "events": [&"hit"]},
	&"hoe": {"loop": true, "tool": &"hoe", "events": [&"hit"]},
	&"build": {"loop": true, "tool": &"hammer", "events": [&"hit"]},
	&"plant": {"loop": true, "tool": &"seed_pouch", "events": [&"plant"]},
	&"water": {"loop": true, "tool": &"watering_can"},
	&"fish_cast": {"loop": false, "tool": &"fishing_rod", "events": [&"cast"], "next": &"fish_wait"},
	&"fish_wait": {"loop": true, "tool": &"fishing_rod"},
	&"fish_reel": {"loop": true, "tool": &"fishing_rod"},
	&"sit": {"loop": true},
	&"rest": {"loop": true},
	&"sleep": {"loop": true},
	&"interact": {"loop": false, "events": [&"use"], "next": &"idle"},
	&"wave": {"loop": false, "next": &"idle"},
}

static var _lib: AnimationLibrary


static func library() -> AnimationLibrary:
	if _lib:
		return _lib
	_lib = AnimationLibrary.new()
	var r := CLHumanoid.rig()
	for n in CLIPS:
		_lib.add_animation(n, _clip_for(n, r))
	return _lib


static func _clip_for(n: StringName, r: CLRig) -> Animation:
	match n:
		&"idle": return _idle(r)
		&"walk": return _walk(r)
		&"run": return _run(r)
		&"chop": return _chop(r)
		&"mine": return _mine(r)
		&"dig": return _dig(r)
		&"hoe": return _hoe(r)
		&"build": return _build(r)
		&"plant": return _plant(r)
		&"water": return _water(r)
		&"fish_cast": return _fish_cast(r)
		&"fish_wait": return _fish_wait(r)
		&"fish_reel": return _fish_reel(r)
		&"sit": return _sit(r)
		&"rest": return _rest(r)
		&"sleep": return _sleep(r)
		&"interact": return _interact(r)
		&"wave": return _wave(r)
	push_error("CLHumanoidAnims: no clip %s" % n)
	return Animation.new()


static func _m(v: Vector3) -> Vector3:
	return Vector3(v.x, -v.y, -v.z)


static func _c(p: float, keys: Array) -> float:
	return float(CLAnim.curve(p, keys))


## Merges the clip with the neutral pose so every bone is keyed.
static func _make(r: CLRig, length: float, loop: bool, keys: int, rot: Dictionary, pos: Dictionary = {}, scl: Dictionary = {}, events: Array = []) -> Animation:
	var base := {}
	for bn in r.names:
		base[bn] = func(_p: float) -> Vector3: return Vector3.ZERO
	base[&"upper_arm_l"] = func(_p: float) -> Vector3: return Vector3(0, 0, 7)
	base[&"upper_arm_r"] = func(_p: float) -> Vector3: return _m(Vector3(0, 0, 7))
	base[&"ear_l"] = func(_p: float) -> Vector3: return Vector3(0, 0, 4)
	base[&"ear_r"] = func(_p: float) -> Vector3: return _m(Vector3(0, 0, 4))
	base.merge(rot, true)
	var bpos := {&"root": func(_p: float) -> Vector3: return Vector3.ZERO, &"hips": func(_p: float) -> Vector3: return Vector3.ZERO}
	bpos.merge(pos, true)
	var bscl := {&"eye_l": func(_p: float) -> Vector3: return Vector3.ONE, &"eye_r": func(_p: float) -> Vector3: return Vector3.ONE, &"chest": func(_p: float) -> Vector3: return Vector3.ONE}
	bscl.merge(scl, true)
	return CLAnim.clip(r, length, loop, keys, base, bpos, bscl, events)


static func _blink(p0: float, p1: float) -> Callable:
	return func(p: float) -> Vector3: return CLAnim.blink(p, p0) * CLAnim.blink(p, p1)


static func _closed() -> Callable:
	return func(_p: float) -> Vector3: return Vector3(1.0, 0.1, 1.0)


static func _breath(freq: float, amount := 0.015) -> Callable:
	return func(p: float) -> Vector3: return Vector3(1.0 + amount * 0.5 * CLAnim.wave(p, freq), 1.0, 1.0 + amount * CLAnim.wave(p, freq))


# ------------------------------------------------------------------ locomotion

static func _idle(r: CLRig) -> Animation:
	var rot := {
		&"chest": func(p: float) -> Vector3: return Vector3(1.5 * CLAnim.wave(p, 2), 0, 0),
		&"spine": func(p: float) -> Vector3: return Vector3(0, 0, 1.2 * CLAnim.wave(p, 1, 0.2)),
		&"head": func(p: float) -> Vector3: return Vector3(2.0 * CLAnim.wave(p, 2, 0.1), _c(p, [[0, 0], [0.25, 0], [0.35, 18], [0.55, 18], [0.65, -9], [0.85, -9], [1.0, 0]]), 0),
		&"upper_arm_l": func(p: float) -> Vector3: return Vector3(2.0 * CLAnim.wave(p, 2), 0, 7),
		&"upper_arm_r": func(p: float) -> Vector3: return _m(Vector3(2.0 * CLAnim.wave(p, 2), 0, 7)),
		&"lower_arm_l": func(_p: float) -> Vector3: return Vector3(-8, 0, 0),
		&"lower_arm_r": func(_p: float) -> Vector3: return Vector3(-8, 0, 0),
		&"ear_l": func(p: float) -> Vector3: return Vector3(3.0 * CLAnim.wave(p, 2), 0, 4 + 16 * CLAnim.bump(p, 0.44, 0.5)),
		&"ear_r": func(p: float) -> Vector3: return _m(Vector3(3.0 * CLAnim.wave(p, 2, 0.1), 0, 4 + 16 * CLAnim.bump(p, 0.74, 0.8))),
		&"tail": func(p: float) -> Vector3: return Vector3(0, 8 * CLAnim.wave(p, 3), 0),
	}
	var pos := {&"hips": func(p: float) -> Vector3: return Vector3(0, -0.004 * CLAnim.wave01(p, 2), 0)}
	var scl := {&"eye_l": _blink(0.2, 0.62), &"eye_r": _blink(0.2, 0.62), &"chest": _breath(2)}
	return _make(r, 3.0, true, 36, rot, pos, scl)


static func _gait(r: CLRig, length: float, keys: int, duty: float, amp: float, lift: float, lean: float, arm_amp: float, elbow: float, bob: float, ear_back: float) -> Animation:
	var lg := func(p: float, ph: float) -> Vector2: return CLAnim.leg(p + ph, duty, amp, lift)
	var rot := {
		&"upper_leg_l": func(p: float) -> Vector3: return Vector3(lg.call(p, 0.0).x, 0, 0),
		&"lower_leg_l": func(p: float) -> Vector3: return Vector3(lg.call(p, 0.0).y, 0, 0),
		&"foot_l": func(p: float) -> Vector3: return Vector3(-((lg.call(p, 0.0) as Vector2).x + (lg.call(p, 0.0) as Vector2).y) * 0.65, 0, 0),
		&"upper_leg_r": func(p: float) -> Vector3: return Vector3(lg.call(p, 0.5).x, 0, 0),
		&"lower_leg_r": func(p: float) -> Vector3: return Vector3(lg.call(p, 0.5).y, 0, 0),
		&"foot_r": func(p: float) -> Vector3: return Vector3(-((lg.call(p, 0.5) as Vector2).x + (lg.call(p, 0.5) as Vector2).y) * 0.65, 0, 0),
		&"upper_arm_l": func(p: float) -> Vector3: return Vector3(-lg.call(p, 0.0).x * arm_amp, 0, 8),
		&"upper_arm_r": func(p: float) -> Vector3: return _m(Vector3(-lg.call(p, 0.5).x * arm_amp, 0, 8)),
		&"lower_arm_l": func(p: float) -> Vector3: return Vector3(elbow - 8 * CLAnim.wave(p, 1), 0, 0),
		&"lower_arm_r": func(p: float) -> Vector3: return Vector3(elbow + 8 * CLAnim.wave(p, 1), 0, 0),
		&"hips": func(p: float) -> Vector3: return Vector3(0, 7 * CLAnim.wave(p, 1, 0.25), 0),
		&"spine": func(_p: float) -> Vector3: return Vector3(lean * 0.6, 0, 0),
		&"chest": func(p: float) -> Vector3: return Vector3(lean * 0.4, -9 * CLAnim.wave(p, 1, 0.25), 0),
		&"head": func(p: float) -> Vector3: return Vector3(-lean * 0.7 + 2 * CLAnim.wave(p, 2), 2 * CLAnim.wave(p, 1, 0.25), 0),
		&"ear_l": func(p: float) -> Vector3: return Vector3(-ear_back + 7 * CLAnim.wave(p, 2, 0.15), 0, 5 + 3 * CLAnim.wave(p, 2)),
		&"ear_r": func(p: float) -> Vector3: return _m(Vector3(-ear_back + 7 * CLAnim.wave(p, 2, 0.2), 0, 5 + 3 * CLAnim.wave(p, 2, 0.05))),
		&"tail": func(p: float) -> Vector3: return Vector3(0, 14 * CLAnim.wave(p, 1), 0),
	}
	var pos := {&"hips": func(p: float) -> Vector3: return Vector3(0, bob * absf(sin(TAU * p)) - bob * 0.5, 0)}
	var scl := {&"chest": _breath(2, 0.01)}
	return _make(r, length, true, keys, rot, pos, scl, [[0.0, &"step"], [0.5, &"step"]])


static func _walk(r: CLRig) -> Animation:
	return _gait(r, 0.9, 20, 0.6, 24.0, 50.0, 3.0, 0.8, -16.0, 0.025, 0.0)


static func _run(r: CLRig) -> Animation:
	return _gait(r, 0.62, 16, 0.38, 38.0, 92.0, 12.0, 1.1, -78.0, 0.05, 28.0)


# ------------------------------------------------------------------ work actions

## Shared two-handed swing (axe, pickaxe, shovel, hoe). arm = keyframes of both upper arms (X),
## lean = chest X keyframes, dip = hips drop keyframes (metres), twist = chest Y keyframes.
static func _swing(r: CLRig, length: float, arm: Array, lower: Array, lean: Array, twist: Array, dip: Array, hit: float, wide := 0.0) -> Animation:
	var d := func(p: float) -> float: return _c(p, dip)
	var rot := {
		&"upper_arm_l": func(p: float) -> Vector3: return Vector3(_c(p, arm), -6, -14),
		&"upper_arm_r": func(p: float) -> Vector3: return _m(Vector3(_c(p, arm), -6, -14)),
		&"lower_arm_l": func(p: float) -> Vector3: return Vector3(_c(p, lower), 0, 0),
		&"lower_arm_r": func(p: float) -> Vector3: return Vector3(_c(p, lower), 0, 0),
		&"hand_r": func(p: float) -> Vector3: return Vector3(_c(p, [[0, 0], [hit - 0.1, -18], [hit, 12], [1, 0]]), 0, 0),
		&"chest": func(p: float) -> Vector3: return Vector3(_c(p, lean), _c(p, twist), 0),
		&"spine": func(p: float) -> Vector3: return Vector3(_c(p, lean) * 0.5, _c(p, twist) * 0.4, 0),
		&"head": func(p: float) -> Vector3: return Vector3(-_c(p, lean) * 0.4 + 8, -_c(p, twist) * 0.6, 0),
		&"upper_leg_l": func(p: float) -> Vector3: return Vector3(-14 - 30 * d.call(p) / 0.06, 0, wide),
		&"lower_leg_l": func(p: float) -> Vector3: return Vector3(16 + 60 * d.call(p) / 0.06, 0, 0),
		&"foot_l": func(p: float) -> Vector3: return Vector3(-2 - 30 * d.call(p) / 0.06, 0, 0),
		&"upper_leg_r": func(p: float) -> Vector3: return Vector3(12 - 22 * d.call(p) / 0.06, 0, -wide),
		&"lower_leg_r": func(p: float) -> Vector3: return Vector3(8 + 50 * d.call(p) / 0.06, 0, 0),
		&"foot_r": func(p: float) -> Vector3: return Vector3(-20 - 28 * d.call(p) / 0.06, 0, 0),
		&"ear_l": func(p: float) -> Vector3: return Vector3(_c(p, [[0, 0], [hit - 0.08, -14], [hit + 0.04, 22], [hit + 0.2, -4], [1, 0]]), 0, 6),
		&"ear_r": func(p: float) -> Vector3: return _m(Vector3(_c(p, [[0, 0], [hit - 0.06, -12], [hit + 0.06, 20], [hit + 0.22, -4], [1, 0]]), 0, 6)),
		&"tail": func(p: float) -> Vector3: return Vector3(0, 0, 10 * CLAnim.bump(p, hit, hit + 0.2)),
	}
	var pos := {&"hips": func(p: float) -> Vector3: return Vector3(0, -d.call(p), 0)}
	return _make(r, length, true, 40, rot, pos, {}, [[hit, &"hit"]])


static func _chop(r: CLRig) -> Animation:
	return _swing(r, 1.3, [[0, -42], [0.42, -168], [0.52, -64], [0.7, -56], [1, -42]], [[0, -28], [0.42, -36], [0.52, -6], [1, -28]],
		[[0, 4], [0.42, -10], [0.52, 18], [1, 4]], [[0, 8], [0.42, -26], [0.52, 14], [1, 8]], [[0, 0.0], [0.42, -0.01], [0.56, 0.04], [1, 0.0]], 0.52)


static func _mine(r: CLRig) -> Animation:
	return _swing(r, 1.2, [[0, -46], [0.45, -178], [0.55, -36], [0.75, -40], [1, -46]], [[0, -30], [0.45, -40], [0.55, -4], [1, -30]],
		[[0, 6], [0.45, -14], [0.55, 28], [1, 6]], [[0, 0], [0.45, -8], [0.55, 4], [1, 0]], [[0, 0.0], [0.45, -0.01], [0.58, 0.06], [1, 0.0]], 0.55, 10.0)


static func _dig(r: CLRig) -> Animation:
	# push the shovel in, lever back, toss to the side
	return _swing(r, 1.5, [[0, -30], [0.3, -60], [0.42, -22], [0.6, -55], [0.75, -95], [0.85, -70], [1, -30]], [[0, -40], [0.42, -10], [0.75, -60], [1, -40]],
		[[0, 10], [0.42, 30], [0.6, 12], [0.8, -4], [1, 10]], [[0, 0], [0.6, 0], [0.78, -35], [0.9, -20], [1, 0]], [[0, 0.0], [0.42, 0.06], [0.6, 0.03], [1, 0.0]], 0.42)


static func _hoe(r: CLRig) -> Animation:
	return _swing(r, 1.1, [[0, -50], [0.4, -140], [0.5, -48], [0.7, -40], [1, -50]], [[0, -35], [0.4, -40], [0.5, -10], [0.7, -20], [1, -35]],
		[[0, 10], [0.4, -4], [0.5, 26], [0.7, 30], [1, 10]], [[0, 0], [1, 0]], [[0, 0.0], [0.5, 0.05], [0.75, 0.05], [1, 0.0]], 0.5)


static func _build(r: CLRig) -> Animation:
	var rot := {
		&"upper_arm_r": func(p: float) -> Vector3: return _m(Vector3(_c(p, [[0, -62], [0.3, -112], [0.42, -54], [1, -62]]), 0, 10)),
		&"lower_arm_r": func(p: float) -> Vector3: return Vector3(_c(p, [[0, -70], [0.3, -95], [0.42, -22], [0.6, -65], [1, -70]]), 0, 0),
		&"hand_r": func(p: float) -> Vector3: return Vector3(_c(p, [[0, 0], [0.3, -25], [0.42, 15], [1, 0]]), 0, 0),
		&"upper_arm_l": func(_p: float) -> Vector3: return Vector3(-58, 0, -12),
		&"lower_arm_l": func(_p: float) -> Vector3: return Vector3(-55, 0, 0),
		&"spine": func(_p: float) -> Vector3: return Vector3(8, 0, 0),
		&"chest": func(p: float) -> Vector3: return Vector3(14 + 4 * CLAnim.bump(p, 0.38, 0.55), 6, 0),
		&"head": func(_p: float) -> Vector3: return Vector3(14, -6, 0),
		&"upper_leg_l": func(_p: float) -> Vector3: return Vector3(-16, 0, 4),
		&"lower_leg_l": func(_p: float) -> Vector3: return Vector3(20, 0, 0),
		&"foot_l": func(_p: float) -> Vector3: return Vector3(-4, 0, 0),
		&"upper_leg_r": func(_p: float) -> Vector3: return Vector3(10, 0, -4),
		&"lower_leg_r": func(_p: float) -> Vector3: return Vector3(12, 0, 0),
		&"foot_r": func(_p: float) -> Vector3: return Vector3(-22, 0, 0),
		&"ear_l": func(p: float) -> Vector3: return Vector3(10 * CLAnim.bump(p, 0.42, 0.6), 0, 6),
		&"ear_r": func(p: float) -> Vector3: return _m(Vector3(10 * CLAnim.bump(p, 0.44, 0.62), 0, 6)),
	}
	var pos := {&"hips": func(_p: float) -> Vector3: return Vector3(0, -0.02, 0)}
	return _make(r, 0.8, true, 24, rot, pos, {}, [[0.42, &"hit"]])


static func _plant(r: CLRig) -> Animation:
	var rot := {
		&"upper_leg_l": func(_p: float) -> Vector3: return Vector3(-78, 0, 8),
		&"lower_leg_l": func(_p: float) -> Vector3: return Vector3(112, 0, 0),
		&"foot_l": func(_p: float) -> Vector3: return Vector3(-34, 0, 0),
		&"upper_leg_r": func(_p: float) -> Vector3: return Vector3(-8, 0, -6),
		&"lower_leg_r": func(_p: float) -> Vector3: return Vector3(96, 0, 0),
		&"foot_r": func(_p: float) -> Vector3: return Vector3(40, 0, 0),
		&"spine": func(_p: float) -> Vector3: return Vector3(22, 0, 0),
		&"chest": func(p: float) -> Vector3: return Vector3(16 + 2 * CLAnim.wave(p, 1), -8, 0),
		&"head": func(_p: float) -> Vector3: return Vector3(18, -8, 0),
		&"upper_arm_r": func(p: float) -> Vector3: return _m(Vector3(_c(p, [[0, -30], [0.25, -58], [0.45, -58], [0.6, -42], [1, -30]]), 0, 8)),
		&"lower_arm_r": func(p: float) -> Vector3: return Vector3(_c(p, [[0, -30], [0.25, -8], [0.45, -8], [0.6, -40], [0.68, -22], [0.76, -40], [0.84, -22], [1, -30]]), 0, 0),
		&"upper_arm_l": func(_p: float) -> Vector3: return Vector3(-42, 0, 2),
		&"lower_arm_l": func(_p: float) -> Vector3: return Vector3(-55, 0, 0),
		&"ear_l": func(p: float) -> Vector3: return Vector3(6 + 3 * CLAnim.wave(p, 2), 0, 8),
		&"ear_r": func(p: float) -> Vector3: return _m(Vector3(6 + 3 * CLAnim.wave(p, 2, 0.3), 0, 8)),
	}
	var pos := {&"hips": func(_p: float) -> Vector3: return Vector3(0, -0.2, 0.0)}
	return _make(r, 2.0, true, 32, rot, pos, {&"eye_l": _blink(0.9, 0.9), &"eye_r": _blink(0.9, 0.9)}, [[0.35, &"plant"]])


static func _water(r: CLRig) -> Animation:
	var rot := {
		&"upper_arm_r": func(p: float) -> Vector3: return _m(Vector3(-58 + 3 * CLAnim.wave(p, 1), 0, 6)),
		&"lower_arm_r": func(_p: float) -> Vector3: return Vector3(-12, 0, 0),
		&"hand_r": func(p: float) -> Vector3: return Vector3(_c(p, [[0, -10], [0.18, 32], [0.82, 32], [1, -10]]), 0, 0),
		&"upper_arm_l": func(_p: float) -> Vector3: return Vector3(-10, 0, 10),
		&"lower_arm_l": func(_p: float) -> Vector3: return Vector3(-30, 0, 0),
		&"chest": func(p: float) -> Vector3: return Vector3(8, 14 * CLAnim.wave(p, 1), 0),
		&"spine": func(p: float) -> Vector3: return Vector3(4, 6 * CLAnim.wave(p, 1), 0),
		&"head": func(p: float) -> Vector3: return Vector3(16, -6 * CLAnim.wave(p, 1), 0),
		&"upper_leg_l": func(_p: float) -> Vector3: return Vector3(-10, 0, 0),
		&"upper_leg_r": func(_p: float) -> Vector3: return Vector3(8, 0, 0),
		&"foot_r": func(_p: float) -> Vector3: return Vector3(-8, 0, 0),
		&"tail": func(p: float) -> Vector3: return Vector3(0, 10 * CLAnim.wave(p, 2), 0),
	}
	return _make(r, 2.0, true, 28, rot, {}, {&"eye_l": _blink(0.5, 0.5), &"eye_r": _blink(0.5, 0.5)})


# ------------------------------------------------------------------ fishing

static func _fish_pose(arm_x: float, twitch: float) -> Dictionary:
	return {
		&"upper_arm_l": func(_p: float) -> Vector3: return Vector3(arm_x - 6, 0, -14),
		&"lower_arm_l": func(_p: float) -> Vector3: return Vector3(-38, 0, 0),
		&"upper_arm_r": func(p: float) -> Vector3: return _m(Vector3(arm_x - twitch * CLAnim.bump(p, 0.7, 0.78), 0, -10)),
		&"lower_arm_r": func(_p: float) -> Vector3: return Vector3(-30, 0, 0),
		&"head": func(_p: float) -> Vector3: return Vector3(8, 0, 0),
		&"upper_leg_l": func(_p: float) -> Vector3: return Vector3(-10, 0, 0),
		&"upper_leg_r": func(_p: float) -> Vector3: return Vector3(8, 0, 0),
		&"foot_r": func(_p: float) -> Vector3: return Vector3(-8, 0, 0),
	}


static func _fish_cast(r: CLRig) -> Animation:
	var arm := [[0, -40], [0.4, -170], [0.55, -60], [0.75, -46], [1, -46]]
	var rot := {
		&"upper_arm_l": func(p: float) -> Vector3: return Vector3(_c(p, arm) + 6, 0, -14),
		&"upper_arm_r": func(p: float) -> Vector3: return _m(Vector3(_c(p, arm), 0, -10)),
		&"lower_arm_l": func(_p: float) -> Vector3: return Vector3(-36, 0, 0),
		&"lower_arm_r": func(p: float) -> Vector3: return Vector3(_c(p, [[0, -30], [0.4, -50], [0.55, -10], [1, -30]]), 0, 0),
		&"chest": func(p: float) -> Vector3: return Vector3(_c(p, [[0, 0], [0.4, -10], [0.55, 12], [1, 4]]), _c(p, [[0, 0], [0.4, -22], [0.55, 10], [1, 0]]), 0),
		&"head": func(_p: float) -> Vector3: return Vector3(6, 0, 0),
		&"upper_leg_l": func(_p: float) -> Vector3: return Vector3(-12, 0, 0),
		&"lower_leg_l": func(_p: float) -> Vector3: return Vector3(8, 0, 0),
		&"upper_leg_r": func(_p: float) -> Vector3: return Vector3(10, 0, 0),
		&"foot_r": func(_p: float) -> Vector3: return Vector3(-10, 0, 0),
		&"ear_l": func(p: float) -> Vector3: return Vector3(_c(p, [[0, 0], [0.45, -16], [0.6, 22], [1, 2]]), 0, 6),
		&"ear_r": func(p: float) -> Vector3: return _m(Vector3(_c(p, [[0, 0], [0.47, -14], [0.62, 20], [1, 2]]), 0, 6)),
	}
	return _make(r, 1.4, false, 36, rot, {}, {}, [[0.55, &"cast"]])


static func _fish_wait(r: CLRig) -> Animation:
	var rot := _fish_pose(-46.0, 10.0)
	rot[&"chest"] = func(p: float) -> Vector3: return Vector3(2 * CLAnim.wave(p, 2), 0, 0)
	rot[&"ear_l"] = func(p: float) -> Vector3: return Vector3(3 * CLAnim.wave(p, 2), 0, 5 + 14 * CLAnim.bump(p, 0.3, 0.36))
	return _make(r, 3.0, true, 36, rot, {}, {&"eye_l": _blink(0.15, 0.55), &"eye_r": _blink(0.15, 0.55), &"chest": _breath(2)})


static func _fish_reel(r: CLRig) -> Animation:
	var rot := _fish_pose(-48.0, 0.0)
	rot[&"lower_arm_l"] = func(p: float) -> Vector3: return Vector3(-48 + 20 * CLAnim.wave(p, 1), 0, 10 * CLAnim.wave(p, 1, 0.25))
	rot[&"upper_arm_r"] = func(p: float) -> Vector3: return _m(Vector3(-50 + 8 * CLAnim.wave(p, 1), 0, -10))
	rot[&"chest"] = func(p: float) -> Vector3: return Vector3(-6 + 3 * CLAnim.wave(p, 2), 0, 0)
	rot[&"spine"] = func(_p: float) -> Vector3: return Vector3(-4, 0, 0)
	return _make(r, 0.6, true, 16, rot)


# ------------------------------------------------------------------ rest

static func _sit_legs() -> Dictionary:
	return {
		&"upper_leg_l": func(_p: float) -> Vector3: return Vector3(-88, 0, 7),
		&"upper_leg_r": func(_p: float) -> Vector3: return Vector3(-88, 0, -7),
		&"lower_leg_l": func(_p: float) -> Vector3: return Vector3(28, 0, 0),
		&"lower_leg_r": func(_p: float) -> Vector3: return Vector3(22, 0, 0),
		&"foot_l": func(_p: float) -> Vector3: return Vector3(-22, 0, 0),
		&"foot_r": func(_p: float) -> Vector3: return Vector3(-18, 0, 0),
	}


static func _sit(r: CLRig) -> Animation:
	var rot := _sit_legs()
	rot.merge({
		&"spine": func(_p: float) -> Vector3: return Vector3(-4, 0, 0),
		&"chest": func(p: float) -> Vector3: return Vector3(2 + 1.5 * CLAnim.wave(p, 2), 0, 0),
		&"head": func(p: float) -> Vector3: return Vector3(4, _c(p, [[0, 0], [0.3, 0], [0.4, 20], [0.6, 20], [0.7, 0], [1, 0]]), 3 * CLAnim.wave(p, 1)),
		&"upper_arm_l": func(_p: float) -> Vector3: return Vector3(-38, 0, 10),
		&"upper_arm_r": func(_p: float) -> Vector3: return _m(Vector3(-38, 0, 10)),
		&"lower_arm_l": func(_p: float) -> Vector3: return Vector3(-38, 0, 0),
		&"lower_arm_r": func(_p: float) -> Vector3: return Vector3(-38, 0, 0),
		&"ear_l": func(p: float) -> Vector3: return Vector3(3 * CLAnim.wave(p, 2), 0, 5 + 14 * CLAnim.bump(p, 0.8, 0.86)),
		&"tail": func(_p: float) -> Vector3: return Vector3(-30, 0, 0),
	}, true)
	var pos := {&"hips": func(_p: float) -> Vector3: return Vector3(0, -0.36, 0)}
	return _make(r, 3.0, true, 36, rot, pos, {&"eye_l": _blink(0.12, 0.66), &"eye_r": _blink(0.12, 0.66), &"chest": _breath(2)})


static func _rest(r: CLRig) -> Animation:
	var rot := _sit_legs()
	rot.merge({
		&"spine": func(_p: float) -> Vector3: return Vector3(-16, 0, 0),
		&"chest": func(_p: float) -> Vector3: return Vector3(-6, 0, 0),
		&"neck": func(p: float) -> Vector3: return Vector3(10 + 6 * CLAnim.wave01(p, 1), 0, 0),
		&"head": func(p: float) -> Vector3: return Vector3(14 + 8 * CLAnim.wave01(p, 1, 0.1), 0, 6),
		&"upper_arm_l": func(_p: float) -> Vector3: return Vector3(38, 0, 14),
		&"upper_arm_r": func(_p: float) -> Vector3: return _m(Vector3(38, 0, 14)),
		&"lower_arm_l": func(_p: float) -> Vector3: return Vector3(-4, 0, 0),
		&"lower_arm_r": func(_p: float) -> Vector3: return Vector3(-4, 0, 0),
		&"ear_l": func(p: float) -> Vector3: return Vector3(26 + 3 * CLAnim.wave(p, 1), 0, 18),
		&"ear_r": func(p: float) -> Vector3: return _m(Vector3(26 + 3 * CLAnim.wave(p, 1, 0.2), 0, 18)),
		&"tail": func(_p: float) -> Vector3: return Vector3(-30, 0, 0),
	}, true)
	var pos := {&"hips": func(_p: float) -> Vector3: return Vector3(0, -0.36, 0)}
	return _make(r, 4.0, true, 32, rot, pos, {&"eye_l": _closed(), &"eye_r": _closed(), &"chest": _breath(1, 0.03)})


static func _sleep(r: CLRig) -> Animation:
	var rot := {
		&"root": func(_p: float) -> Vector3: return Vector3(0, 0, 90),
		&"upper_leg_l": func(_p: float) -> Vector3: return Vector3(-72, 0, 0),
		&"upper_leg_r": func(_p: float) -> Vector3: return Vector3(-64, 0, 0),
		&"lower_leg_l": func(_p: float) -> Vector3: return Vector3(100, 0, 0),
		&"lower_leg_r": func(_p: float) -> Vector3: return Vector3(96, 0, 0),
		&"spine": func(_p: float) -> Vector3: return Vector3(14, 0, 0),
		&"chest": func(_p: float) -> Vector3: return Vector3(10, 0, 0),
		&"head": func(_p: float) -> Vector3: return Vector3(20, 0, 0),
		&"upper_arm_l": func(_p: float) -> Vector3: return Vector3(-70, 0, -8),
		&"upper_arm_r": func(_p: float) -> Vector3: return _m(Vector3(-62, 0, -4)),
		&"lower_arm_l": func(_p: float) -> Vector3: return Vector3(-80, 0, 0),
		&"lower_arm_r": func(_p: float) -> Vector3: return Vector3(-90, 0, 0),
		&"ear_l": func(_p: float) -> Vector3: return Vector3(70, 0, 10),
		&"ear_r": func(_p: float) -> Vector3: return _m(Vector3(64, 0, 4)),
		&"tail": func(_p: float) -> Vector3: return Vector3(-20, 0, 0),
	}
	var pos := {&"root": func(_p: float) -> Vector3: return Vector3(0.0, 0.19, 0.0)}
	return _make(r, 4.0, true, 24, rot, pos, {&"eye_l": _closed(), &"eye_r": _closed(), &"chest": _breath(1, 0.04)})


# ------------------------------------------------------------------ gestures

static func _interact(r: CLRig) -> Animation:
	var rot := {
		&"upper_arm_r": func(p: float) -> Vector3: return _m(Vector3(_c(p, [[0, 0], [0.4, -78], [0.6, -78], [1, 0]]), 0, 7)),
		&"lower_arm_r": func(p: float) -> Vector3: return Vector3(_c(p, [[0, -8], [0.4, -20], [0.6, -20], [1, -8]]), 0, 0),
		&"chest": func(p: float) -> Vector3: return Vector3(10 * CLAnim.bump(p, 0.2, 0.85), 0, 0),
		&"head": func(p: float) -> Vector3: return Vector3(8 * CLAnim.bump(p, 0.2, 0.85), 0, 0),
	}
	return _make(r, 0.9, false, 18, rot, {}, {}, [[0.5, &"use"]])


static func _wave(r: CLRig) -> Animation:
	var env := func(p: float) -> float: return CLAnim.ramp(p, 0.0, 0.18) * (1.0 - CLAnim.ramp(p, 0.82, 1.0))
	var rot := {
		&"upper_arm_r": func(p: float) -> Vector3: return _m(Vector3(-10 * env.call(p), 0, 7 + 140 * env.call(p))),
		&"lower_arm_r": func(p: float) -> Vector3: return _m(Vector3(0, 0, (25 * CLAnim.wave(p, 3)) * env.call(p) - 20 * env.call(p))),
		&"head": func(p: float) -> Vector3: return Vector3(-4 * env.call(p), 10 * env.call(p), 6 * env.call(p)),
		&"ear_l": func(p: float) -> Vector3: return Vector3(-8 * env.call(p), 0, 4 + 10 * env.call(p)),
		&"tail": func(p: float) -> Vector3: return Vector3(0, 18 * CLAnim.wave(p, 4) * env.call(p), 0),
	}
	return _make(r, 1.6, false, 32, rot)
