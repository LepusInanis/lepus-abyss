extends "res://tests/gear23.gd"
# Isolated inputs. Compare equal gear weight to separate a true item effect
# from the stamina fee for carrying an extra copy.
const Book:=preload("res://modules/game/encyclopedia.gd")

func field(id:String,worn:bool)->float:
	var g:=gear()
	g.vitals.mode=1
	g.position=Vector2.ZERO
	g.site.parts.clear()
	if worn:
		g.inventory[id]=1
		assert(not g.cargo.dress(id,g.inventory,g.workshop.tools))
	g.vitals.outfit(g.cargo.worn,2.)
	var c:=g.encounter
	c.equipment=g.cargo
	var v:=g.vitals
	var a:=Journey.Ecology.Creature.new()
	a.pos=Vector2.RIGHT
	a.kind="boar"
	a.health=a.max_health()
	g.ecology.animals.clear()
	g.ecology.animals.append(a)
	match id:
		"armor.angler":
			v.soaking=true
			v.advance(8,true)
			return -v.wet
		"armor.scout":
			v.advance(8,true)
			return -v.fatigue
		"armor.apron":return -g.labor("mining","pick",8.)
		"armor.gloves":return -g.labor("logging","axe",8.)
		"armor.laces":
			assert(c.dodge(Vector2.DOWN,Vector2.RIGHT,v))
			return v.stamina
		"armor.sash":
			c.weapon="bow"
			assert(not c.strike(g.ecology,g.site,g.position,v,Vector2.RIGHT))
			return -c.delay
		"armor.strap":
			c.weapon="shield"
			assert(c.block(v,true,Vector2.RIGHT))
			c.advance(1,g.ecology,g.site,g.position,v,g.inventory)
			return v.stamina
		"armor.aegis":return v.plating.z
		"armor.mantle":return v.insulation
	return 0.

func signature(id:String)->float:
	var g:=gear()
	g.position=Vector2.ZERO
	g.site.parts.clear()
	g.inventory[id]=1
	assert(g.equip(id))
	var c:=g.encounter
	var v:=g.vitals
	var a:=Journey.Ecology.Creature.new()
	a.pos=Vector2.RIGHT
	a.kind="wolf"
	a.health=a.max_health()
	g.ecology.animals.clear()
	g.ecology.animals.append(a)
	c.announce(a,g.position)
	if id=="echo_shield":
		assert(c.block(v,false,Vector2.RIGHT))
		c.impact(c.pending[0],g.ecology,g.site,g.position,v,g.inventory)
		assert(c.echo and c.opening>0)
	assert(not c.strike(g.ecology,g.site,g.position,v,Vector2.RIGHT))
	assert(not c.echo)
	if id=="echo_shield":return c.damage
	var before:=v.stamina
	c.resolve(g.ecology,g.site,g.position,g.inventory,v)
	return v.stamina-before

func _initialize()->void:
	var g:=Journey.new("Стрела",7)
	var book:=Book.new(g)
	for key:String in g.depths.doors:
		assert(not ("scrap/"+key) in book.entries)
		g.depths.runs[key].survey=true
	book=Book.new(g)
	for key:String in g.depths.doors:assert(("scrap/"+key) in book.entries)
	for key:String in Journey.Data.FEATURES:
		var old:=field(key,false)
		var fresh:=field(key,true)
		assert(fresh>old,key)
		var hero:=gear()
		if hero.workshop.recipes[key][1]=="bench":
			hero.site.parts.clear()
			hero.site.add("bench",Vector2(-1,1),0)
		craft(hero,key)
		assert(not hero.cargo.dress(key,hero.inventory,hero.workshop.tools))
		hero=restore(hero)
		assert(key in hero.cargo.worn.values())
		var item:=Card.equipped(hero,key,true)
		assert(key in Journey.Data.FEATURES and Journey.Data.FEATURES[key] in Card.details(hero,item))
		print(key," ",snappedf(fresh-old,.001))
	for id:String in Journey.Data.Arsenal.HEIRLOOMS:
		assert(id not in g.workshop.recipes)
		for n in 64:
			g.market.advance(490)
			assert(not g.market.stalls.smith.items[id])
		var amount:=signature(id)
		assert(amount==(14 if id=="echo_shield" else 8))
		print(id," signature ",amount)
	print("Heirlooms23 · nine trades, two heirlooms and discovered codex")
	quit()
