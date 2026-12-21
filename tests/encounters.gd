extends SceneTree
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
	var g := Main.Journey.new("Лагуна")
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
	app.command("break/open")
	app.command("break/hunt")
	app.command("resume")
	g.workshop.tools.axe = {"grade":1,"left":10}
	await process_frame
	tap(app.ui.attack)
	check(c.target==boar.id and app.scene.traveler.actor.tool==&"axe","touch attack")
	check(c.strike(e,g.site,g.position,v,1)!="","cooldown")
	for i in 17:
		app._physics_process(1.0/60)
	check(boar.health==1 and boar.alarm>0,"impact and reaction")
	boar.pos = Vector2.RIGHT
	c.advance(0.01,e,g.site,g.position,v,g.inventory)
	app.refresh_hud()
	check(c.warning==boar.id and app.ui.danger.visible,"telegraph")
	c.advance(0.58,e,g.site,g.position,v,g.inventory)
	tap(app.ui.dodge)
	check(c.evade>0 and not c.dodge(Vector2.UP,g.direction,v),"manual dodge and cooldown")
	c.advance(0.24,e,g.site,g.position,v,g.inventory)
	check(v.health==100,"evade damage")
	c.advance(2.1,e,g.site,g.position,v,g.inventory)
	c.advance(0.81,e,g.site,g.position,v,g.inventory)
	check(v.health==88,"receive damage")
	check(c.strike(e,g.site,g.position,v,0)=="","second strike")
	c.advance(0.3,e,g.site,g.position,v,g.inventory)
	check(g.inventory.get("meat",0)==1 and boar.absent>0,"loot with respawn timer")
	var slot := Main.SaveSlot.new()
	var restored := slot.decode_text(Main.SaveSlot.serialize(g))
	check(restored and restored.encounter.mode==1 and restored.ecology.animals[16].absent>0 and restored.vitals.health==88,"persist result")
	g.inventory.wood = 3
	g.inventory.stone = 1
	g.build()
	check(g.craft("game_stew")=="" and g.inventory.stew==1,"cook game")
	check(not c.clear_path(e,g.site,g.position,g.camps[0]),"camp blocks strikes")
	boar.absent = 0
	boar.alarm = 0
	check(not e.hostile(boar,g.position,1) and e.hostile(boar,g.position,2),"territorial option")
	app.command("break/open")
	app.command("break/hunt")
	app.command("break/hunt")
	app.command("resume")
	check(c.mode==0 and c.warning==-1 and not app.ui.dodge.visible,"return to calm")
	for suffix in ["",".bak"]:
		DirAccess.remove_absolute(app.slot.path+suffix)
	print("%d encounter checks, %d failures" % [checks,failures])
	quit(1 if failures else 0)
