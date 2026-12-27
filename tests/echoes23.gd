extends SceneTree
const G:=preload("res://modules/game/journey.gd")
func _initialize()->void:
	var g:=G.new("Отголосок",7)
	var c:=g.encounter
	for key:String in g.depths.doors:
		var actor:=g.depths.creature(key,3)
		var pattern:Array=[]
		for silent:bool in [false,true]:
			actor.silenced=silent
			for phase:bool in [false,true]:
				actor.health=actor.max_health() if not phase else 1
				for count in (3 if phase else 2):
					actor.sequence=count
					c.announce(actor,actor.pos+Vector2.RIGHT*1.8)
					var zone:Dictionary=c.pending[actor.id]
					assert(zone.total>=.65)
					if silent:assert(zone.echoes.is_empty())
					for v:Vector3 in zone.echoes:
						var center:=Vector2(v.x,v.y)
						assert(c.contacts(zone,center) and not c.contacts(zone,center+Vector2.UP*17))
					if not silent:pattern.append(zone.echoes.size())
					c.stop_windup()
		assert(pattern.max()>=1)
		print("Echoes23 ",key," ",pattern," disabled on mechanism")
	quit()
