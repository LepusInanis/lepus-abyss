extends RefCounted


## Test real mesh groups, camera and input state. Use the same scene on CI.
func run(app):
	assert(app.architecture.create_visual("tree", .2) == null)
	app.architecture.shared_material = app.paint
	for id in ["guild", "forge.far", "roof", "vault", "balcony", "oriel", "portal", "tower_flight"]:
		var part = app.architecture.create_visual("arch." + id, .6)
		assert(part.get_parent() == null and part.find_children("*", "Light3D", true, false).is_empty())
		part.free()
	var connection: Transform3D = app.architecture.join(Transform3D.IDENTITY, "vault", 1, "vault", 0)
	assert(connection.origin.is_equal_approx(Vector3(0, 0, -6)))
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
		assert(item.inside != null)
	assert(routes(app) == 8)
	print("All 8 doors reached from the fountain")
	var visible_before: int = app.get_tree().get_node_count()
	for q in 4:
		app.quality = q
		app.apply_quality()
		assert(app.sun.shadow_enabled == (q >= 2))
		for kit in app.blockers:
			assert(kit.inside.get_child_count() == 0)
			for obj in kit.shell:
				assert(obj.cast_shadow != GeometryInstance3D.SHADOW_CASTING_SETTING_OFF)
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
	check_storeys(app)
	check_navigation(app)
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
			if app.walk.plans[kit.id].has("stairs"):
				app.hud.cycle_angle()
				assert(kit.inside.get_child_count() == 2 and app.gallery_level == 1)
				app.hud.cycle_angle()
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


func check_storeys(app):
	var walk = app.walk
	assert(app.architecture.protected_at(Vector3(26, 0, 0)))
	assert(not app.architecture.protected_at(Vector3(32, 0, 0)))
	var saved_indoor: Vector3 = app.indoor
	app.indoor = Vector3(0, 45, 9.6)
	var visits := 0
	var climbs := 0
	for profile in [Vector2(.285, 1.92), Vector2(.34, 2.19), Vector2(.425, 2.58)]:
		walk.radius = profile.x
		walk.stature = profile.y
		for home in walk.homes:
			var pose: Transform3D = home.inv.affine_inverse()
			walk.position = pose * Vector3(0, 0, home.half.y + 1.78)
			walk.locate()
			app.azimuth = home.id.length() * 19.
			app.pitch = 37.
			app.zoom = 14.
			var exterior := Vector3(app.azimuth, app.pitch, app.zoom)
			walk.move(pose.basis * Vector3(0, 0, -2.42))
			assert(walk.room == home.id, home.id)
			for i in 5:
				app.advance_view(.1)
			assert(is_equal_approx(app.pitch, 45.))
			if visits == 0:
				for expected in [60., 80., 45.]:
					app.hud.cycle_angle()
					app.step_city(.1)
					assert(is_equal_approx(app.camera_state().pitch_deg, expected))
					app.indoor = Vector3.ZERO
					app.read_camera()
					assert(app.indoor.y == expected and app.outdoor == exterior)
			var kit = app.blockers.filter(func(k): return k.id == home.id)[0]
			assert(kit.inside.get_child_count() == 1 and kit.resident == 0)
			for node in kit.inside.find_children("*", "MeshInstance3D", true, false):
				assert(node.material_override == app.room_paint)
			for floor_id in home.plan.floors.size():
				var solid = app.architecture.make_collision(kit.root, kit.id, floor_id)
				assert(solid.get_child_count() > 5)
				solid.free()
			visits += 1
			if home.plan.has("stairs"):
				var st = home.plan.stairs
				var run: float = home.plan.depth - 1.28
				walk.move(pose.basis * Vector3(st.x, 0, 0))
				for sign_value in [-1, 1]:
					for j in 40:
						var before: float = walk.elevation
						walk.move(pose.basis * Vector3(0, 0, sign_value * run / 40))
						assert(absf(before - walk.elevation) < .22)
						assert((walk.elevation - before) * sign_value <= .0001)
						app.advance_view(.04)
					assert(walk.level == int(sign_value < 0) and not walk.climbing, home.id)
					assert(kit.resident == walk.level)
					assert(kit.inside.get_child_count() == walk.level + 1)
					if sign_value < 0:
						assert(is_equal_approx(walk.elevation, st.rise * home.scale))
						walk.move(pose.basis * Vector3(-1.4, 0, 0))
						assert((home.inv * walk.position).x < st.x - 1.3, home.id)
						walk.move(pose.basis * Vector3(1.4, 0, 0))
				walk.move(pose.basis * Vector3(-st.x, 0, 0))
				climbs += 1
			walk.move(pose.basis * Vector3(0, 0, 2.42))
			for j in 6:
				app.advance_view(.1)
			assert(walk.room == "" and walk.approach == "" and kit.inside.get_child_count() == 0, home.id)
			assert(exterior.is_equal_approx(Vector3(app.azimuth, app.pitch, app.zoom)))
	assert(visits == 24 and climbs == 12)
	print("24 entries and exits, 12 round-trip stair climbs, physical proxy and camera checks passed")
	walk.radius = .32
	walk.stature = 2.2
	app.indoor = saved_indoor
	app.hud.home()
	app.step_city(0.)


## Verify visibility after the entire frame, including a late FPS refresh.
func check_navigation(app):
	var walk = app.walk
	var hud = app.hud
	var failures := 0
	var cases := 0
	for home in walk.homes:
		if not home.plan.has("stairs"):
			continue
		var pose: Transform3D = home.inv.affine_inverse()
		var st: Dictionary = home.plan.stairs
		walk.position = pose * Vector3(0, 0, home.half.y + 1.78)
		walk.locate()
		app.step_city(.1)
		walk.move(pose.basis * Vector3(0, 0, -2.42))
		walk.move(pose.basis * Vector3(st.x, 0, 0))
		app.advance_view(.1)
		assert(walk.level == 0 and hud.exit_label.visible and hud.stair_badge.visible)
		var run_length: float = home.plan.depth - 1.28
		walk.move(pose.basis * Vector3(0, 0, -run_length))
		for step in 6:
			app.advance_view(.1)
		assert(walk.room == home.id and walk.level == 1 and not walk.climbing)
		walk.move(pose.basis * Vector3(-1.4, 0, 0))
		var flashes := 0
		app.reset_timer()
		for frame in 120:
			app.azimuth = frame * 3.
			app.pitch = [45., 60., 80.][frame / 40]
			# Force the real one-second path, without relying on a fast or slow machine.
			if frame % 30 == 29:
				app.logbook.window -= 1001
			app._process(.033)
			if frame % 30 == 29:
				assert(app.logbook.samples.is_empty())
			assert(walk.level == 1 and walk.room == home.id)
			assert(hud.stair_badge.is_visible_in_tree() and hud.stair_badge.text.begins_with("↓"))
			assert(hud.root.get_rect().encloses(hud.stair_badge.get_rect()))
			if hud.exit_label.visible or hud.chevron.visible or hud.stripe.visible:
				flashes += 1
		print(home.id, " floor 2: ", flashes, " door marker flashes / 120 frames")
		failures += flashes
		cases += 1
		walk.move(pose.basis * Vector3(1.4, 0, 0))
		walk.move(pose.basis * Vector3(0, 0, run_length))
		app.advance_view(.1)
		assert(walk.level == 0 and hud.exit_label.visible and hud.stripe.visible and hud.chevron.visible)
		assert(hud.stair_badge.text.begins_with("↑"))
		hud.leave()
		assert(not hud.exit_label.visible and not hud.stair_badge.visible)
	assert(cases == 4)
	assert(failures == 0)
	hud.home()
	app.step_city(0.)
