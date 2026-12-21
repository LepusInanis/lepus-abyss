extends RefCounted


## Test real mesh groups, camera and input state. Use the same scene on CI.
func run(app):
	var models := 0
	for name in DirAccess.get_files_at("res://models"):
		if name.ends_with(".glb"):
			models += 1
	assert(models == 54)
	assert(app.ids.size() == 28)
	assert(app.walk.homes.size() == 8)
	assert(not app.walk.blocked(app.START))
	assert(app.hud.sanctuary.visible)
	for item in app.blockers:
		assert("fountain_" not in item.mesh.name)
	assert(routes(app) == 8)
	print("All 8 doors reached from the fountain")
	var visible_before: int = app.get_tree().get_node_count()
	for q in 4:
		app.quality = q
		app.apply_quality()
		assert(app.sun.shadow_enabled == (q >= 2))
		for kit in app.kits:
			if kit.id == "cottage":
				assert(kit.get("proxy", false) == (q >= 2))
				for obj in kit.far_model.find_children("*", "MeshInstance3D"):
					assert(
						(
							(obj.cast_shadow == GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY)
							== (q >= 2)
						)
					)
		for b in [false, true]:
			app.abyss = b
			for t in [0, 1, 2, 1, 0]:
				app.hud.set_time(t)
				for i in 14:
					app._process(.1)
				assert(app.clock == float(t) and app.blend == float(b))
				assert(
					app.paint.get_shader_parameter("palette").is_equal_approx(
						app.MOON_PALETTE if b else Basis.IDENTITY
					)
				)
				assert(app.town.find_children("*", "Light3D", true, false).is_empty())
				assert(app.get_tree().get_node_count() == visible_before)
	print("40 mode/time/profile states without extra light nodes")
	for i in range(1, 28):
		app.select(i)
		var kit = app.kits[0]
		assert(kit.id == app.ids[i] and kit.near.visible)
		assert(not kit.near.find_children("*", "MeshInstance3D").is_empty())
		app.hud.lod()
		assert(kit.far_model.visible and not kit.near.visible)
		if kit.inside:
			app.hud.roof()
			for step in 6:
				app._process(.1)
			assert(kit.near.visible and kit.inside.visible and app.cut == 1)
			app.hud.roof()
			for step in 6:
				app._process(.1)
			assert(not kit.inside.visible and app.cut == 0)
			var id: String = kit.id
			app.hud.visit()
			assert(not app.walk.blocked(app.walk.position), "Blocked entry point: " + id)
			app.hud.movement = Vector2.UP
			for step in 6:
				app._process(.1)
			assert(app.walk.room == id, "Walk-in failed: " + id)
			app.hud.cancel_input()
			assert(app.hud.buttons.exit.visible and not app.hud.buttons.reset.visible)
			for turn in 4:
				app.azimuth += 90
				app.step_city(.1)
				assert(app.hud.stripe.visible and app.hud.exit_label.visible)
				assert(app.hud.root.get_rect().encloses(app.hud.exit_label.get_rect()))
				assert(app.hud.stripe.points[0].distance_to(app.hud.stripe.points[1]) > 30.)
			var goal: Vector3 = app.walk.doorway(1.78)
			goal.y = 0.
			app.hud.buttons.exit.pressed.emit()
			assert(app.walk.room == "" and app.walk.position.distance_to(goal) < .02)
			assert(not app.walk.blocked(app.walk.position))
			assert(not app.hud.buttons.exit.visible and not app.hud.exit_label.visible)
			app.hud.home()
			app.select(i)
	print("8 exit guides checked from 4 angles, 8 exit buttons returned outside")
	app.hud.browse(1)
	assert(app.page == 1)
	app.hud.change_view()
	assert(app.page == 0)
	app.quality = 3
	app.apply_quality()
	var saved: Vector3 = app.walk.position
	var press := InputEventScreenTouch.new()
	press.position = app.hud.stick.position + Vector2(149, 87)
	press.pressed = true
	press.index = 0
	app.hud.handle(press)
	app._process(.1)
	assert(app.walk.position.distance_to(saved) > .4)
	press.pressed = false
	app.hud._input(press)
	assert(app.hud.movement == Vector2.ZERO)
	for i in 3:
		app.logbook.window -= 1040
		app._process(.1)
	assert(app.quality == 0 and not app.sun.shadow_enabled)
	app.hud.show_log()
	app.hud.save_log()
	assert(FileAccess.get_file_as_string("user://saved.csv").contains("slow_frame_fallback"))
	app.hud.close_log()
	print("Architecture Preview checks passed")
	app.get_tree().quit()


func routes(app) -> int:
	var walk = app.walk
	# Four-neighbour flood on the same blocking function as the joystick.
	var frontier: Array[Vector2i] = [Vector2i(0, 15)]
	var visited := {frontier[0]: true}
	var parent := {}
	var cursor := 0
	while cursor < frontier.size():
		var pt := frontier[cursor]
		cursor += 1
		for step in [Vector2i.UP, Vector2i.DOWN, Vector2i.LEFT, Vector2i.RIGHT]:
			var next: Vector2i = pt + step
			if visited.has(next):
				continue
			var dest := Vector3(next.x, 0, next.y) * .25
			var stride := Vector3(step.x, 0, step.y) / 12.
			if walk.blocked(dest) or walk.blocked(dest - stride) or walk.blocked(dest - 2 * stride):
				continue
			visited[next] = true
			parent[next] = pt
			frontier.append(next)
	for house in walk.homes:
		var front: Transform3D = house.inv.affine_inverse()
		var goal: Vector3 = front * Vector3(0, 0, house.half.y - .67)
		var key := Vector2i(roundi(goal.x * 4), roundi(goal.z * 4))
		assert(parent.has(key), "Unreachable: " + house.id)
		var trail: Array[Vector3] = []
		while key != frontier[0]:
			trail.push_front(Vector3(key.x, 0, key.y) * .25)
			key = parent[key]
		walk.position = app.START
		for point in trail:
			walk.move(point - walk.position)
			assert(walk.position.distance_to(point) < .1, "Collision along route: " + house.id)
		assert(walk.room == house.id, "Wrong room: " + house.id)
		var kit: Dictionary = app.kits.filter(func(k): return k.id == house.id)[0]
		app.step_city(.1)
		app.fade_city(.1)
		assert(kit.fade > 0 and kit.fade < 1 and kit.inside.is_visible_in_tree())
		for i in 6:
			app.step_city(.1)
			app.fade_city(.1)
		assert(kit.fade == 1)
		for part in kit.parts:
			assert(not part.visible)
		trail.reverse()
		trail.append(app.START)
		for point in trail:
			walk.move(point - walk.position)
		assert(walk.room == "" and walk.position.distance_to(app.START) < .1)
		for i in 6:
			app.step_city(.1)
			app.fade_city(.1)
		assert(kit.fade == 0 and not kit.inside.visible)
		for part in kit.parts:
			assert(part.visible)
	return walk.homes.size()
