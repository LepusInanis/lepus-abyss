extends SceneTree
## Sweep production skeletons continuously. Check the held tool and the actual
## digit skin transform, not just arm joint angles at animation keyframes.
const Traveler := preload("res://modules/art/traveler.gd")
const Studio := Traveler.Rig.Studio
const Work := Studio.Motion.Work
const JOBS := [
	["chop",.86,.88],["chop",1.73,1.02],["mine",1.05,.48],["mine",1.57,.69],
	["build",.89,.54],["build",1.16,.71],["dig"],["hoe"],["skin"],
	["fish_cast"],["fish_wait"],["fish_reel"]
]
var metrics := {}
var samples := 0
var check := ""
var contacts := 0

func _initialize() -> void:
	run.call_deferred()

func record(key: String, x: float, i: int) -> void:
	assert(is_finite(x))
	if not metrics.has(key) or metrics[key][0]<x:
		metrics[key] = [x,check,i]

func sweep(t: Traveler, job: Array) -> void:
	var clip: String = job[0]
	var point := Vector2(job[1],job[2]) if job.size()==3 else Vector2.INF
	var r := t.rig
	var sk := Studio.skeleton(r.model)
	var phase_count := 64
	var duration := .82 if clip!="build" else .74
	var item: String = Traveler.Rig.TASK_ITEMS[clip]
	t.hold(item,0)
	r.player.advance(.3)
	t.act(clip,0,Vector2(.6,.8),duration,point)
	assert(r.item==item and r.clip==clip)
	var prop := r.mount.get_child(0) as Node3D
	var right := sk.find_bone("grip_r")
	var left := sk.find_bone("grip_l")
	var prev := {}
	var axis := (sk.get_bone_global_rest(left).origin-sk.get_bone_global_rest(right).origin).normalized()
	var two := item in Studio.SHAFT
	if not two:
		axis = Vector3(.13,.87,.48).normalized()
	for i in range(1,phase_count+1):
		r.player.advance(duration/phase_count)
		sk.force_update_all_bone_transforms()
		var drive := sk.get_bone_global_pose(right)
		var guide := sk.get_bone_global_pose(left)
		var tool := drive*prop.transform
		assert(drive.origin.distance_to(tool.origin)<.001 and tool.is_finite())
		if two:
			record("guide",tool.basis.y.cross(guide.origin-drive.origin).length(),i)
		for node: int in [right,left]:
			if node==left and not two:
				continue
			var q := sk.get_bone_global_pose(node).basis
			if i>12 and i<phase_count:
				record("grasp",(q*axis).angle_to(tool.basis.y),i)
			if i>13 and i<phase_count and point.is_finite():
				record("palm",rad_to_deg(q.get_rotation_quaternion().angle_to(prev[node])),i)
			prev[node] = q.get_rotation_quaternion()
		if i>13 and i<phase_count and point.is_finite():
			record("tool",rad_to_deg(tool.basis.get_rotation_quaternion().angle_to(prev.tool)),i)
		prev.tool = tool.basis.get_rotation_quaternion()
		if point.is_finite() and i==phase_count/2:
			var strike: Vector3 = (tool*Work.FACE[clip])*r.model.scale.y
			var target := Vector3(0,point.y,point.x)
			record(clip+" edge",strike.distance_to(target),i)
			record("depth",absf(strike.z-target.z),i)
			contacts += 1
		samples += 1
	t.tick(duration+.01,false)

func run() -> void:
	for race in VDRaces.IDS:
		for sex in ["m","f"]:
			var t := Traveler.new()
			var hero := t.field(VDRaces.default_appearance(race),{"back":"bag.frame","arms":"armor.bracers"},{"sex":sex},1,"fists")
			root.add_child(hero)
			t.rig.player.callback_mode_process = AnimationMixer.ANIMATION_CALLBACK_MODE_PROCESS_MANUAL
			for job in JOBS:
				check = "%s %s %s"%[race,sex,job]
				sweep(t,job)
			hero.free()
			print(race,"/",sex," ",samples)
	print("work18 ",contacts," contacts ",metrics)
	assert(contacts==36)
	assert(metrics.guide[0]<.001 and metrics.grasp[0]<.002)
	assert(metrics.depth[0]<.02)
	assert(metrics.tool[0]<25 and metrics.palm[0]<25)
	for clip in Work.CLIPS:
		assert(metrics[clip+" edge"][0]<.075)
	quit()
