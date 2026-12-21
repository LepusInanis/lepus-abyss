extends SceneTree
const View = preload("res://studio/studio_view.gd")
func _initialize() -> void:
	call_deferred("check_models")

func check_models() -> void:
	check_view()
	for id in View.IDS:
		for lod in 3:
			var model := View.instance(id, lod)
			root.add_child(model)
			var skeleton := model.find_children("*", "Skeleton3D", true, false)[0] as Skeleton3D
			var player := model.find_children("*", "AnimationPlayer", true, false)[0] as AnimationPlayer
			if id not in ["deer", "sentinel"]:
				var spear := View.create_weapon(&"spear")
				var socket := View.mount_spear(model, spear)
				assert(socket)
				for clip in [&"thrust_spear", &"run", &"walk"]:
					player.play(clip)
					for frame in 16:
						player.seek(player.current_animation_length * frame / 16.0, true)
						skeleton.force_update_all_bone_transforms()
						var left := skeleton.get_bone_global_pose(skeleton.find_bone("grip_l"))
						var right := skeleton.get_bone_global_pose(socket.bone_idx)
						var distance := (right * spear.transform).basis.y.cross(left.origin - right.origin).length()
						assert(distance < 0.001, "Spear misses left hand by %f" % distance)
			print(id, lod, " bones ", skeleton.get_bone_count(), " clips ", player.get_animation_list())
			model.free()
	print("C03 PASS")
	quit()

func check_view() -> void:
	var snapshot := {"race_id":"lepus", "body":{}, "appearance":{}, "gear":{}, "clip_id":"thrust_spear", "phase":0.5}
	var resolve := func(_race, _body, _look, _gear): return {"asset":"traveler_spear_satchel", "height":1.05}
	var posed := View.from_view(snapshot, 1, resolve)
	assert(posed != null and is_equal_approx(posed.scale.x, 1.05))
	posed.free()
	assert(View.create_weapon(&"bow") == null)
	var item := View.create_weapon(&"spear")
	var mesh := item.find_children("*", "MeshInstance3D", true, false)[0] as MeshInstance3D
	var box := mesh.get_aabb()
	assert(box.position.y < -0.6 and box.end.y > 1.5 and box.size.x < 0.16)
	item.free()
