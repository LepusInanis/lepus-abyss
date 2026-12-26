extends "res://tests/firstoil23.gd"
## Real commissions and purchases, no grants. The walk sampler is inherited.
## Touch, mouse and workshop progress run at a fixed 10 Hz during the craft.
const YARD:={"bench":Vector2(-1,1),"forge":Vector2(1,1),"furnace":Vector2(0,-1)}
var on_bench:=false

func frames(n:int)->void:
	for i in (n if on_bench else maxi(1,ceili(n*.5))):
		app._physics_process(.1)
		if folder:await process_frame
		await shot()

func weave(key:String)->void:
	app.book("craft",key)
	await frames(7)
	app.command("craft")
	var b:=app.production
	for i in 2:
		await frames(5)
		assert(b.textile.supported(g.workpiece))
		if b.current=="cut":
			await tap(Vector2(111,292))
			await frames(4)
		var origin:=b.global_position
		touch(origin+b.origin,true)
		for j in range(1,14):
			var e:=InputEventScreenDrag.new()
			e.position=origin+b.textile.path(b,j/13.)
			dot_at(e.position)
			root.push_input(e,true)
			await frames(1)
		touch(origin+b.goal,false)
		await frames(4)
	assert(not g.order, key)
	await frames(7)
	app.command("resume")

func plane_again()->void:
	app.book("craft","wood_handle")
	await frames(5)
	app.command("craft")
	var b:=app.production
	await frames(3)
	await stroke(b.origin,b.goal)
	await frames(4)
	await tap(Vector2(b.detail.line_x,175))
	await frames(4)
	for i in 3:
		if not g.workpiece.knot(i):
			var y:=92+60*i
			await stroke(Vector2(96,y),Vector2(552,y))
			break
	await frames(7)
	assert(g.workpiece.current()=="fit")
	await stroke(Hand.CENTER+Vector2.from_angle(b.detail.angle)*120,Hand.CENTER+Vector2.from_angle(b.detail.target)*120)
	await frames(6)
	assert(g.inventory.handle==1)
	app.command("resume")

func light_axe()->void:
	app.book("craft","fine_axe")
	await frames(5)
	app.command("craft")
	var b:=app.production
	await frames(6)
	if not g.workpiece.assisted:app.command("work/assist")
	for step:String in g.workpiece.steps:
		await frames(4)
		var w:=g.workpiece
		if w.heating:
			while w.heat<w.ideal*.98:await frames(1)
			app.command("work/warm")
		match step:
			"strike":
				await tap(Vector2(280,176))
				await frames(5)
				await tap(Vector2(570,45))
			"heat":await tap(b.origin)
			"flip":await tap(Vector2(361,178))
			"join":
				await tap(Vector2(104,48))
				assert(w.form.state.joint==1)
				await stroke(Hand.CENTER+Vector2.from_angle(b.detail.angle)*120,Hand.CENTER+Vector2.from_angle(b.detail.target)*120)
			_:await stroke(b.origin,b.goal)
	assert(not g.order and not g.jobs)
	await frames(7)
	app.command("resume")

func forge_at(at:Vector2)->void:
	await route(at)
	await frames(4)
	assert(not g.site.parts)
	for id:String in YARD:
		app.book("build",id)
		await shot(4)
		app.command("preview")
		app.cursor=at+YARD[id]
		app.refresh_ghost()
		assert(not app.ui.primary.disabled,app.ui.details.text)
		await frames(5)
		app.command("confirm")
		await frames(10)
		app.command("cancel")
		assert(g.site.parts.back().kind==id)
		await frames(3)
		print("Built ",id," · ",number)
	on_bench=true
	await cut()
	await operate("flux_iron")
	assert(g.inventory.fine_iron==2 and not g.inventory.get("ingot",0))
	await operate("fine_axe")
	await frames(9)
	app.command("cargo")
	app.command("cell/"+slot_of("axe"))
	await frames(14)
	app.command("back")
	await plane_again()
	await light_axe()
	await weave("fiber")
	await weave("bag.pouch")
	app.command("cargo")
	await frames(12)
	var saved:=app.slot.read_game()
	assert(saved and saved.workshop.tools.axe.form==g.workshop.tools.axe.form)
	assert(saved.market.copies(saved,"axe2").size()==2)
	assert(saved.inventory["bag.pouch"]==1 and saved.inventory.fiber==1)
	assert(not saved.inventory.get("fine_iron",0) and saved.workshop.grade("axe")==2 and not saved.jobs)
	app.command("back")
	print("Hearth23b · ",number," frames · ",roundi(walked)," m · ",g.market.purse," coins left · ",g.workshop.tools.axe)

func run()->void:
	var args:=OS.get_cmdline_user_args()
	if args:
		folder=args[0]
	VDQuality.simulate_mobile=true
	app.slot=Main.SaveSlot.new("user://hearth-%d.json"%randi())
	root.add_child(app)
	app.set_physics_process(false)
	app.settings.quality=0
	app.settings.detailed=false
	var layer:=CanvasLayer.new()
	root.add_child(layer)
	layer.layer=124
	layer.add_child(dot)
	dot.mouse_filter=Control.MOUSE_FILTER_IGNORE
	dot.color=Color(1,1,1,.62)
	dot.size=Vector2(24,24)
	dot.hide()
	g.guide.configure(false)
	g.vitals.mode=0
	g.encounter.mode=0
	assert(g.origin.begin(g,"haven"))
	app.start(g)
	assert(not g.market.purse and not g.cargo.cells and not g.workshop.tools and not g.cargo.worn)
	await frames(6)
	app.command("cargo")
	await shot(6)
	app.command("back")
	await speak("notice")
	for id:String in ["registry","dispatch","lantern"]:await contract(id)
	await speak("warden")
	await contract("registry","deliver")
	await speak("tailor")
	await contract("dispatch","deliver")
	await leave()
	await route(coast.WEST)
	if g.contracts.has_method("field_case"):
		app.refresh_hud()
		app.command("nearby")
		var lamp:Dictionary=g.contracts.call("field_case",g,"lantern")
		assert(app.screen=="orders" and lamp)
		await frames(9)
		app.command("inspection/lantern/1/%d"%lamp.solution)
	assert(g.contracts.ready(g,"lantern"))
	await frames(4)
	await speak("warden")
	await contract("lantern","deliver")
	await contract("timber")
	await speak("joiner")
	await purchase("wood",4)
	await speak("warden")
	await contract("timber","deliver")
	await speak("pilot")
	await contract("letter")
	await speak("host")
	await contract("letter","deliver")
	await contract("note")
	await speak("smith")
	await contract("note","deliver")
	assert(g.market.purse>=64)
	await purchase("ore",2)
	await speak("seller")
	await purchase("wood",11)
	await purchase("stone",9)
	print("Purchased · ",g.inventory," · purse ",g.market.purse)
	await leave()
	await route(coast.WEST)
	await walk(coast.TURN)
	await walk(Vector2(-64,coast.CITY.y))
	await forge_at(Vector2(-68,-140))
	app.free()
	layer.free()
	quit()
