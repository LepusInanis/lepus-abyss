extends "res://tests/field_trials21.gd"
## Fixed survival doses in live cards. Compare to the real energy debit and
## advance a separate resting hero so testing the after-value cannot pay XP.
func sample(key:String,row:Array)->void:
	var v:=g.vitals
	v.mode=1
	v.water=row[0]
	v.food=row[1]
	v.fatigue=row[2]
	v.chill=row[3]
	v.heat=row[4]
	var cards:=g.techniques.effects(g)
	var matches:=cards.filter(func(r:Array)->bool:return r[0]==key)
	check(matches.size()==1,key)
	var work:=g.labor("logging","",10.)
	var expected:=snappedf(10./float(row[5]),.1)
	check(is_equal_approx(work,expected),"work "+key)
	v.stamina=0.
	v.advance(.1,false)
	check(absf(v.stamina-.8*v.regen())<.0001,"regen "+key)
	print(key," ",matches," debit=",work," regen=",v.stamina)
	if key=="need_water" and row[0]==30.4:
		check("100 % → 99,3 %" in matches[0][2],"single drink")
	if row[0]==0 and key=="need_water":
		check("предел" in matches[0][2],"limit")
	v.stamina=minf(v.energy_ceiling(),98.)
	app.ui.read_effect=key
	app.command("hero/effects")
	await process_frame
	for entry:Node in app.ui.panel.find_children("*","Label",true,false):
		var label_control:=entry as Label
		if label_control.text==matches[0][2]:
			check(label_control.get_line_count()<=label_control.get_visible_line_count(),"visible effects "+label_control.text)
	await hold(14 if directory else 1)

func run()->void:
	if DisplayServer.get_name()!="headless":directory=OS.get_cmdline_user_args()[0]
	root.add_child(app)
	app.set_physics_process(false)
	app.slot=Main.SaveSlot.new("user://conditions25.json")
	g=G.new("Парус",G.Island.VERSION,true)
	g.clock=.5
	g.guide.configure(false)
	g.encounter.mode=1
	app.settings.activate(1)
	app.settings.weather=1
	app.start(g)
	app.command("break/open")
	await sample("need_water",[30.4,100,0,0,0,.993])
	await sample("need_food",[100,19,0,0,0,.905])
	await sample("need_temperature",[100,100,0,.55,0,.89])
	await sample("need_temperature",[100,100,0,0,.65,.87])
	await sample("need_fatigue",[100,100,80,0,0,.89])
	await sample("need_water",[12,19,80,0,0,.7075])
	await sample("need_water",[0,0,100,1,0,.5])
	g.vitals.mode=0
	check(g.vitals.regen()==1. and g.vitals.efficiency()==1. and g.techniques.effects(g).is_empty(),"disabled")
	g.inventory["elixir.focus.prime"]=1
	check(not g.techniques.invoke(g,"elixir.focus.prime"),"tonic")
	app.command("hero/effects")
	await hold(16 if directory else 1)
	check(g.techniques.effects(g)[0][0]=="need_stamina","focus visible")
	g.vitals.exertion=1.
	g.advance_time(.2,false)
	check(is_equal_approx(g.vitals.exertion,.75),"25 percent recovery delay")
	g.elixirs.advance(91)
	check(g.techniques.effects(g).is_empty(),"expired")
	g.skills.rpg.ranks.ck_water=1
	g.inventory.berry=1
	g.vitals.food=100
	g.vitals.water=100
	g.vitals.health=g.vitals.max_health
	g.vitals.stamina=40
	check(not g.techniques.invoke(g,"berry") and g.vitals.stamina==46,"berry can still help a fed scout")
	print("CONDITIONS25 · frames ",frames," errors ",errors)
	label.free()
	app.free()
	quit(int(errors>0))
