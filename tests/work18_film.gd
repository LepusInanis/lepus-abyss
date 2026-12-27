extends SceneTree
## Capture Main, including contact callbacks and the persistent work counter.
## --fixed-fps 24 --resolution 960x540 -s tests/work18_film.gd -- OUTPUT [start] [count] [field|pick]
## Use an isolated test profile. Headless mode replays without writing images.
const Main := preload("res://main.gd")
const PEOPLE := [[&"lepus","m"],[&"human","f"],[&"draconid","m"],
	[&"lepus","f"],[&"human","m"],[&"draconid","f"]]
const TASKS := ["oak","boulder","bench","oak","boulder","ore"]
const DT := 1.0/24
const FRAMES := 52
var app := Main.new()
var game := Main.Journey.new("Посвящение",3,true)
var path := ""
var frame := 0
var field := false

func _initialize() -> void:
	run.call_deferred()

func take(index: int) -> void:
	var task: String = TASKS[index]
	var build := task=="bench"
	var target: Vector2 = {"oak":Vector2(-4.4,1),"boulder":Vector2(.2,-4.5),
		"ore":Vector2(-65,-3),"bench":Vector2(0,2)}[task]
	var facing := Vector2.LEFT if task in ["oak","ore"] else Vector2.UP
	if build:
		facing = Vector2.DOWN
	var distance := 1.42 if task=="oak" else 1.68
	var kit := "axe" if task=="oak" else ("fists" if build else "pick")
	var who: Array = PEOPLE[index]
	game.identity.race = who[0]
	game.identity.style.sex = who[1]
	game.identity.appearance = VDRaces.default_appearance(who[0])
	game.position = target-facing*(distance+1.1)
	game.direction = facing
	game.island.stream_around(game.position)
	assert(game.equip(kit))
	app.controls.reset()
	if app.scene.game!=game:
		app.start(game)
	else:
		app.scene.replace_hero(game.look)
		app.resume()
	var scene := app.scene
	var yaw: float = [-34,17,-110,124,74,149][index]
	var far := field
	scene.views[0] = Vector3(0,39.5212,10.5) if far else Vector3(yaw,24,4.08)
	scene.update_view(0,false)
	app.ui.visible = far
	for i in 6:
		scene.update_view(DT,false)
		await process_frame
	var destination := ""
	var moving := false
	var contact := false
	var arrived := false
	var clip := "chop" if kit=="axe" else ("build" if build else "mine")
	for i in FRAMES:
		var walk := i>=4 and i<17
		app.controls.drive(facing.rotated(PI/4+scene.yaw)*.75 if walk else Vector2.ZERO)
		if walk and game.position.distance_to(target)<distance+.08:
			app.controls.reset()
		if i==17:
			if build:
				app.screen = "place"
				app.build_kind = "bench"
				app.cursor = target
				app.ui.place_mode("bench")
				app.refresh_ghost()
				assert(not app.ui.primary.disabled,app.ui.details.text)
			else:
				destination = game.nearest()
				assert(destination and game.island.objects[destination].at.distance_to(target)<.05)
				if task=="ore":
					assert(game.island.objects[destination].resource=="ore")
			app.command("confirm" if build else "collect")
			assert(app.pending_strike and scene.traveler.rig.clip==clip)
			print("stroke ",index," ",who," ",task," ",game.position," → ",target," tool ",scene.traveler.rig.item,
				" impact ",app.pending_strike.get("mark","bench"))
		var before := game.position
		app._physics_process(DT)
		moving = moving or before!=game.position
		if i>=17 and not app.pending_strike:
			contact = true
		if i>37 and scene.traveler.remaining<=0.0:
			arrived = true
		if not far:
			# Orthographic inspection from beside the actor. Leave canopy, light and shadow settings alone.
			scene.camera.position = scene.focus+scene.camera_offset.normalized()*3.15+Vector3.UP*.43
		await process_frame
		if path:
			await RenderingServer.frame_post_draw
			assert(root.get_texture().get_image().save_jpg(path.path_join("f%04d.jpg"%frame),.955)==OK)
		frame += 1
	assert(moving and contact and arrived)
	if build:
		assert(game.site.parts.size()==1 and game.site.parts[0].kind=="bench")
		app.command("cancel")
	else:
		assert(game.work.has(destination))
	print("finished ",index," frames ",frame)

func run() -> void:
	var args := OS.get_cmdline_user_args()
	field = "field" in args
	if DisplayServer.get_name()!="headless":
		if not args:
			quit(2)
			return
		path = args[0]
		DirAccess.make_dir_recursive_absolute(path)
	VDQuality.simulate_mobile = true
	root.add_child(app)
	app.set_physics_process(false)
	app.slot = Main.SaveSlot.new("user://work18.json")
	app.settings.detailed = true
	app.settings.quality = 2
	app.settings.weather = 1
	game.guide.configure(false)
	game.workshop.tools.axe = {"grade":0,"left":40}
	game.workshop.tools.pick = {"grade":0,"left":40}
	game.inventory.wood = 4
	game.inventory.stone = 3
	var start := int(args[1]) if args.size()>1 else 0
	var count := int(args[2]) if args.size()>2 else TASKS.size()-start
	for i in range(start,start+count):
		if "pick" in args and TASKS[i] not in ["boulder","ore"]:
			continue
		await take(i)
	app.free()
	print("WORK18_FILM ",frame," frames")
	quit()
