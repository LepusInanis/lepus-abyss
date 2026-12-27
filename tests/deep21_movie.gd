extends SceneTree
## Continuous play. Starting fixture supplies rations, armour and a blade just
## outside each threshold. Once the clock starts only input and UI commands
## change the journey. A separate test handles reload and contract receipts.
const Main:=preload("res://main.gd")
var app:=Main.new()
var g:Main.Journey
var folder:=""
var frame:=0
var frame_limit:=1100
var id:="mine"
var base:=Vector2.ZERO

func _initialize()->void:run.call_deferred()

func tick(count:int,axis:=Vector2.ZERO)->void:
	for i in count:
		app.controls.drive(axis.rotated(PI/4+app.scene.yaw))
		for sub in 2:app._physics_process(.05)
		if folder or frame%10==0:await process_frame
		if folder:
			await RenderingServer.frame_post_draw
			assert(root.get_texture().get_image().save_jpg(folder.path_join("%s%04d.jpg"%[id,frame]),.87)==OK)
		frame+=1
		if frame%50==0:print(frame," ",app.screen," ",g.position-base," hp ",roundi(g.vitals.health)," energy ",roundi(g.vitals.stamina))
		if app.screen=="death" or frame>frame_limit:
			print("route failed ",frame," ",g.position)
			quit(1)
			await process_frame

func travel(to:Vector2,radius:=.26)->void:
	for n in 140:
		var v:=base+to-g.position
		if v.length()<radius:break
		await tick(1,v.normalized())
	app.controls.reset()
	assert(g.position.distance_to(base+to)<radius,"blocked "+str(g.position)+" toward "+str(to))

func nearby()->void:
	await tick(3)
	print(frame," ",app.ui.nearest_action," ",app.ui.source_id)
	app.command("nearby")
	await tick(4)

func collect()->void:
	await nearby()
	assert(app.screen=="loot","open")
	app.command("take/all")
	if app.screen!="play":app.command("resume")
	await tick(4)

func skirmish(index:int)->void:
	var a:=g.ecology.animals[index]
	var c:=g.encounter
	for i in 480:
		if a.absent:break
		var delta:=a.pos-g.position
		var dir:=delta.normalized()
		if g.vitals.health<64 and not g.vitals.treatment and g.inventory.wrap:
			app.command("break/open")
			app.command("break/wrap")
		if a.boss=="crypt":
			# Respect the core of a wave. Step outside the seal instead of
			# spending all stamina blocking telegraphs that will miss.
			var zone:Dictionary=c.pending.get(a.id,{})
			if i%20==0:print("Guardian ",a.health," ",delta.length()," ",zone.get("name","")," ",c.recovery)
			if zone and zone.name.begins_with("Печать") and c.countdown<.87 and c.target<0:
				await tick(1,-dir if delta.length()<2.95 else Vector2.ZERO)
				continue
			if zone and zone.inside and delta.length()>1.28:
				await tick(1,dir)
				continue
			if c.target<0 and g.vitals.stamina<28 and not c.opening and delta.length()<1.25:
				await tick(1)
				continue
		if (id!="crypt" or a.boss=="" or g.vitals.stamina>24) and c.warning>=0 and (id=="mine" or c.contacts(c.pending[c.warning],g.position)) and c.countdown<.32 and c.guard<=0 and c.can_cancel() and not c.guard_wait:
			app.command("block")
		# The forge-bought short pick has less reach than the two-handed maul.
		var distance:=1.39 if g.hand=="warpick" else 1.82
		if delta.length()>distance or dir.dot(g.direction)<.8:
			await tick(1,dir)
		else:
			app.controls.reset()
			if c.recovery<=0 and not c.guard and g.vitals.stamina>=((19 if c.opening else 27) if id=="crypt" else 16):
				app.command("strike")
			await tick(1)
	print("Defeat ",a.kind," ",frame," HP ",g.vitals.health," attack count ",a.sequence)
	assert(a.absent and a.retired)
	await travel(a.pos-base,1.18)
	await collect()
	if index<3:
		while g.vitals.stamina<(101 if id=="crypt" else 85) and not g.encounter.pending:await tick(4)

func run()->void:
	var args:=OS.get_cmdline_user_args()
	if args:folder=args[0]
	if args.size()>1:id=args[1]
	app.slot=Main.SaveSlot.new("user://run"+id+".json")
	root.add_child(app)
	app.set_physics_process(false)
	g=Main.Journey.new("Прилив",5)
	g.encounter.mode=2
	g.skills.rpg.earn("hunt",1500)
	for stat in ["strength","strength","endurance","endurance","vitality"]:g.skills.rpg.invest(stat)
	g.encounter.practice.sword=55
	g.vitals.mode=1
	g.inventory.sword=1
	g.inventory.maul=1
	g.encounter.practice.maul=55
	g.inventory.wrap=6
	g.inventory.supper=4
	for item:String in g.Cargo.ARMOR:
		if item=="shirt":continue
		g.inventory[item]=1
		g.cargo.dress(item,g.inventory,g.workshop.tools)
	g.apply_stats()
	g.equip("maul" if id=="crypt" else "sword")
	base=g.depths.DOORS[id]
	g.position=base+Vector2.RIGHT*3.6
	g.island.stream_around(g.position)
	app.start(g)
	await tick(5)
	await travel(Vector2(1.3,0))
	await nearby()
	assert(g.depths.active==id)
	base=g.depths.BASE[id]
	await tick(5)
	assert(not app.scene.chunks)
	if id=="mine":
		await travel(Vector2(2,0))
		await skirmish(0)
		await travel(Vector2(11,0))
		await travel(Vector2(11,-5.3))
		await nearby()
		await collect()
		await travel(Vector2(11,0))
		await skirmish(1)
		await travel(Vector2(11,8.5))
		await skirmish(2)
	else:
		await travel(Vector2(0,-2))
		await skirmish(0)
		await travel(Vector2(0,-12))
		await skirmish(1)
		await travel(Vector2(-7,-12))
		await nearby()
		await collect()
		await travel(Vector2(0,-12))
		await skirmish(2)
		await travel(Vector2(10,-12))
	while g.vitals.stamina<g.vitals.max_stamina-1 and not g.encounter.pending:await tick(4)
	await skirmish(3)
	assert(g.depths.report(id).clear and g.inventory.get("seal_"+id)==1)
	if id=="mine":
		await travel(Vector2(18,8.5))
		await travel(Vector2(11,8.5))
		await travel(Vector2(11,0))
	else:
		await travel(Vector2(10,-12))
		await travel(Vector2(0,-12))
	await travel(Vector2.ZERO)
	await nearby()
	assert(not g.depths.active and app.slot.read_game().depths.report(id).clear)
	await tick(8)
	print("Deep21 ",id," frames ",frame," hp ",g.vitals.health)
	quit()
