extends SceneTree
const Log25:=preload("res://tests/trace25.gd")
# Controlled unit fixtures. Every node has to change a real strike, defence,
# dodge, cut, or its price. No changes to the game or ordinary playthrough.
const G:=preload("res://modules/game/journey.gd")
const S:=preload("res://modules/game/hunt_schools.gd")
var g:=G.new("Урок",2)
var errors:=0

func _initialize()->void:
	if not g.skills.rpg.valid_graph(g.skills.rpg.TREE):quit(1);return
	g.position=Vector2.ZERO
	for key:String in S.NODES:
		var old:=effect(key,false)
		var fresh:=effect(key,true)
		if Log25.enabled():
			var metric:="Энергия|Урон|Замах, с|Возврат, с|Блок, с|Защита"
			if key.begins_with("p_"):metric="Добыча|Запас|Энергия" if key!="p_brace" else "Стоимость"
			elif key in ["h_buffer","h_redoubt","h_rebind","h_sling","h_wing","h_circle","h_slip"]:
				metric="Энергия" if key=="h_sling" else "Пауза, с|Ответ, с|Энергия|ОЗ"
			Log25.delta(key,old,fresh,metric,g.encounter.weapon)
		if old==fresh or key not in g.skills.rpg.TREE:
			printerr(key," inactive ",fresh)
			errors+=1
	print("Schools23 · ",S.NODES.size()," effects · errors ",errors)
	quit(int(errors>0))

func effect(key:String,trained:bool)->Array:
	g.vitals=G.Vitals.new()
	g.site.parts.clear()
	var v:=g.vitals
	g.encounter=G.Encounter.new()
	var c:=g.encounter
	c.mode=2
	g.skills.rpg.ranks.clear()
	if trained:g.skills.rpg.ranks[key]=1
	c.perks=g.skills.rpg.ranks
	g.inventory={"dagger":2}
	g.hand="dagger"
	c.weapon="dagger"
	if key.begins_with("p_"):
		v.stamina=48
		var specimen:Array={
			"p_brace":["rabbit"],"p_shear":["boar"],"p_tendon":["deer"],"p_back":["marten","meat",true],
			"p_fine":["marmot","skin"],"p_cord":["deer","skin"],"p_lining":["lynx","skin",true],"p_roll":["fox","skin"],
			"p_flies":["marmot","meat",true],"p_gut":["marten","meat"],"p_hook":["wolf","meat"],"p_river":["deer","skin",true],
			"p_lamella":["tortoise","skin"],"p_plate":["stagbug","skin"],"p_wax":["stagbug","skin",true],"p_lamp":["tortoise","meat",true],
			"p_point":["hyena","meat"],"p_glue":["ibex","meat",true],"p_spur":["boar","meat"],"p_shank":["deer","meat",true],
			"p_rack":["ibex","meat"],"p_marrow":["rabbit","meat"],"p_tail":["wolf","meat",true],"p_ration":["boar","meat",true]
		}[key]
		c.loot.carcass(g.position,specimen[0],"common",false)
		if specimen.size()==1:return [g.cut_cost("1")]
		if specimen.size()==3:
			var first:=g.cut("1","skin" if specimen[1]=="meat" else "meat")
			if first:errors+=1
		if key=="p_back":c.durability.dagger=1
		var note:=g.cut("1",specimen[1],true)
		if note:errors+=1
		return [c.loot.sources["1"].items,g.inventory,v.stamina]
	var a:=G.Ecology.Creature.new()
	a.pos=Vector2.RIGHT
	a.kind="boar"
	a.health=a.max_health()
	var e:=g.ecology
	e.animals.clear()
	e.animals.append(a)
	c.weapon=str({
		"h_flow":"sabre","h_slip":"dirk","h_ribs":"dirk","h_duel":"sword","h_crook":"club",
		"h_first":"bow","h_anchor":"bow","h_kite":"bow","h_snipe":"bow","h_ox":"battleaxe",
		"h_hook":"warpick","h_heave":"maul","h_short":"spear","h_reel":"spear","h_stop":"spear"
	}.get(key,"shield"))
	g.inventory[c.weapon]=1
	if key=="h_slip":
		c.dodge(Vector2.LEFT,Vector2.RIGHT,v)
		return [c.cooldown]
	if key in ["h_buffer","h_redoubt","h_rebind","h_sling","h_wing","h_circle"]:
		c.block(v,true,Vector2.RIGHT)
		c.recovery=.42
		match key:
			"h_sling":c.guard_age=4;c.advance(.05,e,g.site,g.position,v,g.inventory);return [v.stamina]
			"h_wing":a.pos=Vector2.DOWN
			"h_circle":c.release();c.last_cast=.8
			"h_rebind":c.break_guard();return [c.guard_wait]
		c.announce(a,g.position)
		c.impact(c.pending[0],e,g.site,Vector2(0,2) if key=="h_circle" else g.position,v,g.inventory)
		return [c.recovery,c.opening,v.stamina,v.health]
	c.opening=1.2 if key in ["h_duel","h_heave","h_bash","h_finish"] else .0
	c.counter_target=0
	c.planted=1.1
	c.last_cast=.65
	c.cadence="sabre"
	c.rhythm=.55
	c.fatigue=1
	a.braced=key=="h_hook"
	a.elite=key=="h_ox"
	if key in ["h_finish","h_escort"]:a.health=1
	if key=="h_escort":
		c.guard_wait=.62
		var b:=G.Ecology.Creature.new()
		b.kind="wolf";b.id=1;b.pos=Vector2.LEFT
		c.announce(b,g.position)
	if key=="h_anchor":a.pos=Vector2(4,0);a.kind="sentinel"
	if key=="h_ribs":a.kind="sentinel"
	if key=="h_snipe":
		for i in 48:
			a.pos=Vector2(7.2,0).rotated(i*TAU/48)
			if c.clear_path(e,g.site,g.position,a.pos):break
	if key=="h_stop":a.pos=Vector2(2.6,0);a.winding=true
	if key=="h_short":g.site.add("wall",Vector2(-.6,0),1)
	var note:=c.strike(e,g.site,g.position,v,a.pos.normalized())
	if note:
		errors+=1
		return [note]
	if key=="h_reel":a.pos=Vector2.LEFT
	c.resolve(e,g.site,g.position,g.inventory,v)
	return [v.stamina,c.damage,c.delay,c.recovery,c.guard_wait,a.braced]
