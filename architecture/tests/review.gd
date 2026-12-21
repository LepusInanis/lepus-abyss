extends SceneTree


## Controlled shots of the real preview, without advancing the automatic FPS fallback on software GL.
func _initialize():
	run.call_deferred()


func settle(app, steps := 18):
	for i in steps:
		app.advance_view(.08)
	app.hud.refresh()
	await process_frame
	await process_frame


func run():
	var app = load("res://preview.tscn").instantiate()
	root.add_child(app)
	app.set_process(false)
	app.quality = 3
	app.apply_quality()
	app.walk.position = Vector3(.25, 0, -2.7)
	app.walk.locate()
	app.zoom = 7.6
	app.pitch = 42
	app.azimuth = 1
	await settle(app)
	await app.shot("check_back")
	app.hud.home()
	app.hud.root.hide()
	app.pointer.hide()
	for t in 3:
		app.hud.set_time(t)
		for look in ["B", "C"]:
			if app.abyss != (look == "C"):
				app.hud.toggle_style()
			await settle(app)
			assert(app.blend == float(look == "C"))
			app.pose(Vector3(0, 5.82, -5.81), 25, 5, 37)
			app.aperture.set_shader_parameter("hole", 0.0)
			await app.shot("square_" + look + "_" + app.TIMES[t])
			if look == "B":
				app.pose(Vector3(0, 1.56, 0), 7, 18, 46)
				app.fade_city(.1)
				await app.shot("basin_" + app.TIMES[t])
	app.aperture.set_shader_parameter("hole", 1.0)
	app.hud.root.show()
	app.pointer.show()
	app.hud.home()
	await settle(app)
	await app.shot("preview_night")
	app.hud.set_time(0)
	app.hud.toggle_style()
	await settle(app, 32)
	await app.shot("preview_city")
	for house in app.PLACEMENT:
		app.select(app.ids.find(house[0]))
		app.hud.visit()
		app.hud.movement = Vector2.UP
		for i in 8:
			app.advance_view(.08)
		if house[0] == "guild":
			app.hud.movement = Vector2.RIGHT
			for i in 8:
				app.advance_view(.08)
			app.hud.movement = Vector2.UP
			for i in 9:
				app.advance_view(.08)
		app.hud.cancel_input()
		app.azimuth += 12 if house[0] == "guild" else 32
		app.pitch = 61
		await settle(app)
		assert(app.walk.room == house[0])
		await app.shot("exit_" + house[0])
		app.hud.buttons.exit.pressed.emit()
		await settle(app)
		assert(app.walk.room == "")
	quit()
