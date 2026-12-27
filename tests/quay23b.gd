extends SceneTree
# Entirely flat cells under paving may skip terrain synthesis. At the shore
# a clipped triangle, an absent battlement or a missing WEST tower is a bug.
const Main:=preload("res://main.gd")
const Land:=preload("res://modules/world/landscape.gd")

func _initialize()->void:
	var checked:=0
	for seed_name:String in ["Парус","0","7","Полдень"]:
		for version:int in [5,6,7]:
			var g:=Main.Journey.new(seed_name,version,true)
			var geo:=g.island.land
			var kit:=Land.Kit.new()
			var renderer:=Land.new(g.island,kit)
			var centre:=g.island.chunk_at(geo.CITY)
			var stem:=renderer.chunk(centre)
			assert(stem.has_meta("quay_base") and stem.get_child_count()==1)
			assert(stem.get_child(0).mesh.get_faces().size()==6)
			for vertex:Vector3 in stem.get_child(0).mesh.get_faces():
				assert(is_equal_approx(vertex.y,geo.QUAY-.15))
			var western:=renderer.chunk(g.island.chunk_at(geo.WEST))
			assert(not western.has_meta("quay_base") and western.get_child(0).mesh.get_faces().size()>6)
			assert(renderer.posts.has(false))
			stem.free()
			western.free()
			checked+=1
	print("Quay23b OK · ",checked," paved cores, edges and west crossings")
	quit()
