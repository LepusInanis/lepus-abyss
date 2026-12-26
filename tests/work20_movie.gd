extends SceneTree
## One continuous play session with a prepared beach workshop. Fixed 10 fps,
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
	await frames(6)
	app.command("craft")
	assert(app.screen=="working",g.craft_problem(key))
	var board := app.production
	for index in 14:
		if not g.order: break
		var w := g.workpiece
		var step := w.current()
		var hand := board.detail
		print("Working ",number," ",key," ",step," ",w.heat)
		if w.heating:
			while w.heat<w.ideal*0.98:
				await frames(1)
			app.command("work/warm")
		await frames(4)
		match step:
			"wash":
				for pos: Vector2 in Hand.SLAG:
					await tap(pos)
					await frames(1)
				await tap(Hand.CLEAN)
			"pour": await tap(board.origin,12)
			"heat": await tap(board.origin)
			"strike": await tap(board.goal)
			"flip": await tap(Vector2(361,178))
			"mark": await tap(Vector2(hand.line_x,170))
			"saw": await stroke(Vector2(hand.line_x,102),Vector2(hand.line_x,241))
			"bind","join","fit":
				await stroke(Hand.CENTER+Vector2.from_angle(hand.angle)*120,Hand.CENTER+Vector2.from_angle(hand.target)*120)
			"simmer": await tap(Vector2(hand.cooking,232))
			_: await stroke(board.origin,board.goal)
		assert(not g.order or step!=g.workpiece.current(),step)
	assert(not g.jobs and app.screen=="pack",key)
	await frames(6)
	app.command("resume")
	await frames(4)

func set_up(g: Main.Journey) -> bool:
	# Use a traversable shore where station footprints actually fit the terrain.
	for x in range(2,22):
		for y in range(-6,8):
			g.position = Vector2(x,y)
			if not g.island.clear_at(g.position,g.RADIUS) or g.cast_error(false):
				continue
			if g.position.distance_to(g.line.spot)<2.5: continue
			var kinds := ["bench","forge","furnace"]
			g.site.parts.clear()
			for xz: Vector2 in [Vector2(-1,-1),Vector2(1,-1),Vector2(0,1),Vector2(-2,0),Vector2(2,0),Vector2(0,-2),Vector2(0,2)]:
				var q := g.position+xz
				var k: String = kinds[g.site.parts.size()]
				if g.site.problem(g.island,g.position,k,q,0): continue
				g.site.add(k,q,0)
				if g.site.parts.size()==3:
					return true
	return false

func run() -> void:
	if OS.get_cmdline_user_args(): folder=OS.get_cmdline_user_args()[0]
	VDQuality.simulate_mobile=true
	app.slot=Main.SaveSlot.new("user://craft-film-%d.json"%randi())
	root.add_child(app)
	app.set_physics_process(false)
	var g := Main.Journey.new("Сеть",2)
	g.guide.configure(false)
	g.inventory.merge({"wood":9,"stone":4,"ore":1,"spinner":1},true)
	g.encounter.mode=1
	g.workshop.tools.rod={"grade":0,"left":40}
	assert(g.equip("rod") and set_up(g))
	g.equip("fists")
	print("Start ",g.position," ",g.line.spot)
	app.start(g)
	var layer:=CanvasLayer.new()
	root.add_child(layer)
	layer.layer=124
	layer.add_child(dot)
	dot.mouse_filter=Control.MOUSE_FILTER_IGNORE
	dot.color=Color(1,1,1,.64)
	dot.size=Vector2(24,24)
	dot.hide()
	await frames(6)
	for key: String in ["board","axe1","ingot","dagger"]:
		await operate(key)
	assert(g.workshop.grade("axe")==1 and g.inventory.dagger==1 and g.inventory.ingot==0)
	app.command("hand/dagger")
	await frames(12)
	assert(g.hand=="dagger")
	app.command("hand/rod")
	app.book("fish","cast")
	await frames(8)
	app.command("cast/spinner")
	await frames(5)
	app.command("send_line")
	assert(app.screen=="fish")
	for i in 180:
		var line := g.line
		if app.screen!="fish": break
		if line.phase=="bite": app.command("set_hook")
		if line.phase=="landed":
			await frames(9)
			app.command("release_fish")
			break
		app.ui.reeling = i%15<9 if line.phase=="wait" else line.tension<line.target
		await frames(1)
	await frames(5)
	var saved := app.slot.read_game()
	assert(saved and saved.inventory.dagger==1 and saved.line.record.size()==1)
	print("Work20 movie OK · ",number," frames · ",g.line.record)
	app.free()
	layer.free()
	quit()
