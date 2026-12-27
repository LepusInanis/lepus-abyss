extends SceneTree
## External replay for dev.5 through dev.8. Use a fresh profile and --fixed-fps 20.
const Main := preload("res://main.gd")
var app := Main.new()
var approaches := 0
var output := ""
var number := 0

func capture() -> void:
	await RenderingServer.frame_post_draw
	var err := root.get_texture().get_image().save_jpg(output.path_join("%04d.jpg"%number),.95)
	assert(err==OK)
	number+=1

func _initialize() -> void:
	run.call_deferred()

func run() -> void:
	var args := OS.get_cmdline_user_args()
	var mode := args[0].to_int() if args and args[0].is_valid_int() else 0
	for arg in args:
		if arg.begins_with("film="):
			output = arg.trim_prefix("film=")
			assert(output.is_absolute_path() and DirAccess.dir_exists_absolute(output))
	var version: String = ProjectSettings.get_setting("application/config/version")
	VDQuality.simulate_mobile = true
	root.add_child(app)
	app.set_physics_process(false)
	if mode:
		app.ui.set("isolation",mode)
	app.slot = Main.SaveSlot.new("user://felling.json")
	var g := Main.Journey.new("Посвящение",3,true)
	g.guide.configure(false)
	g.workshop.tools.axe={"grade":0,"left":40}
	g.position=Vector2(-3.38,1)
	var ready:=g.equip("axe")
	assert(ready)
	app.start(g)
	app.scene.update_view(.05,false)
	await process_frame
	await process_frame
	var tree: WeakRef=weakref(app.scene.models.oak)
	var bundle: WeakRef
	var point:Vector2=g.island.objects.oak.at
	var overlap := 0
	var premature := 0
	var peak := 0
	var pressed := 0
	for frame in 143:
		if frame in [2,26,50,74]:
			assert(g.nearest()=="oak" and g.recovery<=0)
			app.command("collect")
			pressed+=1
			if frame==74:
				premature=int(g.encounter.loot.serial==1)
				app.auto_time=29.999
		var axis:=Vector2.ZERO
		if frame>=84 and frame<92:
			axis=Vector2.LEFT
		elif frame>=94 and frame<117:
			axis=Vector2.RIGHT
		elif frame>=117 and frame<138:
			axis=Vector2.LEFT
		app.controls.drive(axis.rotated(PI/4+app.scene.yaw))
		app._physics_process(.05)
		await process_frame
		if output:
			await capture()
		if app.scene.bundles and tree.get_ref():
			overlap+=1
		peak=maxi(peak,app.scene.find_children("*","CPUParticles3D",true,false).size())
		if frame==93 or frame==142:
			assert(g.position.distance_to(point)<1.4 and g.drop_near()=="1")
			assert(app.ui.nearest_action=="loot" and app.ui.nearby.position.is_finite())
			assert(g.inventory.wood==0 and g.encounter.loot.sources["1"].items.wood==4)
			if mode==1:
				assert(app.ui.nearby.disabled)
			if mode==2:
				assert(app.scene.bundles.is_empty())
			elif not bundle:
				bundle=weakref(app.scene.bundles["1"])
			if frame==93 and "interrupt" in args:
				var logbook: RefCounted = app.get("history")
				logbook.next_sample = 0
				logbook.tick(app)
				logbook.event("test_interrupt")
				print("READY_TO_INTERRUPT")
				return
			approaches+=1
		if frame==116:
			assert(not g.drop_near() and not app.ui.source_id)
	assert(not tree.get_ref() and not app.scene.masked.has("oak"))
	var saved := app.slot.read_game()
	assert(saved and not app.slot.recovered and saved.encounter.loot.sources.size()==1)
	print("BEFORE PICKUP version=",version," attempts=",pressed," premature=",premature," overlap_frames=",overlap," peak_cpu_effects=",peak," approaches=",approaches)
	if "candidate" in args:
		assert(premature==0 and overlap==0 and peak==0)
		assert((app.scene.impacts.get("pool").size()==0)==(mode==3))
	app.controls.reset()
	app.command("nearby")
	assert(app.screen=="loot" and app.ui.loot_id=="1")
	if output:
		for i in 22:
			await capture()
	app.command("take/all")
	await process_frame
	await process_frame
	assert(g.inventory.wood==4 and g.encounter.loot.sources.is_empty() and (not bundle or not bundle.get_ref()))
	assert(app.slot.read_game().inventory.wood==4)
	if output:
		for i in 15:
			await capture()
		assert(number==180)
	print("FELLING18_OK ",version," probe=",mode)
	app.free()
	var until:=Time.get_ticks_msec()+450
	while Time.get_ticks_msec()<until:
		OS.delay_msec(10)
		await process_frame
	quit()
