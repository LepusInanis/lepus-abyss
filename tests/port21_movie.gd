extends SceneTree
## Real server-free client. After the ordinary haven start every position is reached
## by bounded directional steps, even at a doorway or landing. Day is accelerated
## outside the guild on the return. No quest, currency or inventory mutations.
const Main:=preload("res://main.gd")
const Land:=Main.Journey.Island.Land
var app:=Main.new()
var g:=Main.Journey.new("Латунный компас",4,true)
var directory:=""
var frames:=0

func _initialize()->void:
	run.call_deferred()

func record()->void:
	if directory:
		await RenderingServer.frame_post_draw
		var image:=root.get_texture().get_image()
		assert(image.save_jpg(directory.path_join("p%04d.jpg"%frames),.91)==OK)
	else:
		await process_frame
	frames+=1

func hold(n:int)->void:
	for i in n:
		if app.screen=="play":app.scene.update_view(.1,false)
		await record()

func walk_to(p:Vector2)->void:
	for i in 72:
		if g.position.distance_to(p)<.045:break
		for n in 2:
			var diff:=p-g.position
			if diff.length()<.035:break
			g.walk(diff.normalized().rotated(PI/4),minf(.05,diff.length()/3.7))
		g.advance_time(.1,true)
		app.scene.update_view(.1,true)
		app.refresh_hud()
		await record()
	if g.position.distance_to(p)>.075:
		push_error("Blocked at "+str(g.position)+" toward "+str(p))
		quit(2)
		return
	app.refresh_hud()

func guild(x:float,z:float)->void:
	var t:Vector3=g.town.transforms.guild*Vector3(x,0,z)
	await walk_to(Land.CITY+Vector2(t.x,t.z))

func run()->void:
	app.slot=Main.SaveSlot.new("user://port21.json")
	g.guide.configure(false)
	assert(g.origin.begin(g,"haven"))
	root.add_child(app)
	app.set_physics_process(false)
	app.settings.activate(2)
	app.settings.weather=1
	app.settings.views[0]=Vector3(-45,48,13.2)
	app.settings.views[1]=Vector3(-45,57,10.)
	app.settings.style_mode=2
	app.start(g)
	if DisplayServer.get_name()!="headless" and OS.get_cmdline_user_args():
		directory=OS.get_cmdline_user_args()[0]
		assert(DirAccess.dir_exists_absolute(directory))
	assert(g.market.purse==0 and not g.cargo.cells)
	await hold(6)
	for point in [Vector2(-4,4), Vector2(-4,-6), Vector2(0,-10)]:
		await walk_to(Land.CITY+point)
	assert(not app.scene.residents.actors)
	await guild(0,3.12)
	assert(g.town.walk.room=="guild" and app.scene.port.active=="guild")
	await guild(0,0)
	await guild(-2.54,0)
	assert(app.ui.focus_key=="speak/notice",app.ui.focus_key)
	await hold(7)
	app.command("nearby")
	assert(app.screen=="orders")
	await hold(11)
	app.command("contract/accept/registry")
	assert(g.contracts.state("registry")==1)
	await hold(8)
	app.command("back")
	await guild(.84,-.25)
	assert(app.ui.focus_key=="speak/warden",app.ui.focus_key)
	await hold(6)
	app.command("nearby")
	await hold(8)
	app.command("contract/deliver/registry")
	assert(g.market.purse==16 and g.contracts.state("registry")==2)
	app.command("contract/deliver/registry")
	assert(g.market.purse==16)
	await hold(11)
	app.command("back")
	app.command("pack")
	await hold(10)
	app.command("back")
	await guild(0,3.14)
	await guild(3.25,3.14)
	await guild(3.25,-3.12)
	assert(g.town.walk.level==1 and not app.scene.residents.actors)
	assert(app.slot.write(g)==OK)
	var restored:=app.slot.read_game()
	assert(restored.town.walk.level==1 and restored.market.purse==16 and not app.slot.recovered)
	assert(restored.contracts.act(restored,"deliver","registry","warden"))
	print("Guild · ",frames," · floor and receipt restored")
	for i in 16:
		app.scene.views[1].x+=3.
		app.scene.update_view(.1,false)
		await record()
	await guild(3.25,3.14)
	await guild(0,3.14)
	await guild(0,6.2)
	assert(not g.town.walk.room and app.scene.port.active=="" and not app.scene.residents.actors)
	for i in 32:
		g.clock=lerpf(.39,.91,(i+1)/32.)
		app.scene.views[0].x+=1.6
		app.scene.update_view(.1,false)
		app.refresh_hud()
		await record()
	await walk_to(Land.CITY+Vector2(4,-6))
	await hold(6)
	print("Port21 OK · ",frames," frames · walk, board, payment, wallet, stairs, disk, exit, dusk")
	app.queue_free()
	await process_frame
	quit()
