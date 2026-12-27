extends SceneTree
## Step the actual collision field every 23 cm; no path through a wall
## or wet cell is accepted just because its endpoints are on land.
const Save:=preload("res://modules/core/save_slot.gd")
const Journey:=Save.Journey
var travelled:=0.
var save:=Save.new("user://port-check.json")

func check(g:Journey,a:Vector2,b:Vector2) -> void:
	var steps:=ceili(a.distance_to(b)/.23)
	travelled+=a.distance_to(b)
	for j in steps+1:
		var p:=a.lerp(b,float(j)/steps)
		assert(g.island.clear_at(p,g.RADIUS),str([g.island.key,a,b,p,g.island.deck(p)]))

func _initialize()->void:
	var variants:={}
	for key:String in ["Полдень","Межень","Соль","Шквал","Штиль","Шкала","0","1","2","3","4","5","6","7","8","9"]:
		var g:=Journey.new(key)
		var geo:=g.island.land
		var again:=Journey.Island.new(key)
		assert(again.land.doors==geo.doors and again.land.CITY==geo.CITY and again.land.MINES==geo.MINES)
		variants[geo.CITY]=true
		g.guide.configure(false)
		assert(g.origin.begin(g,"haven"))
		var slot:=save.decode_text(save.serialize(g))
		assert(slot and slot.position.is_equal_approx(g.position) and slot.island.land.doors==geo.doors)
		assert(g.island.clear_at(geo.CITY+Vector2(6,-4),g.RADIUS))
		assert(g.island.clear_at(g.origin.road(g),g.RADIUS))
		check(g,Vector2(-36,0),geo.JUNCTION)
		check(g,geo.JUNCTION,geo.TURN)
		check(g,geo.TURN,geo.WEST)
		check(g,geo.WEST,geo.CITY+Vector2(-14,0))
		check(g,geo.JUNCTION,geo.streets[0])
		check(g,geo.TURN,geo.spurs[-1])
		for i in range(1,geo.streets.size()):check(g,geo.streets[i-1],geo.streets[i])
		for i in range(0,geo.spurs.size(),2):check(g,geo.spurs[i],geo.spurs[i+1])
		print(key," | ",geo.CITY," | ",geo.RUIN," | ",geo.doors)
	assert(variants.size()>13)
	for version in range(1,6):
		var g:=Journey.new("Архив",version)
		var slot:=save.decode_text(save.serialize(g))
		assert(slot and slot.island.land.CITY==Journey.Island.Land.CITY and slot.island.version==version)
		assert(slot.island.land.doors.size()==2)
	print("Coast23 · ",variants.size()," harbours, ",roundi(travelled)," m of traversable paths. Legacy 1..5 intact.")
	quit()
