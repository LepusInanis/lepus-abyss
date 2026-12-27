extends "res://tests/promenade23.gd"
## Main controller, client scene, ordinary game start and save. No grants,
## teleports or writes to stages. Walk for at most 50 ms per
## step. Default movie is a time lapse: sample one walking frame per five
## simulation batches and the end of each leg. Pass "full" after the capture
## directory for all frames (up to 2–3 m per batch). Hold UI for reading.
const Paths:=preload("res://tests/path16.gd")
var walked:=0.
var duration:=0.
var failed:=false

func step_to(p:Vector2,steps:int)->void:
	if failed:return
	for i in 240:
		if g.position.distance_to(p)<.042:break
		var elapsed:=0.
		var old:=g.position
		for j in steps:
			var diff:=p-g.position
			if diff.length()<.04:break
			var dt:=minf(.05,diff.length()/3.7)
			var start:=g.position
			g.walk(diff.normalized().rotated(PI/4),dt)
			g.advance_time(dt,true)
			walked+=g.position.distance_to(start)
			duration+=dt
			elapsed+=dt
		if old.distance_to(g.position)<.001:break
		app.scene.update_view(elapsed,true)
		app.refresh_hud()
		if not directory or "full" in OS.get_cmdline_user_args() or i%5==4 or g.position.distance_to(p)<.042:
			await record()
	if g.position.distance_to(p)>.08:
		printerr("Blocked ",g.position," to ",p," in ",g.town.walk.room)
		failed=true
		quit(2)
	app.refresh_hud()

func station(house:String,at:Vector2)->Vector2:
	var point:Vector3=g.town.transforms[house]*Vector3(at.x,0,at.y)
	return coast.CITY+Vector2(point.x,point.z)

func step_out(house:String)->void:
	var z:float=g.town.walk.plans[house].depth*.5
	if house=="guild":await step_to(station(house,Vector2.ZERO),4)
	await step_to(station(house,Vector2(0,z-.68)),4)
	await step_to(station(house,Vector2(0,z+2.25)),5)
	assert(not g.town.walk.room)

func approach(house:String)->void:
	var z:float=g.town.walk.plans[house].depth*.5
	var at:=station(house,Vector2(0,z+2.25))
	for p:Vector2 in Paths.route(g,at):await step_to(p,6)
	await step_to(at,6)
	await step_to(station(house,Vector2(0,z-.68)),4)
	assert(g.town.walk.room==house,house)
	if house=="guild":await step_to(station(house,Vector2.ZERO),4)

func converse(id:String,at:Vector2)->void:
	await step_to(station(g.contracts.ROOMS[id],at),3)
	assert(app.ui.focus_key=="speak/"+id,app.ui.focus_key)
	await hold(3)
	app.command("nearby")
	assert(app.screen=="orders" and app.ui.client==id,id)
	print("VISIT ",id," ",frames," · ",g.market.purse)

func still(n:int,id:String)->void:
	if directory:
		await RenderingServer.frame_post_draw
		var snapshot:=root.get_texture().get_image()
		var first:=directory.path_join("p%04d.jpg"%frames)
		assert(snapshot.save_jpg(first,.92)==OK)
		for i in range(1,n):
			var copy:=directory.path_join("p%04d.jpg"%(frames+i))
			var linked:=OS.has_feature("linux") and DirAccess.open(directory).create_link(first,copy)==OK
			if not linked:assert(snapshot.save_jpg(copy,.92)==OK)
		frames+=n
	else:
		await process_frame
		frames+=n
	print("CARD ",frames-n," ",id," · ",g.contracts.tracking," · ",g.market.purse)

func view_order(id:String,show_map:bool)->void:
	app.command("contract/view/"+id)
	assert(app.ui.highlighted_order==id)
	await still(16,id)
	if show_map:
		app.command("contract/map/"+id)
		assert(app.screen=="chart" and g.contracts.tracking==id)
		await still(14,"chart "+id)
		app.command("back")
		assert(app.screen=="orders")

func logbook()->void:
	app.command("pause")
	assert(app.screen=="pause")
	app.command("orders")
	assert(app.screen=="orders" and app.ui.client=="")

func close_book()->void:
	app.command("back")
	if app.screen=="pause":app.command("resume")
	assert(app.screen=="play")

func run()->void:
	app.slot=Main.SaveSlot.new("user://marks23.json")
	g=Main.Journey.new("Лебедь",7,true)
	coast=g.island.land
	g.guide.configure(false)
	g.vitals.mode=0
	g.encounter.mode=0
	assert(g.origin.begin(g,"haven"))
	root.add_child(app)
	app.set_physics_process(false)
	app.settings.activate(1)
	app.settings.weather=1
	app.settings.views[0]=Vector3(-37,52,15.2)
	app.settings.views[1]=Vector3(-45,57,10.)
	app.settings.style_mode=2
	app.start(g)
	if DisplayServer.get_name()!="headless" and OS.get_cmdline_user_args():
		directory=OS.get_cmdline_user_args()[0]
		assert(DirAccess.make_dir_recursive_absolute(directory)==OK)
	assert(g.market.purse==0 and not g.cargo.cells)
	await hold(4)
	await approach("guild")
	await converse("notice",Vector2(-2.54,0))
	app.command("contract/accept/registry")
	await still(8,"registry")
	close_book()
	await converse("warden",Vector2(.84,-.25))
	app.command("contract/deliver/registry")
	assert(g.market.purse==16 and g.skills.rpg.standing.harbour==2)
	await still(9,"registry paid")
	close_book()
	await converse("notice",Vector2(-2.54,0))
	await view_order("survey",false)
	app.command("contract/accept/survey")
	assert(g.contracts.state("survey")==1)
	await still(9,"survey accepted")
	await view_order("lantern",false)
	app.command("contract/far/lantern")
	assert(g.contracts.rows.lantern.far and g.contracts.tracking=="lantern")
	await view_order("lantern",true)
	close_book()
	await step_out("guild")
	await approach("fishery")
	await converse("pilot",Vector2(0,1.65))
	assert(g.contracts.rows.lantern.stage==1)
	await view_order("lantern",true)
	close_book()
	await step_out("fishery")
	for point:Vector2 in Paths.route(g,coast.WEST):await step_to(point,7)
	await step_to(coast.WEST,7)
	print("CITY LEAVE ",frames," · ",g.position," · ",g.clock)
	app.scene.views[0]=Vector3(-28,49,17.)
	await step_to(coast.TURN,10)
	await step_to(coast.JUNCTION,18)
	for i in 3:await step_to(coast.streets[i],11)
	await inspect_now()
	await inspect_now()
	assert(g.contracts.ready(g,"lantern") and g.contracts.rows.survey.stage==1)
	await hold(4)
	logbook()
	await view_order("lantern",false)
	await view_order("survey",true)
	close_book()
	var copy:=app.slot.read_game()
	assert(copy and copy.contracts.rows.survey.stage==1 and copy.contracts.target(copy).radius==20.)
	app.scene.views[0]=Vector3(-43,47,14.8)
	for i in range(3,5):await step_to(coast.streets[i],10)
	await step_to(coast.spurs[1],11)
	await step_to(coast.RUIN,5)
	await inspect_now()
	assert(g.contracts.ready(g,"survey"))
	print("RUINS ",frames," · ",g.position," · ",g.clock)
	await hold(7)
	logbook()
	await view_order("survey",true)
	close_book()
	await step_to(coast.spurs[1],9)
	app.scene.views[0]=Vector3(-36,50,17.)
	for i in range(4,-1,-1):await step_to(coast.streets[i],14)
	await step_to(coast.JUNCTION,14)
	await step_to(coast.TURN,19)
	await step_to(coast.WEST,10)
	print("RETURN ",frames," · ",g.position," · ",g.clock)
	app.scene.views[0]=Vector3(-37,52,15.2)
	await approach("guild")
	await converse("warden",Vector2(.84,-.25))
	await view_order("survey",false)
	app.command("contract/deliver/survey")
	assert(g.market.purse==58 and g.contracts.state("survey")==2)
	await still(13,"survey paid")
	await view_order("lantern",false)
	app.command("contract/deliver/lantern")
	assert(g.market.purse==88 and g.contracts.state("lantern")==2)
	await still(17,"lantern paid")
	copy=app.slot.read_game()
	assert(copy and copy.market.purse==88 and copy.contracts.rows==g.contracts.rows)
	assert(copy.contracts.act(copy,"deliver","survey","warden") and copy.contracts.act(copy,"deliver","lantern","warden"))
	print("MARKS ",frames," · ",walked," m · ",duration," s · ",copy.market.purse," coins · reputation ",copy.skills.rpg.standing.harbour)
	app.queue_free()
	await process_frame
	quit(int(failed))
