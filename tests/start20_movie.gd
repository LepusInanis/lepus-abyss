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
	var target:=Jobs.location(who)+Vector2(1,0)
	for p in Paths.route(g,target):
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
	assert(g.contracts.neighbor(g)==who,who)
	await frames(7)
	await act("nearby",9)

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
	await act("nearby",12)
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
