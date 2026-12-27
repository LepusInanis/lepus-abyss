extends "res://tests/field_trials21.gd"
## Short controlled bouts in the client. A real touch id owns guard until
## release. Four physics ticks per frame at five fps. No outcome is scripted.
var held_input:=false

func finger(pressed:bool)->void:
	var t:=InputEventScreenTouch.new()
	t.index=3
	t.pressed=pressed
	t.position=app.ui.guard.get_global_rect().get_center()
	held_input=pressed
	root.push_input(t,true)

func match_up(kind:String,weapon:String,method:String,count:int=1)->void:
	reset_trial(kind,count,"shield",false)
	g.inventory[weapon]=1
	if method=="heal":g.inventory["wrap"]=1
	g.offer_slot(weapon)
	g.encounter.equipment=g.cargo
	g.vitals.equipment=g.cargo
	check(g.equip(weapon),"weapon "+weapon)
	app.scene.traveler.hold(weapon,-1)
	app.refresh_hud()
	var c:=g.encounter
	var v:=g.vitals
	var held_ticks:=0
	var actual_hits:=0
	var minimum:=100.
	var parried:=false
	var broke:=false
	var walked:=0.
	var used:=false
	var title:String={"wolf":"Волк","boar":"Кабан","bandit":"Разбойник"}[kind]
	if count==2:title="Волки ×2"
	if method=="kite":title+="   ·   Отход"
	if method=="heal":title+="   ·   Перевязка"
	caption(title+"   ·   "+g.Cargo.label(weapon))
	await hold(2)
	for i in 28:
		for j in 4:
			var tick:=4*i+j
			if method in ["hold","heal"] and tick==0:finger(true)
			if method=="timed" and not held_input and c.warning>=0 and c.countdown<.18 and c.guard_wait<=0 and c.target<0:
				finger(true)
			if held_input:
				held_ticks+=int(c.held)
				if method=="heal" and not c.held:broke=true
				if broke or method=="hold" and tick==45 or method=="timed" and (c.opening>0 or not c.held or c.parry_time<=0):
					parried=parried or c.opening>0
					finger(false)
					check(not c.held,"guard released")
			var foe:=enemies[0]
			if count>1 and foe.absent:foe=enemies[1]
			if not foe.absent and not c.held:g.direction=g.position.direction_to(foe.pos)
			if method=="heal" and v.health<78 and not used and "dry" not in OS.get_cmdline_user_args():
				app.command("break/wrap")
				used=g.inventory.get("wrap",0)==0
			var prev:=g.position
			if method=="kite":
				var retreat:=c.recovery>0 and prev.distance_to(foe.pos)<2.78
				app.controls.drive((-g.direction).rotated(PI/4+app.scene.yaw) if retreat else Vector2.ZERO)
			if not held_input and c.target<0 and c.recovery<=0 and (method!="timed" or tick>22 or c.opening>0):
				if v.stamina>=c.cost(c.Arsenal.WEAPONS[weapon].cost,v):app.command("strike")
			app._physics_process(.05)
			walked+=g.position.distance_to(prev)
			actual_hits+=int(c.landed)
			minimum=minf(minimum,v.stamina)
			if app.screen=="death":break
		var state:="Пробитие" if c.stagger>0 else "Удержание" if c.held else "Ответ" if c.opening else "Атака"
		label.text=tag+"\n%s   ·   ОЗ %.0f   ·   Энергия %.0f   ·   Удары %d"%[state,v.health,v.stamina,actual_hits]
		await frame()
		if v.health<=0 or enemies.all(func(a):return a.absent>0):break
	app.controls.drive(Vector2.ZERO)
	if held_input:finger(false)
	if method=="kite":check(walked>.2,"walked away "+kind)
	if method=="heal":check(broke and used==("dry" not in OS.get_cmdline_user_args()),"guard break and bandage")
	if method=="hold":check(held_ticks>=38,"continuous shield")
	check(actual_hits>0,"strikes "+weapon)
	print("trial ",kind," / ",weapon," held ticks=",held_ticks," timed=",parried," HP=",roundi(v.health)," energy minimum=",roundi(minimum)," hits=",actual_hits," foe=",enemies[0].health," cleared=",enemies.all(func(a):return a.absent>0)," broken=",broke," heal=",used," walked=",walked)
	await hold(3)

func run()->void:
	if DisplayServer.get_name()!="headless":directory=OS.get_cmdline_user_args()[0]
	g=G.new("Дорога",2)
	root.add_child(app)
	app.set_physics_process(false)
	app.slot=Main.SaveSlot.new("user://guard23-film.json")
	g.guide.configure(false)
	app.settings.activate(1)
	app.settings.weather=1
	app.settings.views[0]=Vector3(-27,43,7.3)
	app.start(g)
	var layer:=CanvasLayer.new()
	layer.layer=40
	root.add_child(layer)
	layer.add_child(label)
	label.position=Vector2(22,112)
	label.add_theme_color_override("font_outline_color",Color("#150d1d"))
	label.add_theme_constant_override("outline_size",7)
	label.add_theme_font_size_override("font_size",21)
	if "extra" in OS.get_cmdline_user_args():
		await match_up("wolf","spear","kite")
		await match_up("boar","spear","kite")
		await match_up("bandit","spear","kite")
		await match_up("boar","sword","heal")
	else:
		await match_up("wolf","tower","hold")
		await match_up("wolf","spear","attack")
		await match_up("wolf","dirk","timed")
		await match_up("boar","spear","attack")
		await match_up("boar","steel_sabre","timed")
		await match_up("bandit","warpick","attack")
		await match_up("wolf","sword","timed",2)
	print("Guard movie · ",frames," frames, failures ",errors)
	app.queue_free()
	await process_frame
	quit(int(errors>0))
