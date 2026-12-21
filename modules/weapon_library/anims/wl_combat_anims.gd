class_name WLCombatAnims
extends RefCounted
## Combat clips for the humanoid rig of the character library (CLHumanoid.rig()).
## They live in a separate AnimationLibrary named "combat", added to the character's
## AnimationPlayer by WLCombat, so the character library's sources stay unchanged:
##   hero.player.add_animation_library(&"combat", WLCombatAnims.library())
##   hero.play(&"combat/slash_1h")
##
## Events (method track -> CLActor.anim_event):
##   attack_start  the strike leaves the wind-up (start of the damage window)
##   hit           impact frame (apply damage, sounds, sparks)
##   attack_end    the strike is over (end of the damage window, combo input may continue)
##   grab / stow   weapon moves into the hand / back to the belt or back
##   nock / drawn / release   bow: arrow on the string, full draw, arrow leaves
##   block_up      the guard is up (start blocking)
##   dodge_start / dodge_end  invulnerability window of a dodge
##   recover       hit reaction over, control can return
## Angles follow CLHumanoidAnims: limbs +X swing back, spine/chest +X lean forward,
## +Y turns left; left arm outward is +Z, the right arm is mirrored with _m().

## name: {loop, length, class (weapon class or "any"), next (clip after a one-shot)}
const CLIPS := {
	&"stance_unarmed": {"loop": true, "class": &"unarmed"},
	&"stance_1h": {"loop": true, "class": &"1h"},
	&"stance_2h": {"loop": true, "class": &"2h"},
	&"stance_spear": {"loop": true, "class": &"spear"},
	&"stance_bow": {"loop": true, "class": &"bow"},
	&"punch_1": {"loop": false, "class": &"unarmed"},
	&"punch_2": {"loop": false, "class": &"unarmed"},
	&"slash_1h": {"loop": false, "class": &"1h"},
	&"chop_1h": {"loop": false, "class": &"1h"},
	&"stab": {"loop": false, "class": &"dagger"},
	&"swing_2h": {"loop": false, "class": &"2h"},
	&"smash_2h": {"loop": false, "class": &"2h"},
	&"thrust_spear": {"loop": false, "class": &"spear"},
	&"bow_draw": {"loop": false, "class": &"bow", "next": &"bow_hold"},
	&"bow_hold": {"loop": true, "class": &"bow"},
	&"bow_release": {"loop": false, "class": &"bow"},
	&"block": {"loop": false, "class": &"any", "next": &"block_hold"},
	&"block_hold": {"loop": true, "class": &"any"},
	&"block_hit": {"loop": false, "class": &"any", "next": &"block_hold"},
	&"dodge_back": {"loop": false, "class": &"any"},
	&"dodge_left": {"loop": false, "class": &"any"},
	&"dodge_right": {"loop": false, "class": &"any"},
	&"hit_light": {"loop": false, "class": &"any"},
	&"hit_heavy": {"loop": false, "class": &"any"},
	&"draw_belt": {"loop": false, "class": &"any"},
	&"sheathe_belt": {"loop": false, "class": &"any"},
	&"draw_back": {"loop": false, "class": &"any"},
	&"sheathe_back": {"loop": false, "class": &"any"},
}

static var _lib: AnimationLibrary


static func library() -> AnimationLibrary:
	if _lib:
		return _lib
	_lib = AnimationLibrary.new()
	var r := CLHumanoid.rig()
	for n: StringName in CLIPS:
		_lib.add_animation(n, _clip(n, r))
	return _lib


static func _m(v: Vector3) -> Vector3:
	return Vector3(v.x, -v.y, -v.z)


static func _c(p: float, keys: Array) -> float:
	return float(CLAnim.curve(p, keys))


static func _v(p: float, keys: Array) -> Vector3:
	return CLAnim.curve(p, keys) as Vector3


## Keyed-vector helper: f(keys) -> Callable(p) -> Vector3 (keys = [[p, Vector3], ...]).
static func _k(keys: Array) -> Callable:
	return func(p: float) -> Vector3: return CLAnim.curve(p, keys) as Vector3


## Same neutral-pose merge as CLHumanoidAnims (every bone keyed, so clips blend cleanly).
static func _make(r: CLRig, length: float, loop: bool, rot: Dictionary, pos: Dictionary = {}, events: Array = []) -> Animation:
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
	var keys := maxi(12, int(length * 40.0))
	return CLAnim.clip(r, length, loop, keys, base, bpos, bscl, events)


# --- poses ---------------------------------------------------------------------------------
# A pose is a Dictionary bone -> Vector3 (euler degrees) plus &"_hips" -> Vector3 offset.

const LEGS_READY := {
	&"upper_leg_l": Vector3(-24, 0, 7), &"lower_leg_l": Vector3(38, 0, 0), &"foot_l": Vector3(-14, 0, 0),
	&"upper_leg_r": Vector3(-6, 0, -7), &"lower_leg_r": Vector3(30, 0, 0), &"foot_r": Vector3(-24, 0, 0),
	&"_hips": Vector3(0, -0.045, 0),
}


static func pose_unarmed() -> Dictionary:
	var p := LEGS_READY.duplicate()
	p.merge({
		&"spine": Vector3(6, -8, 0), &"chest": Vector3(6, -10, 0), &"head": Vector3(-6, 16, 0),
		&"upper_arm_l": Vector3(-52, 10, -8), &"lower_arm_l": Vector3(-100, 0, 0), &"hand_l": Vector3(10, 0, 0),
		&"upper_arm_r": _m(Vector3(-34, -10, -14)), &"lower_arm_r": Vector3(-118, 0, 0), &"hand_r": Vector3(10, 0, 0),
		&"ear_l": Vector3(14, 0, 8), &"ear_r": _m(Vector3(14, 0, 8)),
	})
	return p


static func pose_1h() -> Dictionary:
	var p := LEGS_READY.duplicate()
	p.merge({
		&"spine": Vector3(5, -6, 0), &"chest": Vector3(5, -8, 0), &"head": Vector3(-4, 12, 0),
		&"upper_arm_l": Vector3(-40, 20, -6), &"lower_arm_l": Vector3(-78, 0, 0), &"hand_l": Vector3(0, 0, 0),
		&"upper_arm_r": _m(Vector3(-22, -6, 18)), &"lower_arm_r": Vector3(-62, 0, 0), &"hand_r": Vector3(-20, 0, 0),
		&"ear_l": Vector3(10, 0, 6), &"ear_r": _m(Vector3(10, 0, 6)),
	})
	return p


static func pose_2h() -> Dictionary:
	var p := LEGS_READY.duplicate()
	p.merge({
		&"spine": Vector3(6, -12, 0), &"chest": Vector3(4, -14, 0), &"head": Vector3(-4, 22, 0),
		&"upper_arm_l": Vector3(-38, -18, -26), &"lower_arm_l": Vector3(-58, 0, 0), &"hand_l": Vector3(0, 0, 0),
		&"upper_arm_r": _m(Vector3(-22, 12, 4)), &"lower_arm_r": Vector3(-70, 0, 0), &"hand_r": Vector3(-28, 0, 0),
		&"ear_l": Vector3(10, 0, 6), &"ear_r": _m(Vector3(10, 0, 6)),
	})
	return p


static func pose_spear() -> Dictionary:
	var p := LEGS_READY.duplicate()
	p.merge({
		&"spine": Vector3(8, -16, 0), &"chest": Vector3(4, -16, 0), &"head": Vector3(-6, 26, 0),
		&"upper_arm_l": Vector3(-58, -10, -20), &"lower_arm_l": Vector3(-30, 0, 0), &"hand_l": Vector3(0, 0, 0),
		&"upper_arm_r": _m(Vector3(-8, 10, 10)), &"lower_arm_r": Vector3(-82, 0, 0), &"hand_r": Vector3(-6, 0, 0),
		&"ear_l": Vector3(12, 0, 6), &"ear_r": _m(Vector3(12, 0, 6)),
	})
	return p


static func pose_bow() -> Dictionary:
	return {
		&"upper_leg_l": Vector3(-8, 0, 6), &"lower_leg_l": Vector3(12, 0, 0), &"foot_l": Vector3(-4, 0, 0),
		&"upper_leg_r": Vector3(4, 0, -6), &"lower_leg_r": Vector3(8, 0, 0), &"foot_r": Vector3(-10, 0, 0),
		&"_hips": Vector3(0, -0.012, 0),
		&"spine": Vector3(3, 0, 0), &"chest": Vector3(2, 0, 0), &"head": Vector3(0, 0, 0),
		&"upper_arm_l": Vector3(-26, 6, 4), &"lower_arm_l": Vector3(-30, 0, 0), &"hand_l": Vector3(0, 0, 0),
		&"upper_arm_r": _m(Vector3(-4, 0, 8)), &"lower_arm_r": Vector3(-14, 0, 0),
	}


## Full bow draw: body side-on, bow arm straight to the target, string hand at the chin.
static func pose_bow_full() -> Dictionary:
	return {
		&"upper_leg_l": Vector3(-6, -30, 10), &"lower_leg_l": Vector3(10, 0, 0), &"foot_l": Vector3(-4, 30, 0),
		&"upper_leg_r": Vector3(6, -30, -10), &"lower_leg_r": Vector3(8, 0, 0), &"foot_r": Vector3(-8, 30, 0),
		&"_hips": Vector3(0, -0.015, 0),
		&"spine": Vector3(0, -30, 0), &"chest": Vector3(-2, -40, 0), &"head": Vector3(0, 62, 4),
		&"upper_arm_l": Vector3(-86, 64, 0), &"lower_arm_l": Vector3(-4, 0, 0), &"hand_l": Vector3(0, 0, 0),
		&"upper_arm_r": _m(Vector3(-86, -58, 0)), &"lower_arm_r": Vector3(-150, 0, 0), &"hand_r": Vector3(0, 0, 0),
		&"ear_l": Vector3(-6, 0, 10), &"ear_r": _m(Vector3(-6, 0, 10)),
	}


static func pose_block() -> Dictionary:
	var p := LEGS_READY.duplicate()
	p.merge({
		&"_hips": Vector3(0, -0.06, 0),
		&"spine": Vector3(10, -4, 0), &"chest": Vector3(6, -6, 0), &"head": Vector3(4, 8, 0),
		&"upper_arm_l": Vector3(-70, 4, -34), &"lower_arm_l": Vector3(-74, 0, 0), &"hand_l": Vector3(0, 0, 0),
		&"upper_arm_r": _m(Vector3(-40, -18, 10)), &"lower_arm_r": Vector3(-90, 0, 0), &"hand_r": Vector3(-30, 0, 0),
		&"ear_l": Vector3(28, 0, 14), &"ear_r": _m(Vector3(28, 0, 14)),
	})
	return p


# --- clip factory --------------------------------------------------------------------------

## Builds a clip from keyed poses: keys = [[p, pose], ...]; bones missing in a pose keep the
## neutral value. Each bone gets a smooth curve through its values.
static func _from_poses(r: CLRig, length: float, loop: bool, keys: Array, events: Array = [], extra_rot: Dictionary = {}) -> Animation:
	var bones := {}
	for k in keys:
		for bn in (k[1] as Dictionary):
			bones[bn] = true
	var rot := {}
	var pos := {}
	for bn: StringName in bones:
		var track := []
		for k in keys:
			var pose: Dictionary = k[1]
			var neutral := Vector3.ZERO
			if bn == &"upper_arm_l":
				neutral = Vector3(0, 0, 7)
			elif bn == &"upper_arm_r":
				neutral = _m(Vector3(0, 0, 7))
			elif bn == &"ear_l":
				neutral = Vector3(0, 0, 4)
			elif bn == &"ear_r":
				neutral = _m(Vector3(0, 0, 4))
			track.append([k[0], pose.get(bn, neutral)])
		if bn == &"_hips":
			pos[&"hips"] = _k(track)
		else:
			rot[bn] = _k(track)
	rot.merge(extra_rot, true)
	return _make(r, length, loop, rot, pos, events)


static func _blend(a: Dictionary, b: Dictionary, t: float) -> Dictionary:
	var out := {}
	for k in a:
		out[k] = (a[k] as Vector3).lerp(b.get(k, a[k]), t)
	for k in b:
		if not out.has(k):
			out[k] = b[k]
	return out


static func _with(base: Dictionary, changes: Dictionary) -> Dictionary:
	var out := base.duplicate()
	out.merge(changes, true)
	return out


static func _clip(n: StringName, r: CLRig) -> Animation:
	match n:
		&"stance_unarmed":
			return _stance(r, pose_unarmed())
		&"stance_1h":
			return _stance(r, pose_1h())
		&"stance_2h":
			return _stance(r, pose_2h())
		&"stance_spear":
			return _stance(r, pose_spear())
		&"stance_bow":
			return _stance(r, pose_bow(), 0.006)
		&"punch_1":
			var s := pose_unarmed()
			var hit := _with(s, {&"upper_arm_l": Vector3(-86, 4, -4), &"lower_arm_l": Vector3(-6, 0, 0), &"chest": Vector3(8, -24, 0), &"spine": Vector3(8, -14, 0), &"hand_l": Vector3(0, 0, 0)})
			return _from_poses(r, 0.45, false, [[0, s], [0.12, _with(s, {&"upper_arm_l": Vector3(-46, 10, -8), &"lower_arm_l": Vector3(-112, 0, 0)})], [0.3, hit], [0.45, hit], [1.0, s]],
				[[0.12, &"attack_start"], [0.3, &"hit"], [0.7, &"attack_end"]])
		&"punch_2":
			var s := pose_unarmed()
			var hit := _with(s, {&"upper_arm_r": _m(Vector3(-88, -22, -2)), &"lower_arm_r": Vector3(-8, 0, 0), &"chest": Vector3(10, 26, 0), &"spine": Vector3(8, 14, 0),
				&"upper_leg_r": Vector3(8, 0, -7), &"foot_r": Vector3(-34, 0, 0), &"_hips": Vector3(0, -0.05, 0.03)})
			return _from_poses(r, 0.55, false, [[0, s], [0.18, _with(s, {&"chest": Vector3(4, -22, 0), &"upper_arm_r": _m(Vector3(-30, -10, -14))})], [0.36, hit], [0.5, hit], [1.0, s]],
				[[0.18, &"attack_start"], [0.36, &"hit"], [0.72, &"attack_end"]])
		&"slash_1h":
			var s := pose_1h()
			var wind := _with(s, {&"upper_arm_r": _m(Vector3(-78, -64, 10)), &"lower_arm_r": Vector3(-70, 0, 0), &"hand_r": Vector3(-30, 0, 0), &"chest": Vector3(4, -34, 0), &"spine": Vector3(4, -18, 0), &"head": Vector3(-4, 30, 0)})
			var hit := _with(s, {&"upper_arm_r": _m(Vector3(-82, 30, 6)), &"lower_arm_r": Vector3(-14, 0, 0), &"hand_r": Vector3(-6, 0, 0), &"chest": Vector3(10, 22, 0), &"spine": Vector3(8, 12, 0), &"head": Vector3(-2, -14, 0)})
			var follow := _with(s, {&"upper_arm_r": _m(Vector3(-62, 70, 20)), &"lower_arm_r": Vector3(-30, 0, 0), &"chest": Vector3(10, 34, 0), &"spine": Vector3(8, 18, 0), &"head": Vector3(-2, -20, 0)})
			return _from_poses(r, 0.75, false, [[0, s], [0.3, wind], [0.46, hit], [0.6, follow], [1.0, s]],
				[[0.32, &"attack_start"], [0.46, &"hit"], [0.68, &"attack_end"]], _ears(0.46))
		&"chop_1h":
			var s := pose_1h()
			var up := _with(s, {&"upper_arm_r": _m(Vector3(-168, -6, 4)), &"lower_arm_r": Vector3(-52, 0, 0), &"hand_r": Vector3(-26, 0, 0), &"chest": Vector3(-10, -12, 0), &"spine": Vector3(-6, -6, 0), &"head": Vector3(-8, 12, 0)})
			var hit := _with(s, {&"upper_arm_r": _m(Vector3(-58, 2, 4)), &"lower_arm_r": Vector3(-10, 0, 0), &"hand_r": Vector3(14, 0, 0), &"chest": Vector3(20, -2, 0), &"spine": Vector3(12, 0, 0), &"head": Vector3(-14, 6, 0), &"_hips": Vector3(0, -0.07, 0)})
			return _from_poses(r, 0.8, false, [[0, s], [0.36, up], [0.5, hit], [0.64, hit], [1.0, s]],
				[[0.38, &"attack_start"], [0.5, &"hit"], [0.74, &"attack_end"]], _ears(0.5))
		&"stab":
			var s := pose_1h()
			var back := _with(s, {&"upper_arm_r": _m(Vector3(-14, 10, 22)), &"lower_arm_r": Vector3(-112, 0, 0), &"hand_r": Vector3(-60, 0, 0), &"chest": Vector3(4, -18, 0)})
			var hit := _with(s, {&"upper_arm_r": _m(Vector3(-84, -6, 4)), &"lower_arm_r": Vector3(-6, 0, 0), &"hand_r": Vector3(-70, 0, 0), &"chest": Vector3(14, 16, 0), &"spine": Vector3(10, 8, 0),
				&"upper_leg_l": Vector3(-40, 0, 7), &"lower_leg_l": Vector3(44, 0, 0), &"_hips": Vector3(0, -0.07, 0.06)})
			return _from_poses(r, 0.5, false, [[0, s], [0.2, back], [0.38, hit], [0.52, hit], [1.0, s]],
				[[0.22, &"attack_start"], [0.38, &"hit"], [0.7, &"attack_end"]])
		&"swing_2h":
			var s := pose_2h()
			var wind := _with(s, {&"upper_arm_l": Vector3(-64, -70, -30), &"lower_arm_l": Vector3(-40, 0, 0), &"upper_arm_r": _m(Vector3(-60, 64, 10)), &"lower_arm_r": Vector3(-52, 0, 0),
				&"chest": Vector3(2, -44, 0), &"spine": Vector3(4, -24, 0), &"head": Vector3(-4, 40, 0)})
			var hit := _with(s, {&"upper_arm_l": Vector3(-76, 26, -26), &"lower_arm_l": Vector3(-14, 0, 0), &"upper_arm_r": _m(Vector3(-80, -26, 22)), &"lower_arm_r": Vector3(-16, 0, 0),
				&"chest": Vector3(10, 24, 0), &"spine": Vector3(8, 14, 0), &"head": Vector3(-2, -10, 0), &"_hips": Vector3(0, -0.07, 0.03)})
			var follow := _with(s, {&"upper_arm_l": Vector3(-60, 70, -16), &"lower_arm_l": Vector3(-30, 0, 0), &"upper_arm_r": _m(Vector3(-62, -66, 30)), &"lower_arm_r": Vector3(-34, 0, 0),
				&"chest": Vector3(10, 44, 0), &"spine": Vector3(8, 22, 0), &"head": Vector3(-2, -22, 0)})
			return _from_poses(r, 1.1, false, [[0, s], [0.36, wind], [0.52, hit], [0.66, follow], [1.0, s]],
				[[0.38, &"attack_start"], [0.52, &"hit"], [0.78, &"attack_end"]], _ears(0.52))
		&"smash_2h":
			var s := pose_2h()
			var up := _with(s, {&"upper_arm_l": Vector3(-170, -6, -24), &"lower_arm_l": Vector3(-36, 0, 0), &"upper_arm_r": _m(Vector3(-166, 6, 24)), &"lower_arm_r": Vector3(-40, 0, 0),
				&"chest": Vector3(-14, -6, 0), &"spine": Vector3(-8, -2, 0), &"head": Vector3(-10, 8, 0), &"_hips": Vector3(0, -0.02, 0)})
			var hit := _with(s, {&"upper_arm_l": Vector3(-46, 0, -22), &"lower_arm_l": Vector3(-6, 0, 0), &"upper_arm_r": _m(Vector3(-48, 0, 22)), &"lower_arm_r": Vector3(-8, 0, 0), &"hand_r": Vector3(18, 0, 0),
				&"chest": Vector3(28, 0, 0), &"spine": Vector3(16, 0, 0), &"head": Vector3(-20, 0, 0), &"_hips": Vector3(0, -0.11, 0.02),
				&"upper_leg_l": Vector3(-44, 0, 8), &"lower_leg_l": Vector3(62, 0, 0), &"upper_leg_r": Vector3(-14, 0, -8), &"lower_leg_r": Vector3(56, 0, 0)})
			return _from_poses(r, 1.2, false, [[0, s], [0.4, up], [0.56, hit], [0.72, hit], [1.0, s]],
				[[0.42, &"attack_start"], [0.56, &"hit"], [0.8, &"attack_end"]], _ears(0.56))
		&"thrust_spear":
			var s := pose_spear()
			var back := _with(s, {&"upper_arm_r": _m(Vector3(18, 16, 14)), &"lower_arm_r": Vector3(-96, 0, 0), &"upper_arm_l": Vector3(-38, -14, -20), &"lower_arm_l": Vector3(-50, 0, 0), &"chest": Vector3(0, -26, 0), &"_hips": Vector3(0, -0.04, -0.03)})
			var hit := _with(s, {&"upper_arm_r": _m(Vector3(-46, 4, 6)), &"lower_arm_r": Vector3(-40, 0, 0), &"upper_arm_l": Vector3(-82, -6, -12), &"lower_arm_l": Vector3(-6, 0, 0), &"chest": Vector3(16, -6, 0), &"spine": Vector3(12, -6, 0),
				&"upper_leg_l": Vector3(-44, 0, 7), &"lower_leg_l": Vector3(46, 0, 0), &"upper_leg_r": Vector3(10, 0, -7), &"foot_r": Vector3(-36, 0, 0), &"_hips": Vector3(0, -0.08, 0.1)})
			return _from_poses(r, 0.7, false, [[0, s], [0.28, back], [0.44, hit], [0.58, hit], [1.0, s]],
				[[0.3, &"attack_start"], [0.44, &"hit"], [0.74, &"attack_end"]])
		&"bow_draw":
			var s := pose_bow()
			var full := pose_bow_full()
			var raise := _blend(s, full, 0.55)
			raise[&"lower_arm_r"] = Vector3(-70, 0, 0)
			return _from_poses(r, 0.85, false, [[0, s], [0.35, raise], [0.8, full], [1.0, full]], [[0.2, &"nock"], [0.95, &"drawn"]])
		&"bow_hold":
			var full := pose_bow_full()
			var t2 := full.duplicate()
			t2[&"upper_arm_l"] = full[&"upper_arm_l"] + Vector3(1.5, 0, 0)
			t2[&"lower_arm_r"] = full[&"lower_arm_r"] + Vector3(-2, 0, 0)
			return _from_poses(r, 1.0, true, [[0, full], [0.5, t2], [1.0, full]])
		&"bow_release":
			var full := pose_bow_full()
			var rel := full.duplicate()
			rel[&"upper_arm_r"] = _m(Vector3(-80, -86, 10))
			rel[&"lower_arm_r"] = Vector3(-96, 0, 0)
			rel[&"hand_r"] = Vector3(20, 0, 0)
			rel[&"upper_arm_l"] = full[&"upper_arm_l"] + Vector3(-6, 0, 0)
			return _from_poses(r, 0.6, false, [[0, full], [0.1, rel], [0.45, rel], [1.0, pose_bow()]],
				[[0.02, &"attack_start"], [0.05, &"release"], [0.06, &"hit"], [0.7, &"attack_end"]])
		&"block":
			return _from_poses(r, 0.22, false, [[0, pose_1h()], [1.0, pose_block()]], [[0.8, &"block_up"]])
		&"block_hold":
			var b := pose_block()
			var b2 := b.duplicate()
			b2[&"_hips"] = b[&"_hips"] + Vector3(0, -0.006, 0)
			return _from_poses(r, 1.2, true, [[0, b], [0.5, b2], [1.0, b]])
		&"block_hit":
			var b := pose_block()
			var pushed := _with(b, {&"chest": Vector3(-10, -10, 0), &"spine": Vector3(-6, -4, 0), &"head": Vector3(-8, 12, 0), &"upper_arm_l": Vector3(-60, 10, -30), &"lower_arm_l": Vector3(-96, 0, 0),
				&"_hips": Vector3(0, -0.07, -0.05), &"ear_l": Vector3(-30, 0, 20), &"ear_r": _m(Vector3(-30, 0, 20))})
			return _from_poses(r, 0.4, false, [[0, b], [0.2, pushed], [1.0, b]], [[0.05, &"hit"], [0.9, &"recover"]])
		&"dodge_back":
			var s := pose_1h()
			var crouch := _with(s, {&"_hips": Vector3(0, -0.12, 0), &"upper_leg_l": Vector3(-56, 0, 8), &"lower_leg_l": Vector3(88, 0, 0), &"foot_l": Vector3(-30, 0, 0),
				&"upper_leg_r": Vector3(-46, 0, -8), &"lower_leg_r": Vector3(84, 0, 0), &"foot_r": Vector3(-36, 0, 0), &"chest": Vector3(20, 0, 0), &"spine": Vector3(14, 0, 0)})
			var air := _with(s, {&"_hips": Vector3(0, 0.06, 0), &"upper_leg_l": Vector3(-30, 0, 8), &"lower_leg_l": Vector3(60, 0, 0), &"upper_leg_r": Vector3(-10, 0, -8), &"lower_leg_r": Vector3(70, 0, 0),
				&"chest": Vector3(-12, 0, 0), &"spine": Vector3(-8, 0, 0), &"head": Vector3(12, 0, 0), &"upper_arm_l": Vector3(-30, 0, 40), &"upper_arm_r": _m(Vector3(-30, 0, 40)),
				&"ear_l": Vector3(40, 0, 10), &"ear_r": _m(Vector3(40, 0, 10))})
			return _from_poses(r, 0.6, false, [[0, s], [0.15, crouch], [0.45, air], [0.7, crouch], [1.0, s]], [[0.1, &"dodge_start"], [0.75, &"dodge_end"]])
		&"dodge_left", &"dodge_right":
			var sx := 1.0 if n == &"dodge_left" else -1.0
			var s := pose_1h()
			var lean := _with(s, {&"_hips": Vector3(0.0, -0.08, 0), &"spine": Vector3(8, 0, 18 * sx), &"chest": Vector3(6, 0, 14 * sx), &"head": Vector3(0, 0, -16 * sx),
				&"upper_leg_l": Vector3(-30, 0, 26 if sx > 0 else -4), &"lower_leg_l": Vector3(50, 0, 0), &"upper_leg_r": Vector3(-30, 0, -26 if sx < 0 else 4), &"lower_leg_r": Vector3(50, 0, 0),
				&"upper_arm_l": Vector3(-30, 0, 30), &"upper_arm_r": _m(Vector3(-30, 0, 30)), &"ear_l": Vector3(10, 0, 10 + 30 * sx), &"ear_r": _m(Vector3(10, 0, 10 - 30 * sx))})
			return _from_poses(r, 0.55, false, [[0, s], [0.3, lean], [0.55, lean], [1.0, s]], [[0.08, &"dodge_start"], [0.7, &"dodge_end"]])
		&"hit_light":
			var s := pose_1h()
			var hit := _with(s, {&"chest": Vector3(-16, 8, 0), &"spine": Vector3(-8, 4, 0), &"head": Vector3(-20, -6, 6), &"upper_arm_l": Vector3(-20, 0, 34), &"upper_arm_r": _m(Vector3(-10, 0, 30)),
				&"_hips": Vector3(0, -0.03, -0.03), &"ear_l": Vector3(-40, 0, 26), &"ear_r": _m(Vector3(-40, 0, 26))})
			return _from_poses(r, 0.45, false, [[0, s], [0.14, hit], [1.0, s]], [[0.02, &"hit"], [0.85, &"recover"]])
		&"hit_heavy":
			var s := pose_1h()
			var hit := _with(s, {&"chest": Vector3(-26, 14, 0), &"spine": Vector3(-16, 8, 0), &"head": Vector3(-26, -10, 10), &"upper_arm_l": Vector3(-50, 0, 70), &"lower_arm_l": Vector3(-20, 0, 0),
				&"upper_arm_r": _m(Vector3(-40, 0, 64)), &"lower_arm_r": Vector3(-24, 0, 0), &"_hips": Vector3(0, -0.1, -0.08),
				&"upper_leg_l": Vector3(-46, 0, 10), &"lower_leg_l": Vector3(70, 0, 0), &"upper_leg_r": Vector3(16, 0, -10), &"lower_leg_r": Vector3(40, 0, 0), &"foot_r": Vector3(-30, 0, 0),
				&"ear_l": Vector3(-60, 0, 40), &"ear_r": _m(Vector3(-60, 0, 40))})
			var sag := _with(hit, {&"chest": Vector3(12, 4, 0), &"head": Vector3(10, 0, 0), &"_hips": Vector3(0, -0.12, -0.05)})
			return _from_poses(r, 0.9, false, [[0, s], [0.16, hit], [0.45, sag], [1.0, s]], [[0.02, &"hit"], [0.9, &"recover"]])
		&"draw_belt", &"sheathe_belt":
			var s := pose_1h()
			var calm := {&"upper_arm_r": _m(Vector3(0, 0, 7)), &"lower_arm_r": Vector3(-10, 0, 0)}
			var reach := _with(s, {&"upper_arm_r": _m(Vector3(-16, 30, -44)), &"lower_arm_r": Vector3(-78, 0, 0), &"hand_r": Vector3(20, 0, 0), &"chest": Vector3(8, 14, 0), &"head": Vector3(6, -6, 0)})
			var start := _with(s, calm)
			if n == &"draw_belt":
				return _from_poses(r, 0.6, false, [[0, start], [0.38, reach], [0.5, reach], [1.0, s]], [[0.44, &"grab"]])
			return _from_poses(r, 0.6, false, [[0, s], [0.45, reach], [0.6, reach], [1.0, start]], [[0.55, &"stow"]])
		&"draw_back", &"sheathe_back":
			var s := pose_1h()
			var calm := {&"upper_arm_r": _m(Vector3(0, 0, 7)), &"lower_arm_r": Vector3(-10, 0, 0)}
			var reach := _with(s, {&"upper_arm_r": _m(Vector3(-150, -30, 20)), &"lower_arm_r": Vector3(-120, 0, 0), &"hand_r": Vector3(30, 0, 0), &"chest": Vector3(-4, -14, 0), &"head": Vector3(-4, 10, 0)})
			var start := _with(s, calm)
			if n == &"draw_back":
				return _from_poses(r, 0.7, false, [[0, start], [0.4, reach], [0.52, reach], [1.0, s]], [[0.46, &"grab"]])
			return _from_poses(r, 0.7, false, [[0, s], [0.45, reach], [0.6, reach], [1.0, start]], [[0.55, &"stow"]])
	push_error("WLCombatAnims: no clip %s" % n)
	return Animation.new()


## Stance loop: the pose with breathing, a small bounce and ear sway.
static func _stance(r: CLRig, pose: Dictionary, bounce := 0.01) -> Animation:
	var a := pose.duplicate()
	var b := pose.duplicate()
	var hips: Vector3 = pose.get(&"_hips", Vector3.ZERO)
	b[&"_hips"] = hips + Vector3(0, -bounce, 0)
	b[&"chest"] = (pose.get(&"chest", Vector3.ZERO) as Vector3) + Vector3(2, 0, 0)
	for bn in [&"upper_arm_l", &"upper_arm_r"]:
		if pose.has(bn):
			b[bn] = (pose[bn] as Vector3) + Vector3(-2, 0, 0)
	return _from_poses(r, 1.4, true, [[0, a], [0.5, b], [1.0, a]])


## Ears whip with an impact at p = hit.
static func _ears(hit: float) -> Dictionary:
	return {
		&"ear_l": func(p: float) -> Vector3: return Vector3(_c(p, [[0, 10], [hit - 0.08, -12], [hit + 0.04, 28], [hit + 0.2, 4], [1, 10]]), 0, 6),
		&"ear_r": func(p: float) -> Vector3: return _m(Vector3(_c(p, [[0, 10], [hit - 0.06, -10], [hit + 0.06, 26], [hit + 0.22, 4], [1, 10]]), 0, 6)),
	}
