extends SceneTree
## Capture assembled floors in the running preview, plus user camera comparisons.
var app


func _initialize():
	run.call_deferred()


func settle():
	for i in 22:
		app.advance_view(.08)
	app.hud.refresh()
	app.step_city(0.)
	await process_frame
	await process_frame


func picture(label):
	await RenderingServer.frame_post_draw
	await RenderingServer.frame_post_draw
	assert(root.get_texture().get_image().save_jpg("res://review/c02/" + label + ".jpg", .93) == OK)


func run():
	app = load("res://preview.tscn").instantiate()
	root.add_child(app)
	app.set_process(false)
	app.indoor = Vector3(0, 45, 9.6)
	app.quality = 3
	app.apply_quality()
	app.hud.home()
	await settle()
	await picture("city")
	app.hud.toggle_style()
	app.hud.set_time(2)
	await settle()
	await settle()
	await picture("night")
	app.hud.toggle_style()
	app.hud.set_time(0)
	await settle()
	await settle()
	app.hud.root.hide()
	app.pointer.hide()
	app.walk.position = Vector3(-3.6, 0, -5.3)
	app.walk.locate()
	app.azimuth = 0.
	app.zoom = 8.
	await settle()
	app.pose(Vector3(-3.6, 1., -4.9), 7, 0, 40)
	await picture("lamp")
	for placement in app.placements:
		var id = placement[0]
		print(id)
		app.select(app.ids.find(id))
		app.hud.visit()
		var home = app.walk.homes.filter(func(h): return h.id == id)[0]
		var transform: Transform3D = home.inv.affine_inverse()
		app.walk.move(transform.basis * Vector3(0, 0, -2.42))
		assert(app.walk.room == id)
		await settle()
		if id == "guild":
			app.hud.root.show()
			app.pointer.show()
			for angle in [45, 60, 80]:
				app.pitch = angle
				await settle()
				await picture("camera" + str(angle))
			app.hud.root.hide()
			app.pointer.hide()
		for level in home.plan.floors.size():
			if level > 0:
				var st = home.plan.stairs
				app.walk.move(transform.basis * Vector3(st.x, 0, 0))
				app.walk.move(transform.basis * Vector3(0, 0, -home.plan.depth * .5 + .64))
				if id == "guild":
					app.hud.root.show()
					app.pointer.show()
					app.azimuth = 24
					app.pitch = 45
					await settle()
					await picture("flight")
				app.walk.move(transform.basis * Vector3(0, 0, -home.plan.depth * .5 + .64))
				print(app.walk.level, " ", home.inv * app.walk.position)
				assert(app.walk.level == 1)
				await settle()
				if id == "guild":
					await picture("landing")
					app.hud.root.hide()
					app.pointer.hide()
			var center = transform * Vector3(0, home.plan.base + level * 3.44 + .8, 0)
			app.pose(center, home.plan.depth * 1.12 + 2.09, placement[3] + 13, 46)
			await picture(id + str(level))
		app.hud.leave()
		await settle()
	app.hud.home()
	app.walk.position = Vector3(.4, 0, -12.)
	app.walk.locate()
	await settle()
	app.pose(Vector3(.4, .62, -12), 7, 0, 56)
	await picture("desk")
	app.select(app.ids.find("plaza"))
	app.town.get_child(0).hide()
	var api = app.architecture
	api.shared_material = app.paint
	for key in ["vault", "tower_flight", "balcony"]:
		var sample = api.create_visual("arch." + key, 0.)
		app.town.add_child(sample)
		app.pose(Vector3(0, 1.48, 0), 8 if key != "balcony" else 3.7, 32, 24)
		if key == "balcony":
			app.pose(Vector3.ZERO, 3.7, 32, 24)
		await picture(key)
		sample.free()
	for climate in [0., 1.]:
		var sample = Node3D.new()
		app.town.add_child(sample)
		for row in [[0., 2., 3, 0.], [3., 0., 2, 90.], [0., -2., 3, 180.], [-3., 0., 2, 270.]]:
			var placement = Transform3D(Basis(Vector3.UP, deg_to_rad(row[3])), Vector3(row[0], 0, row[1]))
			for i in row[2]:
				var kind = "portal" if row[3] == 0 and i == 1 else "oriel" if i == 0 or i == 2 else "braced"
				var piece = api.create_visual("arch." + kind, climate)
				sample.add_child(piece)
				piece.transform = placement * Transform3D(Basis.IDENTITY, Vector3(2 * i - row[2] + 1, 0, 0))
		var roof = api.create_visual("arch.roof", climate)
		sample.add_child(roof)
		roof.position.y = 3.44
		app.pose(Vector3(0, 3.5, 0), 10., 28., 24.)
		await picture("bay" + str(int(climate)))
		sample.free()
	quit()
