extends "res://tests/depths21.gd"
## Deterministic fixtures. Real input validation, persistence and loot ledger,
## deliberately separate from vault23's connected world movement test.
const HallView:=preload("res://modules/world/hollows.gd")

func press(i:int)->String:
	var d:=g.depths
	var gallery:=d.galleries[d.active]
	g.position=gallery.origin+gallery.points[i]
	var p:=d.prompt(g)
	assert(p.id=="hall"+str(i) and p.at.is_finite())
	assert(not d.interact_now(g,"hall"+str((i+1)%3)))
	assert(d.interact_now(g,p.id))
	return d.notice

func circuit(id:String)->void:
	g=G.new("Сентябрь",7)
	g.encounter.mode=2
	g.vitals.mode=1
	g.inventory.maul=1
	assert(g.equip("maul"))
	var spot:Vector2=g.depths.doors[id]+Vector2(.5,0)
	g.position=spot
	g.town.align(spot)
	g.island.stream_around(spot)
	assert(g.depths.interact_now(g,id))
	var base:=g.position
	var hall:=g.depths.galleries[id]
	var mesh:=HallView.new()
	mesh.setup(g)
	mesh.sync(g)
	mesh.free()
	var marker:=Vector2i(hall.points[0].floor())
	assert(not g.depths.shows(marker))
	assert(press(0) and g.depths.shows(marker))
	if id in ["mine","amber"]:
		assert(press(1) and not g.depths.runs[id].get("machine",false))
		g.position=base+g.depths.MACHINES[id][0]
		assert(g.depths.interact_now(g,"machine"))
	reload()
	assert(g.depths.runs[id].script==1 and g.depths.shows(marker))
	match id:
		"mine":
			assert(press(1) and g.depths.runs[id].script==1)
			g.Crafting.make_tool(g.workshop.tools,g.workshop.recipes.pick1)
			assert(g.equip("pick") and press(1) and press(2))
		"crypt":
			var tune:=hall.scale_order(1)
			assert(press(3-tune[0]) and g.depths.runs[id].script==1)
			for i in tune:assert(press(i))
		"amber":
			assert(press(2) and press(1) and g.depths.runs[id].script==2)
			assert(g.equip("fists") and press(1))
		"roost":
			g.direction=Vector2.RIGHT*hall.side
			assert(press(1) and press(2) and g.depths.runs[id].script==2)
			g.direction*=-1
			assert(press(2))
		"tide":
			var before:=g.vitals.stamina
			assert(press(1) and press(1) and press(2))
			assert(g.vitals.stamina==before-34)
	assert(press(0) and g.depths.runs[id].script==4)
	assert(g.equip("maul"))
	clear_room(id,spot,false)
	reload()
	var serial:=g.encounter.loot.serial
	assert(press(0) and g.depths.runs[id].script==5)
	var items:Dictionary=g.encounter.loot.sources[str(serial+1)].items
	assert(items==hall.reward(1))
	for item:String in items:assert(item in g.Data.ITEMS)
	reload()
	assert(not g.depths.interact_now(g,"hall0"))
	g.position=base
	assert(g.depths.interact_now(g,"exit") and g.position==spot)
	assert(g.depths.interact_now(g,id) and g.depths.runs[id].script==5)
	g.depths.advance(500.,base)
	assert(g.depths.interact_now(g,"exit"))
	assert(g.depths.interact_now(g,id) and not g.depths.runs[id].has("script"))
	assert(press(0) and g.depths.runs[id].script==1 and g.encounter.loot.serial==serial+1)
	print("Gallery23 ",id," ",items," cycle 2. Survey, invalid & partial input, re-entry OK")

func _initialize()->void:
	var seen:={}
	var rolls:=0
	var count:=0
	for seed in ["Прилив","Финист","Сентябрь","Скала","Стрела","Камень","Ливень","Игла","Февраль","Смородина"]:
		g=G.new(seed,7)
		var d:=g.depths
		for id:String in d.doors:
			var hall:=d.galleries[id]
			seen[id+str(hall.mouth)]=true
			var start:Vector2=hall.origin+hall.mouth
			g.island.room_base=hall.origin
			g.island.room_floor=d.floor_cells[id]
			var height:=.54
			for i in 41:
				var p:=start+Vector2.RIGHT*hall.side*(i*.25-.75)
				assert(d.walkable(id,p,g.RADIUS))
				var h:=g.island.ground(p)
				assert(h>=height and h-height<.121)
				height=h
			assert(is_equal_approx(height,1.5))
			for point in hall.points:assert(d.walkable(id,hall.origin+point,g.RADIUS))
			if id in ["mine","crypt"]:
				for cycle in 100:
					count+=1
					if hall.lucky(cycle+1):
						assert(hall.PRIZES[id] in hall.reward(cycle+1))
						rolls+=1
	print("Gallery23 seeds ",seen," legendary rolls ",rolls," of ",count)
	assert(seen.size()>=9 and rolls>80 and rolls<240)
	for id:String in g.depths.doors:circuit(id)
	quit()
