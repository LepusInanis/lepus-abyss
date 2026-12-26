extends SceneTree
# Controlled effects only. Natural progress and payments are exercised in
# cases23 / marks23, not estimated by adding a level or items to this test.
const Save:=preload("res://modules/core/save_slot.gd")
const J:=Save.Journey
const P:=preload("res://modules/game/progression.gd")
const F:=J.Fields

func garden()->void:
	var g:=J.Garden.new()
	g.perks=F.NODES
	for point:Vector2 in [Vector2.ZERO,Vector2.RIGHT,Vector2.RIGHT*2.,Vector2.ONE,Vector2.UP]:
		g.till(point,2)
	assert(g.plant(1,"berry") and g.plant(3,"wheat"))
	g.plots[1].growth=1.
	g.plots[3].growth=.73
	assert(g.plant(0,"radish") and g.plots[0].traits.has_all(["hedge","pollinated"]))
	assert(is_equal_approx(g.plots[0].growth,.2))
	assert(g.water(0))
	g.network(0)
	assert(g.plots[2].water==1. and g.plots[3].water==1. and g.plots[4].water<1.)
	g.plots[0].growth=1.
	var bag:={}
	assert(g.harvest(0,bag) and g.seeds.radish==7)
	assert(g.plant(0,"wheat") and is_equal_approx(g.plots[0].growth,.4))
	g.plots[0].growth=1.
	g.plots[0].water=.1
	assert(g.harvest(0,bag) and g.plots[0].water==.3 and g.plots[0].traits.vigor==3)
	g.seeds.berry=0
	var count:int=g.seeds.radish
	assert(g.seed_source("berry")=="radish" and g.plant(2,"berry") and g.seeds.radish==count-4)
	print("Garden: rotation + mixed nursery + seed exchange + irrigation OK")

func tracks(g:J)->void:
	var notebook:=g.ecology.journal
	var a:=g.ecology.animals[0]
	var b:=g.ecology.animals[2]
	var start:=g.position
	notebook.study(g,a,true)
	g.ecology.ticks+=151
	assert(not notebook.eligible(g,b.kind))
	g.position+=Vector2.RIGHT*31
	assert(not notebook.eligible(g,a.kind))
	assert(notebook.eligible(g,b.kind))
	notebook.study(g,b,false)
	assert(g.skills.rpg.tracks.nature==8)
	assert(not notebook.eligible(g,b.kind))
	g.position=start
	var read:=Save.new("user://field-check.json")
	var again:=read.decode_text(read.serialize(g))
	assert(again and again.ecology.journal.encode()==notebook.encode())
	assert(not again.ecology.journal.eligible(again,b.kind))
	print("Trail sample is distance, time and species gated, persists over reload")

func ore(g:J)->void:
	var point:=g.island.land.ore
	var w:=g.island
	w.ensure_region(w.chunk_at(point))
	var id:=w.resource_id(w.chunk_at(point),0)
	assert(w.objects[id].resource=="ore")
	var row:Dictionary=w.objects[id]
	var base:=g.swing_cost(id)
	var power:=g.power(id)
	g.skills.rpg.ranks={"field_grip":1,"field_picktip":1,"field_crystal":1,"field_gravel":1}
	assert(base>g.swing_cost(id))
	row.resource="copper_ore"
	assert(g.power(id)==power+2)
	g.work[id]=1
	assert(g.power(id)==power)
	row.style=.9
	var loot:={}
	F.extras(g,id,loot)
	assert(loot.get("quartz")==1)
	row.resource="ore"
	F.extras(g,id,loot)
	assert(loot.get("stone")==1)
	print("Tools: first contact only, costs, crystals and coarse byproduct OK")

func _initialize()->void:
	assert(P.valid_graph(P.TREE))
	for track:String in ["nature","gather","farmer"]:
		var size:=0
		for node:Dictionary in P.TREE.values():
			if node.track==track:size+=1
		assert(size==40)
	garden()
	var g:=J.new("Сеть",7,true)
	tracks(g)
	ore(g)
	print("FieldSchools23 OK")
	quit()
