extends SceneTree
## Matched Main captures. Run externally against dev.11 as well.
## This is a visual probe, not the zero-grant adventure test.
const Main:=preload("res://main.gd")
const Jobs:=preload("res://modules/game/commissions.gd")
const Land:=Jobs.Land
var app:=Main.new()
var g:=Main.Journey.new("Латунный компас",4,true)
var dest:=""

func _initialize()->void:run.call_deferred()

func shot(label:String)->void:
	for i in 2:await process_frame
	await RenderingServer.frame_post_draw
	var buffer:=root.get_texture().get_image()
	assert(buffer.save_jpg(dest.path_join(label+".jpg"),.94)==OK)
	print("Main ",label," · ",app.screen," · ",g.town.walk.room," · ",app.scene.residents.actors.keys())

func place(p:Vector2,yaw:float,angle:float,zoom:float)->void:
	g.position=p
	g.town.align(p)
	g.island.stream_around(p)
	app.scene.views[int(not g.town.walk.room.is_empty())]=Vector3(yaw,angle,zoom)
	app.scene.update_view(0,false)
	app.refresh_hud()

func run()->void:
	dest=OS.get_cmdline_user_args()[0]
	DirAccess.make_dir_recursive_absolute(dest)
	VDQuality.simulate_mobile=true
	app.slot=Main.SaveSlot.new("user://visual22.json")
	g.guide.configure(false)
	assert(g.origin.begin(g,"haven"))
	root.add_child(app)
	app.set_physics_process(false)
	app.settings.activate(3)
	app.settings.weather=1
	app.settings.style_mode=2
	g.clock=.42
	app.start(g)
	app.ui.visible=false
	place(Land.CITY+Vector2(-3,-3),-45,51,15)
	await shot("square")
	g.clock=.97
	app.scene.update_view(0,false)
	await shot("dusk")
	g.clock=.42
	var p:Vector3=g.town.transforms.guild*Vector3(0,0,-g.town.walk.plans.guild.depth*.5-.64)
	place(Land.CITY+Vector2(p.x,p.z),135,39,9)
	await shot("shade")
	assert(not app.scene.port.active and app.scene.port.kits.guild.outside.visible)
	if "close_home" in app.scene.port:
		assert(app.scene.port.close_home=="guild")
		assert(not app.scene.port.kits.guild.distant.visible)
	for who:String in ["pilot","tailor","warden","smith"]:
		var approach:Vector2={"pilot":Vector2(0,1.65),"tailor":Vector2(0,1.75),"warden":Vector2(.84,-.25),"smith":Vector2(.62,1.96)}[who]
		var at:Vector3=g.town.transforms[Jobs.ROOMS[who]]*Vector3(approach.x,0,approach.y)
		place(Land.CITY+Vector2(at.x,at.z),-45+rad_to_deg(g.town.transforms[Jobs.ROOMS[who]].basis.get_euler().y),45,7.5)
		assert(app.scene.residents.actors.has(who) and app.scene.residents.actors.size()==1)
		if "close_home" in app.scene.port:
			assert(not app.scene.port.close_home and not app.scene.port.kits[Jobs.ROOMS[who]].outside.visible)
		await shot(who)
	app.ui.visible=true
	app.command("nearby")
	app.command("counter")
	assert(app.screen=="shop")
	await shot("supply")
	app.command("back")
	# Accelerate a closed shop by ordinary in-world steps. No stock mutation.
	for i in 460:g.advance_time(1.,false)
	app.scene.update_view(0,false)
	app.refresh_hud()
	app.command("nearby")
	app.command("counter")
	await shot("supply2")
	app.command("back")
	app.ui.visible=false
	g.clock=.42
	place(Vector2.ZERO,15,39,9.)
	await shot("forest")
	g.encounter.loot.drop(Vector2(-.75,.52),{"wood":4})
	g.encounter.loot.drop(Vector2(.14,1.5),{"ore":3})
	g.encounter.loot.drop(Vector2(1.2,.33),{"stone":2})
	place(Vector2.ZERO,0,33,4.6)
	await shot("drops")
	place(Vector2(-65,-2),-21,39,10)
	await shot("ore")
	place(Vector2(4,-4),-40,49,12)
	await shot("water")
	assert(not app.scene.residents.actors)
	app.free()
	await process_frame
	print("Quay22 done")
	quit()
