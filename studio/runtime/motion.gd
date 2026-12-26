extends RefCounted
## Additive pose work in local bone coordinates. Keep the authored IK arcs and
## source clock for contact, gravity and recovery. Never rewrite a shared clip.
const Arm := preload("res://studio/runtime/arm_motion.gd")
const Work := preload("res://studio/runtime/work_motion.gd")
const HIT := ["mine","chop","build","dig","hoe","thrust_spear","stab","slash_1h",
	"chop_1h","smash_2h","swing_2h","punch_1","punch_2"]
# The leading hand of a long tool is on the left. A deep torso turn can
# drive its rear grip behind the belt, especially with a full travel kit.
const SWING := ["chop","mine","swing_2h","smash_2h","dig","hoe"]
const STRIKE := ["slash_1h","build","chop_1h"]
const REST := ["sit","rest","sleep"]
const LOW := ["pickup","skin","plant","interact","water","crouch"]

static func install(model: Node3D, profile: Dictionary) -> void:
	var p := model.find_child("AnimationPlayer",true,false) as AnimationPlayer
	var library := p.get_animation_library(&"").duplicate() as AnimationLibrary
	p.remove_animation_library(&"")
	p.add_animation_library(&"",library)
	var sk := model.find_children("*","Skeleton3D",true,false)[0] as Skeleton3D
	for side in ["_l","_r"]:
		profile[side] = Arm.profile(sk,side)
		profile[side].female=profile.female
		for bone in ["lower_leg","foot"]:
			profile[bone+side] = sk.get_bone_rest(sk.find_bone(bone+side)).origin
	Work.install(sk,profile)
	p.set_meta("figure",profile)
	p.set_meta("adapted",{})
	p.set_meta("originals",{})

# Local rotations preserve bone lengths, both grip sockets and gameplay timing.
# Lift the right elbow through the downswing. For a shaft, turn the forearm
# away from the butt. Ease a one-handed wrist back from extreme flexion.
static func _clearance(q: Quaternion, joint: StringName, shaft: bool, hammer: bool, t: float) -> Quaternion:
	var drive := smoothstep(.27,.46,t)*(1.0-smoothstep(.60,1.0,t))
	match joint:
		&"upper_arm_l":
			# Keep the rising weapon beside the head, clear of horns and ears.
			var lift := smoothstep(.06,.20,t)*(1.0-smoothstep(.25,.39,t))
			return Quaternion(Vector3.UP,(.61 if hammer else -.22)*lift)*q
		&"upper_arm_r":
			var arc := Vector3(-.67,.18,0) if shaft else Vector3(-.31,0,0)
			return Quaternion.from_euler(arc*drive)*q
		&"lower_arm_r":
			return Quaternion(Vector3.UP,-.44*drive)*q
		_:
			return q.slerp(Quaternion.IDENTITY,.30*drive)

static func activate(p: AnimationPlayer, clip: String) -> String:
	if not p.has_meta("figure") or "__" in clip:
		return clip
	var profile: Dictionary = p.get_meta("figure")
	var mode := "open"
	if clip in ["walk","run","stance_1h"]:
		mode = profile.get("grip","shaft")
		if mode not in ["left","right"]:
			mode = "right" if clip=="stance_1h" else "shaft"
	elif clip in ["stance_2h","stance_spear"]:
		mode = "shaft"
	var key := clip+"__"+mode if mode in ["left","right"] else clip
	if profile.get("heavy",false) and clip in HIT and clip not in Work.CLIPS:
		key=clip+"__heavy"
	if not p.get_meta("adapted").has(key):
		adapt(p,clip,key,mode)
	return key

static func adapt(p: AnimationPlayer, clip: String, key: String, mode: String) -> void:
	var profile: Dictionary = p.get_meta("figure")
	var lib := p.get_animation_library(&"")
	# Always start each gait variant from the original imported skeleton.
	var originals: Dictionary = p.get_meta("originals")
	var source: Animation = originals.get(clip,p.get_animation(clip))
	if clip in ["walk","run","stance_1h"] or clip in HIT:
		originals[clip] = source
	var anim := source.duplicate() as Animation
	var pace := clip.begins_with("run") or clip.begins_with("walk")
	var run := clip.begins_with("run")
	var stance := clip=="idle" or clip.begins_with("stance")
	var combat := clip in HIT
	var shaft := clip in SWING
	var single := clip in STRIKE
	var proportion := 1.12 if profile.race=="lepus" else (.88 if profile.race=="draconid" else 1.0)
	for i in anim.get_track_count():
		if clip in Work.CLIPS:
			break
		var name := anim.track_get_path(i).get_subname(0)
		var shoulder := (shaft or single) and name==&"upper_arm_r"
		var lift := clip in ["smash_2h","swing_2h"] and name==&"upper_arm_l"
		var adjust := lift or shoulder or (shaft and name==&"lower_arm_r") or (single and name==&"hand_r")
		var wave := clip=="wave" and name in [&"upper_arm_r",&"lower_arm_r",&"hand_r"]
		if not adjust and not wave and name not in [&"spine",&"chest",&"head"]:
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
			if adjust:
				q = _clearance(q,name,shaft,clip=="smash_2h",t)
			elif stance:
				offset = Vector3(-.019+.017*breath,.034*sin(TAU*t-.52),.027 if profile.female else -.014)
				if clip=="idle":
					offset.y += .05
				if clip=="idle" and profile.female:
					offset.x-=.024
					offset.z+=.021*cos(TAU*t-.50)
			elif pace:
				offset = Vector3(.135 if run else .042,breath*(.19 if run else .12),(.05 if run else .032)*cos(TAU*t))
				# Counterbalance the stance leg through the trunk, preserving
				# the planted sole, two-hand sockets and the distance clock.
				if profile.female:
					offset.x-=.023
					offset.z+=(.012 if run else .026)*cos(TAU*t-.17)
				else:
					offset.y+=.037*breath
			elif combat:
				var counter := sin(PI*minf(t/.39,1.0))**2
				var follow := smoothstep(.28,.51,t)*(1-smoothstep(.54,.98,t))
				var side := -1.0 if clip=="punch_2" else 1.0
				offset = Vector3(.13*follow-.12*counter,.13*(counter-follow)*side,.076*(counter-follow)*side)
				if key.ends_with("__heavy"):
					# Wind back, then follow through. The envelope vanishes at
					# the original contact key and at both blend boundaries.
					var load:=sin(PI*minf(1.,t/.5))**2
					var carry:=sin(PI*maxf(0.,2.*t-1.))**2
					offset+=Vector3(-.158*load+.102*carry,.27*side*(load-carry),.09*side*load)
				if shaft or single:
					var turn := q.get_euler()
					turn.y *= .64
					q = Quaternion.from_euler(turn)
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
	retarget_legs(anim,source,profile,pace,run,clip)
	if clip in Work.CLIPS:
		Work.bake(anim,profile,clip)
		profile.impacts[clip].step = .0
	else:
		Arm.retarget(clip,anim,profile,mode)
	if key==clip:
		lib.remove_animation(clip)
	lib.add_animation(key,anim)
	p.get_meta("adapted")[key] = true

const GAITS := ["walk","walk_free","run","run_free"]

# Actual length per complete stride, in unscaled model units. The controller
# uses the same distance to time the clip against horizontal displacement.
static func stride(profile: Dictionary, run: bool) -> float:
	return -(profile.lower_leg_l.y+profile.foot_l.y)*(2.62 if run else 1.58)

# Ankle offset, advance and toe pitch. The support foot travels backwards
# at constant speed. The other rolls off the toe then swings through.
static func step_arc(phase: float, length: float, run: bool) -> Vector3:
	var contact := .345 if run else .515
	var t := fposmod(phase+contact*.5,1.0)
	var z := (.5*contact-t)*length
	if t<=contact:
		return Vector3(0,0,z)
	var u := (t-contact)/(1.0-contact)
	z += length*u*u*(3.0-2.0*u)
	var rise := pow(sin(PI*u),1.55)
	var pitch := rise*sin(TAU*u)*(.88 if run else .36)
	var y := rise*length*(.126 if run else .068)*(1.41-.88*u)
	return Vector3(pitch,y,z)

static func solve_stride(a: Vector3,b: Vector3,target: Vector3,bob: float) -> Array:
	var down := -a.y-b.y+bob-target.y
	var d2 := down*down+target.z*target.z
	var flex := acos(clampf((d2-a.length_squared()-b.length_squared())/(2*a.length()*b.length()),-.99,.9999))
	var upper := atan2(target.z,down)+atan2(b.length()*sin(flex),a.length()+b.length()*cos(flex))
	var thigh := atan2(a.z,-a.y)-upper
	var shin := atan2(b.z,-b.y)-upper+flex-thigh
	return [Quaternion(Vector3.RIGHT,thigh),Quaternion(Vector3.RIGHT,shin),Quaternion(Vector3.RIGHT,target.x-thigh-shin)]

# Some imported IK arcs use a backwards pole. Reflect the knee about the
# hip-ankle axis in the hip's frame. Preserve foot position & orientation,
# pelvis motion, segment lengths and lateral displacement.
static func pole(a: Vector3,b: Vector3,q: Array) -> Array:
	var knee: Vector3 = q[0]*a
	var lower: Quaternion = q[0]*q[1]
	var ankle := knee+lower*b
	var normal := Vector3.BACK.slide(ankle.normalized()).normalized()
	var projection := knee.dot(normal)
	if projection>=0:
		return q
	var forward := knee-2.0*normal*projection
	var thigh: Quaternion = Quaternion(knee.normalized(),forward.normalized())*q[0]
	var shin := Quaternion((ankle-knee).normalized(),(ankle-forward).normalized())*lower
	return [thigh,thigh.inverse()*shin,shin.inverse()*lower*q[2]]

# Bake once, on demand, on a private clip. No IK update loop in the world.
static func retarget_legs(anim: Animation,source: Animation,profile: Dictionary,pace: bool,run: bool,clip: String,extra := 0.0) -> void:
	var tracks := {}
	for i in anim.get_track_count():
		var name := anim.track_get_path(i).get_subname(0)
		if name=="root" and anim.track_get_type(i)==Animation.TYPE_POSITION_3D:
			tracks.root = i
		elif name in ["upper_leg_l","lower_leg_l","foot_l","upper_leg_r","lower_leg_r","foot_r"]:
			tracks[name] = i
	if tracks.size()!=7:
		return
	var plant := clip in ["chop","mine","build","slash_1h","chop_1h","stab"]
	var bent := pace or plant
	if not bent:
		for bone in ["lower_leg_l","lower_leg_r"]:
			for k in anim.track_get_key_count(tracks[bone]):
				var q: Quaternion = anim.track_get_key_value(tracks[bone],k)
				if q.x<-.065:
					bent = true
					break
	if not bent:
		return
	for key in tracks:
		if key=="root" and not pace and not plant:
			continue
		var i: int = tracks[key]
		for j in range(anim.track_get_key_count(i)-1,-1,-1):
			anim.track_remove_key(i,j)
	var length := stride(profile,run)
	var samples := 72 if pace else 32
	for k in samples+1:
		var phase := float(k)/samples
		var at := anim.length*phase
		var offsets := []
		var bob := 0.0
		if pace or plant:
			var a: Vector3 = profile.lower_leg_l
			var b: Vector3 = profile.foot_l
			offsets = [step_arc(phase,length,run),step_arc(phase+.5,length,run)]
			if pace:
				# The swept forefoot is longer than the joint-to-joint
				# foot vector, especially on a hare and a clawed foot.
				var toe:=.291 if profile.race=="human" else .384
				var heel:=.119
				var hips:=(-a.y-b.y)/.8811
				for leg in 2:
					var offset:Vector3=offsets[leg]
					var pitch:=sin(offset.x)
					var sole:=maxf(toe*pitch,-heel*pitch)*hips
					offset.y=maxf(offset.y,sole)
					offsets[leg]=offset
			var reach := a.length()+b.length()-.003
			bob = (.086 if run else .042)*(a.y+b.y)
			bob += (.025 if run else .024)*cos(TAU*2.0*phase)
			var forward := 0.0
			if plant:
				# Load the front foot before the downswing and recover it only
				# after the weight has shifted back. Rear foot stays planted.
				var reach_step := -(.14 if clip=="build" else .245 if clip in ["chop","mine"] else .30)*(a.y+b.y)
				var work := Work.feet(phase,reach_step,extra)
				forward = work[0]
				bob = work[1]
				offsets = work[2]
			for foot: Vector3 in offsets:
				bob = minf(bob,sqrt(maxf(0.0,reach*reach-foot.z*foot.z))+a.y+b.y+foot.y)
			anim.position_track_insert_key(tracks.root,at,Vector3(0,bob if pace else bob-.001,forward))
		for index in 2:
			var side := "_l" if index==0 else "_r"
			var a: Vector3 = profile["lower_leg"+side]
			var b: Vector3 = profile["foot"+side]
			var ids := [tracks["upper_leg"+side],tracks["lower_leg"+side],tracks["foot"+side]]
			var q := []
			if pace or plant:
				q = solve_stride(a,b,offsets[index],bob)
			else:
				for i: int in ids:
					q.append(source.rotation_track_interpolate(i,at))
				q = pole(a,b,q)
			for j in 3:
				anim.rotation_track_insert_key(ids[j],at,q[j].normalized())

# The blade's working edge determines the approach. Bake again only when
# the next target changes. No frame callback, no unbounded clip variants.
static func aim(player: AnimationPlayer, clip: String, contact: Vector2) -> void:
	if clip not in Work.CLIPS or not player.has_meta("figure"):
		return
	var profile: Dictionary = player.get_meta("figure")
	if not profile.impacts.has(clip):
		return
	var anim := player.get_animation(clip)
	var info: Dictionary = profile.impacts[clip]
	var previous: float = info.step
	var height := contact.y if contact.is_finite() else (.91 if clip=="chop" else .50)
	if absf(info.height-height)>.025:
		Work.bake(anim,profile,clip,height)
		info = profile.impacts[clip]
	var step: float = -(.14 if clip=="build" else .245)*(profile.lower_leg_l.y+profile.foot_l.y)
	var extra := .0
	if contact.is_finite():
		extra = clampf(contact.x-info.point.z-step,-.82,.82)
	if absf(previous-extra)>.005:
		retarget_legs(anim,anim,profile,false,false,clip,extra)
		previous = extra
	info.step = previous
