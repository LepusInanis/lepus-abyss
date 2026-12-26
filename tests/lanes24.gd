extends SceneTree
# Controlled spacing comparison, separate from the uninterrupted campaign.
# Only the opening positions and test gear are supplied. Use the actual G7
# room floors, player collision and attack clock, no simulation grace.
const G:=preload("res://modules/game/journey.gd")

func _initialize()->void:
	var g:=G.new("Прилив",7,true)
	g.encounter.mode=2
	g.vitals.mode=1
	g.guide.configure(false)
	g.position=g.depths.doors.mine+Vector2.DOWN*1.65
	g.town.align(g.position)
	g.island.stream_around(g.position)
	assert(g.depths.interact_now(g,"mine"))
	for kind:String in ["bandit","wolf"]:
		for start:Vector2 in [Vector2(7.5,0),Vector2(24,7)]:
			run(g,kind,start)
	quit()

func run(g:G,kind:String,start:Vector2)->void:
	var base:=g.depths.BASE.mine as Vector2
	g.position=base+start
	g.encounter=G.Encounter.new()
	g.encounter.mode=2
	g.vitals=G.Vitals.new()
	g.vitals.mode=1
	g.inventory.spear=1
	assert(g.equip("spear"))
	var c:=g.encounter
	var e:=g.ecology
	e.animals.clear()
	var a:=G.Ecology.Creature.new()
	a.kind=kind
	a.home=g.position+Vector2.RIGHT
	a.pos=a.home
	a.health=a.max_health()
	a.regional=true
	a.instance=kind=="bandit"
	a.dir=Vector2.LEFT
	e.animals.append(a)
	e.ticks=0
	e.elapsed=0
	e.last_step=g.position
	var hits:=0
	var time:=0.
	var strikes:=0
	for i in 240:
		var before:=g.position
		var forward:=g.position.direction_to(a.pos)
		var d:=g.position.distance_to(a.pos)
		if c.target<0:
			if c.recovery>0 and d<3.36:g.walk(-forward.rotated(PI/4),.05)
			elif d>c.Arsenal.WEAPONS.spear.reach-.12:g.walk(forward.rotated(PI/4),.05)
			elif not c.recovery:
				if not c.strike(e,g.site,g.position,g.vitals,forward):strikes+=1
		g.advance_time(.05,before!=g.position)
		c.advance(.05,e,g.site,g.position,g.vitals,g.inventory)
		assert(g.island.clear_at(g.position,g.RADIUS) and g.island.clear_at(a.pos,a.radius))
		hits+=int(c.landed)
		time+=.05
		if a.absent or g.vitals.health<=0:break
	print("Lane ",JSON.stringify([kind,"gallery" if start.y==0 else "arena",snappedf(time,.05),strikes,hits,roundi(g.vitals.health),roundi(g.vitals.stamina),a.sequence,a.absent>0]))
	assert(strikes and a.sequence)
