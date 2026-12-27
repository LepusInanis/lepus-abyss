extends SceneTree
## Full-cycle and transition sweep of all C03 models on the actual Skeleton3D.
const Rig := preload("res://modules/art/studio_rig.gd")
const Studio := Rig.Studio

var worst := {}
var samples := 0
var moving := 0
var blending := false
var blends := 0
var model := ""
var motion := ""

func _initialize() -> void:
	run.call_deferred()

func record(metric: String, value: float, tick: int) -> void:
	if blending:
		metric = "blend_" + metric
	if not worst.has(metric) or worst[metric][0]<value:
		worst[metric] = [value, model, motion, tick]

func scan(sk: Skeleton3D, chain: Array, tick: int, previous: Array, pace: bool) -> void:
	var a := sk.get_bone_global_pose(chain[0]).origin
	var e := sk.get_bone_global_pose(chain[1]).origin
	var w := sk.get_bone_global_pose(chain[2]).origin
	var h := sk.get_bone_global_pose(chain[3]).origin
	assert(h.is_finite() and w.is_finite() and e.is_finite())
	var bend := rad_to_deg((e-a).angle_to(w-e))
	var wrist := rad_to_deg((w-e).angle_to(h-w))
	var elbow := sk.get_bone_pose_rotation(chain[1])
	var shoulder := sk.get_bone_pose_rotation(chain[0])
	var hand := sk.get_bone_pose_rotation(chain[2])
	record("elbow",bend,tick)
	record("wrist",wrist,tick)
	record("roll",rad_to_deg(hand.angle_to(Quaternion.IDENTITY)),tick)
	if previous:
		record("step_shoulder",rad_to_deg(shoulder.angle_to(previous[0])),tick)
		record("step_hand",rad_to_deg(hand.angle_to(previous[1])),tick)
		record("step_elbow",rad_to_deg(elbow.angle_to(previous[2])),tick)
	if pace:
		var hip := sk.get_bone_global_pose(chain[4]).origin
		var knee := sk.get_bone_global_pose(chain[5]).origin
		for p: Vector3 in [w,h,h+.87*(h-w)]:
			var contact := Geometry3D.get_closest_point_to_segment(p,hip,knee)
			record("minus_thigh_clearance",-p.distance_to(contact),tick)
		moving += 1
	previous.assign([shoulder,hand,elbow])
	if blending:
		blends += 1
	else:
		samples += 1

func chains(sk: Skeleton3D) -> Array:
	var result := []
	for side: String in ["_l","_r"]:
		var arr := []
		for prefix: String in ["upper_arm","lower_arm","hand","grip","upper_leg","lower_leg"]:
			arr.append(sk.find_bone(prefix+side))
		result.append(arr)
	return result

func exercise(r: Rig) -> void:
	var sk := Studio.skeleton(r.model)
	var arms := chains(sk)
	var clips := r.player.get_animation_list()
	assert(clips.size()==57)
	for key in clips:
		motion = key
		assert(Studio.play(r.model,key))
		var previous := [[],[]]
		for tick in 65:
			r.player.seek(r.player.current_animation_length*tick/64.0,true)
			sk.force_update_all_bone_transforms()
			for j in 2:
				scan(sk,arms[j],tick,previous[j],key in ["run_free","walk_free"])
	# Preserve the previous sample across real item and locomotion changes.
	# Measure intermediate pose rotations before the first contact as well.
	blending = true
	var previous := [[],[]]
	r.select("fists","idle")
	r.player.advance(.2)
	for pair in [["fists","walk"],["fists","run"],["sword","run"],["sword","walk"],
		["shield","walk"],["shield","run"],["axe","run"],["axe","walk"],["axe","idle"],
		["axe","chop"],["sword","idle"],["sword","slash_1h"],["fists","walk"],["fists","idle"]]:
		motion = pair[0]+" "+pair[1]
		assert(r.select(pair[0],pair[1]),motion)
		assert(r.item==pair[0])
		for tick in 60:
			r.player.advance(1.0/60)
			sk.force_update_all_bone_transforms()
			for j in 2:
				scan(sk,arms[j],tick,previous[j],false)
			if r.item=="axe":
				var a:=sk.get_bone_global_pose(arms[0][3]).origin
				var b:=sk.get_bone_global_pose(arms[1][3]).origin
				var prop:=r.mount.get_child(0) as Node3D
				var axis: Vector3 = sk.get_bone_global_pose(arms[1][3]).basis*prop.basis.y
				assert(axis.cross(a-b).length()<.001,motion)
	blending = false
	print(model," · ",samples," poses")

func run() -> void:
	var holder := Node3D.new()
	root.add_child(holder)
	for race in VDRaces.IDS:
		for sex in ["m","f"]:
			model = str(race)+sex
			var r:=Rig.new()
			r.configure(VDRaces.default_appearance(race),{"sex":sex},{},"world")
			assert(r.build(holder,1,"fists","idle"))
			r.player.callback_mode_process = AnimationMixer.ANIMATION_CALLBACK_MODE_PROCESS_MANUAL
			exercise(r)
			r.model.free()
	holder.free()
	assert(samples==44460 and blends==10080)
	for prefix: String in ["","blend_"]:
		assert(worst[prefix+"elbow"][0]<146.0)
		assert(worst[prefix+"wrist"][0]<41.0)
		assert(worst[prefix+"roll"][0]<50.0)
		for joint: String in ["shoulder","elbow","hand"]:
			var metric: Array = worst[prefix+"step_"+joint]
			assert(metric[0]<20.0,str(metric))
	assert(worst.minus_thigh_clearance[0]<-.10)
	print("arms17 ",samples," poses ",moving," gait samples ",blends," blend samples ",worst)
	quit()
