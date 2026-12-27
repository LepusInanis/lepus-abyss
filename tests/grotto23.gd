extends SceneTree
const Save:=preload("res://modules/core/save_slot.gd")
const J:=Save.Journey
func _initialize()->void:
	var footprint:=J.Settlement.new()
	footprint.walls=[Rect2(23.,110.,1.,4.)]
	assert(not footprint.reachable(Vector2(22,112),Vector2(25,112)))
	assert(footprint.reachable(Vector2(22,109),Vector2(25,109)))
	var archive:=Save.new("user://shelter-check.json")
	assert(not J.new("0",6,true).island.land.grottos)
	for key:String in ["0","7","Полдень"]:
		var g:=J.new(key,7,true)
		var w:=g.island
		var caves:=w.land.grottos
		assert(caves.size()>5)
		for c:Vector2 in caves.values():
			w.stream_around(c)
			for i in 16:assert(w.clear_at(c+Vector2.DOWN*i*.25,g.RADIUS),str([key,c,i]))
			assert(not w.clear_at(c+Vector2.LEFT*2.,g.RADIUS))
			assert(not g.site.reachable(c,c+Vector2.LEFT*4.))
			assert(g.site.reachable(c,c+Vector2.DOWN*3.))
			assert(not g.site.reachable(c+Vector2.LEFT*8.,c+Vector2.RIGHT*8.))
			g.position=c
			assert(g.sheltered())
			g.update_temperature(2)
			assert(g.vitals.protected)
		var saved:=archive.decode_text(archive.serialize(g))
		assert(saved and saved.island.land.grottos==caves and saved.sheltered())
		print("Grotto23 · ",key," · ",caves.size()," passable shelters, first=",caves.values()[0])
	quit()
