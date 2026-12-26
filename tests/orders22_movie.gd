extends SceneTree
## Real server-free client. After the ordinary haven start every position is reached
## by bounded directional steps, even at a doorway or landing. Day is accelerated
## once in the guild. No quest, currency or inventory mutations.
const Main:=preload("res://main.gd")
const Land:=Main.Journey.Island.Land
var app:=Main.new()
var g:=Main.Journey.new("Латунный компас",5,true)
var directory:=""
var frames:=0

func _initialize()->void:
	run.call_deferred()

func record()->void:
	if directory:
		await RenderingServer.frame_post_draw
		var image:=root.get_texture().get_image()
		assert(image.save_jpg(directory.path_join("p%04d.jpg"%frames),.845)==OK)
	else:
		await process_frame
	frames+=1

func hold(n:int)->void:
	for i in n:
		if app.screen=="play":app.scene.update_view(.1,false)
		await record()

func walk_to(p:Vector2)->void:
	# The long promenade between the tailor and the fishery exceeds 26 m.
	for i in 180:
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
	app.slot=Main.SaveSlot.new("user://jobs22_movie.json")
	g.guide.configure(false)
	g.encounter.mode=2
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
	await hold(4)
	for point in [Vector2(-4,4), Vector2(-4,-6), Vector2(0,-10)]:
		await walk_to(Land.CITY+point)
	await guild(0,3.12)
	assert(g.town.walk.room=="guild" and app.scene.port.active=="guild")
	await guild(0,0)
	await guild(-2.54,0)
	assert(app.ui.focus_key=="speak/notice",app.ui.focus_key)
	await hold(5)
	app.command("nearby")
	assert(app.screen=="orders")
	await hold(10)
	app.command("contract/view/scout")
	app.command("contract/accept/scout")
	await hold(12)
	app.command("contract/map/scout")
	assert(app.screen=="chart")
	await hold(12)
	app.command("atlas/center")
	await hold(10)
	app.command("back")
	app.command("contract/view/trail")
	var first:=g.contracts.offer("trail")
	await hold(11)
	app.command("back")
	assert(app.screen=="play")
	await hold(8)
	# Advance the live world, including the population and market, with the
	# character idle in the guild. Never edit rows, time or loot directly.
	for frame in 20:
		for tick in 48:g.advance_time(.5,false)
		app.scene.update_view(.1,false)
		app.refresh_hud()
		await record()
	assert(g.contracts.offer("trail")!=first and g.contracts.state("scout")==1)
	app.command("nearby")
	app.command("contract/view/trail")
	await hold(12)
	app.command("contract/accept/trail")
	await hold(8)
	app.command("contract/map/trail")
	assert(app.screen=="chart" and app.ui.atlas_view.objective.radius>0)
	await hold(15)
	app.command("back")
	app.command("contract/view/registry")
	app.command("contract/accept/registry")
	app.command("contract/map/registry")
	await hold(13)
	app.command("back")
	app.command("back")
	await guild(.84,-.25)
	app.command("nearby")
	app.command("contract/view/registry")
	await hold(10)
	app.command("contract/deliver/registry")
	assert(g.market.purse==16)
	await hold(10)
	app.command("back")
	await hold(6)
	print("Orders22 film OK · ",frames)
	app.free()
	quit()
