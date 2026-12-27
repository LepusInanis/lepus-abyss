extends SceneTree
## Surface combat fixtures. Run real strike, windups, contact, loot and save
## logic. The test puts the player beside existing dens, without moving mobs.
const Save:=preload("res://modules/core/save_slot.gd")
const J:=Save.Journey
const E:=J.Ecology
const Book:=preload("res://modules/game/encyclopedia.gd")
const SURFACE:=["marmot","ibex","crane","marten","tortoise","lynx","heron","stagbug","ray","hyena","moth"]
var found:={}
var errors:=0
var cycles:=0

func _initialize()->void:
	run.call_deferred()

func check(ok:bool,what:String)->void:
	if ok:return
	errors+=1
	push_error(what)

func aim_at(g:J,a:E.Creature)->bool:
	for i in 24:
		var p:=a.pos+Vector2.RIGHT.rotated(i*TAU/24.)*.84
		if not g.island.clear_at(p,.38) or not g.encounter.clear_path(g.ecology,g.site,p,a.pos):continue
		if g.encounter.select(g.ecology,g.site,p,p.direction_to(a.pos),2.)!=a.id:continue
		g.position=p
		g.direction=p.direction_to(a.pos)
		g.island.stream_around(p)
		g.town.align(p)
		return true
	return false

func one_hunt(g:J,a:E.Creature)->void:
	var c:=g.encounter
	var e:=g.ecology
	var v:=g.vitals
	var key:=a.kind
	var role:Dictionary=E.Frontier.ROLES[key]
	var health:=a.health
	c.mode=0
	check(c.strike(e,g.site,g.position,v,g.direction)!="" and a.health==health,key+" hunting off")
	check(not e.hostile(a,g.position,1),key+" unprovoked")
	e.nightfall=false
	if key in ["lynx","moth"]:check(not e.hostile(a,g.position,2),key+" dormant")
	e.nightfall=true
	check(e.hostile(a,g.position,2)==(role.range>0),key+" territorial")
	c.mode=1
	c.cancel()
	c.grace=0
	c.recovery=0
	c.rests.clear()
	if role.style!="flee":
		a.alarm=2.
		c.advance(.04,e,g.site,g.position,v,g.inventory)
		check(a.id in c.pending,key+" warning")
		var before:=v.health
		c.advance(a.windup()+.08,e,g.site,g.position,v,g.inventory)
		check(v.health<before and not a.winding,key+" attack")
		v.health=before
		check(aim_at(g,a),key+" after attack")
	c.cancel()
	c.grace=0
	g.inventory.sword=1
	check(g.equip("sword"),key+" equip")
	var hits:=0
	for i in 12:
		v.stamina=v.max_stamina
		var why:=c.strike(e,g.site,g.position,v,g.direction)
		if why:
			check(false,key+" "+why)
			return
		c.advance(.43,e,g.site,g.position,v,g.inventory)
		if c.landed:hits+=1
		if c.killed:break
		c.advance(.55,e,g.site,g.position,v,g.inventory)
	if a.absent<=0:
		check(false,key+" defeat")
		return
	var id:=str(c.loot.serial)
	check(c.loot.sources[id].species==key,key+" corpse")
	if c.loot.can_cut(id):
		g.inventory.dagger=1
		check(g.equip("dagger"),key+" knife")
		check(not g.cut(id) and not g.cut(id,"meat"),key+" cuts")
		check(not g.cut(id).is_empty(),key+" duplicate")
	var drops:=g.stock(id).duplicate()
	for item:String in role.loot:check(drops.get(item,0)>=role.loot[item],key+" "+item)
	check(g.pickup(id,role.loot.keys()[0],1)=="" and key in g.observed,key+" pickup")
	g.discover(key,"combat",a.pos)
	var entry:Dictionary=Book.new(g).entries.get("animal/"+key,{})
	check(entry.get("map",0)>0 and E.Frontier.NOTES[key] in entry.get("body",""),key+" notes")
	print("HUNT ",key," ",hits," hits, ",drops)
	found[key]=true
	if key=="marmot":cycle(g,a.id,id)

func cycle(g:J,animal:int,id:String)->void:
	# Leave and come back without waiting out the 145 s. Save near the den.
	var here:=g.position
	g.island.stream_around(Vector2.ZERO)
	g.ecology.advance(2.,g.clock,Vector2.ZERO,g.site)
	g.island.stream_around(here)
	g.ecology.advance(.25,g.clock,here,g.site)
	var loaded:=Save.new().decode_text(Save.serialize(g))
	if not loaded:
		check(false,"reopen")
		return
	var e:=loaded.ecology
	var a:=e.animals[animal]
	check(a.absent>141 and a.absent<145,"persisted timer")
	check(loaded.cut(id)!="" and "marmot" in loaded.observed,"no duplicate")
	var serial:=loaded.encounter.loot.serial
	var population:=e.animals.size()
	e.advance(150.,g.clock,here,loaded.site)
	check(a.absent>0 and a.absent<=E.STEP,"hold while visible")
	e.advance(.45,g.clock,Vector2.ZERO,loaded.site)
	check(a.absent==0 and a.pos==a.home and a.health==a.max_health(),"respawn outside view")
	check(serial==loaded.encounter.loot.serial and population==e.animals.size(),"stable identity")
	cycles+=1

func run()->void:
	for phrase:String in ["0","7","Полдень"]:
		var g:=J.new(phrase,6,true)
		g.guide.configure(false)
		g.ecology.open_frontier()
		g.encounter.mode=1
		g.vitals.mode=0
		var rare:=false
		for a in g.ecology.animals:
			if a.kind=="moth":rare=true
			if a.kind not in SURFACE or a.kind in found:continue
			if aim_at(g,a):
				one_hunt(g,a)
				await process_frame
		check(rare==(g.island.sample(13,44,2364)<.21),phrase+" rare gate")
		print("MOTH ",phrase," ",rare)
	print("SURFACE ",found.size(),"/11 · returns ",cycles," · failures ",errors)
	quit(int(errors>0 or found.size()!=11 or cycles!=1))
