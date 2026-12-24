extends SceneTree
## One continuous play session with a prepared clearing workshop. Fixed 10 fps,
## no hidden state changes after the start. Test driver moves the pointer,
## presses the same commands as the buttons and never mutates the workpiece.
const Main := preload("res://main.gd")
const Hand := preload("res://modules/ui/handwork.gd")
var app := Main.new()
var folder := ""
var number := 0
var dot := ColorRect.new()

func _initialize() -> void:
	run.call_deferred()

func frames(n: int) -> void:
	for i in n:
		app._physics_process(.1)
		await process_frame
		if folder:
			await RenderingServer.frame_post_draw
			assert(root.get_texture().get_image().save_jpg(folder.path_join("w%04d.jpg"%number),.89)==OK)
		number += 1

func dot_at(p: Vector2) -> void:
	dot.position = p-Vector2(12,12)
	dot.visible = true

func touch(p: Vector2, down: bool) -> void:
	dot_at(p)
	var e := InputEventScreenTouch.new()
	e.position=p
	e.pressed=down
	root.push_input(e,true)
	dot.visible=down

func tap(point: Vector2, hold: int=2) -> void:
	var p := app.production.global_position+point
	touch(p,true)
	await frames(hold)
	touch(p,false)

func stroke(a: Vector2, b: Vector2) -> void:
	var o := app.production.global_position
	touch(o+a,true)
	for i in 5:
		var e := InputEventScreenDrag.new()
		e.position=o+a.lerp(b,0.2*(i+1))
		dot_at(e.position)
		root.push_input(e,true)
		await frames(1)
	touch(o+b,false)

func operate(key: String) -> void:
	var g := app.game
	app.book("craft",key)
	await frames(3)
	app.command("craft")
	assert(app.screen=="working",g.craft_problem(key))
	var board := app.production
	for index in 14:
		if not g.order: break
		var w := g.workpiece
		var step := w.current()
		var hand := board.detail
		print("Working ",number," ",key," ",step," ",w.heat)
		if step=="quench" or (step=="strike" and w.turned()):app.command("work/warm")
		if step=="move":
			app.command("work/assist")
		if w.heating:
			while w.heat<w.ideal*0.98:
				await frames(1)
			app.command("work/warm")
		await frames(3)
		match step:
			"wash":
				for pos: Vector2 in Hand.SLAG:
					await tap(pos)
					await frames(1)
				await tap(Hand.CLEAN)
			"pour": await tap(board.origin,12)
			"heat": await tap(board.origin)
			"strike":
				# Spread the edge on the front, draw the neck on the reverse.
				if w.turned():
					await tap(Vector2(96,44))
					await frames(3)
					await tap(Vector2(534,177))
					await frames(3)
					await tap(Vector2(405,177))
				else:
					for x in [474,540,540]:
						await tap(Vector2(x,178))
						await frames(3)
				await frames(3)
				await tap(Vector2(570,45))
			"flip": await tap(Vector2(361,178))
			"mark": await tap(Vector2(hand.line_x,170))
			"saw": await stroke(Vector2(hand.line_x,102),Vector2(hand.line_x,241))
			"bind","join","fit":
				await stroke(Hand.CENTER+Vector2.from_angle(hand.angle)*120,Hand.CENTER+Vector2.from_angle(hand.target)*120)
			"simmer": await tap(Vector2(hand.cooking,232))
			_: await stroke(board.origin,board.goal)
		assert(not g.order or step!=g.workpiece.current(),step)
		if step=="clamp":
			app.command("back")
			await frames(8)
			app.book("craft",key)
			app.command("craft")
			board=app.production
			assert(g.order and g.workpiece.index==1)
			await frames(4)
	assert(not g.jobs and app.screen=="pack",key)
	await frames(3)
	app.command("resume")
	await frames(3)

func run() -> void:
	if OS.get_cmdline_user_args(): folder=OS.get_cmdline_user_args()[0]
	VDQuality.simulate_mobile=true
	app.slot=Main.SaveSlot.new("user://profile-film-%d.json"%randi())
	root.add_child(app)
	app.set_physics_process(false)
	var g := Main.Journey.new("Посвящение",3,true)
	g.guide.configure(false)
	g.inventory.merge({"wood":5,"ore":2},true)
	g.position=Vector2(-3.38,1)
	for kind: String in ["forge","bench","furnace"]:
		for x in range(-5,0):
			for y in range(-1,4):
				var p:=Vector2(x,y)
				if p.distance_to(g.position)>2.15 or g.site.problem(g.island,g.position,kind,p,0):continue
				g.site.add(kind,p,0)
				break
			if g.station_ready(kind):break
		assert(g.station_ready(kind),kind)
	assert(g.nearest()=="oak")
	app.start(g)
	var layer:=CanvasLayer.new()
	root.add_child(layer)
	layer.layer=124
	layer.add_child(dot)
	dot.mouse_filter=Control.MOUSE_FILTER_IGNORE
	dot.color=Color(1,1,1,.64)
	dot.size=Vector2(24,24)
	dot.hide()
	await frames(7)
	for key: String in ["wood_handle","batch_iron","socket_axe"]:await operate(key)
	assert(g.workshop.grade("axe")==2 and g.inventory.ingot==1)
	app.command("hand/axe")
	await frames(8)
	assert(g.hand=="axe")
	for i in 3:
		if not "oak" in g.island.objects:break
		app.command("collect")
		await frames(11)
	assert(not "oak" in g.island.objects)
	await frames(9)
	var saved:=app.slot.read_game()
	print("Reload ",saved.workshop.tools," live ",g.workshop.tools)
	assert(saved and saved.workshop.tools.axe.form.quality>90 and saved.workshop.tools.axe.form==g.workshop.tools.axe.form)
	print("Work21 movie OK · ",number," frames · ",g.workshop.tools.axe)
	app.free()
	layer.free()
	quit()
