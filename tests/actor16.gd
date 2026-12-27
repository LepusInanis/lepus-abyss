extends SceneTree
## Measure load-bearing phases, knee side, gait blends and LOD retention on the
## field rig. World movement is horizontal here. Terrain is covered in the film.
const Traveler := preload("res://modules/art/traveler.gd")
const Studio := Traveler.Rig.Studio
const Motion := Studio.Motion
var max_slip := 0.0
var lowest_pole := 1.0
var samples := 0

func _initialize() -> void:
	run.call_deferred()

func anatomy(t: Traveler) -> void:
	var r := t.rig
	var sk := Studio.skeleton(r.model)
	for clip: String in ["walk_free","walk","run_free","run","pickup","crouch","plant","skin",
		"rest","sit","dig","hoe","mine","chop","dodge_back","dodge_left","dodge_right","hit_heavy"]:
		var pace := clip in Motion.GAITS
		var running := clip.begins_with("run")
		var travel := Motion.stride(r.player.get_meta("figure"),running)
		for j in 41:
			var phase := j/40.0
			assert(Studio.play(r.model,clip,phase))
			for leg in 2:
				var side := "_l" if leg==0 else "_r"
				var hip := sk.get_bone_global_pose(sk.find_bone("upper_leg"+side)).origin
				var knee := sk.get_bone_global_pose(sk.find_bone("lower_leg"+side)).origin
				var bone := sk.find_bone("foot"+side)
				var ankle := sk.get_bone_global_pose(bone).origin
				var pole := (knee-hip).dot(Vector3.BACK.slide((ankle-hip).normalized()))
				assert(pole>-.004,"%s %s %s %s"%[r.look.race,clip,j,pole])
				lowest_pole = minf(lowest_pole,pole)
				samples += 1
				if not pace:
					continue
				var contact := .345 if running else .515
				var cycle := fposmod(phase+leg*.5+contact*.5,1)
				if cycle>contact:
					continue
				# At contact the ankle must cancel travel, world height fixed.
				var rest := sk.get_bone_global_rest(bone).origin
				var slip := absf(ankle.z-rest.z+(cycle-contact*.5)*travel)
				max_slip = maxf(max_slip,slip)
				assert(slip<.001 and absf(ankle.y-rest.y)<.003,"%s %s %d %s"%[r.look.race,clip,j,ankle])
	assert(r.select("fists","walk"))
	r.player.seek(r.player.current_animation_length*.68,true)
	assert(r.select("axe","run"))
	assert(is_equal_approx(r.player.current_animation_position/r.player.current_animation_length,.68))
	for px in [140,65,120,220]:
		r.resize(px,3)
		assert(is_equal_approx(r.player.current_animation_position/r.player.current_animation_length,.68))
		assert(r.clip=="run" and r.item=="axe" and is_instance_valid(r.mount))
	t.act(&"chop",0,Vector2.RIGHT,1.0)
	t.move(Vector3.ZERO,Vector2.RIGHT,.05,false)
	t.move(Vector3.RIGHT*.05,Vector2.RIGHT,.05,true)
	assert(t.rig.clip=="chop")
	t.rig.player.advance(.62)
	t.move(Vector3.RIGHT*.1,Vector2.RIGHT,.05,true)
	t.hold("axe",0)
	assert(t.rig.clip=="walk" and t.rig.item=="axe")
	t.cast(Vector2(2,1),0)
	t.move(Vector3.RIGHT*.15,Vector2.RIGHT,.05,true)
	assert(t.fishing and t.rig.clip=="fish_cast")

func run() -> void:
	for race in VDRaces.IDS:
		for sex in ["m","f"]:
			var t := Traveler.new()
			var holder := t.field(VDRaces.default_appearance(race),{},{"sex":sex},1,"fists")
			root.add_child(holder)
			anatomy(t)
			holder.free()
			await process_frame
	print("A03/A04 legs ",samples," minimum pole ",lowest_pole," m, peak planted slip ",max_slip," m")
	quit()
