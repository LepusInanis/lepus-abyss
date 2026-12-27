extends SceneTree
const Steps := preload("res://tests/production_steps.gd")

const Main := preload("res://main.gd")
var checks := 0
var errors := 0

func check(ok: bool, label: String) -> void:
	checks += 1
	if not ok:
		push_error(label)
		errors += 1

func _initialize() -> void:
	run.call_deferred()

func run() -> void:
	var app := Main.new()
	app.slot = Main.SaveSlot.new("user://actor-%08x.json" % randi())
	root.add_child(app)
	app.start(Main.Journey.new("Лагуна",2))
	var game := app.game
	var scene := app.scene
	# Exercise the legacy renderer independently of the C03 action matrix.
	scene.use_studio = false
	app.command("pause")
	app.command("settings")
	app.command("look/open")
	app.command("look/0")
	app.back()
	check(game.look[0]==0 and app.screen=="play","cancel profile")
	app.command("pause")
	app.command("settings")
	app.command("look/open")
	for i in 3:
		app.command("look/"+str(i))
	app.command("look/apply")
	var actor := scene.traveler.actor
	check(game.look==[1,1,1] and actor.appearance.ears==&"lop" and actor.appearance.overalls,"look")
	check(app.slot.read_game().look==game.look,"persist look")
	var bad := JSON.parse_string(Main.SaveSlot.serialize(game)) as Dictionary
	bad.look = [0,-1,10]
	check(not app.slot.decode_text(JSON.stringify(bad)),"bound choices")
	game.island.erase("-2,-2")
	game.island.insert("test-tree","tree",Vector2(-1.65,-0.65),0.5)
	game.workshop.tools.axe = {"grade":2,"left":1}
	game.equip("axe")
	app.command("collect")
	app._physics_process(.42)
	check(actor.action==&"chop" and actor.tool==&"axe" and actor.tool_tier==2,"axe on last swing")
	scene.traveler.tick(3,false)
	check(actor.tool==&"" and actor.action==&"","clear expired tool")
	game.island.erase("test-tree")
	game.recovery = 0
	app.command("collect")
	check(actor.action==&"interact" and actor.tool==&"","no phantom pick")
	game.walk(Vector2.LEFT,0.04)
	scene.update_view(0.04,true)
	check(actor.current==&"run" and scene.hero.rotation.z==0 and scene.hero.position==game.island.point(game.position),"single gait")
	game.inventory.wood = 25
	game.inventory.stone = 20
	app.command("camp")
	app.command("preview")
	for p: Vector2 in [Vector2.UP,Vector2.DOWN,Vector2.LEFT,Vector2.RIGHT]:
		app.cursor = p * 2
		app.refresh_ghost()
		if not app.ui.primary.disabled:
			break
	app.command("confirm")
	app._physics_process(.42)
	app.command("cancel")
	check(actor.tool==&"hammer","build")
	game.position = Vector2(3,-4)
	scene.update_view(0,false)
	Steps.craft(game,"rod0")
	game.equip("rod")
	app.command("collect")
	app.command("cast/plain")
	assert(app.screen=="aiming" and app.ui.gauge.valid)
	app.command("send_line")
	check(scene.fishing_line==null and actor.tool==&"fishing_rod" and actor.action==&"fish_cast","one line")
	actor.player.advance(2.0)
	scene.traveler.tick(0.01,true)
	check(actor.action==&"fish_reel" and actor.line_target.y>0,"reel")
	app.back()
	check(not scene.traveler.fishing and actor.tool==&"fishing_rod","cancel fishing keeps manually selected rod")
	game.position = Vector2.ZERO
	Steps.craft(game,"hoe0")
	game.equip("hoe")
	app.command("journal")
	app.command("tab/farm")
	app.command("farm/till")
	app.command("resume")
	check(actor.action==&"hoe" and actor.tool==&"hoe","visible journal action")
	for suffix in ["",".bak"]:
		DirAccess.remove_absolute(app.slot.path+suffix)
	print("%d character checks, %d failures" % [checks,errors])
	quit(1 if errors else 0)
