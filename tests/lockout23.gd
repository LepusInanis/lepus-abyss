extends "res://tests/depths21.gd"
## Short deterministic state checks, independent from uncut travel in vault23.
func _initialize()->void:
	var types:={}
	var relics:={}
	var paths:=0
	var picks:=0
	for seed in ["Прилив","Финист","Сентябрь","Скала"]:
		g=G.new(seed,6)
		var d:=g.depths
		for key:String in d.doors:
			var cells:Dictionary=d.floor_cells[key]
			var queue:=[Vector2i.ZERO]
			var marked:={Vector2i.ZERO:true}
			while queue:
				var p:Vector2i=queue.pop_back()
				for step:Vector2i in [Vector2i.LEFT,Vector2i.UP,Vector2i.RIGHT,Vector2i.DOWN]:
					if not marked.has(p+step) and p+step in cells:
						marked[p+step]=true
						queue.append(p+step)
			assert(marked.size()==cells.size(),key)
			assert(d.walkable(key,d.BASE[key]+d.MACHINES[key][0],g.RADIUS))
			assert(d.walkable(key,d.BASE[key]+d.CACHE[key],g.RADIUS))
			for n in 16:
				d.runs[key].cycle=1+n
				for i in d.PACK[key].size():
					var a:=d.creature(key,i)
					types[a.kind]=true
					assert(d.walkable(key,a.home,a.radius))
					assert(a.relic==d.creature(key,i).relic)
					if a.relic:
						relics[a.relic]=true
						picks+=1
			paths+=1
	assert(relics.size()==3)
	print("Connected ",paths," layouts, distinct enemies ",types.keys()," relic rolls ",picks," of 192")
	for id:String in g.depths.doors:
		g=G.new("Сентябрь",6)
		g.encounter.mode=2
		g.vitals.mode=1
		g.inventory.maul=1
		assert(g.equip("maul"))
		var spot:Vector2=g.depths.doors[id]+Vector2(.5,0)
		g.position=spot
		g.town.align(spot)
		g.island.stream_around(spot)
		assert(g.depths.interact_now(g,id))
		var base:Vector2=g.position
		g.position=base+g.depths.MACHINES[id][0]
		var guarded:=g.depths.exposed(g.position)
		assert(g.depths.interact_now(g,"machine")!=guarded)
		reload()
		assert(g.ecology.animals.back().silenced!=guarded and not g.depths.interact_now(g,"machine"))
		clear_room(id,spot,true)
		if guarded:
			g.position=base+g.depths.MACHINES[id][0]
			assert(g.depths.interact_now(g,"machine"))
			reload()
			assert(g.ecology.animals.back().silenced and not g.depths.interact_now(g,"machine"))
		g.position=base+g.depths.CACHE[id]
		assert(g.depths.interact_now(g,"cache"))
		reload()
		assert(not g.depths.interact_now(g,"cache"))
		g.position=base
		assert(g.depths.interact_now(g,"exit") and g.position==spot)
		reload()
		assert(g.depths.interact_now(g,id) and g.depths.report(id).clear and g.depths.report(id).found)
		g.depths.advance(500,base)
		assert(g.depths.report(id).cycle==1 and g.depths.interact_now(g,"exit"))
		assert(g.depths.report(id).cycle==2 and g.depths.interact_now(g,id))
		reload()
		assert(not g.depths.report(id).found and not g.ecology.animals.back().silenced and not g.depths.report(id).clear)
		print("Lockout23 ",id," partial, death, trophy, machine, cache, return, renewed")
	quit()
