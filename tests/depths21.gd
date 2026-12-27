extends SceneTree
const Save:=preload("res://modules/core/save_slot.gd")
const G:=Save.Journey
var g:G
var slot:=Save.new("user://depths.json")
func guild(person:String)->void:
	var m:Transform3D=g.town.transforms.guild
	var p:=m*(Vector3(-2.54,0,0) if person=="notice" else Vector3(.84,0,-.25))
	g.position=g.Island.Land.CITY+Vector2(p.x,p.z)
	g.town.align(g.position)
	assert(g.contracts.talk(g,person),person)
func reload()->void:
	var err:=slot.write(g)
	var copy:=slot.read_game()
	assert(err==OK and copy and not slot.recovered and copy.position.is_equal_approx(g.position))
	g=copy

func run(id:String)->void:
	g=G.new("Прилив",5)
	g.encounter.mode=2
	g.vitals.mode=1
	var job:=id+"_seal"
	assert(g.depths.known.is_empty() and not g.depths.interact_now(g,id))
	guild("notice")
	assert(not g.contracts.act(g,"accept",job,"notice"))
	assert(not g.contracts.act(g,"accept",id+"_boss","notice"))
	var spot:Vector2=g.depths.DOORS[id]+Vector2(.9,.0)
	g.position=spot
	g.town.align(spot)
	g.island.stream_around(spot)
	assert(g.island.clear_at(spot,g.RADIUS))
	assert(g.depths.interact_now(g,id))
	var base:Vector2=g.position
	assert(not g.depths.interact_now(g,id) and not g.depths.interact_now(g,"cache"))
	assert(not g.island.clear_at(base+Vector2(4,4),.1))
	g.inventory.maul=1
	assert(g.equip("maul"))
	clear_room(id,spot,true)
	g.position=base+g.depths.CACHE[id]
	assert(g.depths.interact_now(g,"cache"))
	reload()
	assert(not g.depths.interact_now(g,"cache") and g.depths.report(id).found)
	g.position=base
	assert(g.depths.interact_now(g,"exit") and g.position==spot)
	reload()
	assert(g.depths.interact_now(g,id) and g.depths.report(id).clear)
	assert(g.depths.interact_now(g,"exit"))
	guild("warden")
	var wallet:=g.market.purse
	assert(not g.contracts.act(g,"deliver",job,"warden"))
	assert(g.inventory.get("seal_"+id)==0 and g.market.purse==wallet+g.contracts.OFFERS[job][5])
	assert(g.contracts.act(g,"deliver",job,"warden"))
	g.position=spot
	g.town.align(spot)
	assert(g.depths.interact_now(g,id))
	g.depths.advance(g.depths.DAY+10,base)
	reload()
	assert(g.depths.report(id).cycle==1 and g.depths.report(id).clear)
	assert(g.depths.interact_now(g,"exit"))
	assert(g.depths.report(id).cycle==2 and not g.depths.report(id).clear)
	guild("notice")
	assert(not g.contracts.act(g,"accept",job,"notice"))
	guild("warden")
	reload()
	assert(not g.contracts.act(g,"deliver",id+"_boss","warden"))
	assert(g.contracts.act(g,"deliver",id+"_boss","warden"))
	assert(g.contracts.act(g,"deliver",job,"warden"))
	# Skip an entire accepted cycle without refreshing the journal or visiting
	# a town NPC, then clear the next one and report only after another reset.
	g.position=spot
	g.town.align(spot)
	assert(g.depths.interact_now(g,id))
	g.position=base
	assert(g.depths.interact_now(g,"exit"))
	g.depths.advance(g.depths.DAY+1,spot)
	assert(g.depths.report(id).cycle==3 and g.depths.interact_now(g,id))
	clear_room(id,spot,false)
	g.position=base
	g.depths.advance(g.depths.DAY+1,base)
	assert(g.depths.interact_now(g,"exit"))
	reload()
	assert(g.depths.report(id).cycle==4)
	guild("warden")
	wallet=g.market.purse
	assert(not g.contracts.act(g,"deliver",job,"warden"))
	assert(g.inventory.get("seal_"+id)==0 and g.market.purse==wallet+g.contracts.OFFERS[job][5])
	reload()
	guild("warden")
	assert(g.contracts.act(g,"deliver",job,"warden"))
	print("Depths21 ",id," · partial, death, sealed trophy, cache, re-entry, receipt, two clears, skipped cycle, delayed report")
func clear_room(id:String,spot:Vector2,first:bool)->void:
	for i in 4:
		var a:=g.ecology.animals[i]
		g.position=a.pos+Vector2(.4,0)
		g.direction=Vector2.LEFT
		assert(g.island.clear_at(g.position,g.RADIUS))
		for n in 18:
			g.encounter.grace=3
			var result:=g.encounter.strike(g.ecology,g.site,g.position,g.vitals,g.direction)
			assert(not result,result)
			g.encounter.advance(maxf(2.,g.encounter.recovery+.1),g.ecology,g.site,g.position,g.vitals,g.inventory)
			g.vitals.advance(7,false)
			g.vitals.exertion=0
			g.vitals.advance(7,false)
			if a.retired:break
		assert(a.retired and a.absent and g.drop_near())
		if first and i==0:
			reload()
			assert(g.depths.active==id and g.ecology.animals[0].retired and not g.depths.report(id).clear)
			g.vitals.hurt(1000,"Атака противника")
			reload()
			assert(g.respawn() and not g.depths.active and g.hand=="maul")
			g.position=spot
			assert(g.depths.interact_now(g,id) and g.ecology.animals[0].retired)
		if i==3:
			reload()
			assert(not g.pickup(str(g.encounter.loot.serial),"seal_"+id,1))
			assert(g.inventory.get("seal_"+id)==1 and g.depths.report(id).clear)

func _initialize()->void:
	for key:String in ["mine","crypt"]:run(key)
	quit()
