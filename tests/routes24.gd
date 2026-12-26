extends "res://tests/promenade23.gd"
# Numbered map interaction. Real contracts and receipt, paid for by a
# normal first delivery. Capture starts after preparation. No actor grants.
const Road:=preload("res://tests/apprentice23.gd")
func touch(map:Control,at:Vector2,down:bool)->void:
	var event:=InputEventScreenTouch.new()
	event.index=1
	event.position=at
	event.pressed=down
	map._gui_input(event)
func run()->void:
	var args:=OS.get_cmdline_user_args()
	if args and DisplayServer.get_name()!="headless":
		directory=args[0]
		DirAccess.make_dir_recursive_absolute(directory)
	g=Main.Journey.new("Парус",7,true)
	g.guide.configure(false)
	g.encounter.mode=2
	g.vitals.mode=1
	assert(g.origin.begin(g,"haven"))
	var traveller:=Road.new()
	traveller.g=g
	traveller.speak("notice")
	for id:String in ["registry","scout","mine_clear","mine_boss","trail","lantern","dispatch"]:
		traveller.act("accept",id)
	traveller.speak("warden")
	traveller.act("deliver","registry")
	traveller.speak("host")
	var jobs:=g.artisans.offers(g,"host")
	assert(not traveller.failures and jobs)
	var issue:=g.artisans.place(g,"host",jobs[0].token)
	assert(not issue,issue)
	root.add_child(app)
	app.slot=Main.SaveSlot.new("user://journey-map.json")
	app.set_physics_process(false)
	app.start(g)
	await hold(5)
	var known:=g.depths.known.duplicate()
	var visited:=g.skills.visited.duplicate()
	app.command("chart")
	await hold(12)
	var m:=app.ui.atlas_view
	assert("registry" not in m.agenda and m.agenda.size()==7)
	assert(m.agenda.trail.goal.radius>0 and not m.agenda.scout.goal.radius)
	assert(m.agenda.make_host.master=="host" and m.agenda.make_host.number==7)
	app.command("atlas/show/scout")
	await hold(15)
	if not directory:
		app.command("atlas/show/mine_clear")
	else:
		assert(m.buttons.has("mine_clear"))
		for a:String in m.buttons:
			for b:String in m.buttons:
				if a!=b:assert(m.buttons[a].distance_to(m.buttons[b])>=43.)
		var point:Vector2=m.buttons.mine_clear
		touch(m,point,true)
		touch(m,point,false)
	assert(m.selected=="mine_clear")
	await hold(14)
	app.command("atlas/mute/mine_clear")
	assert("mine_clear" in g.contracts.muted)
	app.command("atlas/show/trail")
	app.command("atlas/follow/trail")
	await hold(15)
	assert(g.contracts.tracking=="trail")
	var mouse:=InputEventMouseButton.new()
	mouse.pressed=true
	mouse.button_index=MOUSE_BUTTON_WHEEL_UP
	mouse.position=m.size*.5
	var old:=m.zoom
	m._gui_input(mouse)
	assert(m.zoom>old)
	await hold(6)
	app.command("atlas/show/make_host")
	app.command("atlas/follow/make_host")
	await hold(15)
	app.command("atlas/key")
	await hold(7)
	app.command("atlas/key")
	app.command("back")
	await hold(5)
	assert(app.screen=="play" and known==g.depths.known and visited==g.skills.visited)
	var reload:=app.slot.read_game()
	assert(reload and "mine_clear" in reload.contracts.muted and reload.artisans.route=="host")
	assert(not reload.contracts.tracking)
	print("Routes24 · 7 leads and #7 host order · map / card / wheel / save OK ",frames)
	app.free()
	quit()
