extends SceneTree


## Geometric clearance, independent of preview movement. Probe real PhysicsServer colliders.
func _initialize():
	run.call_deferred()


func run():
	var container := Node3D.new()
	root.add_child(container)
	var api = preload("res://architecture.gd").new()
	var ticket := api.request_visual("arch.tavern.far", 0.)
	assert(not ticket.is_empty())
	var streamed: Node3D
	for frame in 300:
		streamed = api.poll_visual(ticket)
		if streamed != null:
			break
		await process_frame
	assert(streamed != null and not streamed.is_inside_tree())
	streamed.free()
	var count := 0
	for id in api.catalog.homes:
		var home = api.catalog.homes[id]
		var holder = Node3D.new()
		container.add_child(holder)
		holder.scale = Vector3.ONE * 1.12
		for i in home.floors.size():
			api.make_collision(holder, id, i)
		await physics_frame
		await physics_frame
		for profile in [Vector2(.285, 1.92), Vector2(.34, 2.19), Vector2(.425, 2.58)]:
			var capsule = CapsuleShape3D.new()
			capsule.radius = profile.x
			capsule.height = profile.y
			var request = PhysicsShapeQueryParameters3D.new()
			request.shape = capsule
			request.transform = Transform3D(
				Basis.IDENTITY, holder.to_global(Vector3(home.width * .5, 1, 0))
			)
			assert(not holder.get_world_3d().direct_space_state.intersect_shape(request).is_empty())
			var points: Array[Vector3] = []
			for j in 11:
				points.append(Vector3(0, home.base, home.depth / 2. + .68 - j * .132))
			if home.has("stairs"):
				var st = home.stairs
				for k in 21:
					points.append(Vector3(st.x * k / 20., home.base, st.front + .64))
				for k in 33:
					var t := k / 32.
					# At a slope the capsule's bottom must clear the ramp along the contact normal.
					var extra: float = (
						profile.x * (sqrt(1. + pow(st.rise / (st.front - st.back), 2.)) - 1.) / 1.12
					)
					points.append(
						Vector3(st.x, home.base + t * st.rise + extra, lerp(st.front, st.back, t))
					)
				for k in 13:
					points.append(Vector3(st.x - 1.36 * k / 12., home.base + st.rise, st.back - .64))
			for pt in points:
				request.transform = Transform3D(
					Basis.IDENTITY, holder.to_global(pt) + Vector3.UP * (profile.y * .5 + .019)
				)
				var hits = holder.get_world_3d().direct_space_state.intersect_shape(request)
				assert(hits.is_empty(), "%s %s %s" % [id, profile, pt])
				count += 1
		holder.free()
	print("C02 capsule positions clear: ", count)
	quit()
