extends SceneTree
## Regional generation, real combat and loot, expiry, bestiary and save reload.
const Save := preload("res://modules/core/save_slot.gd")
const Journey := Save.Journey
const E := Journey.Ecology
const Land := Journey.Island.Land
const Wildlife := preload("res://modules/world/wildlife.gd")
const Book := preload("res://modules/game/encyclopedia.gd")
var failed := false

func _initialize() -> void:
	checks.call_deferred()

func verify(ok: bool, what: String) -> void:
	if not ok:
		push_error(what)
		failed = true

func approach(g: Journey, a: E.Creature) -> bool:
	for i in 24:
		var p := a.pos+Vector2.RIGHT.rotated(i*TAU/24)*.98
		if g.island.clear_at(p,.34) and g.encounter.clear_path(g.ecology,g.site,p,a.pos):
			g.position = p
			g.direction = p.direction_to(a.pos)
			return true
	return false

func defeat(g: Journey, a: E.Creature) -> String:
	var c := g.encounter
	var v := g.vitals
	var e := g.ecology
	assert(approach(g,a),a.kind)
	c.mode = 1
	c.cancel()
	c.grace = 0
	c.recovery = 0
	g.inventory.sword = 1
	assert(g.equip("sword"))
	for i in 7:
		v.stamina = 100
		assert(c.strike(e,g.site,g.position,v,g.direction)=="",a.kind)
		c.advance(.38,e,g.site,g.position,v,g.inventory)
		assert(c.landed,a.kind)
		if c.killed:
			break
		c.advance(.54,e,g.site,g.position,v,g.inventory)
	verify(a.absent>0 and c.target<0,"defeat "+a.kind)
	return str(c.loot.serial)

func checks() -> void:
	var g := Journey.new("Край2",3,true)
	var e := g.ecology
	var c := g.encounter
	var w := Wildlife.new()
	root.add_child(w)
	var first := e.animals.size()
	verify(first==8,"island count")
	e.advance(.2,.36,Vector2(-56,0),g.site)
	var size := e.animals.size()
	e.advance(.2,.36,Vector2.ZERO,g.site)
	e.advance(.2,.36,Vector2(-56,0),g.site)
	verify(size==e.animals.size() and size<=first+E.Frontier.TERRITORIES.size(),"no reroll")
	var group := {}
	var white: E.Creature
	for a in e.animals:
		if not a.regional:
			continue
		verify(not e.hostile(a,a.pos,0) and not Land.protected(a.pos),"calm")
		if a.variant=="albino":
			white = a
		if a.kind in E.Frontier.ROLES:
			group[a.kind] = a
	verify(white!=null and white.max_health()==3,"albino distinct from elite")
	verify(group.size()==6,"six new types")
	var origin := g.position
	for key: String in group:
		var a: E.Creature = group[key]
		w.refresh(e,a.pos)
		verify(w.players.has(a.id),"visible "+key)
		verify(g.observed.is_empty(),"proximity is not knowledge")
		verify(approach(g,a),"approach "+key)
		e.aggression = 0
		e.patrol(a,g.position,g.site)
		verify(a.state!="hunt","no aggression "+key)
		a.pos = a.home
		assert(approach(g,a))
		c.mode = 2
		e.aggression = 2
		e.nightfall = false
		if key=="revenant":
			verify(not e.hostile(a,g.position,2),"dormant day")
			e.nightfall = true
		if key=="elder":
			verify(not e.hostile(a,g.position,2),"peaceful guardian")
			a.alarm = 3
		c.advance(.04,e,g.site,g.position,g.vitals,g.inventory)
		verify(c.warning==a.id and a.winding,"telegraph "+key)
		w.refresh(e,a.pos)
		verify(w.players[a.id].current_animation==("stab" if key=="bandit" else "attack"),"windup "+key)
		c.advance(a.windup()+.1,e,g.site,g.position,g.vitals,g.inventory)
		verify(g.vitals.health==100-a.damage() and not a.winding,"damage "+key)
		g.vitals.health = 100
		c.grace = 0
	g.position = origin
	w.free()
	var saved := Save.new().decode_text(Save.serialize(g))
	verify(saved!=null and saved.ecology.encode()==e.encode(),"regional roundtrip")
	var chosen: E.Creature = group.ooze
	var prev := chosen.pos
	chosen.pos = Land.GATE+Vector2.RIGHT*.5
	verify(c.strike(e,g.site,Land.GATE,g.vitals,Vector2.RIGHT)!="","guarded")
	chosen.pos = prev
	for key: String in group:
		var a: E.Creature = group[key]
		var id := defeat(g,a)
		var drop: Dictionary = c.loot.sources[id]
		verify(drop.kind==("humanoid" if key=="bandit" else "monster") and not c.loot.can_cut(id),"search "+key)
		verify(g.pickup(id,drop.items.keys()[0],1)=="","take "+key)
		verify(key in g.observed,"loot knowledge")
	var carcass := defeat(g,white)
	verify(c.loot.can_cut(carcass) and not c.loot.sources[carcass].items and g.pickup(carcass)!="","uncut pelt")
	verify(g.market.price(g,"white_hide",false)>g.market.price(g,"hide",false),"pelt price")
	g.inventory.dagger = 1
	assert(g.equip("dagger"))
	g.skills.xp.skinning = 40
	assert(g.cut(carcass)=="" and g.stock(carcass).white_hide==1 and not "meat" in g.stock(carcass))
	assert(g.cut(carcass,"meat")=="" and g.stock(carcass).meat==1)
	verify(c.loot.sources[carcass].items.sinew==2,"skilled recovery")
	var experience: int = g.skills.xp.skinning
	g.position = origin
	saved = Save.new().decode_text(Save.serialize(g))
	assert(saved!=null)
	var recovered := saved.encounter.loot
	saved.position = recovered.sources[carcass].at
	verify(saved.cut(carcass)!="" and saved.skills.xp.skinning==experience,"no repeat XP")
	recovered.advance(605)
	verify(not recovered.sources.has(carcass),"corpse expiry")
	var special := Journey.new("Край54",3,true)
	special.ecology.open_frontier()
	var unique: E.Creature
	for a in special.ecology.animals:
		if a.variant=="unique":
			unique = a
	assert(unique!=null)
	defeat(special,unique)
	special.position = Vector2.ZERO
	saved = Save.new().decode_text(Save.serialize(special))
	assert(saved!=null)
	var rare := saved.ecology.animals[unique.id]
	for i in 760:
		saved.ecology.advance(.2,.32,Vector2.ZERO,saved.site)
	verify(rare.retired and rare.absent>0,"unique cannot respawn")
	var tampered := saved.ecology.encode()
	tampered.rows[rare.id][13] = "albino"
	verify(not E.new(saved.island).restore(tampered),"reject changed rare identity")
	print("A17/A18 ",group.keys()," · six roles, warning, manual loot, discovery, restricted zone, rare saves, skill, expiry · failures ",failed)
	quit(int(failed))
