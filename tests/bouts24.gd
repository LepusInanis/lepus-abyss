extends "res://tests/pressure23.gd"
## Four independent staged encounters. No intervention inside each bout.
func run()->void:
	if DisplayServer.get_name()!="headless":directory=OS.get_cmdline_user_args()[0]
	g=G.new("Дорога",2)
	root.add_child(app)
	app.set_physics_process(false)
	app.slot=Main.SaveSlot.new("user://pressure.json")
	g.guide.configure(false)
	app.settings.activate(1)
	app.settings.weather=1
	app.settings.views[0]=Vector3(-27,43,8.2)
	app.start(g)
	var layer:=CanvasLayer.new()
	layer.layer=40
	root.add_child(layer)
	layer.add_child(label)
	label.position=Vector2(22,119)
	label.add_theme_constant_override("outline_size",7)
	label.add_theme_font_size_override("font_size",18)
	await bout("bandit",1,"retreat","spear")
	await bout("bandit",1,"fence","sword")
	await bout("boar",1,"hold","tower")
	await bout("wolf",2,"mash","sword")
	print("Pressure23 · errors ",errors)
	app.free()
	await create_timer(.2).timeout
	quit(int(errors>0))
