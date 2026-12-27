extends SceneTree
## --resolution 896x504 --fixed-fps 10 --script tests/port20_movie.gd -- /absolute/empty/path
## Isolated test profile. The only position assignment is at the mainland
## landing before frame 0. Walk to the stall and tavern in one session.
const Main:=preload("res://main.gd")
const Land:=Main.Journey.Island.Land
const Paths:=preload("res://tests/path16.gd")
var app:=Main.new()
var g:=Main.Journey.new("Чайка",4,true)
var directory:=""
var frames:=0
var side:=Vector2.ZERO

func _initialize()->void:
	run.call_deferred()

func record()->void:
	if directory:
		await RenderingServer.frame_post_draw
		var image:=root.get_texture().get_image()
		assert(image.save_jpg(directory.path_join("p%04d.jpg"%frames),.9)==OK)
	else:
		await process_frame
	frames+=1

func hold(n:int)->void:
	for i in n:
		if app.screen=="play":app.scene.update_view(.1,false)
		await record()

func walk_to(p:Vector2)->void:
	for i in 240:
		if g.position.distance_to(p)<.05:break
		for n in 2:
			var diff:=p-g.position
			if diff.length()<.04:break
			g.walk(diff.normalized().rotated(PI/4),minf(.05,diff.length()/3.7))
		g.advance_time(.1,true)
		app.scene.update_view(.1,true)
		if frames%2==0:app.refresh_hud()
		await record()
	assert(g.position.distance_to(p)<.08,"Blocked at "+str(g.position)+" toward "+str(p))
	app.refresh_hud()

func relative(point:Vector3)->Vector2:
	var entrance:Vector3=g.town.transforms.tavern*point
	return Land.CITY+Vector2(entrance.x,entrance.z)

func run()->void:
	app.slot=Main.SaveSlot.new("user://port20.json")
	g.guide.configure(false)
	g.position=Vector2(-61,-83)
	g.direction=Vector2.RIGHT
	g.island.stream_around(g.position)
	g.discover("deer","seen",Vector2(-18,-10))
	g.discover("deer","rumour",Vector2(-160,-70))
	# Earlier field notes from the island, giving context to the map.
	for x in range(0,-54,-4):g.skills.explore(Vector2(x,0))
	for z in range(0,-84,-4):g.skills.explore(Vector2(-54,z))
	root.add_child(app)
	app.set_physics_process(false)
	app.settings.weather=1
	app.settings.views[0]=Vector3(-18,44,13.4)
	app.settings.views[1]=Vector3(7,52,10.0)
	app.start(g)
	if DisplayServer.get_name()!="headless" and OS.get_cmdline_user_args():
		directory=OS.get_cmdline_user_args()[0]
		assert(DirAccess.dir_exists_absolute(directory))
	await hold(7)
	await walk_to(Land.WEST+Vector2(2,0))
	await hold(6)
	await walk_to(Land.CITY+Vector2(-13,0))
	for stop in [Vector2(-8,5),Vector2(-4,4),Vector2(-4,-6)]:
		for p in Paths.route(g,Land.CITY+stop):await walk_to(p)
		assert(g.position.distance_to(Land.CITY+stop)<.08)
		print("Plaza · ",g.position," market ",g.at_market())
		if stop.x== -8:
			assert(g.at_market())
			await hold(10)
		if stop.y==4:
			await hold(6)
			app.ui.mini.get_parent().pressed.emit()
			assert(app.screen=="chart")
			var map:=app.ui.atlas_view
			for i in 4:
				map.move(Vector2(12,2))
				await record()
			app.command("atlas/pin")
			await hold(8)
			app.command("atlas/book")
			app.command("atlas/species/deer")
			assert(map.species=="deer" and g.island.flags.size()==1)
			var finger:=InputEventScreenTouch.new()
			finger.pressed=true
			finger.index=0
			finger.position=Vector2(130,230)
			map._gui_input(finger)
			finger.index=1
			finger.position=Vector2(530,230)
			map._gui_input(finger)
			var drag:=InputEventScreenDrag.new()
			drag.index=1
			for i in 12:
				drag.position=Vector2(510-16*i,230)
				map._gui_input(drag)
				map.move(Vector2(0,-9))
				await record()
			await hold(16)
			app.back()
			assert(app.screen=="play")
	await walk_to(relative(Vector3(0,0,5)))
	await walk_to(relative(Vector3(0,0,2.5)))
	assert(g.town.walk.room=="tavern")
	await hold(5)
	await walk_to(relative(Vector3(2.99,0,2.5)))
	await walk_to(relative(Vector3(2.99,0,-2.43)))
	assert(g.town.walk.level==1 and not g.town.walk.climbing)
	await hold(12)
	assert(app.slot.write(g)==OK)
	var restored:=app.slot.read_game()
	assert(restored and restored.town.walk.level==1 and restored.town.walk.room=="tavern")
	print("Port20 OK · ",frames," frames · floor restored")
	app.queue_free()
	await process_frame
	quit()
