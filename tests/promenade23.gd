extends SceneTree
## Real server-free client. After the ordinary haven start every position is reached
## by bounded directional steps, even at a doorway or landing. Day is accelerated
## outside the guild on the return. No quest, currency or inventory mutations.
const Main:=preload("res://main.gd")

var app:=Main.new()
var g:=Main.Journey.new("Латунный компас",6,true)
var coast:=g.island.land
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

func inspect_now()->void:
	app.refresh_hud()
	var id:=g.contracts.field_near(g)
	var job:=g.contracts.field_case(g,id)
	assert(job and g.contracts.rows[id].stage==job.stage)
	assert(app.ui.focus_key=="inspect/"+id)
	app.command("nearby")
	assert(app.screen=="orders")
	await hold(13)
	app.command("inspection/%s/%d/%d"%[id,job.stage,(job.solution+1)%3])
	assert(g.contracts.rows[id].stage==job.stage)
	await hold(6)
	app.command("inspection/%s/%d/%d"%[id,job.stage,job.solution])
	assert(g.contracts.rows[id].stage==job.stage+1 and app.screen=="play")
	await hold(7)

func walk_to(p:Vector2)->void:
	for i in 180:
		if g.position.distance_to(p)<.045:break
		for n in 3:
			var diff:=p-g.position
			if diff.length()<.035:break
			g.walk(diff.normalized().rotated(PI/4),minf(.05,diff.length()/3.7))
		g.advance_time(.15,true)
		app.scene.update_view(.15,true)
		app.refresh_hud()
		await record()
	if g.position.distance_to(p)>.075:
		push_error("Blocked at "+str(g.position)+" toward "+str(p))
		quit(2)
		return
	app.refresh_hud()

func guild(x:float,z:float)->void:
	var t:Vector3=g.town.transforms.guild*Vector3(x,0,z)
	await walk_to(coast.CITY+Vector2(t.x,t.z))

func run()->void:
	app.slot=Main.SaveSlot.new("user://promenade23.json")
	g.guide.configure(false)
	assert(g.origin.begin(g,"haven"))
	root.add_child(app)
	app.set_physics_process(false)
	app.settings.activate(1)
	app.settings.weather=1
	app.settings.views[0]=Vector3(-36,50,16.2)
	app.settings.views[1]=Vector3(-45,57,10.)
	app.settings.style_mode=2
	app.start(g)
	if DisplayServer.get_name()!="headless" and OS.get_cmdline_user_args():
		directory=OS.get_cmdline_user_args()[0]
		assert(DirAccess.dir_exists_absolute(directory))
	assert(g.market.purse==0 and not g.cargo.cells)
	await hold(6)
	for point in [Vector2(-4,4), Vector2(-4,-6), Vector2(0,-10)]:
		await walk_to(coast.CITY+point)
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
	await guild(-2.54,0)
	app.command("nearby")
	app.command("contract/view/lantern")
	await hold(14)
	app.command("contract/accept/lantern")
	assert(g.contracts.state("lantern")==1)
	await hold(7)
	app.command("contract/map/lantern")
	await hold(10)
	app.command("back")
	app.command("back")
	await guild(0,0)
	await guild(0,6.45)
	for p in [Vector2(-7,-8),Vector2(-13,-3),Vector2(-13,8)]:
		await walk_to(coast.CITY+p)
	await tailor(5.5)
	await tailor(1.75)
	assert(app.ui.focus_key=="speak/tailor",app.ui.focus_key)
	app.command("nearby")
	assert(g.contracts.rows.lantern.stage==1)
	await hold(11)
	app.command("back")
	await tailor(5.5)
	await walk_to(coast.CITY+Vector2(-13,0))
	await walk_to(coast.WEST)
	await inspect_now()
	assert(g.contracts.ready(g,"lantern"))
	await hold(6)
	await walk_to(coast.CITY+Vector2(-27,0))
	# Accelerated passage at the quay. Change only time of day for the
	# two-night lighting and schedule test, never a quest, coin, or NPC.
	for i in 52:
		g.clock=fposmod(.43+(i+1)*2.02/52.,1.)
		app.scene.views[0].x+=2.8
		app.scene.update_view(.15,false)
		app.refresh_hud()
		await record()
	app.scene.views[0].x=-36
	for p in [Vector2(-13,0),Vector2(-5,-5),Vector2(0,-10)]:
		await walk_to(coast.CITY+p)
	await guild(0,3.1)
	await guild(0,0)
	await guild(.84,-.25)
	app.command("nearby")
	await hold(8)
	app.command("contract/deliver/lantern")
	assert(g.market.purse==35 and g.contracts.state("lantern")==2)
	assert(app.slot.write(g)==OK)
	var restored:=app.slot.read_game()
	assert(restored and restored.contracts.state("lantern")==2 and restored.market.purse==35)
	assert(restored.contracts.act(restored,"deliver","lantern","warden"))
	await hold(14)
	print("Promenade23 · ",frames," frames, 2 receipts · ",g.market.purse," coins · accelerated clock")
	app.queue_free()
	await process_frame
	quit()

func tailor(z:float)->void:
	var t:Vector3=g.town.transforms.cottage*Vector3(0,0,z)
	await walk_to(coast.CITY+Vector2(t.x,t.z))
