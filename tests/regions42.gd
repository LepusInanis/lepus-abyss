extends SceneTree
const Save := preload("res://modules/core/save_slot.gd")
const Journey := Save.Journey

func _initialize() -> void:
	var old := Vector2.ZERO
	var sparse := Vector2.ZERO
	var unique := {}
	var iterations := 48
	var trees := 0
	for i in iterations:
		var seed_name := "Бухта-%d"%i
		var world := Journey.Island.new(seed_name,2)
		world.populate()
		for obj in world.objects.values():
			old += Vector2.RIGHT if obj.kind=="tree" else Vector2.DOWN
		var free := Journey.new(seed_name)
		assert(free.island.clear_at(free.position,1.2) and free.position.length()>5)
		unique[free.position] = true
		for obj in free.island.objects.values():
			sparse += Vector2.RIGHT if obj.kind=="tree" else Vector2.DOWN
		var guide := Journey.new(seed_name,3,true)
		assert(guide.island.objects.has_all(["twig-a","gravel","oak","boulder"]))
		assert(guide.island.clear_at(Vector2(0,2.0),1.1))
		for g: Journey in [free,guide]:
			assert(g.ecology.animals.size()==8)
			for a in g.ecology.animals:
				assert(a.pos.distance_to(g.position)>= (15 if a.kind in ["boar","wolf"] else 4))
			for id in g.island.objects:
				var obj := g.island.objects[id]
				if id.begins_with("r"):
					for other in g.island.nearby(obj.at,2.55):
						assert(other==id or obj.at.distance_to(g.island.objects[other].at)>=2.55)
					trees += int(obj.kind=="tree")
			if i<8:
				var copy := Save.new().decode_text(Save.serialize(g))
				assert(copy!=null and copy.island.objects==g.island.objects and copy.position==g.position)
	print("48 seeds, spawns ",unique.size(),", old ",old/iterations,", v3 ",sparse/iterations,", decrease ",100*(Vector2.ONE-sparse/old)," percent")
	assert(unique.size()==iterations and trees>5000)
	quit()
