extends SceneTree
## Isolated user:// profile. Real new world → creator → job → shop → hero.
## No positions, quest state, inventory or character stats assigned by this test.
const Main:=preload("res://main.gd")
const Paths:=preload("res://tests/path16.gd")
const Jobs:=preload("res://modules/game/commissions.gd")
var app:=Main.new()
var folder:=""
var n:=0

func _initialize()->void:
	run.call_deferred()

func frames(count:int)->void:
	for i in count:
		if app.screen=="play":app.scene.update_view(.1,false)
		await process_frame
		if folder:
			await RenderingServer.frame_post_draw
			assert(root.get_texture().get_image().save_jpg(folder.path_join("s%04d.jpg"%n),.91)==OK)
		n+=1

func act(key:String,t:int=10)->void:
	app.command(key)
	await frames(t)
	print(n," ",key," → ",app.screen)

func approach(who:String)->void:
	var g:=app.game
	var route:=PackedVector2Array()
	if g.town.walk.room:
		var out:String=g.town.walk.room
		route.append(local(g,out,Vector3(0,0,g.town.walk.plans[out].depth*.5-.62)))
		route.append(local(g,out,g.town.views[out].portals[0].exit))
		await travel(route)
	var id:String=Jobs.ROOMS[who]
	var target:=local(g,id,g.town.views[id].portals[0].exit)
	route=Paths.route(g,target)
	route.append(target)
	route.append(local(g,id,Vector3(0,0,g.town.walk.plans[id].depth*.5-.62)))
	if who=="seller":route.append(local(g,id,Vector3(0,0,1.96)))
	await travel(route)
	assert(g.contracts.neighbor(g)==who,who)
	await frames(7)
	await act("nearby",9)

func local(g:Main.Journey,id:String,p:Vector3)->Vector2:
	var t:Vector3=g.town.transforms[id]*p
	return g.island.land.CITY+Vector2(t.x,t.z)

func travel(route:PackedVector2Array)->void:
	var g:=app.game
	for p in route:
		for i in 160:
			if g.position.distance_to(p)<.055:break
			for j in 2:
				var step:=p-g.position
				if step.length()<.04:break
				g.walk(step.normalized().rotated(PI/4),minf(.05,step.length()/3.7))
			g.advance_time(.1,true)
			app.scene.update_view(.1,true)
			app.refresh_hud()
			await process_frame
			if folder:
				await RenderingServer.frame_post_draw
				assert(root.get_texture().get_image().save_jpg(folder.path_join("s%04d.jpg"%n),.91)==OK)
			n+=1
		assert(g.position.distance_to(p)<.1,str(g.position))

func run()->void:
	if DisplayServer.get_name()!="headless":folder=OS.get_cmdline_user_args()[0]
	root.add_child(app)
	app.set_physics_process(false)
	app.settings.views[0]=Vector3(-18,44,8.6)
	await act("new",3)
	app.ui.field.text="Ветер гавани"
	await frames(11)
	for i in 3:await act("origin/prev",13)
	assert(app.ui.story=="haven")
	await act("start",14)
	assert(app.screen=="creator")
	app.finish_creator(app.creator.look)
	await frames(13)
	assert(app.game.origin.id=="haven" and app.game.cargo.mass(app.game.inventory,{})==0)
	await approach("pilot")
	await act("contract/accept/letter",9)
	await act("back",5)
	await approach("host")
	await act("contract/deliver/letter",13)
	assert(app.game.market.purse==16)
	await act("back",4)
	await approach("seller")
	await act("counter")
	await act("trade/buy/shirt")
	await act("trade/buy/boots")
	assert(not app.game.market.purse and app.game.inventory.shirt==1 and app.game.inventory.boots==1)
	await act("back",4)
	await act("break/open",9)
	for item:String in ["shirt","boots"]:
		await act("loadout/"+item,8)
		await act("dress/"+item,8)
		await act("hero/stats",10)
	assert(app.game.cargo.worn.feet=="boots" and app.game.cargo.worn.outfit=="shirt")
	assert(app.slot.read_game().cargo.worn==app.game.cargo.worn)
	await act("resume",13)
	print("Start20 OK ",n," · 0 → 16 → 0, shirt and boots")
	app.queue_free()
	await process_frame
	quit()
