extends SceneTree

# Capture one uninterrupted sequence using the playable scene, starter clearing,
# normal commands and real Control input. No inventory grants, item injection,
# direct workpiece calls or teleports. Usage in docs/WORK16.md.
const Main := preload("res://main.gd")
var app := Main.new()
var folder: String
var number := 0

func _initialize() -> void:
	record.call_deferred()

func frames(n: int) -> void:
	for i in n:
		await process_frame
		await RenderingServer.frame_post_draw
		if folder:
			var image := root.get_texture().get_image()
			assert(image.save_jpg(folder.path_join("f%04d.jpg"%number),0.93)==OK)
		number += 1

func touch(at: Vector2, press: bool) -> void:
	var e := InputEventScreenTouch.new()
	e.position = at
	e.pressed = press
	root.push_input(e,true)

func drag() -> void:
	var surface := app.production
	var start := surface.global_position+surface.origin
	var goal := surface.global_position+surface.goal
	if surface.current=="bind":
		var pivot := surface.global_position+surface.detail.CENTER
		start = pivot+Vector2.from_angle(surface.detail.angle)*120
		goal = pivot+Vector2.from_angle(surface.detail.target)*120
	await frames(10)
	touch(start,true)
	for i in range(1,11):
		var motion := InputEventScreenDrag.new()
		motion.position = start.lerp(goal,i*0.1)
		root.push_input(motion,true)
		await frames(1)
	touch(goal,false)

func record() -> void:
	var args := OS.get_cmdline_user_args()
	if args:
		folder = args[0]
	app.slot = Main.SaveSlot.new("user://work16-%d.json"%randi())
	root.add_child(app)
	var g := Main.Journey.new("Лесная школа",3,true)
	g.guide.configure(false)
	app.start(g)
	await frames(12)
	app.command("collect")
	await frames(15)
	assert(g.inventory.wood==2)
	app.book("craft","axe0")
	await frames(18)
	app.command("craft")
	assert(app.screen=="working")
	for i in 3:
		assert(g.workpiece.index==i)
		await drag()
	assert(not g.jobs and g.workshop.grade("axe")==0 and g.inventory.wood==1)
	await frames(15)
	app.command("resume")
	app.command("hand/axe")
	assert(g.hand=="axe")
	await frames(19)
	app.command("pack")
	for key: String in g.cargo.cells:
		if g.cargo.cells[key][0]=="axe":
			app.command("cell/"+key)
			break
	await frames(24)
	print("Complete working cycle · ",number," frames")
	app.queue_free()
	await process_frame
	quit()
