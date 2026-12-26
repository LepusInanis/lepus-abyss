extends RefCounted
## Solve C03's asymmetric two-hand bind in chest space. The elbow rotates
## around one anatomical axis, even during blends. Bake locally when a clip
## first plays. No per-frame IK nodes, modifiers or skeleton connections.
const CARRY := ["walk","run"]
const FREE := ["idle","walk_free","run_free"]
const GRIP := ["stance_spear","thrust_spear","swing_2h","smash_2h","mine","dig","hoe",
	"chop","fish","fish_cast","fish_wait","fish_reel"]

# A rigid rotation that maps an axis and a roll reference between frames.
static func frame(axis: Vector3, pole: Vector3) -> Basis:
	var end := axis.normalized()
	var roll := pole.slide(end).normalized()
	return Basis(end,roll,end.cross(roll))

static func profile(sk: Skeleton3D, suffix: String) -> Dictionary:
	var a := sk.get_bone_rest(sk.find_bone("lower_arm"+suffix)).origin
	var b := sk.get_bone_rest(sk.find_bone("hand"+suffix)).origin
	var c := sk.get_bone_rest(sk.find_bone("grip"+suffix)).origin
	var normal := a.cross(b).normalized()
	return {"a":a,"b":b,"c":c,"axis":normal,"bend":a.angle_to(b),"frame":frame(a,normal).transposed(),
		"palm":frame(c,Vector3.UP).transposed(),"side":1.0 if suffix=="_l" else -1.0}

# Use the same neutral pose on either side even though the source model was
# bound with the left arm reaching out and the right drawn back.
static func shoulder(limb: Dictionary, upper: Vector3, axis: Vector3) -> Quaternion:
	return (frame(upper,axis)*limb.frame).get_rotation_quaternion().normalized()

static func pendulum(limb: Dictionary, phase: float, moving: bool, run: bool, held: bool) -> Array:
	var side: float = limb.side
	# Forward is +Z. Right hand passes the hip as the left foot lands.
	var cycle := TAU*phase
	var swing := side*sin(cycle-.20)
	var rhythm := side*cos(cycle-.34)
	var pitch := -.125
	var flex := .30
	var spread := .216 if limb.get("female",false) else .259
	var turn := -.07
	if moving:
		spread += (.155 if run else .064)-.064*rhythm
		pitch += swing*(.63 if run else .345)-(.058 if run else .045)
		flex += (1.22 if run else .185) + (.16 if run else .095)*swing
		turn -= (.14 if run else .064)*(swing+.4)
	else:
		pitch += .018*swing
		flex += .016*rhythm
	if limb.get("female",false) and not held:
		turn+=.044
		flex+=.039
		pitch-=.033
	if held:
		# Keep one-handed weapons ahead of the hip. The other arm remains free.
		pitch = -.15+(.14 if run else .085)*swing
		flex = 1.31+(.13 if run else .07)*rhythm
		spread = .34
		turn = -.24
	var upper := Vector3(spread*side,-cos(pitch),sin(pitch)).normalized()
	var pole := Vector3(-1, -.35*side,turn*side).slide(upper).normalized()
	var qa := shoulder(limb,upper,pole)
	var qb := Quaternion(limb.axis,flex-limb.bend)
	var fore: Vector3 = (qa*qb*limb.b).normalized()
	var tilt := (.048*rhythm if moving else -.052)
	var f := fore.rotated(pole,tilt)
	var radial := pole.cross(f).rotated(f,side*.21)
	var goal: Quaternion = (frame(f,radial)*limb.palm).get_rotation_quaternion()
	if held:
		# Orient the weapon's handle along the forward diagonal, keeping
		# the base of the palm near the extension of the forearm.
		var grip_axis := Vector3.UP if side>0 else Vector3(.13,.87,.48)
		var handle := Vector3(-side*.13,1.0,.4+.10*swing)
		var angle: float = limb.c.angle_to(grip_axis)
		var blade := handle.normalized()
		f = (blade*cos(angle)+fore.slide(blade).normalized()*sin(angle)).normalized()
		goal = (frame(f,blade)*frame(limb.c,grip_axis).transposed()).get_rotation_quaternion()
	return [qa,qb,(qa*qb).inverse()*goal]

# Reconstruct the two joints from the source wrist target. A forearm always
# folds in front of the elbow, and the elbow moves down and away from the ribs.
static func reach(limb: Dictionary, q: Array, coordinated: bool) -> Array:
	var a: Vector3 = limb.a
	var b: Vector3 = limb.b
	var c: Vector3 = limb.c
	var e: Vector3 = q[0]*a
	var wrist: Vector3 = e+q[0]*q[1]*b
	var hand: Quaternion = q[0]*q[1]*q[2]
	var direction := wrist.normalized()
	var target := wrist.length_squared()
	# Avoid straight-arm pole flips and deep biceps/forearm inversion.
	var flex := acos(clampf((target-a.length_squared()-b.length_squared())/(2*a.length()*b.length()),-.7986,.993))
	var side: float = limb.side
	var outward := Vector3(side*.64,-direction.z,direction.y)
	var pole := outward.slide(direction).normalized()
	var original := e.slide(direction)
	# Preserve the grip and gesture of the original animation where the
	# elbow is already on the correct side of the plane.
	var weight := smoothstep(.002,.065,original.dot(pole))
	pole = (pole*(.21-.16*weight)+original*weight).normalized()
	var tilt := atan2(b.length()*sin(flex),a.length()+b.length()*cos(flex))
	var upper := direction*cos(tilt)+pole*sin(tilt)
	var qa := shoulder(limb,upper,pole.cross(direction))
	var qb := Quaternion(limb.axis,flex-limb.bend)
	var lower := qa*qb
	var axis := (lower*b).normalized()
	var grip := (hand*c).normalized()
	var deviation := axis.angle_to(grip)
	var limit := .68 if coordinated else .54
	if deviation>limit:
		var back := Quaternion(grip,axis)
		hand = Quaternion.IDENTITY.slerp(back,1.0-limit/deviation)*hand
	return [qa,qb,lower.inverse()*hand]


# An over-the-shoulder reach and a bow draw fold the wrist target almost
# through the shoulder. Keep the elbow out rather than flipping the IK pole
# as the target crosses behind the chest.
static func draw(limb: Dictionary, clip: String, phase: float) -> Array:
	var archery := clip.begins_with("bow_")
	var t := phase if clip!="sheathe_back" else 1.0-phase
	var weight := smoothstep(.05,.53,t)*(1.0-smoothstep(.52,.99,t))
	var upper := Vector3(-.66,.72,.20).normalized()
	var fore := Vector3(.47,-.5,-.7).normalized()
	if archery:
		weight = 1.0
		if clip=="bow_draw":
			weight = smoothstep(.04,.97,t)
		elif clip=="bow_release":
			weight = 1.0-smoothstep(.13,.66,t)
		# Pull towards the cheek with the drawing elbow high, outboard
		# and behind the string hand. The shoulder follows the torso turn.
		upper = Vector3(-.84,.06,-.53).normalized()
		fore = Vector3(.80,.30,.52).normalized()
	var hinge := upper.cross(fore).normalized()
	var qa := shoulder(limb,upper,hinge)
	var flex := minf(upper.angle_to(fore),2.40)
	var qb := Quaternion(limb.axis,flex-limb.bend)
	var start := [Quaternion.IDENTITY,Quaternion.IDENTITY]
	if archery:
		var reach_out := Vector3(-.16,-.60,.78).normalized()
		var fore_out := Vector3(.68,.28,.67).normalized()
		start[0] = shoulder(limb,reach_out,reach_out.cross(fore_out).normalized())
		start[1] = Quaternion(limb.axis,reach_out.angle_to(fore_out)-limb.bend)
	return [start[0].slerp(qa,weight),start[1].slerp(qb,weight),Quaternion.IDENTITY]

# Share pronation along the forearm, with a residual twist at the wrist.
# The counterrotation preserves the position and orientation of the mount.
static func roll(pose: Array, limb: Dictionary) -> void:
	var q: Quaternion = pose[2]
	var axis: Vector3 = limb.c.normalized()
	var twist := wrapf(2.0*atan2(Vector3(q.x,q.y,q.z).dot(axis),q.w),-PI,PI)
	var angle := clampf(twist,-1.55,1.55)
	var swing := Quaternion(axis,(q*axis).normalized())
	var lower := Quaternion(limb.b.normalized(),angle*.55)
	pose[1] = pose[1]*lower
	pose[2] = lower.inverse()*swing*Quaternion(axis,angle)

# A few authored actions hit full extension for just one source sample.
# Ease that change over neighboring keys without moving the impact key,
# the first sample, or either end of a loop.
static func smooth_keys(poses: Array) -> void:
	var middle := poses.size()/2
	for repeat in 2:
		for channel in 3:
			var previous: Quaternion = poses[0][channel]
			for i in range(1,poses.size()-1):
				var q: Quaternion = poses[i][channel]
				if i!=middle:
					var mid := previous.slerp(poses[i+1][channel],.5)
					poses[i][channel] = q.slerp(mid,.5)
				previous = q

static func retarget(clip: String, anim: Animation, figure: Dictionary, mode: String) -> void:
	var channels := {}
	for i in anim.get_track_count():
		if anim.track_get_type(i)==Animation.TYPE_ROTATION_3D:
			channels[anim.track_get_path(i).get_subname(0)] = i
	for suffix: String in ["_l","_r"]:
		var limb: Dictionary = figure[suffix]
		var armed := mode==("left" if limb.side>0 else "right")
		var carry := clip in CARRY or clip in ["stance_1h","stance_2h","stance_spear"]
		var natural := clip in FREE or (carry and mode!="shaft")
		if suffix=="_l" and clip in ["wave","water","plant","build","slash_1h","chop_1h"]:
			natural = true
			armed = false
		var tracks := [channels["upper_arm"+suffix],channels["lower_arm"+suffix],channels["hand"+suffix]]
		var samples := 24 if carry or natural else 32
		var poses := []
		for k in samples+1:
			var phase := float(k)/samples
			if suffix=="_r" and clip in ["draw_back","sheathe_back","bow_draw","bow_hold","bow_release"]:
				poses.append(draw(limb,clip,phase))
			elif natural:
				poses.append(pendulum(limb,phase,clip.begins_with("walk") or clip.begins_with("run"),clip.begins_with("run"),armed))
			else:
				var q := []
				for track: int in tracks:
					var source := anim.rotation_track_interpolate(track,anim.length*phase)
					if carry:
						# Keep a steady shared shaft between both hands. A slight
						# lift follows the gait instead of a looping attack pose.
						source = Quaternion.IDENTITY
						if track==tracks[0]:
							var bob := .058 if clip=="run" else (.032 if clip=="walk" else .016)
							source = Quaternion(Vector3.RIGHT,bob*sin(TAU*phase*2.0))
					q.append(source)
				poses.append(reach(limb,q,clip in GRIP or carry))
			roll(poses.back(),limb)
		if not carry and not natural:
			smooth_keys(poses)
		for j in 3:
			var idx: int = tracks[j]
			for k in range(anim.track_get_key_count(idx)-1,-1,-1):
				anim.track_remove_key(idx,k)
			for k in samples+1:
				anim.rotation_track_insert_key(idx,anim.length*float(k)/samples,poses[k][j].normalized())
