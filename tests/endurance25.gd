extends "res://tests/endurance24.gd"
# Wall-time soak, deliberately staged transfers, actor positions and supplies.
# Not the unassisted progression trial. Keep one game and slot across circuits.
var side:=false
var baseline:=-1
var strikes:=0
var checks:=0
func change(level:int)->void:
	app.settings.activate(level)
	app.apply_settings()
	app.show_world(app.game)
	app.resume()
	print("HOT25 ",level," ",root.scaling_3d_scale," ",root.msaa_3d)
	assert(root.msaa_3d==0)

func at_phase(phase:int)->void:
	var g:=app.game
	side=false
	if app.ui.watching():app.back()
	if app.screen!="play":app.resume()
	if baseline<0:baseline=3 if "ultra" in OS.get_cmdline_user_args() else 1
	if phase==0 and loops and loops%3==0:change(2)
	if phase==1 and loops and loops%3==0:change(baseline)
	if phase==9:g.encounter.cancel()
	super(phase)
	if failed:return
	if phase==0:
		app.auto_time=30
		app._physics_process(.05)
		if app.auto_time>=30:failed="autosave"
		print("LOOP25 ",loops," ",root.scaling_3d_scale," ",app.settings.selected_quality()," ",strikes," ",checks)
	if phase==2:
		var stairs:Dictionary=g.town.walk.plans.tavern.stairs
		var point:Vector3=g.town.transforms.tavern*Vector3(stairs.x,0,stairs.back-.78)
		g.position=g.town.center+Vector2(point.x,point.z)
		g.town.align(g.position)
		g.town.walk.level=1
		g.town.walk.progress=1.
		g.town.walk.locate()
		g.island.stream_around(g.position)
		if g.town.walk.room!="tavern":failed="floor"
	if phase==3:
		g.inventory["elixir.focus.prime"]=1
		app.refresh_hud()
		g.techniques.invoke(g,"elixir.focus.prime")
		app.command("break/open")
		app.command("hero/effects")
	if phase==7:
		app.command("break/open")
		app.command("hero/tracks")
		app.command("tree_for/nature")
		app.command("reel/open")
		if not app.ui.watching():failed="preview"
		else:
			app.propagate_notification(Node.NOTIFICATION_APPLICATION_PAUSED)
			assert(app.ui.player25.suspended)
			app.propagate_notification(Node.NOTIFICATION_APPLICATION_RESUMED)
			assert(not app.ui.player25.suspended)
			checks+=1
	if phase==8:
		g.direction=Vector2.RIGHT
		g.vitals.health=g.vitals.max_health
		for a in g.ecology.animals:
			if a.absent<=0 and a.pos.distance_to(g.position)<45:
				a.pos=g.position+Vector2.RIGHT*1.1
				break
		app.command("strike")

func target(phase:int,elapsed:float)->Vector2:
	if phase==3 and elapsed>=4 and not side:
		app.resume()
		side=true
	if phase==7 and elapsed>=6 and not side:
		app.back()
		app.resume()
		side=true
	if phase==8 and not side:
		app._physics_process(.05)
		strikes+=1
		if elapsed>=1.8:
			app.command("evade")
			side=true
	return super(phase,elapsed)
