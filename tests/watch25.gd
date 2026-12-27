extends "res://tests/field_trials21.gd"
## Staged subject and one earned point supplied as a fixture. No change to
## the observed subject, camera, or measurement between the two runs.
func open_strip(a:G.Ecology.Creature)->bool:
	for x in range(-5,7):
		for z in range(-10,11):
			var p:=Vector2(x,z)
			if not g.island.clear_at(p,.5) or not g.island.clear_at(p+Vector2.RIGHT*6.,.6):continue
			if not g.encounter.clear_path(g.ecology,g.site,p,p+Vector2.RIGHT*7.2):continue
			g.position=p
			a.pos=p+Vector2.RIGHT*6.
			return true
	return false

func focus(a:G.Ecology.Creature,distance:float)->void:
	a.pos=g.position+Vector2.RIGHT*distance
	app.scene.wildlife.sync(g.ecology,g.position,0)

func boundary(a:G.Ecology.Creature,base:float)->void:
	for d:float in [3.9,4.,4.1,6.,6.9,7.,7.1]:
		focus(a,d)
		check(app.observable(a.id)==(d<=base),"deer %s of %s"%[d,base])
	focus(a,6.)

func first_two_catches(kind:String)->void:
	# The line samples a catch, not a particular fish actor. Cast in the gulf,
	# release other species and check the same naturalist track on both landings.
	g.workshop.tools.rod={"grade":1,"left":40}
	g.inventory.bait=32
	check(g.equip("rod"),"rod")
	var spot:=Vector2.INF
	for z in range(-9,0):
		for x in range(2,15):
			var p:=Vector2(x,z)
			if not g.island.clear_at(p,.4):continue
			g.position=p
			if not g.cast_error(true) and g.line.gulf:
				spot=g.line.spot
				break
		if spot.is_finite():break
	check(spot.is_finite(),"casting spot")
	var kept:=0
	var r:=g.skills.rpg
	for n in 32:
		if g.cast(true,spot,1):break
		for i in 550:
			if g.line.phase=="bite":g.line.hook()
			var landed:=g.reel(.05,g.line.phase=="fight" and g.line.tension<g.line.target,-signf(g.line.direction))
			if landed<0:break
			if landed==1:
				var caught:=g.line.fish
				var previous:int=r.tracks.nature
				var message:=g.decide_catch(caught==kind)
				if caught==kind:
					print("Reel #",n+1," · ",message," · nature +",r.tracks.nature-previous)
					check(r.tracks.nature-previous==(6 if kept==0 else 0),"catch XP once")
					kept+=1
				break
		if kept==2:break
	check(kept==2,"two catches of spotted species")

func run()->void:
	if DisplayServer.get_name()!="headless":directory=OS.get_cmdline_user_args()[0]
	if not directory:root.size=Vector2i(1536,690)
	root.add_child(app)
	app.set_physics_process(false)
	app.slot=Main.SaveSlot.new("user://watch-25.json")
	g=G.new("Парус",G.Island.VERSION,true)
	g.guide.configure(false)
	g.clock=.5
	for b in g.ecology.animals:b.absent=100.
	var a:=g.ecology.animals[3]
	a.absent=0.
	check(a.kind=="deer" and open_strip(a),"site")
	a.dir=Vector2.LEFT
	app.settings.activate(1)
	app.settings.weather=1
	app.settings.views[0]=Vector3(-45,40,9)
	app.start(g)
	await process_frame
	var r:=g.skills.rpg
	var cam:=app.scene.camera
	var model:=app.scene.wildlife.actors[a.id]
	var layer:=CanvasLayer.new()
	layer.layer=40
	root.add_child(layer)
	layer.add_child(label)
	label.position=Vector2(24,153)
	label.add_theme_constant_override("outline_size",6)
	label.add_theme_font_size_override("font_size",19)
	print(g.position," → ",a.pos," · ",g.watch_description())
	boundary(a,4)
	print(cam.position," ",cam.size," ",cam.unproject_position(model.global_position)," ",root.size," ",root.get_visible_rect())
	check(model.is_visible_in_tree() and cam.is_position_in_frustum(model.global_position),"deer on screen")
	caption("Олень в 6 м  ·  изучение до 4 м\nБестиарий пуст")
	app.observe_wildlife()
	check(g.observed.is_empty(),"no discovery at six")
	for i in 23:
		app.scene.update_view(.1,false)
		await frame()
	r.earn("nature",r.threshold(1,"nature"))
	g.apply_stats()
	print("talent threshold ",r.tracks.nature," · ",g.watch_description())
	app.command("break/open")
	app.command("hero/tracks")
	app.command("tree_for/nature")
	app.ui.graph.select(app.ui.graph.ids.find("watch"))
	caption("")
	await hold(14)
	app.command("invest/watch")
	check(r.rank("watch")==1,"learn")
	await hold(12)
	app.resume()
	boundary(a,7.)
	g.site.parts.append({"at":g.position+Vector2.RIGHT*3.,"turn":1,"kind":"wall","open":false})
	check(not app.observable(a.id),"wall")
	g.site.parts.clear()
	var origin:=cam.position
	cam.position+=Vector3.RIGHT*40.
	check(not app.observable(a.id),"offscreen")
	cam.position=origin
	g.guide.configure(true)
	check(g.guide.select("wild",1,1),"lesson")
	app.ui.refresh_guide(g)
	caption("Олень в 6 м  ·  с биноклем")
	await hold(12)
	app.observe_wildlife()
	app.refresh_hud()
	check("deer" in g.observed and "wild" in g.guide.seen,"entry and lesson")
	var pts:int=r.tracks.nature
	for i in 34:
		app.observe_wildlife()
		app.scene.update_view(.1,false)
		app.show_notice(.1)
		await frame()
	check(r.tracks.nature==pts and not "×" in app.notices.current(),"no repeated XP")
	caption("")
	app.command("help")
	app.command("article/animal/deer")
	check(app.ui.current=="animal/deer","journal")
	await hold(16)
	app.command("back")
	check(app.slot.write(g)==OK,"save")
	var loaded:=app.slot.read_game()
	check(loaded and "deer" in loaded.observed and loaded.skills.rpg.rank("watch")==1,"reload")
	app.command("break/open")
	app.command("refund")
	app.resume()
	check(r.rank("watch")==0 and not app.observable(a.id),"refund")
	check(r.invest("watch") and app.observable(a.id),"relearn")
	g.regions.sightings.deer.seen=1<<((g.regions.sector(a.pos)+1)%8)
	app.observe_wildlife()
	check(r.tracks.nature==pts+10,"new sector")
	var native:=g.study_reach(a)
	r.gear.sense=1
	check(is_equal_approx(g.study_reach(a),native+1./7.),"perception stacks")
	check("4,14 м → 7,14 м" in g.watch_description(),"perception card")
	r.gear.clear()
	r.ranks.merge({"den":1,"night_eye":1,"dusk":1,"banks":1,"plume":1,"recognise":1})
	g.clock=.8
	check(g.study_reach(a)==native+6,"dusk and night")
	g.clock=.01
	check(g.study_reach(a)==native+2,"night")
	g.clock=.5
	check(g.local_reach("wolf")==native+3 and g.local_reach("robin")==native+3,"den and birds")
	a.variant="albino"
	check(g.study_reach(a)==native+2,"rare")
	a.variant="common"
	var fish:=g.ecology.animals[5]
	fish.absent=0.
	var shore:=false
	for i in 96:
		var p:=fish.home+Vector2.RIGHT.rotated(TAU*i/96.)*8.
		if g.island.clear_at(p,.3) and g.encounter.clear_path(g.ecology,g.site,p,fish.home,true):
			g.position=p
			fish.pos=fish.home
			shore=true
			break
	check(shore,"open water")
	var vec:=fish.pos-g.position
	app.scene.views[0]=Vector3(-45-rad_to_deg(vec.angle()),43,13)
	g.ecology.ticks+=1
	app.scene.update_view(0.,false)
	check(not g.encounter.clear_path(g.ecology,g.site,g.position,fish.pos),"no walk across water")
	check(app.observable(fish.id),"study living fish")
	r.ranks.erase("banks")
	check(not app.observable(fish.id),"out of range without banks")
	r.ranks.banks=1
	r.ranks.field_ring=1
	app.observe_wildlife()
	check(fish.kind in g.observed,"real fish in journal")
	first_two_catches(fish.kind)
	print("WATCH25 · frames ",frames," errors ",errors)
	app.free()
	var stop:=Time.get_ticks_msec()+180
	while Time.get_ticks_msec()<stop:
		OS.delay_msec(8)
		await process_frame
	quit(int(errors>0))
