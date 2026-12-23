extends RefCounted
## Two-link IK in chest space. The prop drives the two targets, including the
## front hand sliding down the handle. Solve on the actor's private clip.
const Arm := preload("res://studio/runtime/arm_motion.gd")
const CLIPS := ["chop","mine","build"]
const GRIP_OFFSET := .075
const FACE := {"chop":Vector3(.228,.77+GRIP_OFFSET,0),"mine":Vector3(.314,.718+GRIP_OFFSET,0),"build":Vector3(.13,.311,0)}
const N := 40

static func install(sk: Skeleton3D, profile: Dictionary) -> void:
	var rest := {}
	for name in ["spine","chest","upper_arm_l","upper_arm_r","grip_l","grip_r"]:
		rest[name] = sk.get_bone_global_rest(sk.find_bone(name)).origin
	profile.work = rest
	profile.impacts = {}

# Blade normal follows the downswing, with a diagonal cut for the axe.
static func frame(shaft: Vector3, axe: bool) -> Basis:
	var plane := Vector3(1,.54,0) if axe else Vector3.RIGHT
	var edge := plane.cross(shaft)
	if edge.length_squared()<.0001:
		edge = Vector3.BACK.slide(shaft)
	edge = edge.normalized()
	return Basis(edge,shaft,edge.cross(shaft))

static func hammer(t: float, pitch := -.055) -> Vector3:
	var rest := Vector3(.13,.87,.48)
	var axis := rest.lerp(Vector3(-.19,.92,-.045),smoothstep(.0,.27,t))
	axis = axis.normalized().slerp(Vector3(.29,pitch,1).normalized(),smoothstep(.26,.50,t))
	axis.y += .12*sin(PI*smoothstep(.52,.71,t))
	return axis.normalized().slerp(rest.normalized(),smoothstep(.57,.98,t))

static func elbow(limb: Dictionary, target: Vector3, d: float, extension: float) -> Array:
	var a: float = limb.a.length()
	var angle := acos(clampf((target.length_squared()-a*a-d*d)/(2.0*a*d),-.775,.987))
	var direction := target.normalized()
	var out := Vector3(limb.side*.82,-direction.z,direction.y)
	# Lead with a wide right elbow. Keep it lifted as the shaft descends so
	# the handle clears the bracer and the wrist stays near neutral.
	if limb.side<0.0:
		out = out.lerp(Vector3(-1,.18,.08),extension)
	var pole := out.slide(direction).normalized()
	var pitch := atan2(d*sin(angle),a+d*cos(angle))
	var upper := direction*cos(pitch)+pole*sin(pitch)
	return [Arm.shoulder(limb,upper,pole.cross(direction)),Quaternion(limb.axis,angle-limb.bend)]

static func solve(limb: Dictionary, target: Vector3, handle: Vector3, extension: float) -> Array:
	var b: Vector3 = limb.b
	var c: Vector3 = limb.c
	var q := elbow(limb,target,b.length()+c.length(),extension)
	var wrist := Quaternion.IDENTITY
	# Refine the wrist target rather than swivelling the hand in place.
	# Bring the palm across the handle while limiting radial deviation.
	if not handle.is_zero_approx():
		for i in 3:
			var fore: Quaternion = q[0]*q[1]
			var palm: Vector3 = fore*c
			var lateral := palm.slide(handle)
			if lateral.length_squared()<.000001:
				break
			var angle := palm.angle_to(lateral)
			var correction := Quaternion(c.normalized(),fore.inverse()*lateral.normalized())
			wrist = Quaternion.IDENTITY.slerp(correction,minf(.96,.60/maxf(.001,angle)))
			if i<2:
				q = elbow(limb,target-fore*(wrist*c),b.length(),extension)
	return [q[0],q[1],wrist]

static func rotations(anim: Animation) -> Dictionary:
	var ids := {}
	for i in anim.get_track_count():
		var bone := anim.track_get_path(i).get_subname(0)
		if anim.track_get_type(i)==Animation.TYPE_ROTATION_3D and bone not in ["ear_l","ear_r"] and not ("leg" in bone or "foot" in bone):
			ids[bone] = i
			for j in range(anim.track_get_key_count(i)-1,-1,-1):
				anim.track_remove_key(i,j)
		elif anim.track_get_type(i)==Animation.TYPE_POSITION_3D and bone==&"root":
			ids.origin = i
	return ids

# Generate a single bounded arc per clip, independent of camera or frame rate.
# The lead foot and transfer of weight are baked by Motion.retarget_legs.
static func bake(anim: Animation, profile: Dictionary, clip: String, height := INF) -> void:
	var ids := rotations(anim)
	var rest: Dictionary = profile.work
	var f: float = rest.upper_arm_r.y/1.295
	var single := clip=="build"
	var axe := clip=="chop"
	var head: Vector3 = FACE[clip]
	var root := anim.position_track_interpolate(ids.origin,anim.length*.5)
	var goal := (.91 if axe else .50) if is_inf(height) else height
	var low := .91 if axe else .93
	var angle := .0
	# Y at impact = pelvis + lower hand + shaft rise - face projection.
	var x := .085 if axe else .185
	var axis := Vector3.BACK
	for j in 4:
		var vertical := goal-root.y-low*f-frame(axis,axe).x.y*head.x
		angle = clampf(vertical/head.y,-.46,.59)
		axis = Vector3(x,angle,sqrt(1.0-angle*angle-x*x))
	var edge := frame(axis,axe)*head
	var hit := Vector3(-edge.x,low*f,.285*f)
	if single:
		var h := clampf(goal+.212,.747*f,.973*f)
		var slope := clampf((goal-root.y-h+head.x)/head.y,-.58,.3)
		profile.hammer_pitch = slope/sqrt(1-slope*slope)
		hit = Vector3(-hammer(.5,profile.hammer_pitch).x*head.y,h,.365*f)
	var start: Vector3 = Vector3(-.337,.96,.296)*f if single else rest.grip_r
	var guide: Vector3 = Vector3(.347,.81,.135)*f if single else rest.grip_l
	var raised := Vector3(-.385,1.39,.365) if single else Vector3(-.218,1.21,.324)
	var lift := Vector3(-.16,.94,.235) if axe else Vector3(-.105,.975,.12)
	var high := Vector3(.31,.97,.297) if single else raised+lift*.261
	for k in N+1:
		var t := float(k)/N
		var at := anim.length*t
		var up := smoothstep(.0,.279,t)
		var strike := smoothstep(.272,.50,t)
		var back := smoothstep(.535,.98,t)
		var wind := up*(1.0-strike)
		var drive := strike*(1.0-back)
		var spring := sin(PI*smoothstep(.5,.705,t))
		var bend := (-.11*wind+(.30 if axe else .70 if single else .425)*drive)-.03*spring
		var turn := .235*wind-.17*drive
		var roll := .084*wind-.055*drive
		var q := Quaternion.from_euler(Vector3(bend*.57,turn*.61,roll*.55))
		var c := Quaternion.from_euler(Vector3(bend*.43,turn*.39,roll*.45))
		var basis := q*c
		var chest: Vector3 = rest.spine + q*(rest.chest-rest.spine)
		for bone in ["root","hips"]:
			anim.rotation_track_insert_key(ids[bone],at,Quaternion.IDENTITY)
		anim.rotation_track_insert_key(ids.spine,at,q)
		anim.rotation_track_insert_key(ids.chest,at,c)
		anim.rotation_track_insert_key(ids.head,at,Quaternion.from_euler(Vector3(-.41*bend,-turn,-.75*roll)))
		var rear := start.lerp(raised*f,up).lerp(hit,strike).lerp(start,back)
		rear.z += .086*f*sin(PI*strike)
		rear.y += .031*f*spring
		var front := guide.lerp(high*f,up)
		if single:
			front = front.lerp(Vector3(.35,.88,.20)*f,strike).lerp(guide,back)
		else:
			var span := .161*f
			var hand_axis := lift.lerp(axis,strike).normalized()
			hand_axis.y += .115*spring
			var advance := .261*f+(span-.261*f)*strike
			front = rear + (guide-start).lerp(hand_axis*advance,up).lerp(guide-start,back)
		var grips := []
		for suffix in ["_r","_l"]:
			var limb: Dictionary = profile[suffix]
			var offset: Vector3 = rest["upper_arm"+suffix]-rest.chest
			var p := rear if suffix=="_r" else front
			var local: Vector3 = basis.inverse()*(p-chest)-offset
			var hand_axis := (front-rear).normalized()
			if single:
				hand_axis = hammer(t,profile.hammer_pitch) if suffix=="_r" else Vector3.ZERO
			var qs := solve(limb,local,basis.inverse()*hand_axis,.25+.40*wind+.66*drive)
			var j := 0
			for name in ["upper_arm","lower_arm","hand"]:
				anim.rotation_track_insert_key(ids[name+suffix],at,qs[j])
				j += 1
			if k==N/2:
				var reach: Vector3 = qs[0]*(limb.a+qs[1]*(limb.b+qs[2]*limb.c))
				grips.append(chest+basis*(offset+reach))
		if k==N/2:
			var shaft: Vector3 = hammer(.5,profile.hammer_pitch) if single else (grips[1]-grips[0]).normalized()
			var impact: Vector3 = grips[0]+frame(shaft,axe)*head
			profile.impacts[clip] = {"point":impact,"height":goal}

# Two staggered footfalls to close a short gap or step back from a trunk.
# No movement of the collision root. Both soles are planted through impact.
static func feet(t: float, step: float, extra: float) -> Array:
	var lead := smoothstep(.08,.37,t)-smoothstep(.72,.98,t)
	var drive := smoothstep(.18,.46,t)-smoothstep(.56,.85,t)
	var rear := 0.0
	var center := step*drive
	if absf(extra)>.001:
		var first := smoothstep(.0,.29,t)-smoothstep(.69,.99,t)
		var second := smoothstep(.165,.44,t)-smoothstep(.546,.835,t)
		lead = first if extra>0 else second
		rear = second if extra>0 else first
		center += extra*(first+second)*.5
	var advance := (step+extra)*lead
	var lift := .23*lead*(1.0-lead)*smoothstep(.0,.14,absf(step+extra))
	var heel := .22*rear*(1.0-rear)*smoothstep(.0,.14,absf(extra))
	return [center,-.032*drive,[Vector3(0,lift,advance-center),Vector3(0,heel,extra*rear-center)]]
