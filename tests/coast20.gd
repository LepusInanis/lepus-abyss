extends SceneTree
## Follow the same walking code on both sides of the gate, excluding all
## scene commands. Save and restart twice during each continuous route.
const Save:=preload("res://modules/core/save_slot.gd")
const Journey:=Save.Journey
const Land:=Journey.Island.Land
const Paths:=preload("res://tests/path16.gd")
var g:Journey
var slot:=Save.new("user://coast-%d.json"%randi())
var distance:=0.0

func go(target:Vector2)->void:
	for i in 600:
		var delta:=target-g.position
		if delta.length()<.05:break
		var previous:=g.position
		g.walk(delta.normalized().rotated(PI/4),minf(.05,delta.length()/3.7))
		var moved:=g.position.distance_to(previous)
		assert(not g.visit and moved<.186)
		distance+=moved
	assert(target.distance_to(g.position)<.055,"Stuck "+str(g.position)+" towards "+str(target))

func follow(destination:Vector2)->void:
	for p in Paths.route(g,destination):go(p)
	assert(destination.distance_to(g.position)<.06,str(destination))

func tavern(x:float,z:float)->void:
	var p:Vector3=g.town.transforms.tavern*Vector3(x,0,z)
	go(Land.CITY+Vector2(p.x,p.z))

func resume()->void:
	var where:=g.position
	var money:=g.market.purse
	var floor_id:=g.town.walk.level
	assert(slot.write(g)==OK)
	g=slot.read_game()
	assert(g and not g.visit and g.position.distance_to(where)<.001 and not slot.recovered)
	assert(g.market.purse==money and g.town.walk.level==floor_id)

func _initialize()->void:
	for version in [3,4]:
		distance=0
		g=Journey.new("Чайка",version,true)
		g.guide.configure(false)
		var origin:=g.position
		follow(Vector2(-37,0))
		follow(Land.JUNCTION)
		go(Land.TURN)
		go(Vector2(-61,-83))
		assert(not Land.PORT.has_point(g.position))
		go(Land.WEST)
		go(Land.CITY+Vector2(-13,0))
		follow(Land.CITY+Vector2(-8,5))
		assert(g.at_market())
		resume()
		for target:Vector2 in [Vector2(-4,4),Vector2(-4,-6)]:
			follow(Land.CITY+target)
		tavern(0,5)
		tavern(0,2.5)
		tavern(2.99,2.5)
		tavern(2.99,-2.43)
		assert(g.town.walk.room=="tavern" and g.town.walk.level==1)
		resume()
		tavern(2.99,2.5)
		tavern(0,2.5)
		tavern(0,5)
		assert(g.town.walk.room=="")
		go(Land.CITY+Vector2(-4,-6))
		follow(Land.CITY+Vector2(-13,0))
		go(Land.WEST)
		go(Vector2(-61,-83))
		go(Land.TURN)
		follow(Land.JUNCTION)
		follow(Vector2(-37,0))
		follow(origin.round())
		print("Coast20 v",version," · ",roundi(distance)," m · market, two loads, tavern and return")
	for ext in ["",".bak"]:DirAccess.remove_absolute(slot.path+ext)
	quit()
