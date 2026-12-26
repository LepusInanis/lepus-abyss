extends "res://tests/work21_movie.gd"
## In-client repeatable test. Ingredients are the fixture, all stations and
## products must be built in sequence. Pointer and actions drive actual panels.
const BUILD := {
	"base":Vector2.ZERO, "wall":Vector2(0,-1), "roof":Vector2.ZERO,
	"bench":Vector2(-1,1), "forge":Vector2(1,1), "furnace":Vector2(2,0),
	"lab":Vector2(0,2), "chest":Vector2(1,0)
}

func piece(id: String) -> void:
	app.book("build",id)
	await frames(4)
	app.command("preview")
	app.cursor=BUILD[id]
	app.refresh_ghost()
	assert(not app.ui.primary.disabled,app.ui.details.text)
	await frames(4)
	app.command("confirm")
	await frames(6)
	app.command("cancel")
	assert(app.game.site.parts.back().kind==id)
	await frames(3)

func cut() -> void:
	var g := app.game
	app.book("craft","wood_handle")
	await frames(6)
	app.command("craft")
	await frames(4)
	var b:=app.production
	await stroke(b.origin,b.goal)
	await frames(2)
	app.command("back")
	await frames(6)
	app.book("craft","wood_handle")
	app.command("craft")
	b=app.production
	assert(g.workpiece.index==1 and g.workpiece.serial==1)
	await frames(5)
	await tap(Vector2(b.detail.line_x,175))
	await frames(5)
	assert(g.workpiece.carpentry())
	for i in 3:
		if not g.workpiece.knot(i):
			await tap(Vector2(312,92+i*60))
			break
	await frames(6)
	await tap(Vector2(505,302))
	await frames(5)
	await stroke(Hand.CENTER+Vector2.from_angle(b.detail.angle)*120,Hand.CENTER+Vector2.from_angle(b.detail.target)*120)
	await frames(6)
	assert(g.inventory.handle==1)
	app.command("resume")

func brew(id: String, flaw: bool) -> void:
	var g := app.game
	app.book("craft",id)
	await frames(7)
	app.command("craft")
	await frames(3)
	var w:=g.workpiece
	var p:=w.profile()
	for n in [1-int(p[0]),int(p[0])]:
		await tap(Vector2(120+n*211,145))
		await frames(6)
	await tap(Vector2(541,292))
	await frames(6)
	assert(w.current()=="infuse")
	await tap(Vector2(73+140*(2 if flaw else p[1]-1),296))
	await frames(5)
	await tap(Vector2(541,292))
	await frames(6)
	assert(w.current()=="strain")
	await tap(Vector2(73+140*p[2],298))
	await frames(5)
	await tap(Vector2(541,292))
	await frames(6)
	assert(w.current()=="bottle")
	if flaw:
		assert(w.can_correct())
		app.command("work/correct")
		await frames(8)
	assert(not w.bad_samples())
	await tap(Vector2(541,292))
	await frames(8)
	assert(not g.order and g.inventory.get("elixir."+w.solution+".prime",0)==1)
	app.command("resume")
	await frames(3)

func spinner() -> void:
	var g:=Main.Journey.new("Парус",3,true)
	g.guide.configure(false)
	g.position=Vector2(3,-5)
	g.inventory.spinner=1
	g.workshop.tools.rod={"grade":0,"left":40}
	assert(g.equip("rod"))
	app.start(g)
	await frames(9)
	app.book("fish","cast")
	await frames(7)
	app.command("cast/spinner")
	await frames(4)
	app.command("water_layer")
	await frames(3)
	app.command("water_layer")
	await frames(6)
	app.command("send_line")
	assert(g.line.phase=="wait" and g.line.layer==2)
	for step in 90:
		if g.line.phase!="wait":break
		app.ui.reeling=step>=6 and (step-6)%16<8
		await frames(1)
	assert(g.line.phase=="bite",g.line.why)
	await frames(4)
	app.command("set_hook")
	for i in 130:
		if g.line.phase!="fight":break
		app.ui.reeling=g.line.tension<g.line.target
		app.ui.gauge.press_left=g.line.direction>0
		app.ui.gauge.press_right=g.line.direction<=0
		await frames(1)
	assert(g.line.phase=="landed" and g.line.clean,g.line.why)
	await frames(9)
	app.command("keep_fish")
	await frames(10)
	assert(g.inventory.perch==1 and g.inventory.scale==1 and not g.line.fish)
	assert(app.slot.read_game().inventory.scale==1)

func run() -> void:
	var args := OS.get_cmdline_user_args()
	if args:folder=args[0]
	VDQuality.simulate_mobile=true
	app.slot=Main.SaveSlot.new("user://foundry-%d.json"%randi())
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
	if args.size()>1 and args[1]=="fish":
		await spinner()
	else:
		var g := Main.Journey.new("Свет",3,true)
		g.guide.configure(true)
		g.guide.explaining=false
		g.guide.active=false
		g.guide.step=""
		g.inventory.merge({"wood":18,"stone":14,"ore":2,"berry":3,"wheat":1,"quartz":1},true)
		app.start(g)
		await frames(7)
		for id: String in BUILD:await piece(id)
		assert(g.sheltered() and g.station_ready("lab"))
		await cut()
		await operate("batch_iron")
		await operate("socket_axe")
		assert(g.workshop.grade("axe")==2 and g.inventory.ingot==1)
		await brew("brew_tide",true)
		await brew("brew_sap",false)
		app.book("pack")
		await frames(11)
		var saved:=app.slot.read_game()
		assert(saved and saved.workshop.tools.axe.form==g.workshop.tools.axe.form)
		assert(saved.elixirs.records==g.elixirs.records and g.elixirs.records.size()==2)
		print("Foundry · gear ",g.workshop.tools.axe," doses ",g.elixirs.records)
	print("Foundry23 movie OK · ",number," frames")
	app.free()
	layer.free()
	quit()
