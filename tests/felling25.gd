extends SceneTree
# Artificial save stress only. Remove every tree encountered on a long cell
# sweep. Check simulation memory against known current-cell capacity.
const Main := preload("res://main.gd")
func _initialize() -> void:
	var g := Main.Journey.new("Серп",7,true)
	var island := g.island
	var high := 0
	var first := ""
	var start := Vector2.ZERO
	for y in range(-18,20,3):
		for x in range(-24,-6,3):
			var spot := Vector2(x,y) * island.SIDE
			island.stream_around(spot)
			for id: String in island.nearby(spot,24):
				var r: Dictionary = island.objects[id]
				if not id.begins_with("w") or r.kind != "tree":
					continue
				if g.size_of(id) and not first:
					first = id
					start = r.at
				assert(island.erase(id))
				g.removed.append(id)
			for cell: Vector2i in island.stumps:
				assert(cell in island.distant)
			high = maxi(high,island.stumps.size())
	assert(g.removed.size() > 200 and high <= 81)
	var restored := Main.SaveSlot.new().decode_text(Main.SaveSlot.serialize(g))
	assert(restored and restored.removed == g.removed)
	restored.island.stream_around(start)
	assert(restored.island.stumps[island.chunk_at(start)].has(first))
	assert(not restored.island.objects.has(first))
	print("FELLING25 · removed ",g.removed.size()," · peak stump cells ",high," · survived decode and return")
	quit()
