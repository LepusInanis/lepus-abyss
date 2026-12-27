extends "res://tests/deep21_movie.gd"
## F13. No player-position, clock, stats, XP, quest, property or cash writes.
## Outside the mine drive the simulation at 20 Hz between client checkpoints.
## Inside the mine use the same Main/UI combat driver as deep21, without its kit.
const Jobs:=preload("res://modules/game/commissions.gd")
const Paths:=preload("res://tests/path16.gd")
const Make:=preload("res://tests/production_steps.gd")
const Land:=Jobs.Land
const Approach:=preload("res://tests/port21.gd").APPROACH
var elapsed:=0.
var distance:=0.
var climate:=0.
var room:=""
var check_count:=0
var filming:=false

func need(ok:bool,why:String)->void:
	if not ok:
		print("STOP ",why," at ",g.position," in ",g.town.walk.room," cash ",g.market.purse," HP ",g.vitals.health," inventory ",g.inventory)
		quit(1)
		assert(ok,why)

func sim(dt:float,axis:=Vector2.ZERO)->void:
	var old:=g.position
	if axis and g.encounter.target<0:g.walk(axis.rotated(PI/4),dt)
	distance+=old.distance_to(g.position)
	elapsed+=dt
	climate-=dt
	if climate<=0:
		g.update_temperature(app.settings.weather)
		climate=1
	g.advance_time(dt,g.position!=old)
	var c:=g.encounter
	c.advance(dt,g.ecology,g.site,g.position,g.vitals,g.inventory)
	need(g.vitals.health>0,"lost to "+str(g.vitals.warning()))

func leg(p:Vector2)->void:
	for i in 900:
		var v:=p-g.position
		if v.length()<.033:return
		var old:=g.position
		sim(minf(.05,v.length()/3.7),v.normalized())
		if g.position.distance_to(old)<.0001:break
	need(g.position.distance_to(p)<.065,"blocked toward "+str(p))

func route(p:Vector2)->void:
	if p.distance_to(g.position)<.2:return
	var way:=Paths.route(g,p)
	need(not way.is_empty(),"no route "+str(p))
	for v:Vector2 in way:leg(v)
	leg(p)

func local_point(house:String,local:Vector2)->Vector2:
	var point:Vector3=g.town.transforms[house]*Vector3(local.x,0,local.y)
	return Land.CITY+Vector2(point.x,point.z)

func door(house:String)->Vector2:
	var exit:Vector3=g.town.views[house].portals[0].exit
	return local_point(house,Vector2(exit.x,exit.z))

func outside()->void:
	if not room:return
	if room=="guild":leg(local_point(room,Vector2.ZERO))
	leg(local_point(room,Vector2(0,g.town.walk.plans[room].depth*.5-.61)))
	leg(door(room))
	need(not g.town.walk.room,"missed exit "+room)
	room=""

func shop(who:String)->void:
	var house:String=Jobs.ROOMS[who]
	if room!=house:
		outside()
		route(door(house))
		room=house
		leg(local_point(room,Vector2(0,g.town.walk.plans[room].depth*.5-.61)))
	if room=="guild":leg(local_point(room,Vector2.ZERO))
	leg(local_point(room,Approach[who]))
	need(g.contracts.talk(g,who),"talk "+who)
	print("Contact ",who," ",g.market.purse," coins")

func order(key:String,op:String)->void:
	var why:=g.contracts.act(g,op,key,g.contracts.neighbor(g))
	need(not why,op+" "+key+" "+why)

func buy(key:String,n:=1)->void:
	var why:=g.market.trade(g,key,true,n)
	need(not why,"buy "+key+" "+why)
	if key in g.Cargo.BAGS or key in g.Cargo.ARMOR:
		need(not g.cargo.dress(key,g.inventory,g.workshop.tools),"dress "+key)
		g.apply_stats()

func sell(key:String)->void:
	var n:int=g.inventory.get(key,0)
	if n:need(not g.market.trade(g,key,false,n),"sell "+key)

func record_stage(label:String)->void:
	print("Stage ",label," · time ",roundi(elapsed+frame*.1)," s · distance ",roundi(distance)," · purse ",g.market.purse," · xp ",g.skills.rpg.experience," · hp ",roundi(g.vitals.health)," · ",g.position)
	check_count+=1
	if app.screen=="play":
		app.scene.update_view(0,false)
		app.refresh_hud()
	if filming:
		await RenderingServer.frame_post_draw
		assert(root.get_texture().get_image().save_jpg(folder.path_join("stage%02d.jpg"%check_count),.9)==OK)
	else:await process_frame

func harvest()->void:
	need(g.equip("axe"),"hold axe")
	route(Vector2(-3.5,1))
	print("Nearest ",g.nearest())
	need(g.nearest()=="oak","starter oak")
	for i in 10:
		if g.gather()=="oak":break
		for n in 20:sim(.05)
	need("oak" in g.removed and not g.pickup_near(g.drop_near()),"harvest")
	need(not Make.craft(g,"rod0") and g.equip("rod"),"craft rod")

func fishing()->void:
	var found:=false
	for x in range(4,13):
		for z in range(-4,5):
			var p:=Vector2(x,z)
			if not g.island.clear_at(p,g.RADIUS+.16) or g.island.ground(p+Vector2(2,0))>=-.08:continue
			if Paths.route(g,p).is_empty():continue
			route(p)
			if not g.cast_error(false):
				found=true
				break
		if found:break
	need(found,"shore")
	var value:=0
	var catches:=0
	for i in 18000:
		if not g.line.fish:need(not g.cast(false),"cast")
		if g.line.phase=="bite":g.line.hook()
		sim(.05)
		var result:=g.reel(.05,g.line.phase=="fight" and g.line.tension<g.line.target,-signf(g.line.direction))
		if result!=1:continue
		value+=g.market.price(g,g.line.fish,false)
		catches+=1
		need(not g.room(g.line.fish,1) and not g.decide_catch(true).is_empty(),"keep")
		if value>=119:break
	need(value>=119,"earnings")
	need(g.drink(),"water")
	print("Catch ",catches," fish · value ",value," · food ",g.vitals.food," fatigue ",g.vitals.fatigue)

func hunt()->void:
	need(g.equip("club"),"club")
	route(Vector2(-8,4))
	for n in 400:
		var range_left:=INF
		var direction:=Vector2.ZERO
		for a in g.ecology.animals:
			if not a.absent and a.kind=="rabbit" and g.position.distance_to(a.pos)<range_left:
				range_left=g.position.distance_to(a.pos)
				direction=g.position.direction_to(a.pos)
		if range_left>25:break
		if g.vitals.stamina<15 and g.encounter.target<0:
			for j in 70:sim(.05)
		if range_left<.89 and g.encounter.recovery<=0:
			sim(.01,direction)
			app.scene.update_view(0,false)
			app.refresh_hud()
			app.command("strike")
			while g.encounter.target>=0:
				app._physics_process(.05)
				elapsed+=.05
				if g.encounter.killed:
					need(g.encounter.last_species=="rabbit","quarry")
					return
		sim(.05,direction)
	need(false,"hunt")

func run()->void:
	app.slot=Main.SaveSlot.new("user://pilgrimage22.json")
	root.add_child(app)
	app.set_physics_process(false)
	g=Main.Journey.new("Латунный компас",4,true)
	g.guide.configure(false)
	g.encounter.mode=2
	g.vitals.mode=1
	need(g.identity.restore({"name":"Ива","race":"human","look":VDRaces.default_appearance(&"human"),"style":{"sex":"f","mood":"neutral","tail":1.}}),"creator")
	need(g.origin.begin(g,"haven") and not g.market.purse and not g.cargo.cells and not g.cargo.worn,"start")
	app.start(g)
	var args:=OS.get_cmdline_user_args()
	if args and DisplayServer.get_name()!="headless":
		filming=true
		folder=args[0]
	await record_stage("haven")
	shop("notice")
	await record_stage("board")
	app.command("nearby")
	app.command("contract/accept/registry")
	app.command("contract/map/registry")
	need(app.screen=="chart" and app.ui.atlas_view.objective.at==Jobs.location("warden"),"direction")
	await record_stage("address")
	app.command("back")
	app.command("back")
	shop("warden")
	order("registry","deliver")
	need(g.market.purse==16,"receipt")
	shop("tailor")
	buy("shirt")
	shop("pilot")
	order("letter","accept")
	shop("host")
	order("letter","deliver")
	order("note","accept")
	shop("smith")
	order("note","deliver")
	buy("axe")
	buy("club")
	shop("seller")
	buy("bag.field")
	need(g.skills.rpg.invest("bargain"),"trade talent")
	await record_stage("first equipment")
	outside()
	route(Land.WEST)
	leg(Land.TURN)
	leg(Land.JUNCTION)
	route(Vector2(-16,0))
	harvest()
	need(g.skills.rpg.invest("endurance"),"stat")
	await record_stage("timber and rod")
	fishing()
	await record_stage("kept fish")
	hunt()
	await record_stage("hunt")
	route(Vector2(-16,0))
	route(Land.JUNCTION)
	leg(Land.TURN)
	leg(Land.WEST)
	shop("pilot")
	for item in g.Angling.SPECIES:sell(item)
	shop("tailor")
	buy("armor.cuirass_leather")
	buy("boots")
	if g.market.stalls.tailor.items["armor.hood"]:buy("armor.hood")
	shop("smith")
	buy("sword")
	if g.market.stalls.smith.items["armor.bracers"]:buy("armor.bracers")
	shop("herbalist")
	buy("wrap",5)
	shop("host")
	buy("stew",2)
	need(g.eat("stew"),"food")
	need(g.equip("sword"),"sword")
	need(g.skills.rpg.invest("strength"),"strength")
	g.apply_stats()
	app.scene.update_view(0,false)
	app.refresh_hud()
	app.command("break/open")
	app.command("break/sleep")
	need(app.screen=="rest","night at the inn")
	while app.screen=="rest":
		app._physics_process(.1)
		elapsed+=1.2
	need(g.vitals.fatigue<1.,"recovered")
	await record_stage("prepared")
	shop("notice")
	for job in ["mine_clear","mine_boss","mine_seal"]:order(job,"accept")
	await record_stage("contracts")
	outside()
	route(Land.WEST)
	leg(Land.TURN)
	leg(Land.JUNCTION)
	base=g.depths.DOORS.mine
	route(base+Vector2.RIGHT*3.5)
	await record_stage("mine")
	need(app.slot.write(g)==OK and app.slot.read_game()!=null,"before fight")
	if OS.get_environment("ADVENTURE_COPY"):DirAccess.copy_absolute(app.slot.path,OS.get_environment("ADVENTURE_COPY"))
	frame_limit=2400
	await dungeon()
	leg(Land.JUNCTION)
	leg(Land.TURN)
	leg(Land.WEST)
	shop("warden")
	need(g.inventory.get("seal_mine")==1,"trophy")
	for job in ["mine_clear","mine_boss","mine_seal"]:order(job,"deliver")
	await record_stage("paid")
	shop("smith")
	var coins:=g.market.purse
	sell("ore")
	sell("copper")
	need(g.market.purse>coins,"ores")
	for i in 9600:
		if g.contracts.batch and g.market.stalls.smith.turn:break
		sim(.05)
	need(g.contracts.batch>0 and g.market.stalls.smith.turn>0,"supply")
	await record_stage("new business")
	need(app.slot.write(g)==OK,"save")
	var back:=app.slot.read_game()
	need(back and not app.slot.recovered and g.market.purse==back.market.purse and back.depths.report("mine").clear and back.contracts.rows==g.contracts.rows,"restore")
	print("Adventure22 · ledger ",g.market.purse," · no grants · jobs ",g.contracts.batch," · smith ",g.market.stalls.smith.turn," · ",check_count," stages")
	quit()

func dungeon()->void:
	await tick(5)
	await travel(Vector2(1.3,0))
	await nearby()
	assert(g.depths.active==id)
	base=g.depths.BASE[id]
	await tick(5)
	assert(not app.scene.chunks)
	if id=="mine":
		await travel(Vector2(2,0))
		await skirmish(0)
		await travel(Vector2(11,0))
		await travel(Vector2(11,-5.3))
		await nearby()
		await collect()
		await travel(Vector2(11,0))
		await skirmish(1)
		await travel(Vector2(11,8.5))
		await skirmish(2)
	else:
		await travel(Vector2(0,-2))
		await skirmish(0)
		await travel(Vector2(0,-12))
		await skirmish(1)
		await travel(Vector2(-7,-12))
		await nearby()
		await collect()
		await travel(Vector2(0,-12))
		await skirmish(2)
		await travel(Vector2(10,-12))
	while g.vitals.stamina<g.vitals.max_stamina-1 and not g.encounter.pending:await tick(4)
	await skirmish(3)
	assert(g.depths.report(id).clear and g.inventory.get("seal_"+id)==1)
	if id=="mine":
		await travel(Vector2(18,8.5))
		await travel(Vector2(11,8.5))
		await travel(Vector2(11,0))
	else:
		await travel(Vector2(10,-12))
		await travel(Vector2(0,-12))
	await travel(Vector2.ZERO)
	await nearby()
	assert(not g.depths.active and app.slot.read_game().depths.report(id).clear)
	await tick(8)
