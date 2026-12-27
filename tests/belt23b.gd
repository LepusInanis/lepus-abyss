extends "res://tests/orbit23.gd"
## Fixture only. Seeded abilities and stock for isolation, never an XP run.
var directory:=""
var frame:=0
func roll(n:int)->void:
	for i in n if directory else 1:
		await process_frame
		if directory:
			await RenderingServer.frame_post_draw
			assert(root.get_texture().get_image().save_jpg(directory+"/f%04d.jpg"%frame,.93)==OK)
			frame+=1

func run()->void:
	if OS.get_cmdline_user_args():directory=OS.get_cmdline_user_args()[0]
	root.add_child(app)
	app.slot=Main.SaveSlot.new("user://belt.json")
	var g:=Main.Journey.new("Ветер",6,true)
	g.guide.configure(false)
	g.vitals.mode=1
	g.encounter.mode=2
	g.inventory.shield=1
	assert(g.equip("shield"))
	g.skills.rpg.earn("adventure",g.skills.rpg.threshold(1,"adventure"))
	assert(g.skills.rpg.invest("wind"))
	var t:=g.techniques
	g.inventory.wrap=1
	g.inventory["elixir.edge.prime"]=1
	g.inventory["elixir.tide"]=1
	g.vitals.stamina=42
	g.vitals.health=48
	g.vitals.water=21
	g.apply_stats()
	assert(t.assign(g,0,"wind") and t.assign(g,1,"elixir.edge.prime") and t.assign(g,2,"wrap"))
	app.start(g)
	await roll(6)
	var stick:=app.ui.stick.get_global_rect().get_center()
	finger(0,stick+Vector2(45,0),true)
	var camera:=root.get_visible_rect().size*.42
	finger(1,camera,true)
	drag(1,camera+Vector2(40,0))
	await roll(8)
	var bar:=app.ui.belt
	var hp:=g.vitals.health
	var guard:=app.ui.guard.get_global_rect().get_center()
	finger(4,guard,true)
	assert(g.encounter.held)
	for i in [0,1,2,1]:
		var aim:=bar.get_global_transform()*bar.positions[i].get_center()
		finger(2,aim,true)
		finger(2,aim,false)
		assert(g.encounter.held and app.screen=="play" and app.controls.finger==0 and 1 in app.orbit.fingers)
		if i==0:assert(g.skills.rpg.cooldown>0)
		if i==2:assert(g.vitals.health>hp and g.inventory.wrap==0)
		if i==1:assert(g.elixirs.power("edge")==2 and not g.inventory["elixir.edge.prime"])
		for j in 8 if directory else 1:
			camera.x+=3
			drag(1,camera+Vector2(40,0))
			await roll(1)
	finger(4,guard,false)
	assert(not g.encounter.held)
	finger(0,stick,false)
	finger(1,camera,false)
	await roll(8)
	var badges:=app.ui.badges
	var b:=badges.get_global_transform()*badges.positions[0].get_center()
	finger(3,b,true)
	finger(3,b,false)
	await roll(16)
	assert(app.screen=="break" and app.ui.page=="effects")
	app.command("belt/1")
	app.command("bind/elixir.tide")
	assert(t.slots[1]=="elixir.tide")
	await roll(8)
	app.command("resume")
	await roll(14)
	var loaded:=app.slot.read_game()
	assert(loaded and loaded.techniques.slots==t.slots and loaded.skills.rpg.cooldown>0 and loaded.elixirs.power("edge")==2)
	var s:=JSON.parse_string(Main.SaveSlot.serialize(g)) as Dictionary
	s.techniques[0]="cross_step"
	assert(not app.slot.decode_text(JSON.stringify(s)))
	s.techniques[0]="wrap"
	assert(not app.slot.decode_text(JSON.stringify(s)))
	app.set_physics_process(false)
	for kind:String in g.elixirs.KINDS:
		for grade:String in ["",".prime"]:
			g.vitals.treatment=0
			g.elixirs.advance(180)
			var key:="elixir."+kind+grade
			g.inventory[key]=2
			g.vitals.health=10
			g.vitals.stamina=10
			assert(not t.invoke(g,key))
			assert(t.invoke(g,key) and g.inventory[key]==1)
			if kind=="moon":assert(g.vitals.health==[28,38][int(grade!="")])
			elif kind=="tide":assert(g.vitals.stamina==[36,50][int(grade!="")])
			else:assert(g.elixirs.power(kind)==[1,2][int(grade!="")])
			print("Dose ",key," ",t.last_note)
	print("Belt23b OK · concurrent movement, camera, heal, active, cooldown, save, twelve doses")
	app.free()
	# The audio server drains playback handles on a real-time mixer thread.
	var stop:=Time.get_ticks_msec()+180
	while Time.get_ticks_msec()<stop:
		OS.delay_msec(8)
		await process_frame
	await process_frame
	quit()
