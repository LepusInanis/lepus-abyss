extends SceneTree
## Client input fixture. A draconid courier has money and a delivery of spare
## clothing. Place him on the doorstep, then enter on foot. Each purchase
## debits the finite counter. Advance ship schedules only before frame zero.
const Main:=preload("res://main.gd")
const Land:=Main.Journey.Island.Land
var app:=Main.new()
var g:=Main.Journey.new("Соляная гряда",5,true)
var directory:=""
var frames:=0
var frame_sec:=.125

func _initialize()->void:
	run.call_deferred()

func hold(n:int)->void:
	if not directory:
		await process_frame
		return
	for i in n:
		if app.screen=="play":app.scene.update_view(frame_sec,false)
		await RenderingServer.frame_post_draw
		var image:=root.get_texture().get_image()
		assert(image.save_jpg(directory.path_join("p%04d.jpg"%frames),.895)==OK)
		frames+=1

func action(op:String,n:int=9)->void:
	app.command(op)
	print("fitting ",frames," · ",op," → ",app.screen)
	await hold(n)

func look()->void:
	await action("break/open",4)
	var hero:=app.ui.frame.find_child("DressedHero",true,false) as TextureRect
	assert(hero)
	for i in 16:
		hero.set("zoom",1.24)
		hero.set("yaw",-.72+.084*i)
		hero.call("refresh")
		await hold(1)
	await action("resume",5)

func slot(id:String)->String:
	for addr:String in g.cargo.cells:
		if g.cargo.cells[addr][0]==id:return addr
	return ""

func drag(src:String,dst:String)->void:
	await process_frame
	for down in [true,false]:
		var e:=InputEventScreenTouch.new()
		e.pressed=down
		e.position=app.ui.boxes[src if down else dst].get_global_rect().get_center()
		root.push_input(e,true)
	await hold(9)

func enter(at:Vector2)->void:
	var t:Vector3=g.town.transforms.forge*Vector3(at.x,0,at.y)
	var p:=Land.CITY+Vector2(t.x,t.z)
	for i in 36:
		if g.position.distance_to(p)<.05:break
		for n in 2:
			var diff:=p-g.position
			if diff.length()<.035:break
			g.walk(diff.normalized().rotated(PI/4),minf(.05,diff.length()/3.7))
		app.scene.update_view(.1,true)
		app.refresh_hud()
		await hold(1)
	assert(g.position.distance_to(p)<.08)

func run()->void:
	if DisplayServer.get_name()!="headless" and OS.get_cmdline_user_args():directory=OS.get_cmdline_user_args()[0]
	app.slot=Main.SaveSlot.new("user://fitting23.json")
	g.guide.configure(false)
	g.encounter.mode=2
	g.vitals.mode=1
	g.identity.race="draconid"
	g.identity.appearance=VDRaces.default_appearance(&"draconid")
	g.identity.style.layers=true
	g.market.purse=420
	g.vitals.food=63
	g.inventory.merge({"berry":3,"armor.gambeson":1,"armor.sandals":1,"armor.cloak":1,"bag.pouch":1})
	g.cargo.sync(g.inventory,g.workshop.tools)
	for i in 360:
		if g.market.stalls.smith.items.steel_sword:break
		g.market.advance(24.)
	assert(g.market.stalls.smith.items.steel_sword==1)
	var door:Vector3=g.town.transforms.forge*g.town.views.forge.portals[0].exit
	g.position=Land.CITY+Vector2(door.x,door.z)
	g.island.stream_around(g.position)
	root.add_child(app)
	app.set_physics_process(false)
	app.settings.activate(1)
	app.settings.weather=1
	app.start(g)
	await hold(7)
	await look()
	await enter(Vector2(0,g.town.walk.plans.forge.depth*.5-.61))
	await enter(Vector2(.62,1.96))
	assert(g.contracts.neighbor(g)=="smith")
	await action("nearby")
	await action("counter")
	assert(app.screen=="shop")
	for key:String in ["copper_sword","steel_sword","armor.helm","axe1"]:
		var shop:=g.market
		var coins:=shop.purse
		var qty:int=shop.stalls.smith.items[key]
		var ask:=shop.price(g,key,true)
		app.ui.trade_scroll=maxi(0,shop.shelves(g).find(key)*112)
		await action("info/"+key,16)
		assert(shop.purse==coins and shop.stalls.smith.items[key]==qty)
		await action("trade/buy/"+key,8)
		assert(shop.purse==coins-ask and shop.stalls.smith.items[key]==qty-1)
	await action("back",5)
	await action("pack")
	for item:String in ["armor.gambeson","armor.helm","armor.sandals","bag.pouch"]:
		await action("cell/"+slot(item),8)
		if item=="armor.gambeson":await drag(slot(item),"wear:chest")
		else:await action("outfit",5)
		assert(item in g.cargo.worn.values())
	await action("cell/"+slot("axe"))
	await drag(slot("axe"),"pin:4")
	assert(g.hotbar[4]=="axe")
	await action("cell/"+slot("axe"),5)
	await action("quick_equip",5)
	assert(g.hand=="axe")
	await action("cell/"+slot("berry"))
	await action("use")
	assert(g.inventory.berry==2 and g.vitals.food>63)
	await action("cell/"+slot("copper_sword"))
	await action("quick_equip")
	await action("cell/"+slot("steel_sword"),13)
	await action("quick_equip",5)
	await action("resume")
	assert(g.hand=="steel_sword" and g.workshop.grade("axe")==1)
	await look()
	await action("pack")
	for dest:String in ["head","chest","feet"]:
		await action("cell/wear:"+dest,8)
		await action("unequip",6)
		assert(not dest in g.cargo.worn)
	await action("resume",4)
	await look()
	var restored:=app.slot.read_game()
	assert(restored and restored.hand==g.hand and restored.cargo.worn==g.cargo.worn and restored.market.purse==g.market.purse)
	print("Fitting23 OK · frames ",frames," · cash ",g.market.purse)
	app.free()
	quit()
