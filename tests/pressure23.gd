extends "res://tests/field_trials21.gd"
## Fixed fixture, no intervention after the opening frame. Control with the
## same inputs for both builds. A trial lasts up to twelve seconds.
func bout(kind:String,count:int,method:String,weapon:String)->void:
	reset_trial(kind,count,"shield",false)
	for foe in enemies:
		foe.sequence=0
		foe.braced=false
		if foe.has_method("forget"):foe.call("forget")
	g.encounter.practice.clear()
	g.inventory[weapon]=1
	g.encounter.equipment=g.cargo
	g.vitals.equipment=g.cargo
	check(g.equip(weapon),"equip")
	app.scene.traveler.hold(weapon,-1)
	app.refresh_hud()
	var c:=g.encounter
	var v:=g.vitals
	var hits:=0
	var blocks:=0
	var duration:=0.
	var broke:=false
	var path:=0.
	var title:=str({"wolf":"Волк","boar":"Кабан","bandit":"Разбойник"}[kind])
	caption("%s%s · %s · %s"%[title," ×2" if count==2 else "",g.Cargo.label(weapon),{"retreat":"Выпад и отход","hold":"Глухой блок","mash":"Натиск","fence":"Парирование"}[method]])
	await hold(2)
	for i in 240:
		var a:=enemies[1] if count==2 and enemies[0].absent else enemies[0]
		var moved:=g.position
		var axis:=moved.direction_to(a.pos)
		var dist:=moved.distance_to(a.pos)
		var direction:=Vector2.ZERO
		g.direction=axis
		var warning:Dictionary=c.pending.get(c.warning,{})
		if c.guard<=0 and c.target<0:
			if method=="hold" or (method=="fence" and warning and c.countdown<.18):
				if c.block(v,true,axis):blocks+=1
			elif method=="retreat" and c.recovery>0 and dist<3.36:
				direction=-axis
			elif dist>c.Arsenal.WEAPONS[weapon].reach-.12:
				direction=axis
			elif not c.recovery and v.stamina>=c.cost(c.Arsenal.WEAPONS[weapon].cost,v):
				if method!="fence" or c.opening or not warning or c.countdown>.76:app.command("strike")
		if method=="fence" and c.held and (c.opening or not c.parry_time):c.release()
		app.controls.drive(direction.rotated(PI/4+app.scene.yaw))
		app._physics_process(.05)
		duration+=.05
		hits+=int(c.landed)
		path+=moved.distance_to(g.position)
		broke=broke or c.stagger>0
		if i%(2 if directory else 4)==0:
			label.text=tag+"\nОЗ %.0f   ·   Энергия %.0f   ·   Попаданий %d"%[v.health,v.stamina,hits]
			await frame()
		if v.health<=0 or enemies.all(func(b):return b.absent>0):break
	c.release()
	app.controls.drive(Vector2.ZERO)
	print("ROUND ",JSON.stringify([kind,count,method,weapon,snappedf(duration,.05),roundi(v.health),roundi(v.stamina),hits,blocks,broke,snappedf(path,.1),enemies.all(func(a):return a.absent>0)]))
	await hold(2)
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
	label.position=Vector2(22,112)
	label.add_theme_constant_override("outline_size",7)
	label.add_theme_font_size_override("font_size",21)
	for kind:String in ["wolf","boar","bandit","pair"]:
		var goal:="wolf" if kind=="pair" else kind
		var count:=2 if kind=="pair" else 1
		await bout(goal,count,"retreat","spear")
		if not directory or kind=="wolf":await bout(goal,count,"hold","tower")
		if not directory or kind=="bandit":await bout(goal,count,"mash","sword")
		if not directory:await bout(goal,count,"mash","warpick")
		if not directory or kind in ["wolf","bandit"]:await bout(goal,count,"fence","sword")
	print("Pressure23 · errors ",errors)
	app.free()
	await create_timer(.2).timeout
	quit(int(errors>0))
