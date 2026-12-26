extends SceneTree
const Main:=preload("res://main.gd")
func _initialize()->void:run.call_deferred()
func run()->void:
	var app:=Main.new()
	root.add_child(app)
	app.slot=Main.SaveSlot.new("user://guard.json")
	var g:=Main.Journey.new("Стойка",3,true)
	g.guide.configure(false)
	g.encounter.mode=2
	g.inventory.shield=1
	assert(g.equip("shield"))
	g.position=Vector2.ZERO
	g.direction=Vector2.RIGHT
	g.ecology.animals.clear()
	app.start(g)
	app.set_physics_process(false)
	await process_frame
	var c:=g.encounter
	var e:=g.ecology
	var v:=g.vitals
	var t:=InputEventScreenTouch.new()
	t.index=1
	t.position=app.ui.guard.get_global_rect().get_center()
	t.pressed=true
	root.push_input(t,true)
	assert(c.held)
	for i in 36:app._physics_process(.05)
	assert(c.guard>0 and v.stamina<91 and c.parry_time==0)
	var a:=Main.Journey.Ecology.Creature.new()
	a.kind="wolf"
	a.pos=Vector2.RIGHT
	e.animals.append(a)
	c.announce(a,g.position)
	var hp:=v.health
	var z:Dictionary=c.pending[0]
	assert(c.impact(z,e,g.site,g.position,v,g.inventory).begins_with("Блок"))
	assert(v.health==hp and c.held and not c.opening)
	a.pos=Vector2.LEFT
	c.announce(a,g.position)
	assert("спины" in c.impact(c.pending[0],e,g.site,g.position,v,g.inventory) and v.health<hp)
	t.pressed=false
	root.push_input(t,true)
	assert(not c.guard and not c.held)
	a.pos=Vector2.RIGHT
	assert(c.block(v,true,Vector2.RIGHT))
	assert("Парирование" in c.impact(z,e,g.site,g.position,v,g.inventory) and c.opening)
	v.stamina=.1
	assert("пробита" in c.advance(.1,e,g.site,g.position,v,g.inventory) and not c.held and c.stagger>0)
	print("Guard23 · sustained, directional leak, parry, release, exhaustion OK")
	quit()
