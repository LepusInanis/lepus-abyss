extends RefCounted
## Additive pose work in local bone coordinates. Keep the authored IK arcs and
## source clock for contact, gravity and recovery. Never rewrite a shared clip.
const HIT := ["mine","chop","build","dig","hoe","thrust_spear","stab","slash_1h",
	"chop_1h","smash_2h","swing_2h","punch_1","punch_2"]
const REST := ["sit","rest","sleep"]
const LOW := ["pickup","skin","plant","interact","water","crouch"]

static func install(model: Node3D, profile: Dictionary) -> void:
	var p := model.find_child("AnimationPlayer",true,false) as AnimationPlayer
	var library := p.get_animation_library(&"").duplicate() as AnimationLibrary
	p.remove_animation_library(&"")
	p.add_animation_library(&"",library)
	p.set_meta("figure",profile)
	p.set_meta("adapted",{})

static func adapt(p: AnimationPlayer, clip: String) -> void:
	if not p.has_meta("figure") or p.get_meta("adapted").has(clip):
		return
	var profile: Dictionary = p.get_meta("figure")
	var lib := p.get_animation_library(&"")
	var source := p.get_animation(clip)
	var anim := source.duplicate() as Animation
	var pace := clip.begins_with("run") or clip.begins_with("walk")
	var run := clip.begins_with("run")
	var stance := clip=="idle" or clip.begins_with("stance")
	var combat := clip in HIT
	var proportion := 1.12 if profile.race=="lepus" else (.88 if profile.race=="draconid" else 1.0)
	for i in anim.get_track_count():
		var name := anim.track_get_path(i).get_subname(0)
		if name not in [&"spine",&"chest",&"head"] and not (clip=="wave" and name in [&"upper_arm_r",&"lower_arm_r",&"hand_r"]):
			continue
		for j in range(anim.track_get_key_count(i)-1,-1,-1):
			anim.track_remove_key(i,j)
		# Resample only the affected channels. The first and last samples
		# of every cyclic pose share the same additive offset.
		for k in 25:
			var t := k/24.0
			var at := t*anim.length
			var q := source.rotation_track_interpolate(i,at)
			var pulse := sin(PI*t)**2
			var breath := sin(TAU*t)
			var offset := Vector3.ZERO
			if stance:
				offset = Vector3(-.019+.017*breath,.034*sin(TAU*t-.52),.027 if profile.female else -.014)
				if clip=="idle":
					offset.y += .05
			elif pace:
				offset = Vector3(.135 if run else .042,breath*(.19 if run else .12),(.05 if run else .032)*cos(TAU*t))
			elif combat:
				var counter := sin(PI*minf(t/.39,1.0))**2
				var follow := smoothstep(.28,.51,t)*(1-smoothstep(.54,.98,t))
				var side := -1.0 if clip=="punch_2" else 1.0
				offset = Vector3(.13*follow-.12*counter,.13*(counter-follow)*side,.076*(counter-follow)*side)
			elif clip in LOW:
				offset = Vector3(.08,.15,.14)*pulse
				if clip=="skin":
					offset.x += .081*sin(TAU*3*t)*pulse
			elif clip.begins_with("fish"):
				offset = Vector3(.058*breath,.16*pulse,-.052*breath)
			elif clip in REST:
				offset = Vector3(.06+.025*breath,.12,-.04)
			elif clip=="wave":
				var wag := sin(3*TAU*t)
				offset = Vector3(.015,.17,.095)*pulse
				if name==&"hand_r":
					offset = Vector3(.24,.14,.33*wag)*pulse
					q = Quaternion.IDENTITY
				elif name==&"lower_arm_r":
					offset = Vector3(.13,0,.23*wag)*pulse
				elif name==&"upper_arm_r":
					offset = Vector3(0,0,-.18)*pulse
			elif clip.begins_with("turn"):
				offset.y = (-.26 if clip=="turn_right" else .26)*pulse
			elif clip.begins_with("dodge"):
				offset = Vector3(.34,.18,-.14)*pulse
			elif clip.begins_with("block") or clip=="parry":
				offset = Vector3(.12,.17,-.06)*(.62+.38*pulse)
			elif clip.begins_with("hit") or clip=="death":
				offset = Vector3(-.12,.23,.13)*pulse
			else:
				offset = Vector3(.026,.061,-.03)*pulse
			if name==&"head":
				offset *= -.72
				if clip in LOW:
					offset.x += .21*pulse
				if clip=="idle":
					offset.y += .135*sin(TAU*t+.46)
				if clip in REST:
					offset.x += .20
			elif name==&"spine":
				offset *= .58
			elif name==&"chest":
				offset *= .42
			anim.rotation_track_insert_key(i,at,(q*Quaternion.from_euler(offset*proportion)).normalized())
	lib.remove_animation(clip)
	lib.add_animation(clip,anim)
	p.get_meta("adapted")[clip] = true
