extends "res://tests/field_trials21.gd"
## Staged stock and opponents. The filmed duel uses live attack timers, no
## substitutions of enemy HP during play. Separate unit cases follow the reel.
const Floats:=Main.Interface.FieldNumbers

func read(side:int=0)->String:
	var overlay:=app.ui.field_numbers
	return overlay._labels[side].text if overlay._labels[side].visible else ""

func packed_feedback()->void:
	var tray:=app.ui.field_numbers
	tray._paint(3)
	for i in 100:
		tray.event("damage",.4)
		tray.event("attack",1.,"Удар")
	check(read()=="−40 ОЗ всего" and read(4)=="Удар · 100 всего","quantities merged")
	tray._paint(3)
	for i in 4:
		tray.event("damage",4.)
		tray._paint(.38)
	tray.event("energy",2.)
	tray.push("guard","Блок")
	var total:=0.
	for i in 4:
		if tray._rows[i] and tray._rows[i][0]=="damage":total+=tray._rows[i][1]
	check(total==16,"overflow retains numeric totals")
	tray._paint(3)

func inventory(id:String)->void:
	app.command("pack")
	g.cargo.sync(g.inventory,g.workshop.tools)
	for slot:String in g.cargo.cells:
		if g.cargo.cells[slot][0]==id:
			app.command("cell/"+slot)
			break
	check(app.ui.from_slot!="","choose "+id)
	await hold(14 if directory else 1)
	app.command("use")
	await hold(12 if directory else 1)
	app.command("pack")
	await hold(16 if directory else 1)
	print("PACK ",id," ",read()," ",g.techniques.last_note)

func touch_slot(i:int)->void:
	var bar:=app.ui.belt
	if i>=bar.positions.size():
		check(false,"binding")
		return
	var before:=app.vital_values()
	for down in [true,false]:
		var e:=InputEventScreenTouch.new()
		e.index=5
		e.position=bar.get_global_transform()*bar.positions[i].get_center()
		e.pressed=down
		root.push_input(e,true)
	print("SLOT ",i," ",before,"→",app.vital_values()," ",read())

func clearing()->void:
	g.position=Vector2(-1,-10)
	var foe:=enemies[0]
	foe.pos=g.position+Vector2.RIGHT*1.35
	check(g.island.clear_at(g.position,.4) and g.island.clear_at(foe.pos,.4),"clearing")
	app.scene.update_view(0.,false)
	app.refresh_hud()

func duel()->void:
	var v:=g.vitals
	var c:=g.encounter
	var foe:=enemies[0]
	var hit:=0
	var guarded:=false
	var counter:=false
	var wounded:=false
	var first_dose:=-1
	g.inventory["elixir.tide"]=1
	g.inventory.wrap=1
	v.stamina=73
	check(g.techniques.assign(g,0,"elixir.tide") and g.techniques.assign(g,1,"wrap"),"bind")
	app.ui.belt.rebuild(g,true)
	g.direction=Vector2.RIGHT
	app.refresh_hud()
	await hold(5)
	for i in 218:
		g.direction=g.position.direction_to(foe.pos)
		if i==0:app.command("strike")
		if first_dose==-1 and wounded:
			touch_slot(0)
			check(g.inventory["elixir.tide"]==0 and "энергии" in read(),"field elixir")
			first_dose=i
		if i==first_dose+14 and first_dose>=0:
			touch_slot(1)
			check(g.inventory.wrap==0 and "ОЗ" in read(),"field heal")
		if wounded and c.opening>0 and c.target<0 and c.recovery<=0 and not c.guard:
			app.command("strike")
		elif wounded and not c.guard and c.warning>=0 and c.guard_wait<=0 and c.countdown<(.42 if not guarded else .17) and c.can_cancel():
			app.command("block")
		var hp:=v.health
		var target:=foe.health
		app._physics_process(.05)
		if c.feedback:
			print("DUEL ",i," hp=",hp,"→",v.health," enemy=",target,"→",0 if foe.absent else foe.health," ",c.feedback)
		for event:Array in c.feedback:
			if event[0]=="damage":
				wounded=true
				check(absf(hp-v.health-event[1])<.02,"actual loss")
			if event[0]=="attack":
				hit+=1
				counter=counter or event[2]=="Ответ"
				check(event[1]==target-(0 if foe.absent else foe.health),"overkill")
			if event[0]=="guard":guarded=guarded or event[2] in ["Блок","Парирование"]
		if i%2==0:await frame()
		if foe.absent or v.health<=0:break
	await hold(17 if directory else 1)
	check(hit>0 and wounded and guarded and counter,"strike, loss, guard and reply")
	print("Outcome ",hit," · ",wounded," · ",guarded," · ",counter," · ",app.notices.current())

func hazards()->void:
	reset_trial("wolf",2,"shield",false)
	var c:=g.encounter
	var v:=g.vitals
	var e:=g.ecology
	var p:=g.position
	var bag:=g.inventory
	check(c.block(v),"raised")
	for a in enemies:
		c.announce(a,p)
		var z:Dictionary=c.pending[a.id]
		z.time=0
		z.shape="disk"
		z.length=2.
	c.advance(.05,e,g.site,p,v,bag)
	print("Two enemies · ",c.feedback)
	check(c.feedback.size()==2 and c.feedback[0][0]=="guard" and c.feedback[1][0]=="damage","simultaneous enemies")
	reset_trial("wolf",1,"sword",true)
	c=g.encounter
	v=g.vitals
	check(c.strike(e,g.site,g.position,v,Vector2.RIGHT)=="","trade initiated")
	c.delay=.01
	c.announce(enemies[0],g.position)
	var z:Dictionary=c.pending[enemies[0].id]
	z.time=0
	z.shape="disk"
	z.length=2.
	z.type=0
	z.damage=22
	var before:=v.health
	var opponent:=enemies[0].health
	c.advance(.05,e,g.site,g.position,v,g.inventory)
	print("Trade in armour · ",c.feedback)
	check(c.feedback.size()==2 and c.feedback[0][1]==opponent-enemies[0].health and c.feedback[1][1]==before-v.health and before-v.health<22,"trade after armour")
	reset_trial("wolf",1,"sword",false)
	c=g.encounter
	v=g.vitals
	check(c.strike(e,g.site,g.position,v,Vector2.RIGHT)=="","wind up")
	enemies[0].pos+=Vector2.RIGHT*4.
	c.delay=-.4
	c.advance(.05,e,g.site,g.position,v,g.inventory)
	check(c.feedback.size()==1 and c.feedback[0][0]=="miss","out of range")
	reset_trial("wolf",1,"sword",false)
	c=g.encounter
	v=g.vitals
	v.water=5. # avoid the .22 HP/s passive tick before impact
	v.health=4.25
	c.announce(enemies[0],g.position)
	var strike:Dictionary=c.pending[enemies[0].id]
	strike.time=0
	strike.damage=40
	strike.shape="disk"
	strike.length=2.
	app._physics_process(.05)
	check(app.screen=="death" and c.feedback[0][1]==4.25,"lethal fraction")
	print("Death · ",c.feedback)

func run()->void:
	var optical:=DisplayServer.get_name()!="headless"
	var args:=OS.get_cmdline_user_args()
	if optical and args:directory=args[0]
	if not directory:root.size=Vector2i(1536,690)
	root.add_child(app)
	app.slot=Main.SaveSlot.new("user://numbers25.json")
	app.set_physics_process(false)
	app.settings.activate(1)
	app.settings.weather=1
	app.settings.views[0]=Vector3(-45,40,6.4)
	g=G.new("Парус",2)
	g.guide.configure(false)
	app.start(g)
	reset_trial("wolf",1,"sword",false)
	clearing()
	await process_frame
	packed_feedback()
	if not directory or "duel" in directory:await duel()
	if not directory or "pack" in directory:
		reset_trial("wolf",1,"sword",false)
		clearing()
		g.elixirs.advance(95.)
		var r:=g.skills.rpg
		r.earn("adventure",r.threshold(1,"adventure"))
		r.earn("smith",r.threshold(1)-r.threshold(1,"adventure"))
		check(r.invest("endurance") and r.invest("wind"),"stamina kit")
		g.apply_stats()
		var v:=g.vitals
		v.stamina=v.max_stamina-12.
		print("Stamina ",v.stamina," / ",v.max_stamina)
		g.inventory["elixir.tide"]=2
		await inventory("elixir.tide")
		check(read()=="+12 энергии" and v.stamina==v.max_stamina,"actual delta")
		g.elixirs.advance(95.)
		check(g.techniques.invoke(g,"elixir.tide")!="" and g.inventory["elixir.tide"]==1,"full")
		v.stamina=v.max_stamina-5.
		app.command("break/open")
		app.command("hero/tracks")
		app.command("tree_for/adventure")
		app.ui.graph.select(app.ui.graph.ids.find("wind"))
		await hold(12 if directory else 1)
		app.command("invoke/wind")
		await hold(10 if directory else 1)
		app.resume()
		check(read()=="+5 энергии" and v.stamina==v.max_stamina,"tree action")
		await hold(15 if directory else 1)
		v.health=v.max_health-1.
		g.inventory.berry=1
		await inventory("berry")
		check(read()=="+1 ОЗ","food")
	if not directory:hazards()
	print("NUMBERS25 · frames ",frames," errors ",errors)
	label.free()
	app.free()
	var stop:=Time.get_ticks_msec()+180
	while Time.get_ticks_msec()<stop:
		OS.delay_msec(8)
		await process_frame
	quit(int(errors>0))
