extends "res://tests/deep21_movie.gd"
## Controlled boss-room counterfactual. Equal health, training, armour and
## initial distance. No switch pulled, no consumables, AI and arena intact.
## Compare withdrawing with the same spear to holding ground and timing blocks.
const FLANK := {"mine":Vector2.LEFT,"crypt":Vector2.UP,"amber":Vector2.LEFT,
	"roost":Vector2.DOWN,"tide":Vector2.RIGHT}
const METHODS := ["withdraw","press","guard","hammer"]

func run()->void:
	root.add_child(app)
	app.set_physics_process(false)
	app.slot=Main.SaveSlot.new("user://approach23.json")
	app.settings.activate(0)
	for venue:String in FLANK:
		for method:String in METHODS:
			await fight(venue,method)
	app.free()
	print("Approach23 complete")
	quit()

func fight(venue:String,method:String)->void:
	g=Main.Journey.new("Прилив",6)
	g.encounter.mode=2
	g.vitals.mode=1
	g.guide.configure(false)
	var weapon:="maul" if method=="hammer" else "spear"
	g.inventory[weapon]=1
	g.encounter.practice[weapon]=20
	for item in ["armor.mail","armor.helm","armor.bracers","armor.greaves_iron"]:
		g.inventory[item]=1
		g.cargo.dress(item,g.inventory,g.workshop.tools)
	g.apply_stats()
	assert(g.equip(weapon))
	var dep:=g.depths
	g.position=dep.doors[venue]
	g.island.stream_around(g.position)
	dep.attach(g,venue,dep.BASE[venue])
	var a:=g.ecology.animals[3]
	g.position=a.pos+2.6*FLANK[venue]
	assert(dep.walkable(venue,g.position,g.RADIUS))
	app.controls.reset()
	app.start(g)
	await process_frame
	var c:=g.encounter
	var path:=0.0
	var hits:=0
	var seconds:=0.0
	var minimum:=g.vitals.stamina
	var guards:=0
	var previous:=g.position
	for i in 400:
		if app.screen=="death" or a.retired:break
		if i%50==0:await process_frame
		var distance:=g.position.distance_to(a.pos)
		var heading:=g.position.direction_to(a.pos)
		var warning:Dictionary=c.pending.get(a.id,{})
		var defence:=method in ["guard","hammer"]
		if defence and warning and warning.time<.21 and c.target<0 and not c.guard:
			app.command("block")
			guards+=int(c.guard>0)
		var step:=Vector2.ZERO
		if method=="withdraw" and c.recovery>0 and distance<3.15:
			step=-heading
		elif distance>(1.65 if method=="hammer" else 2.98):
			step=heading
		else:
			g.direction=heading
			if not c.guard and c.target<0 and c.recovery<=0 and g.vitals.stamina>=c.cost(c.Arsenal.WEAPONS[weapon].cost,g.vitals):
				if not defence or not warning or warning.time>.77:
					app.command("strike")
		app.controls.drive(step.rotated(PI/4+app.scene.yaw))
		app._physics_process(.05)
		hits+=int(c.landed)
		path+=g.position.distance_to(previous)
		previous=g.position
		seconds+=.05
		minimum=minf(minimum,g.vitals.stamina)
	assert(seconds>.01 and (a.sequence or hits))
	print("BOUT ",JSON.stringify([venue,method,roundi(seconds*20)*.05,roundi(g.vitals.health),a.health,a.retired,hits,guards,roundi(minimum),snappedf(path,.1)]))
