extends SceneTree
const Wildlife := preload("res://modules/world/wildlife.gd")
const Fauna := Wildlife.Fauna
const Studio := Fauna.Studio
const Journey := preload("res://modules/game/journey.gd")

func _initialize() -> void:
	run.call_deferred()

func run() -> void:
	var w := Wildlife.new()
	root.add_child(w)
	var g := Journey.new("Тропа",3,true)
	var original := g.ecology.encode().duplicate(true)
	assert(g.ecology.animals.size()==8)
	var forms := {"common":"deer","albino":"deer_albino","regional":"deer_old","unique":"deer_magic"}
	for lod in 3:
		for species: String in Studio.ANIMALS+Studio.MONSTERS:
			var clip := "attack" if species in Studio.MONSTERS else "eat"
			var actor := w.fauna.create({"species":species,"clip":clip},lod,"test",0)
			assert(actor and actor.scene_file_path.ends_with("%s_%d.glb"%[species,lod]))
			actor.free()
		for form: String in forms:
			var actor := w.fauna.create({"species":"deer","variant":form},lod,"test",0)
			assert(actor and actor.scene_file_path.ends_with("%s_%d.glb"%[forms[form],lod]))
			actor.free()
		var elite := w.fauna.create({"species":"deer","combat_rank":"elite"},lod,"test",0)
		assert(elite and elite.scene_file_path.ends_with("deer_elite_%d.glb"%lod))
		elite.free()
	assert(w.fauna.scenes.size()<=Fauna.LIMIT)
	assert(not w.fauna.create({"species":"missing"},0,"test",0))
	var deer := g.ecology.animals[2]
	assert(deer.kind=="deer")
	for distance: float in [2.0,5.0,7.0,12.0,10.0,7.0,2.0]:
		var before: int = w.levels.get(deer.id,-1)
		var focus := deer.pos+Vector2.RIGHT*distance
		for i in 8:
			w.refresh(g.ecology,focus)
		w.sync(g.ecology,focus,0.2)
		assert(w.levels[deer.id]==Fauna.level(distance,before,w.level))
		assert(w.actors[deer.id].scene_file_path.ends_with("/deer_%d.glb"%w.levels[deer.id]))
		assert(w.actors.size()<=w.CAPS[w.level])
		for id: int in w.players:
			assert(g.ecology.animals[id].kind in Studio.ANIMALS)
	w.sync(g.ecology,Vector2(100,100),0.1)
	assert(not w.actors and not w.players and not w.levels and not w.intervals)
	assert(g.ecology.encode()==original and not g.regions.sightings and not g.regions.events)
	w.queue_free()
	await process_frame
	print("C03 fauna · 14 visual forms at three LODs, unload and unchanged ecology OK")
	quit()
