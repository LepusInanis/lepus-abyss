extends SceneTree

const Save := preload("res://modules/core/save_slot.gd")
const Steps := preload("res://tests/production_steps.gd")

func _initialize() -> void:
	legacy()
	for key: String in ["logging","mining","craft","fish","release"]:
		session(key)
	print("Pace21 · 5×3600 active seconds · continuous XP, legacy + no replay OK")
	quit()

func legacy() -> void:
	var g := Save.Journey.new("До")
	var s := g.skills
	s.award("logging",1440)
	var row: Dictionary = JSON.parse_string(JSON.stringify(s.encode()))
	row.erase("origins")
	row.rpg.schema=1.0
	row.rpg.erase("origins")
	var migrated := Save.Journey.new("После").skills
	assert(migrated.restore(row))
	assert(migrated.level("logging")==13 and migrated.rpg.level("gather")==13 and migrated.rpg.available()==8)
	assert(migrated.rpg.events.is_empty() and migrated.xp==s.xp and migrated.rpg.experience==1440)
	assert(s.level("logging")<13)
	var copy := Save.Journey.new("Ещё").skills
	assert(copy.restore(JSON.parse_string(JSON.stringify(migrated.encode()))))
	assert(copy.next("logging")==migrated.next("logging") and copy.rpg.available("gather")==12)
	for level in [5,10,20,30,50,100]:
		var xp := s.rpg.threshold(level-1,"gather")
		print("Level ",level," XP ",xp," hours at 20/min ",xp/1200.0)
	g.inventory.wood=9
	for i in 3:
		assert(g.begin_order("fiber"))
		assert(g.step_order(0,"strip")=="В работе" if not i else g.step_order(0,"strip")!="В работе")
		g.cancel_order()
	assert(s.xp.craft==0)
	for i in 5:assert(not Steps.craft(g,"fiber"))
	assert(s.xp.craft==11 and s.rpg.events.size()==6)

# Accelerated field model on a replenished test stand. No XP injection, menus
# or sleeping. Fixed 8 s to fell/approach the next node, 12 s per two-part
# hand assembly including preparation. Fishing uses actual line clock and AI.
func session(key: String) -> void:
	var g := Save.Journey.new("Сеть",3,true)
	g.guide.configure(false)
	var s := g.skills
	var r := s.rpg
	var practice := "fish" if key=="release" else key
	var track: String = r.PRACTICE[practice]
	var id := "oak" if key=="logging" else "boulder"
	var tool := "axe" if key=="logging" else ("pick" if key=="mining" else "rod")
	g.position = Vector2(-3.38,1) if key=="logging" else Vector2(0.2,-3.49)
	g.workshop.tools[tool]={"grade":0,"left":40}
	assert(g.equip(tool))
	if key in ["fish","release"]:
		for x in range(3,16):
			g.position=Vector2(x,1)
			if not g.cast_error(false):break
		assert(not g.cast_error(false))
	var at: Vector2 = g.island.objects[id].at
	var kind: String = g.island.objects[id].kind
	var count := 0
	for sec in range(1,3601):
		if g.workshop.grade(tool)<0:
			g.inventory.wood=1
			assert(not g.workshop.repair(tool,g.inventory))
			assert(g.equip(tool))
		if key in ["fish","release"]:
			if not g.line.fish:assert(not g.cast(false))
			for j in 10:
				if g.line.phase=="bite":assert(g.line.hook())
				var status := g.reel(.1,g.line.phase=="fight" and g.line.tension<g.line.target,-signf(g.line.direction))
				if status==1:
					var fish := g.line.fish
					g.decide_catch(key=="fish")
					g.inventory[fish]=0
					count+=1
				if status!=0:break
		elif key=="craft":
			if sec%12==0:
				g.inventory.wood=1
				g.inventory.fiber=0
				assert(not Steps.craft(g,"fiber"))
				count+=1
		else:
			if sec%8==1 and not id in g.island.objects:
				g.island.insert(id,kind,at,0.5)
			if id in g.island.objects and g.gather():
				count+=1
		g.recovery=maxf(0,g.recovery-1)
		g.vitals.recover(true)
		g.clock=fposmod(g.clock+1.0/480,1.0)
		if sec in [300,900,1800,3600]:
			assert(s.xp[practice]>0)
			print(key," ",sec/60," min count ",count," XP ",s.xp[practice]," old level ",1+floori(sqrt((count*3 if key=="craft" else s.xp[practice])/10.0))," current ",s.level(practice)," track ",r.level(track)," available ",r.available(track)," hero XP ",r.experience," hero ",r.level())
