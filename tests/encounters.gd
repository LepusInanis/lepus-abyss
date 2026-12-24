extends SceneTree
const Steps := preload("res://tests/production_steps.gd")
const Main := preload("res://main.gd")
var checks := 0
var failures := 0

func check(ok: bool, detail: String) -> void:
	checks += 1
	if not ok:
		failures += 1
		push_error(detail)

func _initialize() -> void:
	run.call_deferred()

func tap(button: Button) -> void:
	for pressed in [true,false]:
		var event := InputEventScreenTouch.new()
		event.pressed = pressed
		event.position = button.get_global_rect().get_center()
		root.push_input(event,true)

func run() -> void:
	var app := Main.new()
	app.slot = Main.SaveSlot.new("user://fight-%08x.json"%randi())
	root.add_child(app)
	var g := Main.Journey.new("Лагуна",2)
	app.start(g)
	app.set_physics_process(false)
	var c := g.encounter
	var e := g.ecology
	var v := g.vitals
	var boar := e.animals[16]
	boar.pos = Vector2.RIGHT
	check(boar.kind=="boar" and not e.hostile(boar,g.position,c.mode),"peaceful default")
	app.command("strike")
	check(c.target==-1 and not app.ui.attack.visible,"no accidental attack")
	g.encounter.mode = 1
	app.refresh_hud()
	g.inventory.sword = 1
	check(g.equip("sword"),"equip sword")
	await process_frame
	tap(app.ui.attack)
	check(c.target==boar.id and app.scene.traveler.attachment!=null,"touch attack")
	check(c.strike(e,g.site,g.position,v)!="","cooldown")
	for i in 17:
		app._physics_process(1.0/60)
	check(0<boar.health and boar.health<boar.max_health() and boar.alarm>0,"impact and reaction")
	boar.pos = Vector2.RIGHT
	c.advance(0.01,e,g.site,g.position,v,g.inventory)
	app.refresh_hud()
	check(c.warning==boar.id and app.ui.danger.visible,"telegraph")
	c.advance(0.58,e,g.site,g.position,v,g.inventory)
	tap(app.ui.dodge)
	check(c.evade>0 and not c.dodge(Vector2.UP,g.direction,v),"manual dodge and cooldown")
	# Move out of the locked lane. Starting the dodge alone cannot evade it.
	g.position=Vector2(0,.86)
	c.advance(0.42,e,g.site,g.position,v,g.inventory)
	g.position=Vector2.ZERO
	boar.pos=Vector2.RIGHT
	check(v.health==100,"evade damage")
	c.advance(2.1,e,g.site,g.position,v,g.inventory)
	c.advance(1.0,e,g.site,g.position,v,g.inventory)
	boar.health=3
	check(v.health==74,"receive damage")
	check(c.strike(e,g.site,g.position,v)=="","second strike")
	c.advance(0.3,e,g.site,g.position,v,g.inventory)
	check(boar.absent>0 and c.remaining("sword")==58,"armed finisher without forced counter")
	boar.absent = 0
	boar.health = 1
	boar.alarm = 5
	var drop := g.drop_near()
	check(drop!="" and not g.inventory.has("meat"),"manual loot")
	g.inventory.dagger = 1
	check(g.pickup(drop)!="" and g.cut(drop)!="","no knife, no meat")
	check(g.equip("dagger") and g.cut(drop,"meat")=="" and g.equip("sword"),"meat separated")
	g.inventory.meat = 100000
	check(g.pickup(drop)!="" and g.drop_near()==drop,"full bag")
	g.inventory.erase("meat")
	var saved := Main.SaveSlot.new().decode_text(Main.SaveSlot.serialize(g))
	check(saved and saved.drop_near()==drop and saved.pickup(drop)=="" and saved.pickup(drop)!="","restore and take once")
	g.position = Vector2(-5,0)
	check(g.pickup(drop)!="","no distant loot")
	g.position = Vector2.ZERO
	check(g.pickup(drop)=="" and g.inventory.meat==1,"manually take")
	g.inventory.erase("meat")
	c.advance(2.1,e,g.site,g.position,v,g.inventory)
	c.advance(0.71,e,g.site,g.position,v,g.inventory)
	app.refresh_hud()
	tap(app.ui.guard)
	c.advance(0.3,e,g.site,g.position,v,g.inventory)
	check(c.opening>0 and v.health==70,"timed block")
	check(c.strike(e,g.site,g.position,v)=="","counter")
	c.advance(0.3,e,g.site,g.position,v,g.inventory)
	check(g.equip("dagger") and g.cut(g.drop_near(),"meat")=="" and g.equip("sword"),"separate second carcass")
	check(g.pickup(g.drop_near())=="" and g.inventory.get("meat",0)==1 and boar.absent>0,"loot with respawn timer")
	var slot := Main.SaveSlot.new()
	var restored := slot.decode_text(Main.SaveSlot.serialize(g))
	check(restored and restored.encounter.mode==1 and restored.ecology.animals[16].absent>0 and restored.vitals.health==70 and restored.encounter.weapon=='sword',"persist result")
	g.inventory.wood = 3
	g.inventory.stone = 1
	g.build()
	g.site.add("fire",Vector2(-1,1),0)
	g.tend("fuel")
	g.tend("light")
	check(Steps.craft(g,"game_stew")=="" and g.inventory.stew==1,"cook game")
	check(not c.clear_path(e,g.site,g.position,g.camps[0]),"camp blocks strikes")
	boar.absent = 0
	boar.alarm = 0
	check(not e.hostile(boar,g.position,1) and e.hostile(boar,g.position,2),"territorial option")
	app.command("break/open")
	app.command("break/hunt")
	app.command("break/hunt")
	app.command("resume")
	check(c.mode==1 and app.ui.dodge.visible,"hunt locked")
	g.inventory.wood = 20
	check(Steps.craft(g,"club")!="" and g.inventory.wood==20,"clubs need a workbench")
	g.inventory.stone = 8
	check(g.site.place(g.island,g.position,g.inventory,"forge",Vector2(0,-1),0)=="","place forge")
	# Validate the fixture too. A bench at (1,1) overlaps the camp and
	# used to trigger backup recovery instead of checking shield wear.
	check(g.site.place(g.island,g.position,g.inventory,"bench",Vector2(.48,1.48),0)=="","place bench clear of camp")
	assert(Steps.craft(g,"axe0")=="")
	for key: String in g.Data.Arsenal.WEAPONS:
		g.inventory.wood = 10
		g.inventory.ingot = 2
		g.inventory.stone = 8
		g.inventory.fiber = 20
		if key!="fists":
			check(Steps.craft(g,key)=="","recipe "+key)
		check(g.equip(key),"equip "+key)
		boar.pos = Vector2.RIGHT
		boar.health = boar.max_health()
		c.recovery = 0
		c.grace = 10
		v.stamina = 100
		app.command("strike")
		check(c.target==boar.id and c.recovery>0 and v.stamina<100,"action "+key)
		c.advance(1.8,e,g.site,g.position,v,g.inventory)
		check(0<boar.health and boar.health<boar.max_health() and (key!="fists" or boar.health==boar.max_health()-1),"damage without mandatory counter "+key)
	c.cancel()
	c.recovery = 0
	c.grace = 0
	boar.pos = Vector2.RIGHT
	boar.absent = 0
	boar.health = 3
	check(c.strike(e,g.site,g.position,v,Vector2.LEFT)!="" and c.target<0,"facing")
	var before := c.remaining("shield")
	c.announce(boar,g.position)
	c.pending[boar.id].time=.1
	check(c.block(v),"raise shield")
	c.advance(0.11,e,g.site,g.position,v,g.inventory)
	check(c.remaining("shield")==before-1,"wear only on contact")
	c.announce(boar,g.position)
	c.pending[boar.id].time=.05
	c.grace = 0
	v.health = 1
	app._physics_process(0.1)
	check(v.health==0 and app.screen=="death" and v.cause=="Атака противника","fatal attack")
	var copy := app.slot.read_game()
	check(copy and copy.encounter.remaining("shield")==before-1,"persist shield wear")
	app.command("respawn")
	check(app.screen=="play" and g.inventory.shield>0 and g.position.distance_to(boar.pos)>=6,"respawn outside pack")
	for suffix in ["",".bak"]:
		DirAccess.remove_absolute(app.slot.path+suffix)
	print("%d encounter checks, %d failures" % [checks,failures])
	quit(1 if failures else 0)
