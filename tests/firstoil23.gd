extends "res://tests/foundry23_movie.gd"
## Walk from the standard haven start. Every item comes from trade and
## each coin from commissioned deliveries. No fixture or world mutations.
const PLAN := {
	"base":Vector2.ZERO, "wall":Vector2(0,-1), "roof":Vector2.ZERO,
	"lab":Vector2(-1,1), "chest":Vector2(1,1)
}
const OIL := "elixir.edge.prime"
var road:=preload("res://tests/apprentice23.gd").new()
var g:=road.g
var coast:=g.island.land
var walked:=0.
var span:=0.

func shot(n:=1)->void:
	var path:=""
	if folder:
		await RenderingServer.frame_post_draw
		path=folder.path_join("w%04d.jpg"%number)
		assert(root.get_texture().get_image().save_jpg(path,.88)==OK)
		for i in range(1,n):
			assert(DirAccess.copy_absolute(path,folder.path_join("w%04d.jpg"%(number+i)))==OK)
	else:
		await process_frame
	number+=n

func frames(n:int)->void:
	for i in maxi(1,ceili(n*.5)):
		app._physics_process(.1)
		await process_frame
		await shot()

func walk(to:Vector2)->void:
	for i in 2000:
		var diff:=to-g.position
		if diff.length()<.042:return
		var previous:=g.position
		var dt:=minf(.05,diff.length()/3.7)
		g.walk(diff.normalized().rotated(PI/4),dt)
		g.advance_time(dt,true)
		walked+=g.position.distance_to(previous)
		span+=dt
		if span>.81:
			app.scene.update_view(.2,true)
			app.refresh_hud()
			await shot()
			span=0.
		if g.position.distance_to(previous)<.0001:break
	assert(false,"blocked "+str(g.position)+" toward "+str(to))

func route(to:Vector2)->void:
	for point in road.Paths.route(g,to):await walk(point)
	await walk(to)

func leave()->void:
	if app.screen!="play":app.command("back")
	var house:=g.town.walk.room
	if not house:return
	if house=="guild":await walk(road.station("guild",Vector2.ZERO))
	await walk(road.stoop(house,-.68))
	await walk(road.stoop(house,2.25))

func speak(who:String)->void:
	if app.screen!="play":app.command("back")
	var house:String=g.contracts.ROOMS[who]
	if g.town.walk.room!=house:
		await leave()
		await route(road.stoop(house,2.25))
		await walk(road.stoop(house,-.68))
	if house=="guild":await walk(road.station("guild",Vector2.ZERO))
	await walk(road.station(house,road.APPROACH[who]))
	app.scene.update_view(.1,false)
	app.refresh_hud()
	await frames(2)
	print("Talk ",who," · ",g.position," · ",number," · ",app.ui.focus_key)
	assert(app.ui.focus_key=="speak/"+who,app.ui.focus_key)
	app.command("nearby")
	assert(app.screen=="orders")

func contract(id:String,op:="accept")->void:
	app.command("contract/view/"+id)
	await shot(4)
	app.command("contract/"+op+"/"+id)
	assert(g.contracts.state(id)==(1 if op=="accept" else 2),id)
	await shot(4)

func purchase(key:String,n:=1)->void:
	if app.screen=="orders":app.command("counter")
	assert(app.screen=="shop")
	app.ui.trade_scroll=maxi(0,g.market.shelves(g).find(key)*112-104)
	while app.ui.trade_amount!=n:
		app.command("batch/"+("plus" if n>app.ui.trade_amount else "minus"))
	app.command("info/"+key)
	await process_frame
	await shot(4)
	app.command("trade/buy/"+key)
	assert(g.inventory.get(key,0)==n,key)
	await shot(4)

func slot_of(id:String)->String:
	for addr:String in g.cargo.cells:
		if g.cargo.cells[addr][0]==id:return addr
	return ""

func setup_laboratory(at:Vector2)->void:
	await route(at)
	await frames(4)
	assert(not g.sheltered() and not g.site.parts)
	for id:String in PLAN:
		app.book("build",id)
		await shot(3)
		app.command("preview")
		app.cursor=at+PLAN[id]
		app.refresh_ghost()
		assert(not app.ui.primary.disabled,app.ui.details.text)
		await frames(5)
		app.command("confirm")
		await frames(10)
		app.command("cancel")
		assert(g.site.parts.back().kind==id)
		await frames(3)
		print("Built ",id," · ",number)
	assert(g.sheltered() and g.station_ready("lab") and g.Yard.grade(g,"lab")==1)
	app.open_loot("chest/4")
	await shot(3)
	for id:String in ["fat","scale"]:
		app.command("drag/"+slot_of(id)+"/box:"+("0" if id=="fat" else "1"))
		assert(not g.inventory.get(id,0))
		await shot(4)
	app.command("back")
	app.book("craft","brew_edge")
	assert(not g.Yard.supplies(g,"brew_edge",false))
	await shot(6)
	app.command("workshop_supply")
	assert(g.inventory.fat==1 and g.inventory.scale==1 and not g.site.parts[4].box)
	await shot(6)
	await brew("brew_edge",false)
	app.command("cargo")
	app.command("cell/"+slot_of(OIL))
	await shot(7)
	app.command("use")
	assert(g.elixirs.power("edge")==2)
	await shot(4)
	app.command("back")
	await frames(10)
	var saved:=app.slot.read_game()
	assert(saved and saved.elixirs.power("edge")==2 and saved.sheltered())
	assert(saved.Yard.grade(saved,"lab")==1 and saved.market.purse==18)
	assert(saved.elixirs.records.edge==100 and saved.site.parts.size()==5)
	print("FirstOil23 · ",number," frames · ",roundi(walked)," m · ",g.market.purse," coins left · ",g.elixirs.status())

func run()->void:
	var args:=OS.get_cmdline_user_args()
	if args:folder=args[0]
	VDQuality.simulate_mobile=true
	app.slot=Main.SaveSlot.new("user://first-oil-%d.json"%randi())
	root.add_child(app)
	app.set_physics_process(false)
	app.settings.quality=0
	app.settings.detailed=false
	var layer:=CanvasLayer.new()
	root.add_child(layer)
	layer.layer=124
	layer.add_child(dot)
	dot.mouse_filter=Control.MOUSE_FILTER_IGNORE
	dot.color=Color(1,1,1,.62)
	dot.size=Vector2(24,24)
	dot.hide()
	g.guide.configure(false)
	g.vitals.mode=0
	g.encounter.mode=0
	assert(g.origin.begin(g,"haven"))
	app.start(g)
	print("FirstOil23 start")
	assert(not g.market.purse and not g.cargo.cells and not g.workshop.tools and not g.cargo.worn)
	await frames(6)
	app.command("cargo")
	await shot(6)
	app.command("back")
	await speak("notice")
	for id:String in ["registry","dispatch","lantern"]:await contract(id)
	await speak("warden")
	await contract("registry","deliver")
	await speak("tailor")
	await contract("dispatch","deliver")
	await leave()
	await route(coast.WEST)
	app.refresh_hud()
	app.command("nearby")
	var lamp:=g.contracts.field_case(g,"lantern")
	assert(app.screen=="orders" and lamp)
	await frames(9)
	app.command("inspection/lantern/1/%d"%lamp.solution)
	assert(g.contracts.ready(g,"lantern"))
	await frames(4)
	await speak("warden")
	await contract("lantern","deliver")
	await speak("pilot")
	await contract("letter")
	await speak("host")
	await contract("letter","deliver")
	await contract("note")
	await speak("smith")
	await contract("note","deliver")
	assert(g.market.purse==71)
	app.command("back")
	await walk(g.position+Vector2.UP*.58)
	await frames(3)
	assert(g.Yard.borrowed(g,"forge"))
	app.open_station("forge")
	assert(app.screen=="pack" and not g.station_ready("forge") and not g.begin_order("socket_axe"))
	await shot(8)
	app.command("resume")
	await speak("herbalist")
	await purchase("fat")
	await purchase("scale")
	await speak("seller")
	await purchase("wood",8)
	await purchase("stone",5)
	assert(g.market.purse==18)
	await leave()
	await route(coast.WEST)
	await walk(coast.TURN)
	await walk(Vector2(-64,coast.CITY.y))
	await setup_laboratory(Vector2(-68,-140))
	app.free()
	layer.free()
	quit()
