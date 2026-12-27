extends SceneTree
const Save:=preload("res://modules/core/save_slot.gd")
func _initialize()->void:
	var g:=Save.Journey.new("Штиль")
	var c:=g.town.streets
	var collisions:={}
	for j in 2400:
		var spots:={}
		for i in c.ROUTES.size():
			var state:=c.sample(i,j/2400.)
			if not state:continue
			var point:Vector2=g.town.center+state.at
			g.town.align(point)
			if not g.island.clear_at(point,g.RADIUS) or g.town.walk.room!=state.room:
				if not i in collisions:print("blocked ",i," ",state," ",g.town.walk.room)
				collisions[i]=true
			for r:int in spots:
				if state.at.distance_to(spots[r])<.7:
					var tag:=str([i,r])
					collisions[tag]=1+collisions.get(tag,0)
			spots[i]=state.at
	assert(not collisions,str(collisions))
	print("Civic23 · ",c.ROUTES.size()," residents, 2400 samples per day, clear routes and doors")
	quit()
