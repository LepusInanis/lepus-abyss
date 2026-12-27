extends "res://tests/orders22_movie.gd"
## One uninterrupted start-to-shopping sequence. No accelerated calendar.
const Jobs:=preload("res://modules/game/commissions.gd")
const Paths:=preload("res://tests/path16.gd")
const Approach:=preload("res://tests/port21.gd").APPROACH
var room:=""

func local(house:String,at:Vector2)->Vector2:
	var world:Vector3=g.town.transforms[house]*Vector3(at.x,0,at.y)
	return Land.CITY+Vector2(world.x,world.z)

func door(house:String)->Vector2:
	var p:Vector3=g.town.views[house].portals[0].exit
	return local(house,Vector2(p.x,p.z))

func stoop()->Vector2:
	return local(room,Vector2(0,g.town.walk.plans[room].depth*.5-.61))

func act(key:String,count:=8)->void:
	app.command(key)
	await hold(count)

func leave()->void:
	if not room:return
	if room=="guild":await guild(0,0)
	await walk_to(stoop())
	await walk_to(door(room))
	assert(not g.town.walk.room)
	room=""

func visit(who:String)->void:
	var house:String=Jobs.ROOMS[who]
	if room!=house:
		await leave()
		var path:=Paths.route(g,door(house))
		assert(path)
		for at in path: await walk_to(at)
		await walk_to(door(house))
		room=house
		await walk_to(stoop())
	if room=="guild": await guild(0,0)
	await walk_to(local(room,Approach[who]))
	assert(g.contracts.talk(g,who))
	print("Morning ",frames," ",who," ",g.market.purse)
	await hold(4)
	await act("nearby",6)
	assert(app.screen=="orders")

func job(key:String,op:String,expected:int)->void:
	await act("contract/view/"+key,11)
	await act("contract/"+op+"/"+key,10)
	assert(g.contracts.state(key)==expected)
	if op=="accept":
		await act("contract/map/"+key,14)
		assert(app.screen=="chart")
		await act("back",4)
	await act("back",4)

func run()->void:
	app.slot=Main.SaveSlot.new("user://firstday22.json")
	g.guide.configure(false)
	g.encounter.mode=2
	assert(g.origin.begin(g,"haven"))
	root.add_child(app)
	app.set_physics_process(false)
	VDQuality.simulate_mobile=true
	app.settings.activate(3)
	app.settings.weather=1
	app.settings.views[0]=Vector3(-45,48,12.)
	app.settings.views[1]=Vector3(-45,51,9.)
	app.start(g)
	if DisplayServer.get_name()!="headless" and OS.get_cmdline_user_args():
		directory=OS.get_cmdline_user_args()[0]
	assert(not g.market.purse and not g.cargo.cells)
	await hold(10)
	await visit("notice")
	await job("registry","accept",Jobs.ACCEPTED)
	await visit("warden")
	await job("registry","deliver",Jobs.DONE)
	assert(g.market.purse==16)
	await visit("tailor")
	await act("counter",12)
	await act("trade/buy/shirt",11)
	await act("trade/buy/boots",10)
	assert(not g.market.purse and g.inventory.shirt and g.inventory.boots)
	await act("back",4)
	await act("break/open",5)
	for item in ["shirt","boots"]:
		await act("loadout/"+item)
		await act("dress/"+item)
	await act("resume",5)
	assert(g.cargo.worn.get("outfit")=="shirt" and app.screen=="play")
	await visit("pilot")
	await job("letter","accept",Jobs.ACCEPTED)
	await visit("host")
	await job("letter","deliver",Jobs.DONE)
	assert(g.market.purse==16)
	await visit("smith")
	await act("counter",13)
	await act("trade/buy/axe",14)
	await act("back",8)
	await leave()
	await hold(12)
	assert(g.market.purse==8 and g.workshop.grade("axe")==0)
	assert(app.slot.write(g)==OK and app.slot.read_game().market.purse==8)
	print("Morning22 OK ",frames)
	app.free()
	quit()
