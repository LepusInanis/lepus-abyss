extends SceneTree
## One continuous Journey, all supplies gathered here. No refills, respawn,
## XP injection or direct position writes. Run with --headless --script.
const Save := preload("res://modules/core/save_slot.gd")
const Paths := preload("res://tests/path16.gd")
var g:=Save.Journey.new("Речная гладь",Save.Journey.Island.VERSION,true)
var kept:=0
var repeats:=0
var released:=0
var repairs:=0
var refusals:=0
var elapsed:=0.0

func tick(dt: float, moving: bool=false) -> void:
	g.advance_time(dt,moving)
	elapsed+=dt

func walk_to(target: Vector2) -> void:
	for waypoint in Paths.route(g,target):
		for i in 200:
			var delta:=waypoint-g.position
			if delta.length()<.05:break
			var dt:=minf(.05,delta.length()/3.7)
			g.walk(delta.normalized().rotated(PI/4),dt)
			tick(dt,true)
		assert(g.position.distance_to(waypoint)<.08,str(waypoint))
	assert(g.position.distance_to(target)<.08,str(g.position))

func craft(id: String) -> void:
	assert(g.begin_order(id+"0"))
	for i in 3:
		tick(.7)
		var result:=g.step_order(.7,g.workpiece.current())
		assert(result=="В работе" if i<2 else result=="",result)
	assert(not g.order and g.equip(id))

func prepare() -> void:
	g.guide.configure(true)
	g.vitals.mode=0
	g.encounter.mode=0
	assert(g.origin.begin(g,"wayfarer"))
	# The normal Wayfarer start has a clearing when lessons are enabled.
	g.guide.explaining=false
	for step: String in g.guide.MODULES.intro:
		assert(g.guide.event(step,true))
	assert(not g.guide.active and not g.skills.rpg.experience)
	walk_to(Vector2(-1,0))
	assert(g.gather()=="twig-a" and g.inventory.wood==2)
	craft("axe")
	walk_to(Vector2(-3.5,1))
	assert(g.nearest()=="oak")
	for i in 8:
		var id:=g.gather()
		tick(1.0)
		if id=="oak":break
	assert("oak" in g.removed and not g.pickup_near(g.drop_near()))
	craft("rod")
	print("Preparation ",elapsed," s · ",g.inventory," hero XP ",g.skills.rpg.experience)
	var found:=false
	for x in range(4,14):
		for z in range(-4,5):
			var p:=Vector2(x,z)
			if not g.island.clear_at(p,g.RADIUS+.16):continue
			if g.island.ground(p+Vector2(2,0))>=-.08:continue
			if Paths.route(g,p).is_empty():continue
			walk_to(p)
			if not g.cast_error(false):
				found=true
				break
		if found:break
	assert(found)
	print("Shore ",g.position," spot ",g.line.spot," · ready at ",elapsed," s")

func fish() -> void:
	if not g.line.fish:
		if g.workshop.grade("rod")<0:
			assert(not g.workshop.repair("rod",g.inventory) and g.equip("rod"))
			repairs+=1
		assert(not g.cast(false))
	if g.line.phase=="bite":assert(g.line.hook())
	var result:=g.reel(.1,g.line.phase=="fight" and g.line.tension<g.line.target,-signf(g.line.direction))
	if result<0:refusals+=1
	if result==1:
		# Respect a reserve for tools. Release if capacity or weight disallows
		# a catch. Each refusal, recapture and release still costs real time.
		var keep:=not g.room(g.line.fish,1) and g.cargo.mass(g.inventory,g.workshop.tools)<34000
		var xp: int=g.skills.xp.fish
		var first:=not g.line.released.has(g.line.pool())
		var message:=g.decide_catch(keep)
		assert(message and (g.skills.xp.fish>xp)==first)
		repeats+=int(not first)
		kept+=int(keep)
		released+=int(not keep)
	tick(.1)

func _initialize() -> void:
	prepare()
	var start:=elapsed
	var r:=g.skills.rpg
	for step in range(1,36001):
		fish()
		if step in [3000,9000,18000,36000]:
			var grams:=g.cargo.mass(g.inventory,g.workshop.tools)
			var summary:=[step/600,g.line.casts,kept,released,refusals,repairs,g.inventory.wood,
				g.workshop.tools.rod.left,grams,g.skills.xp.fish,g.skills.level("fish"),
				r.tracks.angler,r.level("angler"),r.available("angler"),r.experience,r.level(),r.available(),repeats]
			print("Minutes, casts, kept, released, failed, repairs, wood, rod, grams, practice XP/L, angler XP/L/points, hero XP/L/points, recaptures · ",summary)
			assert(is_equal_approx(elapsed-start,step*.1))
			assert(kept+released+refusals+int(g.line.fish!="")==g.line.casts)
	assert(repairs>0 and kept>0 and repeats>0 and g.vitals.health>0)
	assert(g.inventory.wood+repairs==4 and r.level("angler") in range(5,10))
	var stock:=0
	for species: String in g.line.SPECIES:
		stock+=int(g.inventory.get(species,0))
	assert(stock==kept)
	g.cancel_fishing()
	g.cargo.sync(g.inventory,g.workshop.tools)
	var loaded:=Save.new().decode_text(Save.serialize(g))
	assert(loaded and loaded.skills.xp==g.skills.xp and loaded.inventory==g.inventory and loaded.skills.rpg.tracks==r.tracks)
	assert(loaded.workshop.tools==g.workshop.tools and "oak" in loaded.removed)
	print("Session21 OK · one active fishing hour, no resets · elapsed ",elapsed)
	quit()
