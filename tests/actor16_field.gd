extends SceneTree
## Main-scene recording. Run with --fixed-fps 20 and a disposable user://.
## Optional argument (after --) is an absolute directory for numbered frames.
## Two fixtures. Five extra Travelers repeat the lead's movement in a line.
## The solo run uses a prepared clearing, kit and one nearby animal for combat.
const Main := preload("res://main.gd")
const Traveler := Main.Expedition.Traveler
const DT := .05
var app := Main.new()
var output := ""
var frame := 0

func _initialize() -> void:
	run.call_deferred()

func shot(target: Vector3, size: float, view: Vector3) -> void:
	var cam := app.scene.camera
	cam.size = size
	cam.position = target+view.normalized()*2.5
	cam.look_at(target)
	if frame%12==0:
		print("frame ",frame," ",app.game.position," ",app.scene.traveler.rig.clip)
	if output:
		await RenderingServer.frame_post_draw
		var image := root.get_texture().get_image()
		assert(image.save_jpg(output.path_join("%04d.jpg"%frame),.95)==OK)
	frame += 1
	await process_frame

func drive(vector: Vector2) -> void:
	app.controls.drive(vector.rotated(PI/4+app.scene.yaw))
	app._physics_process(DT)
	assert(app.screen=="play")

func procession() -> void:
	var g := app.game
	var scene := app.scene
	# Diagnostic lineup only. Keep the foreground clear of trunks.
	for id in scene.models:
		if g.island.objects[id].kind=="tree":
			scene.models[id].hide()
	var others: Array[Traveler] = []
	var offsets: Array[float] = []
	for race in [&"human",&"lepus",&"draconid"]:
		for sex in ["m","f"]:
			if race==&"lepus" and sex=="m":
				continue
			var t := Traveler.new()
			var field := t.field(VDRaces.default_appearance(race),{},{"sex":sex},1,"fists")
			assert(field)
			scene.add_child(field)
			offsets.append([-2.13,-1.075,1.075,2.15,3.25][others.size()])
			others.append(t)
	for i in 82:
		var axis := Vector2.ZERO
		if i>=7 and i<32:
			axis = Vector2.DOWN*.69
		elif i>=32 and i<48:
			axis = Vector2.DOWN
		elif i>=48 and i<58:
			axis = Vector2.DOWN.rotated(PI*.077*(i-48))
		drive(axis)
		for n in others.size():
			var t := others[n]
			t.move(g.island.point(g.position+Vector2.RIGHT*offsets[n]),g.direction,DT,not axis.is_zero_approx())
			t.hold("fists",-1)
			t.tick(DT,false)
			if i==63:
				t.act(&"pickup",0,Vector2.ZERO,.84)
		if i==63:
			scene.traveler.act(&"pickup",0,Vector2.ZERO,.84)
		await shot(scene.hero.position+Vector3(.54,1,0),3.5,Vector3(.02,.38,1.0))
	app.controls.reset()

func solo() -> void:
	var scene := app.scene
	var g := app.game
	var t := scene.traveler
	var animal := g.ecology.animals[-1]
	var landed := false
	for i in 152:
		var axis := Vector2.ZERO
		if i>=6 and i<33:
			var delta := Vector2(-3.38,1.0)-g.position
			if delta.length()>.11:
				axis = delta.normalized()*(.73 if i<18 else 1.0)
		if i==34:
			assert(g.equip("axe"))
		if i==42:
			assert(g.nearest()=="oak",g.nearest())
			app.command("collect")
			assert(app.pending_strike and not g.hit and t.rig.clip=="chop")
		if i>=74 and i<85:
			axis = Vector2.RIGHT*.85
		if i==82:
			assert(g.equip("sword"))
			animal.pos = g.position+Vector2.RIGHT*1.45
			animal.home = animal.pos
			animal.speed = 0
		if i==86:
			app.command("strike")
			assert(t.rig.clip=="slash_1h",t.rig.clip)
		if i==108:
			assert(g.equip("shield"))
		if i==115:
			app.command("block")
			assert(g.encounter.guard>0)
		if i==134:
			app.command("evade")
			assert(g.encounter.evade>0)
		drive(axis)
		landed = landed or g.encounter.landed
		var focus := scene.hero.position+Vector3(lerpf(-.36,.44,smoothstep(72,87,i)),.87,0)
		await shot(focus,2.87,Vector3(.16,.39,1))
	assert(landed)
	print("Contact confirmed, axe ",g.workshop.tools.axe.left,", sword ",g.encounter.durability)
	app.controls.reset()

func run() -> void:
	var args := OS.get_cmdline_user_args()
	if args and DisplayServer.get_name()!="headless":
		output = args[0]
		DirAccess.make_dir_recursive_absolute(output)
	app.slot = Main.SaveSlot.new("user://actor16-%d.json"%randi())
	root.add_child(app)
	app.set_physics_process(false)
	app.settings.quality = 1
	app.settings.weather = 1
	var g := Main.Journey.new("Лагуна",3,true)
	g.guide.configure(false)
	g.direction = Vector2.DOWN
	g.clock = .44
	g.identity.appearance = VDRaces.default_appearance(&"lepus")
	app.start(g)
	app.ui.hide()
	if "solo" in args:
		frame = 82
	else:
		await procession()
	g = Main.Journey.new("Лагуна",3,true)
	g.guide.configure(false)
	g.clock = .44
	g.encounter.mode = 1
	g.inventory.sword = 1
	g.inventory.shield = 1
	g.workshop.tools.axe = {"grade":0,"left":40}
	g.identity.appearance = VDRaces.default_appearance(&"human")
	g.identity.style.sex = "f"
	app.start(g)
	app.ui.hide()
	await solo()
	app.queue_free()
	await process_frame
	quit()
