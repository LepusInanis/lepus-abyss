extends SceneTree
# Contact and perception unit scenarios. Fixture creates combatants and
# skills-free weapons but never alters rewards, damage rolls or XP.
const Store:=preload("res://modules/core/save_slot.gd")
const G:=Store.Journey
const Telegraph:=preload("res://modules/ui/telegraph.gd")
var save:=Store.new("user://witness24.json")

func _initialize()->void:
	var success:=trajectory()
	success=obstacle() and success
	success=forest() and success
	success=arena() and success
	success=census() and success
	success=detours() and success
	if not success:
		quit(1)
		return
	print("Pursuit24 · sector, contact, poise, feint, flank, sweep, alert, corner, search and migration passed")
	quit()

func trajectory()->bool:
	var g:=G.new("Термометр",3)
	var c:=g.encounter
	var e:=g.ecology
	var v:=g.vitals
	var site:=g.site
	var p:=Vector2.ZERO
	e.animals.clear()
	c.mode=2
	c.grace=20
	v.mode=1
	g.inventory.maul=1
	g.inventory.sword=1
	var a:=G.Ecology.Creature.new()
	a.kind="bandit"
	a.pos=Vector2(1,0)
	a.home=a.pos
	a.health=a.max_health()
	e.animals.append(a)
	assert(g.equip("sword"))
	assert(not c.strike(e,site,p,v,Vector2.RIGHT))
	var fee:=v.max_stamina-v.stamina
	var fast:=c.delay
	a.pos=Vector2.UP
	c.advance(fast+.005,e,site,p,v,g.inventory)
	assert(c.target==a.id and not c.landed and not c.can_cancel())
	a.pos=Vector2.RIGHT
	c.advance(.035,e,site,p,v,g.inventory)
	assert(c.target<0 and c.landed)
	var hp:=a.health
	c.advance(c.recovery+.03,e,site,p,v,g.inventory)
	assert(not c.landed and a.health==hp)
	assert(not c.strike(e,site,p,v,Vector2.RIGHT))
	assert(c.link and c.delay<fast and c.can_cancel())
	assert(c.dodge(Vector2.DOWN,Vector2.RIGHT,v))
	var paid:=v.stamina
	c.advance(c.recovery+.76,e,site,p,v,g.inventory)
	assert(a.health==hp and v.stamina==paid)
	assert(not c.strike(e,site,p,v,Vector2.RIGHT,true))
	assert(c.heavy and paid-v.stamina>fee and c.delay>fast)
	a.pos=Vector2.RIGHT.rotated(1.12)
	c.advance(c.delay+.15,e,site,p,v,g.inventory)
	assert(c.target<0 and not c.landed and c.recovery>0 and a.health==hp)
	assert(g.equip("maul") and c.lockout>.4 and not c.can_cancel())
	c.advance(c.recovery+.1,e,site,p,v,g.inventory)
	v.stamina=100.
	a.pos=Vector2.RIGHT
	c.grace=0
	c.announce(a,p)
	assert(not c.strike(e,site,p,v,Vector2.RIGHT,true))
	c.advance(c.delay+.02,e,site,p,v,g.inventory)
	assert(c.landed and not a.winding)
	c.cancel()
	a.absent=0.
	a.pos=Vector2.RIGHT
	a.sequence=1
	c.announce(a,p)
	assert(c.pending[a.id].feint)
	c.advance(.39,e,site,p,v,g.inventory)
	assert(not c.pending[a.id].feint and c.pending[a.id].time>=.8)
	c.cancel()
	v.stamina=100.
	g.inventory.shield=1
	assert(g.equip("shield") and c.block(v,true,Vector2.RIGHT))
	a.pos=Vector2.RIGHT.rotated(1.13)
	c.announce(a,p)
	assert("сбоку" in c.impact(c.pending[0],e,site,p,v,g.inventory) and v.health<100 and not c.opening)
	c.cancel()
	a.kind="boar"
	a.pos=Vector2.RIGHT*3
	c.announce(a,p)
	var z:Dictionary=c.pending[0]
	z.time=.2
	var prev:=a.pos
	c.advance(.045,e,site,p,v,g.inventory)
	assert(prev.distance_to(a.pos)>.1 and a.pos.distance_to(p)>.6)
	print("Timeline · light ",fast," s / ",fee," stamina · second, cancel and heavy miss OK")
	return true

func obstacle()->bool:
	var g:=G.new("Прилив",7,true)
	g.encounter.mode=2
	g.vitals.mode=1
	g.guide.configure(false)
	assert(g.origin.begin(g,"haven"))
	g.position=g.depths.doors.mine+Vector2.DOWN*1.65
	g.town.align(g.position)
	g.island.stream_around(g.position)
	assert(g.depths.interact_now(g,"mine"))
	var e:=g.ecology
	var base:=g.position
	var post:=e.animals[0]
	post.pos=base+Vector2(4.5,0)
	post.witness(base+Vector2(11,0))
	post.alarm=5
	g.position=base+Vector2(11,-4)
	assert(not e.passage(post.pos,g.position))
	g.encounter.announce(post,g.position)
	assert(not g.encounter.clear_path(e,g.site,g.position,post.pos))
	var health:=g.vitals.health
	g.encounter.impact(g.encounter.pending[0],e,g.site,g.position,g.vitals,g.inventory)
	assert(g.vitals.health==health)
	g.encounter.cancel()
	e.advance(.2,.5,g.position,g.site)
	assert(post.search>0 and post.last_seen!=g.position)
	var boss:=e.animals.back() as G.Ecology.Creature
	# Thirty minutes of turn steps, isolated from the real-time soak.
	for i in 9000:e.sentry(boss,g.site)
	assert(is_equal_approx(boss.dir.length(),1.))
	var overlay:=Telegraph.new()
	overlay.state=g
	var facing:=overlay.sightline(post,e)
	assert(facing.size()==21 and overlay.sightline(post,e)==facing)
	post.dir=post.dir.orthogonal()
	assert(overlay.sightline(post,e)!=facing and overlay.cones.size()==1)
	post.dir=-post.dir.orthogonal()
	overlay.free()
	var text:=save.serialize(g)
	var copy:=save.decode_text(text)
	assert(copy and copy.depths.active=="mine")
	var restored:=copy.ecology.animals[0]
	assert(restored.watched and restored.alarm==post.alarm and restored.last_seen==post.last_seen and restored.post==post.post)
	var legacy:=g.depths.encode(g.position).duplicate(true)
	for row:Array in legacy.runs.mine.rows:row.resize(4)
	assert(copy.depths.interact_now(copy,"exit")==false)
	copy.depths.leave(copy)
	assert(copy.depths.restore(copy,legacy))
	var length:=0.
	for i in 32:
		var old:=post.pos
		e.advance(.2,.5,g.position,g.site)
		length+=old.distance_to(post.pos)
		assert(old.distance_to(post.pos)<1.001 and e.passage(old,post.pos,g.site,post.radius))
		if post.last_seen==g.position and post.pos.distance_to(g.position)<2.:break
	assert(post.last_seen==g.position and post.watched and length>5. and post.pos.distance_to(g.position)<2.)
	g.position=base+Vector2(23,8)
	e.advance(.2,.5,g.position,g.site)
	assert(not post.watched and not post.alarm)
	for step in 18:e.advance(.2,.5,g.position,g.site)
	assert(post.pos.distance_to(post.home)<5.)
	print("Corner · tracked through ",length," m, broke pursuit outside territory")
	return true

func forest()->bool:
	var g:=G.new("Прилив",7,true)
	g.guide.configure(false)
	g.encounter.mode=2
	var e:=g.ecology
	var a:=e.animals[0]
	a.witness(a.pos)
	a.alarm=3
	a.speed=4.35
	var copy:=save.decode_text(save.serialize(g))
	assert(copy and copy.ecology.animals[0].watched)
	assert(is_equal_approx(copy.ecology.animals[0].speed,4.35))
	var bad:=e.encode()
	bad.trails[0][1]=INF
	assert(not G.Ecology.new(g.island).restore(bad))
	return true

func arena()->bool:
	var g:=G.new("Прилив",7,true)
	var c:=g.encounter
	for key:String in g.depths.doors:
		var boss:=g.depths.creature(key,3)
		var pattern:Array=[]
		for level in 3:
			c.cancel()
			boss.sequence=1
			boss.misses=0 if level==0 else 2
			boss.last_heading=Vector2.DOWN
			boss.silenced=level==2
			c.announce(boss,boss.pos+Vector2.RIGHT*1.5)
			var z:Dictionary=c.pending[3]
			pattern.append([z.name,z.time,z.echoes.size(),z.damage])
		print("Arena ",key," ",pattern)
		assert(pattern[1][0]!=pattern[0][0] and pattern[1][1]>pattern[0][1] and pattern[2][2]==0 and pattern[2][3]<pattern[1][3])
	return true

func census()->bool:
	# Distribution sample only. Identical world coordinates by day and
	# night, no changes to the generation or the player's progression.
	for seed_name in ["Дозор","Пепел","Отмель"]:
		var g:=G.new(seed_name,7,true)
		var e:=g.ecology
		e.aggression=2
		var biomes:={}
		var encountered:={}
		for ray in [Vector2.RIGHT,Vector2.DOWN,Vector2.LEFT,Vector2.UP]:
			var seen:={}
			for n in range(1,21):
				var center:=Vector2(-566,-26)+Vector2(ray)*n*16
				for clock in [.47,.82]:
					e.advance(.2,clock,center,g.site)
					for a in e.animals:
						if not a.regional or a.retired or a.absent or center.distance_to(a.pos)>18.:continue
						assert(not g.island.land.protected(a.pos))
						var zone:=g.island.land.region(a.home)
						biomes[zone]=true
						seen[a.home]=true
						encountered[a.kind]=true
			print("G7 ",seed_name," → ",ray," near territories ",seen.size())
			assert(seen.size()>0)
		print("Regions ",biomes.keys()," species ",encountered.size())
		assert(biomes.size()>1 and encountered.size()>3)
	return true

func detours()->bool:
	# Hand-authored sneaking attempts, distinct from rush24 and the
	# recorded mine solution. Stop at detection, do not claim a reward
	# here. Use the actual floor collision and latch delay.
	var g:=G.new("Прилив",7,true)
	g.encounter.mode=2
	g.vitals.mode=1
	g.guide.configure(false)
	assert(g.origin.begin(g,"haven"))
	const PATHS:={
		"crypt":[Vector2(-.52,-12.4),Vector2(-7.3,-12.4)],
		"amber":[Vector2(-1.52,0),Vector2(-1.52,8.33),Vector2(-9.75,8.33)],
		"roost":[Vector2(.54,-6.46),Vector2(13.45,-6.46)],
		"tide":[Vector2(-9.54,.48),Vector2(-9.54,-8.24),Vector2(-15.9,-8.24)]}
	for id:String in PATHS:
		g.position=g.depths.doors[id]+Vector2.DOWN*1.65
		g.town.align(g.position)
		g.island.stream_around(g.position)
		assert(g.depths.interact_now(g,id))
		var e:=g.ecology
		var origin:=g.position
		var ready:=0
		var alarms:=0
		for wait in range(0,20,2):
			g.position=origin
			g.depths.refuge=Vector2.INF
			for i in 4:e.animals[i]=g.depths.creature(id,i)
			e.ticks=0
			e.elapsed=0
			e.last_step=origin
			var path:Array=PATHS[id].duplicate()
			var idle:=0.
			for n in 860:
				if n>=wait*20:
					if path:
						var target:Vector2=origin+path[0]
						g.walk(g.position.direction_to(target).rotated(PI/4)*.44,.05)
						if g.position.distance_to(target)<.09:path.pop_front()
					else:idle+=.05
				e.advance(.05,.5,g.position,g.site)
				g.depths.advance(.05,g.position)
				if g.depths.exposed(g.position):
					alarms+=1
					break
				if idle>=1.2:
					assert(g.depths.interact(g)=="cache" and not g.depths.impediment(g,"cache"))
					ready+=1
					break
		print("Detours ",id," quiet to latch ",ready," exposed ",alarms)
		assert(ready+alarms==10)
		g.depths.leave(g)
	return true
