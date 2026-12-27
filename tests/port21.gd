extends SceneTree
## Local, deterministic contract tests. F11 integration exercises the real encounter.
const Main:=preload("res://main.gd")
const Jobs:=preload("res://modules/game/commissions.gd")
const Land:=Jobs.Land
const APPROACH:={"pilot":Vector2(0,1.65),"host":Vector2(0,2.3),"smith":Vector2(.62,1.96),
	"joiner":Vector2(-.46,.12),"tailor":Vector2(0,1.75),"herbalist":Vector2(0,.26),
	"seller":Vector2(0,1.94),"warden":Vector2(.84,-.25),"notice":Vector2(-2.54,0)}
var app:=Main.new()
var g:=Main.Journey.new("Прилив",4,true)

class Journal extends "res://modules/game/commissions.gd":
	var entry:={"cycle":1,"boss":false,"clear":false,"visited":true,"found":false,"remaining":90}
	func report(_g:RefCounted,id:String)->Dictionary:
		return entry if id in GOALS else {}

func _initialize()->void:
	run.call_deferred()

func refresh()->void:
	app.scene.update_view(0,false)
	app.refresh_hud()

func move_in(room:String,local:Vector2)->void:
	var p:Vector3=g.town.transforms[room]*Vector3(local.x,0,local.y)
	var target:=Land.CITY+Vector2(p.x,p.z)
	for i in 80:
		var delta:=target-g.position
		if delta.length()<.04:break
		g.walk(delta.normalized().rotated(PI/4),minf(.05,delta.length()/3.7))
	assert(g.position.distance_to(target)<.06,"blocked "+room+str(local))
	refresh()

func enter(id:String)->void:
	# Each route starts at the actual exterior door. The movie covers travel
	# from the spawn, walking upstairs and back down at the same address.
	var room:String=Jobs.ROOMS[id]
	var at:Vector3=g.town.transforms[room]*g.town.views[room].portals[0].exit
	g.position=Land.CITY+Vector2(at.x,at.z)
	refresh()
	assert(not g.town.walk.room and not g.contracts.neighbor(g))
	assert(not app.scene.residents.actors and not g.contracts.talk(g,id))
	move_in(room,Vector2(0,g.town.walk.plans[room].depth*.5-.61))
	assert(app.scene.residents.actors.size()==1)
	if id=="notice":move_in(room,Vector2.ZERO)
	move_in(room,APPROACH[id])
	assert(g.town.walk.room==room and g.contracts.neighbor(g)==id,id)
	assert(g.contracts.talk(g,id))
	assert(app.ui.focus_key=="speak/"+id,app.ui.focus_key+" expected "+id)
	app.command("nearby")
	assert(app.screen=="orders")
	if id in g.market.STORES:
		app.command("counter")
		assert(app.screen=="shop")
		for key:String in g.market.shelves(g):
			assert(g.market.base(key) in g.Data.TOOLS or key in g.Data.ITEMS)
			assert(g.market.price(g,key,true)>g.market.price(g,key,false))
	app.command("back")
	assert(app.screen=="play")

func cycles()->void:
	var board:=Journal.new()
	g.contracts=board
	enter("notice")
	g.encounter.mode=0
	assert(board.act(g,"accept","mine_clear","notice"))
	assert(not board.act(g,"accept","scout","notice"))
	g.encounter.mode=2
	for id in ["mine_clear","mine_seal","mine_boss"]:
		assert(not board.act(g,"accept",id,"notice"))
	enter("warden")
	assert(board.act(g,"deliver","mine_clear","warden"))
	assert(board.act(g,"deliver","mine_boss","warden"))
	assert(not board.act(g,"deliver","scout","warden"))
	board.entry.boss=true
	assert(board.act(g,"deliver","mine_seal","warden"))
	g.inventory.seal_crypt=1
	assert(board.act(g,"deliver","mine_seal","warden"))
	g.inventory.seal_mine=1
	assert(not board.act(g,"deliver","mine_seal","warden"))
	assert(g.inventory.seal_crypt==1 and not g.inventory.seal_mine)
	g.inventory.erase("seal_crypt")
	g.inventory.erase("seal_mine")
	g.cargo.sync(g.inventory,g.workshop.tools)
	board.entry.clear=true
	assert(not board.act(g,"deliver","mine_clear","warden"))
	assert(not board.act(g,"deliver","mine_boss","warden"))
	var after:=g.market.purse
	var saved:Dictionary=JSON.parse_string(JSON.stringify(board.encode()))
	var next:=Journal.new()
	assert(next.restore(saved))
	next.entry=board.entry.duplicate()
	next.refresh(g)
	assert(next.act(g,"deliver","mine_seal","warden") and g.market.purse==after)
	next.entry.cycle+=1
	next.entry.boss=false
	assert(next.act(g,"deliver","mine_seal","warden") and g.market.purse==after)
	next.refresh(g)
	assert(next.state("mine_seal")==board.AVAILABLE and next.rows.mine_seal.cycle==2)
	g.contracts=next
	enter("notice")
	assert(not next.act(g,"accept","mine_seal","notice"))
	enter("warden")
	assert(next.act(g,"deliver","mine_seal","warden"))
	assert(g.market.purse==after)

func run()->void:
	root.add_child(app)
	app.slot=Main.SaveSlot.new("user://residents21.json")
	app.set_physics_process(false)
	g.guide.configure(false)
	assert(g.origin.begin(g,"haven"))
	app.start(g)
	enter("notice")
	assert(not g.contracts.act(g,"accept","registry","notice"))
	enter("warden")
	assert(not g.contracts.act(g,"deliver","registry","warden"))
	enter("tailor")
	assert(g.market.trade(g,"ore",true,1))
	assert(not g.market.trade(g,"shirt",true,1))
	enter("smith")
	app.command("nearby")
	app.command("counter")
	app.command("trade/buy/axe")
	assert(app.screen=="shop" and not app.visit_error)
	app.command("back")
	assert(g.market.purse==0 and g.inventory.shirt==1 and g.workshop.grade("axe")==0)
	assert(g.market.trade(g,"axe",true,1))
	enter("pilot")
	assert(not g.contracts.act(g,"accept","letter","pilot"))
	enter("host")
	g.inventory.stone=1
	g.inventory.wood=1
	g.cargo.sync(g.inventory,g.workshop.tools)
	assert(g.cargo.cells.size()==g.cargo.slots().size())
	var mass:=g.cargo.mass(g.inventory,g.workshop.tools)
	assert(not g.contracts.act(g,"deliver","letter","host"))
	assert(g.market.purse==16 and g.cargo.mass(g.inventory,g.workshop.tools)==mass)
	assert(g.market.trade(g,"stew",true,1) and g.market.purse==16)
	enter("joiner")
	assert(not g.market.trade(g,"wood",false,1) and g.market.purse==17)
	enter("herbalist")
	assert(not g.market.trade(g,"bait",true,1) and g.market.purse==16)
	enter("seller")
	assert(app.slot.write(g)==OK)
	var saved:=app.slot.read_game()
	assert(saved and not app.slot.recovered and saved.market.purse==16)
	assert(saved.market.stock==g.market.stock and saved.workshop.grade("axe")==0)
	var previous:Dictionary=JSON.parse_string(JSON.stringify(g.market.encode()))
	for key in g.market.EXTRAS:previous.goods.erase(key)
	assert(saved.market.restore(previous) and saved.market.purse==16)
	cycles()
	print("Port21 · 8 indoor NPCs, 7 staffed shops, all doors, full bag payout, sale, tool, reload, dungeon receipt cycle OK")
	app.queue_free()
	await process_frame
	quit()
