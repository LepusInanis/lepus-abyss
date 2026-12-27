extends "res://tests/firstoil23.gd"
# One ordinary haven world. All travel uses Journey.walk and actual collisions,
# prices, survival, ecology, combat and discovery. Reading a window pauses time.
const VEI := Vector2(3,-9.5)
const STEP := .05
var travelled := 0.
var total := 0.
var frame_due := 0.
var prior := 0
var distant:Dictionary[String,float]={}
var entered := false
var frames_in_stride := 0
var sparse := false

func shot(n:=1) -> void:
	if folder:
		await RenderingServer.frame_post_draw
		var path:=folder.path_join("w%04d.jpg"%number)
		assert(root.get_texture().get_image().save_jpg(path,.82)==OK)
		for j in range(1,n):
			assert(DirAccess.copy_absolute(path,folder.path_join("w%04d.jpg"%(number+j)))==OK)
		number+=n
	else:
		if number % 14 == 0: await process_frame
		number += n

func stat(event: String) -> void:
	print("E25 ",event," · ",number," @",g.position," t=",snappedf(total,.01)," clock=",snappedf(g.clock*24,.01)," · ",roundi(travelled)," m · ",g.market.purse," coins · xp ",g.skills.rpg.tracks.nature," · ",g.vitals.encode())

# Accelerate capture by skipping rendered frames, never by granting XP or
# teleporting. Use the same input actions as the joystick. Keep tiny axis
# components on the last centimetres of an A* corner.
func tick(dt:float,heading:=Vector2.ZERO) -> void:
	var axis:=heading.rotated(PI/4+app.scene.yaw)
	for n in 4:
		var action:StringName=app.controls.MOVE[n]
		var strength:float=[-axis.x,axis.x,-axis.y,axis.y][n]
		if strength>0:Input.action_press(action,strength)
		else:Input.action_release(action)
	var snapshot:Dictionary={}
	if g.skills.rpg.rank("watch") and not distant.has("wolf"):
		snapshot=g.regions.sightings.duplicate(true)
	var previous:=g.position
	app._physics_process(dt)
	assert(app.screen=="play" and g.vitals.health>0)
	travelled+=g.position.distance_to(previous)
	total+=dt
	if snapshot:
		for id:int in app.scene.wildlife.actors:
			var a:=g.ecology.animals[id]
			if snapshot.get(a.kind,{}).get("seen",0)==g.regions.sightings.get(a.kind,{}).get("seen",0):continue
			var d:=g.position.distance_to(a.pos)
			if d>4 and app.observable(id):
				print("LONG ",a.kind," @",a.pos," from ",g.position," d=",d)
				distant[a.kind]=d
	if g.skills.rpg.tracks.nature!=prior:
		stat("NATURE "+str(g.observed))
		prior=g.skills.rpg.tracks.nature
	if not g.encounter.feedback.is_empty():print("COMBAT ",g.encounter.feedback)

func expose() -> void:
	app.controls.reset()
	app.scene.update_view(0.,false)
	app.refresh_hud()
	if g.island.biome(g.position)=="Лес": entered=true

func walk(to:Vector2) -> void:
	for i in 2000:
		var diff := to-g.position
		if diff.length() < .045:
			app.controls.reset()
			return
		var previous := g.position
		var dt := minf(STEP,diff.length()/3.7)
		tick(dt,diff.normalized())
		var dist := g.position.distance_to(previous)
		if total >= frame_due:
			frame_due = total + .2
			if g.island.biome(g.position)=="Лес": entered=true
			frames_in_stride+=1
			if not sparse or frames_in_stride%6==0:await shot()
		if dist < .0001:break
	assert(false,"blocked "+str(g.position)+" toward "+str(to))

func guild_at(x:float,z:float) -> void:
	await walk(road.station("guild",Vector2(x,z)))

func city() -> void:
	for mark:Vector2 in [Vector2(-4,4),Vector2(-4,-6),Vector2(0,-10),VEI]:
		await walk(coast.CITY + mark)
	# Wait for Vei’s public evening stop. Let hunger, world clocks,
	# patrols, weather, the NPC route and periodic saves all run.
	var pulse:=0
	while g.clock*1440 < 18*60+23:
		tick(.1)
		pulse+=1
		if pulse%150==0:
			expose()
			await shot()
	for i in 8:
		expose()
		await shot()
	stat("VEI")
	assert(app.ui.focus_key == "news/19")
	app.command("nearby")
	assert(app.notices.current().contains("Вей"))
	await shot(18)
	await walk(coast.CITY+Vector2(0,-10))
	await guild_at(0,3.12)
	await guild_at(0,0)
	await guild_at(-2.54,0)
	expose()
	assert(app.ui.focus_key == "speak/notice")
	app.command("nearby")
	await contract("registry")
	app.command("back")
	await guild_at(.84,-.25)
	expose()
	assert(app.ui.focus_key == "speak/warden")
	app.command("nearby")
	await contract("registry","deliver")
	app.command("back")
	await guild_at(0,3.14)
	await guild_at(3.25,3.14)
	await guild_at(3.25,-3.12)
	expose()
	assert(g.town.walk.level == 1 and not g.town.walk.climbing)
	stat("STAIRS")
	await shot(5)
	await guild_at(3.25,3.14)
	await guild_at(0,3.14)
	await guild_at(0,6.2)
	assert(not g.town.walk.room)
	await speak("smith")
	assert(g.market.purse == 16)
	await purchase("club")
	app.command("back")
	if app.screen != "play": app.command("back")
	app.command("hand/club")
	assert(g.hand == "club")
	stat("SHOP")
	await leave()
	await route(coast.WEST)
	await walk(coast.TURN)
	stat("WEST")

func field_to(goal:Vector2) -> void:
	for r in 5:
		for i in (12 if r else 1):
			var p := ((goal + r*.5*Vector2.RIGHT.rotated(TAU*i/12.))*2.).round()*.5
			if not g.island.clear_at(p,g.RADIUS+.12):continue
			var path:=road.Paths.route(g,p)
			if not path:continue
			for corner in path:await walk(corner)
			return
	assert(false,"No road to "+str(goal))

func survey() -> void:
	sparse=true
	await walk(coast.JUNCTION)
	sparse=false
	stat("JUNCTION")
	print("TARGET ",g.skills.rpg.threshold(1,"nature"))
	for pt:Vector2 in [Vector2(-62,13),Vector2(-73,5),Vector2(-75,-5),Vector2(-82,-5),
		Vector2(-84,10),Vector2(-98,12),Vector2(-112,14),Vector2(-119,16),Vector2(-127,12),Vector2(-128,-10),Vector2(-138,-4)]:
		await field_to(pt)
		stat("FOREST "+g.island.biome(g.position))
		if g.observed.size()==1:await shot(5)

func train() -> void:
	var r := g.skills.rpg
	var start_xp:int=r.tracks.nature
	assert("fox" in g.observed and not "wolf" in g.observed)
	assert(r.tracks.nature >= r.threshold(1,"nature"))
	app.command("break/open")
	app.command("hero/tracks")
	app.command("tree_for/nature")
	app.ui.graph.select(app.ui.graph.ids.find("watch"))
	await process_frame
	await shot(15)
	assert(app.ui.talent_id=="watch" and not r.rank("watch"))
	var before:=Main.SaveSlot.serialize(g)
	var center:=app.ui.graph.offset
	app.command("reel/open")
	assert(app.ui.watching() and app.ui.player25.id=="watch")
	for i in 48:await shot()
	app.back()
	assert(not app.ui.watching() and app.ui.graph.offset==center)
	assert(not r.rank("watch") and before==Main.SaveSlot.serialize(g))
	await shot(7)
	app.command("invest/watch")
	assert(r.rank("watch")==1)
	await shot(9)
	app.resume()
	stat("TRAINED")
	var energy:=g.vitals.stamina
	assert(energy < 65.)
	for i in 55:
		tick(.1)
		if i%2==0:
			expose()
			await shot()
	print("ENERGY ",energy," → ",g.vitals.stamina," range=",distant," xp=",r.tracks.nature)
	assert(g.vitals.stamina>energy+10 and "fox" in distant and r.tracks.nature>start_xp)
	stat("REST")
	for pt:Vector2 in [Vector2(-143,-8),Vector2(-133,-5),Vector2(-117,-4),Vector2(-114,12)]:
		await field_to(pt)
		stat("LOOK")
	assert("wolf" in g.observed and "wolf" in distant)

func duel() -> void:
	var enemy:Main.Journey.Ecology.Creature
	for a in g.ecology.animals:
		if a.kind=="ooze" and g.position.distance_to(a.pos)<6. and app.observable(a.id):
			enemy=a
			break
	assert(enemy and entered)
	var dealt:=0
	var killed:=false
	for i in 200:
		var offset:=enemy.pos-g.position
		var point:=offset.normalized() if offset.length()>1.35 else Vector2.ZERO
		app.controls.drive(point.rotated(PI/4+app.scene.yaw))
		var prev := g.position
		app._physics_process(.05)
		assert(app.screen=="play")
		total+=.05
		travelled+=g.position.distance_to(prev)
		var c:=g.encounter
		for e in c.feedback:
			print("DUEL ",e," ",g.vitals.encode())
			if e[0]=="attack":dealt+=int(e[1])
		if c.landed and c.killed and c.last_species=="ooze":
			killed=true
			break
		if enemy.pos.distance_to(g.position)<1.72 and c.target<0 and c.recovery<=0:
			app.command("heavy" if dealt==0 else "strike")
		if i%2==0:await shot()
	app.controls.reset()
	assert(killed and dealt>=12)
	await frames(10)
	stat("FIGHT")

func homeward() -> void:
	await field_to(Vector2(-106,0))
	sparse=true
	for pt:Vector2 in [Vector2(-75,-1),Vector2(-63,0),coast.JUNCTION,coast.TURN]:
		await walk(pt)
	sparse=false
	await walk(coast.WEST)
	await route(coast.CITY+Vector2(-4,4))
	expose()
	stat("HOME")
	await shot(6)
	app.command("pause")
	app.command("save")
	assert(app.screen=="pause")
	await shot(9)
	app.command("leave")
	assert(app.screen=="home")
	await shot(10)
	app.command("load")
	assert(app.game and app.game!=g and not app.slot.recovered)
	assert(g.position.distance_to(app.game.position)<.02)
	assert(g.skills.rpg.tracks==app.game.skills.rpg.tracks and app.game.skills.rpg.rank("watch")==1)
	assert(app.game.market.purse==4 and app.game.inventory.club==1 and g.observed==app.game.observed)
	assert(g.vitals.encode()==app.game.vitals.encode())
	assert(g.encounter.mode==app.game.encounter.mode and app.game.hand=="club")
	assert(g.contracts.state("registry")==2 and app.game.contracts.state("registry")==2)
	assert(absf(g.clock-app.game.clock)<.0001)
	g=app.game
	expose()
	await shot(10)
	app.command("help")
	app.command("article/animal/fox")
	assert(app.ui.current=="animal/fox")
	await shot(15)

func run() -> void:
	# Use an isolated user directory. The client creates a normal world slot.
	var args := OS.get_cmdline_user_args()
	if args and DisplayServer.get_name()!="headless":
		folder = args[0]
		assert(DirAccess.make_dir_recursive_absolute(folder) == OK)
	VDQuality.simulate_mobile = true
	var cfg := Main.Settings.new()
	cfg.activate(0)
	cfg.weather=1
	cfg.style_mode=2
	cfg.views[0]=Vector3(-36,45,13.)
	assert(cfg.write() == OK)
	root.add_child(app)
	app.set_physics_process(false)
	app.command("new")
	app.ui.field.text = "Парус"
	for i in app.ui.Origin.CARDS.size():
		if app.ui.story=="haven":break
		app.command("origin/next")
	app.command("rule/lesson")
	assert(app.ui.story=="haven" and not app.ui.lessons)
	await process_frame
	await shot(15)
	app.command("start")
	for i in 5: await process_frame
	assert(app.screen == "creator")
	await shot(15)
	app.creator.apply()
	assert(app.game and app.screen == "play")
	g = app.game
	road.g = g
	coast = g.island.land
	assert(g.vitals.mode == 1 and g.encounter.mode == 2 and not g.inventory.wood and not g.market.purse and not g.cargo.cells)
	assert(not g.observed and g.skills.rpg.tracks.nature==0 and not g.skills.rpg.rank("watch"))
	stat("NEW")
	await city()
	await survey()
	await train()
	await duel()
	await homeward()
	stat("END")
	dot.free()
	app.free()
	quit()
