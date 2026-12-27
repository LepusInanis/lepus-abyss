extends "res://tests/orbit23.gd"
## Real touch events. One isolated duel in the normal game client. The
## starting sword, wolf and location are fixtures, not a progression run.
var g:=Main.Journey.new("Лагуна",2)
var folder:=""
var frame:=0
var hits:=0
var replies:=0
var held:=false

func step(count:=1)->void:
	for i in count:
		app._physics_process(.05)
		if g.encounter.landed:
			hits+=1
			if g.encounter.charged:replies+=1
		if folder and frame%2==0:
			await RenderingServer.frame_post_draw
			assert(root.get_texture().get_image().save_jpg(folder.path_join("arm%04d.jpg"%(frame/2)),.91)==OK)
		elif not folder:await process_frame
		frame+=1

func run()->void:
	var args:=OS.get_cmdline_user_args()
	if args and args[0]!="-":folder=args[0]
	root.add_child(app)
	app.slot=Main.SaveSlot.new("user://duel24.json")
	app.set_physics_process(false)
	app.settings.activate(0)
	app.settings.weather=1
	app.settings.views[0]=Vector3(-27,43,6.6)
	g.guide.configure(false)
	g.encounter.mode=2
	g.vitals.mode=1
	g.inventory.sword=1
	assert(g.equip("sword"))
	g.position=Vector2.ZERO
	g.direction=Vector2.RIGHT
	var foe:Main.Journey.Ecology.Creature
	for a in g.ecology.animals:
		if not foe and a.kind=="wolf":
			foe=a
			foe.pos=Vector2(3.2,0)
			foe.dir=Vector2.LEFT
			foe.alarm=5.
		else:a.absent=100.
	assert(foe)
	app.start(g)
	await process_frame
	var c:=g.encounter
	var p:=root.get_visible_rect().size*.42
	var attack:=app.ui.attack.get_global_rect().get_center()
	var guard:=app.ui.guard.get_global_rect().get_center()
	var stick:=app.ui.stick.get_global_rect().get_center()
	var start:=app.scene.yaw
	finger(0,stick+Vector2.RIGHT.rotated(PI/4+app.scene.yaw)*63,true)
	finger(1,p,true)
	finger(2,attack,true)
	for i in 10:
		drag(1,p+Vector2.RIGHT*i*6)
		drag(0,stick+Vector2.RIGHT.rotated(PI/4+app.scene.yaw)*63)
		await step()
	print("Press ",c.draw_time," yaw ",start," → ",app.scene.yaw," moved ",g.position)
	assert(app.controls.finger==0 and app.scene.yaw!=start and c.draw_time>=c.HOLD)
	finger(1,p+Vector2.RIGHT*54,false)
	finger(0,stick,false)
	finger(2,attack,false)
	print("Release ",c.target," ",c.heavy," foe ",foe.pos)
	assert(c.target==foe.id and c.heavy and app.attack_pointer==-1)
	for i in 155:
		if foe.absent or g.vitals.health<=0:break
		if held:
			if not c.held or c.opening:
				finger(3,guard,false)
				held=false
		elif c.warning>=0 and c.countdown<.18 and c.can_cancel():
			finger(3,guard,true)
			held=true
		elif c.opening>0 and not c.recovery:
			finger(2,attack,true)
			finger(2,attack,false)
		await step()
	await step(10)
	print("Manual · hits ",hits," counters ",replies," HP ",g.vitals.health," enemy ",foe.health," absent ",foe.absent)
	assert(hits>0 and app.controls.finger==-1 and not app.orbit.fingers)
	app.queue_free()
	await process_frame
	quit()
