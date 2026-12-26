extends SceneTree
## Six uninterrupted client takes. The normal apprentice pack, axe and
## journey state are used. Position beside the same starter oak before each
## take for comparable camera angles. No items are minted by this driver.
## --fixed-fps 12 --resolution 960x540 --script tests/figure24_field.gd -- OUTPUT
const Main:=preload("res://main.gd")
const STEP:=1./24.
var app:=Main.new()
var destination:=""
var frame:=0

func _initialize()->void:
	run.call_deferred()

func take(id:StringName,sex:String,i:int)->void:
	var g:=Main.Journey.new("Соль и дождь",Main.Journey.Island.VERSION,true)
	g.guide.configure(false)
	g.encounter.mode=2
	g.vitals.mode=1
	assert(g.origin.begin(g,"apprentice"))
	assert(g.equip("axe"))
	g.identity.appearance=VDRaces.default_appearance(id)
	g.identity.race=String(id)
	g.identity.style.sex=sex
	g.identity.style.mood="neutral"
	g.identity.hero_name="Рин"
	# Equipment and access rules are unchanged. Compare the same spot.
	var oak:Vector2=g.island.objects.oak.at
	g.position=oak+Vector2.RIGHT*3.1
	g.direction=Vector2.LEFT
	g.island.stream_around(g.position)
	g.town.align(g.position)
	app.controls.reset()
	app.start(g)
	var scene:=app.scene
	var azimuth:float=[-22.,24.,130.,-52.,78.,128.][i]
	scene.views[0]=Vector3(azimuth,29. if i%2 else 35.,4.83 if i!=0 else 6.5)
	scene.update_view(0.,false)
	for tick in 3:
		scene.update_view(STEP,false)
		await process_frame
	var start:=g.position
	var wear:int=g.workshop.tools.axe.left
	for k in 34:
		if k==13:
			app.controls.reset()
			assert(g.nearest()=="oak",str([g.position,g.nearest()]))
			app.command("collect")
			assert(app.pending_strike and scene.traveler.rig.clip=="chop")
		if k==26:
			app.command("evade")
			assert(g.encounter.evade>0 and scene.traveler.rig.clip=="dodge_back")
		for sub in 2:
			if k in range(3,13):
				if g.position.distance_to(oak)>1.47:
					app.controls.drive(Vector2.LEFT.rotated(PI/4+scene.yaw)*.74)
				else:app.controls.reset()
			app._physics_process(STEP)
		await process_frame
		if destination:
			await RenderingServer.frame_post_draw
			var file:=destination.path_join("f%04d.jpg"%frame)
			assert(root.get_texture().get_image().save_jpg(file,.92)==OK)
		frame+=1
	assert(g.work.has("oak") and not app.pending_strike)
	assert(g.position.distance_to(start)>.05)
	assert(g.workshop.tools.axe.left<wear)
	print("Field24 · ",id," ",sex," frame ",frame," · ",g.position," · ",g.work," · LOD ",scene.traveler.rig.lod)

func run()->void:
	if DisplayServer.get_name()!="headless":
		destination=OS.get_cmdline_user_args()[0]
		DirAccess.make_dir_recursive_absolute(destination)
	VDQuality.simulate_mobile=true
	root.add_child(app)
	app.set_physics_process(false)
	app.slot=Main.SaveSlot.new("user://figure24-%d.json"%randi())
	app.settings.activate(2)
	app.settings.weather=1
	var index:=0
	for race:StringName in VDRaces.IDS:
		for sex:String in ["m","f"]:
			await take(race,sex,index)
			index+=1
	assert(frame==204)
	print("Field24 OK · ",frame," frames")
	app.free()
	quit()
