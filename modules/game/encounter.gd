extends RefCounted

const Ecology := preload("res://modules/game/ecology.gd")
const Vitals := preload("res://modules/game/vitals.gd")
const Site := Ecology.Site
const MODES := ["Охота выключена","Ответная защита","Территория"]
const Arsenal := preload("res://modules/game/arsenal.gd")
const LEVEL := {"marmot":2,"ibex":4,"crane":2,"marten":2,"tortoise":4,"lynx":5,"heron":3,"stagbug":4,"ray":4,"hyena":4,"moth":3,"armadillo":5,"scribe":4,"drone":3,"root":5,"brood":9,"gale":4,"ram":5,"harrier":9,"polyp":3,"crab":5,"nautilus":9,"sentinel":5,"elder":4,"borer":4,"ooze":2,"revenant":5,"bandit":3,"rabbit":1,"deer":2,"fox":2,"boar":3,"wolf":3}
# Cargo owns the remaining copies and promotes one on breakage.
var equipment: RefCounted
var loot := preload("res://modules/game/loot.gd").new()
var durability := {}
var aim := Vector2.ZERO
var broken := ""
var weapon := "fists"
var perks := {}
var guard := 0.0
var guard_wait := 0.0
var opening := 0.0
var counter_target := -1
var reach := 0.0
# "charged" is the existing riposte. "heavy" is a deliberate hold and
# release, independent of the opening. The window closes on the first hit.
const HOLD:=.38
var landed_last:=false
var heavy:=false
var link:=false
var sector:=0.
var sweep:=0.
var lockout:=0.
var flash:=0.
var pressure:=0.
var draw_time:=0.
var charged := false
var landed := false
var mode := 0
var target := -1
var delay := 0.0
var last_species := ""
var last_spot := Vector2.ZERO
var killed := false
var damage := 0
var recovery := 0.0
var evade := 0.0
var cooldown := 0.0
var dash := Vector2.ZERO
var winding: Ecology.Creature
var warning := -1
var countdown := 0.0
var grace := 0.0

func cancel() -> void:
	pressure=0
	flash=0
	lockout=0
	draw_time=0
	echo=false
	reset_rhythm()
	release()
	target = -1
	stop_windup()
	evade = 0
	guard = 0
	opening = 0

func stop_windup() -> void:
	for z:Dictionary in pending.values():z.actor.winding=false
	pending.clear()
	if winding:
		winding.winding = false
		winding = null
	warning = -1

func clear_path(e: Ecology, site: Site, p: Vector2, q: Vector2, over_water: bool = false) -> bool:
	var steps := maxi(10,ceili(p.distance_to(q)/0.17))
	for i in range(1,steps):
		var at := p.lerp(q,float(i)/steps)
		if site.blocked(at,0.08) or not e.world.clear_at(at,0.04,over_water):
			return false
	return true

var held:=false
var facing_guard:=Vector2.ZERO
var parry_time:=0.0
var stagger:=0.0
var grip:=""
var echo:=false
var rhythm:=0.
var fatigue:=0
var cadence:=""
var guard_age:=0.
var planted:=0.
var previous:=Vector2.ZERO
var last_cast:=0.

func reset_rhythm()->void:
	rhythm=0
	fatigue=0


func release()->void:
	if held:guard=0
	held=false
	parry_time=0

func brace_cost(v:Vitals)->float:
	return cost(7 if Arsenal.family(weapon)=="shield" else 9,v)

func block(v: Vitals, sustained:=false, direction:=Vector2.ZERO) -> bool:
	var style:=Arsenal.family(weapon)
	var debit:=brace_cost(v)
	if not mode or evade>0 or guard_wait>0 or guard>0 or stagger or v.stamina<debit or not can_cancel():
		return false
	target=-1
	v.exert(debit)
	guard_age=0.
	held=sustained
	grip=weapon
	facing_guard=direction.normalized()
	parry_time=(.29 if style in ["sword","sabre"] else .21)+(.09 if perks.has("riposte") else 0.)
	if style=="shield" and perks.has("buckler"):parry_time+=.09
	guard=.8 if style=="shield" else (.55 if style in ["sword","sabre"] else .38)
	guard+=.25*int(perks.get("parry",0))
	guard_wait=.68 if style=="shield" and perks.has("shield") else .92
	return true

func break_guard()->String:
	release()
	guard=0
	opening=0
	stagger=.66
	recovery=maxf(recovery,stagger)
	guard_wait=1.28
	if perks.has("h_rebind") and Arsenal.family(weapon)=="shield":guard_wait=.82
	return "Защита пробита · нужен отдых"

func point_fits(e:Ecology,site:Site,p:Vector2,axis:Vector2)->bool:
	# A long shaft needs room behind the grip and beside the forward hand.
	for side:Vector2 in [-axis*.88,axis.orthogonal()*.64,-axis.orthogonal()*.64]:
		if not clear_path(e,site,p,p+side):return false
	return true

func remaining(key: String) -> int:
	return durability.get(key,Arsenal.LIFE.get(key,0))

func wear(bag: Dictionary) -> void:
	if weapon=="fists":
		return
	var left := remaining(weapon)-1
	if left>0:
		durability[weapon] = left
		return
	broken = weapon
	durability.erase(weapon)
	temper.erase(weapon)
	bag[weapon] -= 1
	if equipment:equipment.fell(weapon,bag[weapon],durability,temper)
	if not bag[weapon]:
		weapon = "fists"

func facing(at: Vector2, axis: Vector2) -> bool:
	return axis.is_zero_approx() or at.is_zero_approx() or axis.dot(at.normalized())>=0.33

func select(e: Ecology, site: Site, p: Vector2, axis: Vector2, radius: float) -> int:
	if e.world.land.protected(p):
		return -1
	var chosen := -1
	var best := INF
	for a in e.animals:
		var delta := a.pos-p
		if e.world.land.protected(a.pos) or a.absent>0 or a.fish or a.bird or delta.length()>radius or not facing(delta,axis):
			continue
		var score := delta.length()+0.45*(1-axis.dot(delta.normalized()))
		if score<best and clear_path(e,site,p,a.pos):
			chosen = a.id
			best = score
	return chosen

func energy(v:Vitals,power:bool,foe:Ecology.Creature=null)->float:
	var w:Dictionary=Arsenal.WEAPONS[weapon]
	var family:=Arsenal.family(weapon)
	var discount:=5 if family=="spear" and perks.has("spearwork") else 0
	if family in ["battleaxe","maul","warpick"] and perks.has("heavy"):discount+=6
	var demand:=cost(w.cost-discount,v)
	var reply:bool=foe and opening>0 and counter_target==foe.id
	var n:=repeat_count(reply)
	if foe and perks.has("h_first") and foe.health==foe.max_health() and family=="bow":demand=maxf(3,demand-4)
	if perks.has("h_duel") and reply and family=="sword":demand=maxf(3,demand-4)
	demand*=1.+strain(n)
	if power:demand=demand*1.41+2.
	if reply:demand*=.72
	return demand

func repeat_count(reply:bool)->int:
	return mini(3,fatigue+1) if rhythm>0 and cadence==weapon and not reply else 0

func strain(count:int)->float:
	var extra:=maxf(0,count-1)*(.13+.028*float(Arsenal.WEAPONS[weapon].kg))
	return extra*.5 if perks.has("h_flow") and Arsenal.family(weapon)=="sabre" else extra

func strike(e: Ecology, site: Site, p: Vector2, v: Vitals, axis: Vector2=Vector2.ZERO, power:=false) -> String:
	if not mode:
		return "Охота отключена при создании мира"
	if e.world.land.protected(p):
		return "Городская стража запрещает охоту"
	if target>=0 or recovery>0 or lockout>0 or evade>0 or guard>0:
		return "Дождитесь конца движения"
	var w: Dictionary = Arsenal.WEAPONS[weapon]
	reach = w.reach+(2.0 if Arsenal.family(weapon)=="bow" and perks.has("archery") else 0.0)
	target = select(e,site,p,axis,reach)
	if target<0:
		for a in e.animals:
			if not a.absent and not a.fish and not a.bird and p.distance_to(a.pos)<=reach:
				if facing(a.pos-p,axis):
					return "На пути удара преграда"
				return "Повернитесь к зверю"
		return ("Подойдите ближе · дальность %.1f м"%reach).replace(".",",")
	aim = p.direction_to(e.animals[target].pos)
	charged = opening>0 and counter_target==target
	var family:=Arsenal.family(weapon)
	var foe:=e.animals[target]
	var chain:=repeat_count(charged)
	var penalty:=strain(chain)
	var demand:=energy(v,power,foe)
	if v.stamina<demand:
		target=-1
		return "Нужно "+("%.1f"%demand).trim_suffix(".0").replace(".",",")+" энергии"
	# A clean return stroke, only on the next beat after an actual hit.
	link=chain==1 and not power and not heavy and landed_last and rhythm>.32 and family in ["dirk","sabre","sword","club","dagger"]
	landed_last=false
	heavy=power
	pressure=3.
	if charged:
		opening = 0
	var force := rpg.stat("aim" if Arsenal.family(weapon)=="bow" else "strength") if rpg else 0.0
	var points := float(practice.get(weapon,0))
	var factor := (1+.17*force+.14*points/(points+70))*v.efficiency()
	factor *= 1.0+.0028*(temper.get(weapon,50)-50)
	if charged:factor*=1.5+.15*float(perks.has("opening"))
	if heavy:factor*=1.32 if charged else 1.53
	if link and family in ["dirk","sabre"]:factor*=1.13
	damage = maxi(1,roundi(w.damage*factor))
	if echo and weapon=="echo_shield" and charged:damage+=6
	echo=false
	recovery = (1.+penalty*.65)*(float(w.period)-(.25 if Arsenal.family(weapon)=="bow" and perks.has("tracking") else 0.0))/v.efficiency()
	cadence=weapon
	fatigue=chain
	if perks.has("h_heave") and charged and family=="maul":recovery*=.82
	delay = recovery*(.44 if Arsenal.family(weapon)=="bow" else .26+.035*w.kg)
	if equipment and family=="bow" and equipment.worn.get("shoulders")=="armor.sash":delay=maxf(.1,delay-.1)
	# Lock the release angle now. Thrusts and missiles have a narrow track.
	sector=float({"bow":.998,"spear":.90,"dirk":.78,"dagger":.75,"warpick":.72,"fists":.67,
		"maul":.64,"shield":.59,"sabre":.24,"battleaxe":.30,"sword":.38}.get(family,.52))
	if heavy:
		sector+=.24*(1.-sector)
		delay+=.095+.035*w.kg
		recovery+=.27+.055*w.kg
	elif link:
		delay*=.78
		if family in ["dirk","sabre"]:recovery*=.82
		sector-=.08
	sweep=.035 if family=="bow" else (.068 if w.type==1 else .108)
	rhythm=recovery+.68
	v.exert(demand)
	return ""

func sidestep_cost(v:Vitals)->float:
	var weight: float = Arsenal.WEAPONS[weapon].kg
	var debit:=cost(12+weight-(4 if perks.has("breathe") else 0),v)
	if equipment and equipment.worn.get("feet")=="armor.laces":debit=maxf(3,debit-1.5)
	if weight<=1.3 and perks.has("sidestep"):debit=maxf(3,debit-3)
	return debit

func dodge(axis: Vector2, facing: Vector2, v: Vitals) -> bool:
	var weight: float = Arsenal.WEAPONS[weapon].kg
	var debit:=sidestep_cost(v)
	if not mode or stagger or cooldown>0 or v.stamina<debit or not can_cancel():
		return false
	target = -1
	release()
	guard = 0
	evade = 0.3
	cooldown = 1.05+weight*0.08
	if perks.has("h_slip") and Arsenal.family(weapon)=="dirk":cooldown-=.31
	last_cast=.9
	dash = axis.normalized() if not axis.is_zero_approx() else -facing.rotated(PI/4)
	v.exert(debit)
	return true

# A moving opponent may step across the blade during contact. Check the
# locked trajectory for the whole window including intervening bodies.
# Never re-aim after wind-up or redirect an empowered parry to another foe.
func connects(a:Ecology.Creature,e:Ecology,site:Site,p:Vector2)->bool:
	var delta:=a.pos-p
	if a.absent or a.retired or a.fish or a.bird or delta.length_squared()>reach*reach:return false
	if world_safe(e,p,a.pos) or delta and aim.dot(delta.normalized())<sector:return false
	return clear_path(e,site,p,a.pos)

func world_safe(e:Ecology,p:Vector2,q:Vector2)->bool:
	return e.world.land.protected(p) or e.world.land.protected(q)

func across(e:Ecology,site:Site,p:Vector2)->int:
	var closest:=reach+.01
	var id:=-1
	for a in e.animals:
		if charged and a.id!=counter_target:continue
		if a.id!=target and not (a.winding or a.alarm>0 or a.instance):continue
		if p.distance_to(a.pos)<closest and connects(a,e,site,p):
			id=a.id
			closest=p.distance_to(a.pos)
	return id

func resolve(e: Ecology, site: Site, p: Vector2, bag: Dictionary, breath:Vitals=null) -> String:
	var a := e.animals[target]
	target = -1
	if not mode or e.world.land.protected(p) or e.world.land.protected(a.pos):
		return "Охота запрещена"
	var family:=Arsenal.family(weapon)
	var close:=p.distance_to(a.pos)
	var misaligned:=family=="spear" and aim.dot(p.direction_to(a.pos))<.86
	if not connects(a,e,site,p):
		if heavy:recovery+=.16+.065*float(Arsenal.WEAPONS[weapon].kg)
		if family=="spear":recovery+=.14 if perks.has("h_reel") else .38
		feedback.append(["miss",0.0,"Промах"])
		return "Промах · верните стойку"
	a.alarm = 5
	a.witness(p)
	var w:Dictionary=Arsenal.WEAPONS[weapon]
	var resist:Vector3=RESIST.get(a.kind,Vector3.ZERO)
	var reduction:float=resist[w.type]
	if a.kind=="boar" and a.winding and w.type==0 and not heavy and aim.dot(a.dir)<-.65:
		# A blade glances off a lowered forehead. Thrust, strike the
		# unarmoured flank or answer after a miss.
		reduction+=.22
	if family=="spear":
		if close<1.38:damage=maxi(1,roundi(damage*(.62 if perks.has("haft") else .42)))
		if not point_fits(e,site,p,aim):reduction+=.09 if perks.has("h_short") else .23
		if close<1.38:recovery+=.21
		if perks.has("h_stop") and close>2.3 and a.winding:damage+=2
		if close>=2.4 and not misaligned:
			damage+=1
			if weapon=="roost_spear":cooldown=maxf(0,cooldown-.44)
			if perks.has("skewer") and breath:breath.stamina=minf(breath.max_stamina,breath.stamina+4)
	elif family=="bow" and close>=5 and perks.has("quiver"):damage+=2
	elif family=="bow" and close<1.55:damage=maxi(1,damage/2)
	elif family=="dirk" and (charged or aim.dot(a.dir)>.5):damage+=3
	elif family=="warpick":reduction*=.32
	elif family=="sabre" and charged:
		recovery*=.54
		if weapon=="tide_sabre":cooldown=0
	if weapon=="nameless_sword" and charged:reduction-=.36
	if family=="bow":
		if perks.has("h_kite") and last_cast>0:recovery=maxf(.27,recovery-.25)
		if perks.has("h_anchor") and planted>1. and close>=4.:reduction-=.22
		if perks.has("h_snipe") and close>=7. and a.health==a.max_health():damage+=3
	if family=="shield" and charged and perks.has("h_bash"):damage+=4
	if family=="dirk" and close<1.05 and perks.has("h_ribs"):reduction-=.31
	if family=="warpick" and a.braced and perks.has("h_hook"):reduction-=.42
	if family=="battleaxe" and perks.has("h_ox") and a.elite:damage+=3
	if family=="club" and perks.has("h_crook") and not a.winding:damage+=2
	if w.type==0 and a.health*3<a.max_health() and perks.has("blade"):damage+=2
	if w.kg>=2.5 and perks.has("cleave"):recovery=maxf(.22,recovery-.15)
	if heavy and family in ["warpick","maul","battleaxe"]:reduction-=.18
	if a.braced and not charged and w.kg<2.5:reduction+=.17 if heavy else .48
	if w.material=="железо":reduction-=.035*w.tier
	damage=maxi(1,roundi(damage*(1-clampf(reduction,0,.8))))
	var stagger_hit:bool=damage>=12 or charged or (heavy and w.kg>=1.55) or (family=="warpick" and a.braced)
	if stagger_hit and not a.boss and a.winding and a.poise<=0:
		# Stagger disrupts a real swing, never cancels a whole series.
		interrupt(a.id,(.59 if not charged else .84)+(.5 if weapon=="amber_maul" else 0.))
		if weapon=="fault_warpick" and breath:breath.stamina=minf(breath.max_stamina,breath.stamina+8)
		a.poise=3.12 if a.elite else 2.42
	elif a.kind=="bandit" and not a.winding and not charged:
		a.surge=.52
	if a.braced and family=="warpick" and perks.has("h_hook"):
		a.braced=false
		a.surge=0
	practice[weapon]=mini(1000000000,practice.get(weapon,0)+1)
	landed = true
	landed_last=true
	flash=.145
	last_species = a.kind
	last_spot = a.pos
	wear(bag)
	# Health resets when a dead actor is retired. Measure before that reset.
	feedback.append(["attack",mini(damage,a.health),("Ответ" if charged else ("Тяжёлый" if heavy else ("Связка" if link else "Удар")))])
	a.health -= damage
	if a.health>0:
		var verb:="Тяжёлый" if heavy else ("Ответ" if charged else ("Связка" if link else "Удар"))
		return "%s −%d   ·   %d / %d" % [verb,damage,a.health,a.max_health()]
	a.health = a.max_health()
	killed = true
	if perks.has("h_finish") and charged and breath:breath.stamina=minf(breath.max_stamina,breath.stamina+6)
	if perks.has("h_escort") and pending.size()>int(a.winding):guard_wait=0.
	a.forget()
	a.absent = 145
	interrupt(a.id,1)
	a.retired = a.instance or a.variant=="unique"
	if a.kind in Ecology.Frontier.ROLES and a.kind not in loot.CUTS:
		var items: Dictionary = Ecology.Frontier.ROLES[a.kind].loot.duplicate()
		if a.boss:
			items["seal_"+a.boss]=1
			items.ingot=2
			if a.relic:items[a.relic]=1
		if a.elite or a.variant=="unique":
			items.heart_shard = items.get("heart_shard",0)+1
		loot.drop(a.pos,items,"humanoid" if a.kind=="bandit" else "monster",a.kind)
		victory_note="Противник повержен · обыскать"
	else:
		loot.carcass(a.pos,a.kind,a.variant,a.elite)
		victory_note="Добудьте шкуру и мясо ножом"
	return victory_note

# Per-step results only. Never persisted, and deliberately independent of the UI.
var feedback: Array[Array] = []
var victory_note := ""

func advance(dt: float, e: Ecology, site: Site, p: Vector2, v: Vitals, bag: Dictionary) -> String:
	feedback.clear()
	victory_note=""
	landed = false
	killed = false
	broken = ""
	if mode==0 or v.health<=0:
		cancel()
		return ""
	if not v.mode and not v.exertion and recovery<=0 and guard<=0 and evade<=0:
		v.stamina = minf(v.max_stamina,v.stamina+dt*9)
	stagger=maxf(0,stagger-dt)
	lockout=maxf(0,lockout-dt)
	flash=maxf(0,flash-dt)
	pressure=3. if pending else maxf(0,pressure-dt)
	rhythm=maxf(0,rhythm-dt)
	last_cast=maxf(0,last_cast-dt)
	planted=planted+dt if p.distance_to(previous)<.001 else .0
	previous=p
	parry_time=maxf(0,parry_time-dt)
	if held and grip!=weapon:release()
	var broken_guard:=""
	if held:
		guard=maxf(.12,guard-dt)
		guard_age+=dt
		var strain:=minf(4,maxf(0,guard_age-1.6)*1.1)
		if perks.has("h_sling") and Arsenal.family(weapon)=="shield":strain*=.5
		var balanced:bool=equipment and equipment.worn.get("shoulders")=="armor.strap" and Arsenal.family(weapon)=="shield"
		v.exert(dt*cost(3.+float(Arsenal.WEAPONS[weapon].kg)+strain,v)*(.85 if balanced else 1.))
		if v.stamina<=.001:
			broken_guard=break_guard()
			feedback.append(["guard",0.0,"Защита пробита"])
	else:guard=maxf(0,guard-dt)
	guard_wait = maxf(0,guard_wait-dt)
	opening = maxf(0,opening-dt)
	recovery = maxf(0,recovery-dt)
	cooldown = maxf(0,cooldown-dt)
	evade = maxf(0,evade-dt)
	grace = maxf(0,grace-dt)
	var result := broken_guard
	if target>=0:
		delay -= dt
		if delay<=0:
			var previous_energy:=v.stamina
			var touched:=across(e,site,p)
			if touched>=0:
				target=touched
				result=resolve(e,site,p,bag,v)
			elif delay<=-sweep:
				result=resolve(e,site,p,bag,v)
			if v.stamina>previous_energy:
				feedback.append(["energy",v.stamina-previous_energy,""])
	if e.world.land.protected(p):
		stop_windup()
		return result
	if grace>0:
		stop_windup()
		return result
	var retaliation := threats(dt,e,site,p,v,bag)
	if result and retaliation:return result+" · "+retaliation
	return result if result else retaliation

# Stored practice counts connected blows. Combat timers belong to each actor.
var practice := {}
var temper := {}
var pending := {}
var rests := {}
const Stats := preload("res://modules/game/progression.gd")
var rpg: Stats
const RESIST := {
	"marmot":Vector3(0.0,0.0,0.1),
	"ibex":Vector3(0.1,0.0,0.2),
	"crane":Vector3(0.0,0.1,0.0),
	"marten":Vector3(0.0,0.0,0.0),
	"tortoise":Vector3(0.5,0.5,0.0),
	"lynx":Vector3(0.0,0.0,0.1),
	"heron":Vector3(0.0,0.0,0.2),
	"stagbug":Vector3(0.4,0.3,0.0),
	"ray":Vector3(0.1,0.0,0.4),
	"hyena":Vector3(0.0,0.1,0.2),
	"moth":Vector3(0.1,0.0,0.3),
	"armadillo":Vector3(0.5,0.5,0.0),
	"scribe":Vector3(0.2,0.0,0.4),
	"drone":Vector3(0.0,0.1,0.2),
	"root":Vector3(0.0,0.4,0.5),
	"brood":Vector3(0.3,0.4,0.0),
	"gale":Vector3(0.0,0.0,0.3),
	"ram":Vector3(0.3,0.0,0.3),
	"harrier":Vector3(0.1,0.0,0.3),
	"polyp":Vector3(0.0,0.2,0.4),
	"crab":Vector3(0.4,0.5,0.0),
	"nautilus":Vector3(0.5,0.4,0.0), # cut, thrust, impact
	"boar":Vector3(.32,.02,.18),"wolf":Vector3(.05,0,.06),"bandit":Vector3(.22,.11,.17),
	"elder":Vector3(0,.38,.26),"borer":Vector3(.46,.25,.05),"sentinel":Vector3(.52,.44,.06),
	"ooze":Vector3(.12,.48,.24),"revenant":Vector3(.28,.42,.02),"deer":Vector3(.06,.03,.08)
}

func training(row: Variant, inventory: Dictionary) -> bool:
	if not row is Array or row.size()!=2:return false
	for i in 2:
		if not row[i] is Dictionary:return false
		for k: String in row[i]:
			if k not in Arsenal.WEAPONS or (i==1 and (k=="fists" or not inventory.get(k,0))):return false
			var n: Variant = row[i][k]
			if not n is float or n!=floorf(n) or n<0 or n>(100 if i else 1000000000):return false
			(temper if i else practice)[k]=int(n)
	return true

func cost(base: float, v: Vitals) -> float:
	var strength := rpg.stat("strength") if rpg else 0.0
	var points := float(practice.get(weapon,0))
	return maxf(3,snappedf(base*(1+.18*v.load_factor-.21*strength-.16*points/(points+75))/v.efficiency(),.1))

func can_cancel() -> bool:
	return lockout<=0 and (target<0 or delay>.06+.055*float(Arsenal.WEAPONS[weapon].kg)+(.08 if heavy else 0.))

func interrupt(id: int, pause: float) -> void:
	if pending.has(id):
		pending[id].actor.winding=false
		pending.erase(id)
	rests[id]=pause
	if warning==id:
		winding=null
		warning=-1

func announce(a: Ecology.Creature, p: Vector2) -> void:
	var length := a.reach()+.16
	var axis := a.pos.direction_to(p)
	if not axis:axis=a.dir
	var shape := "arc"
	var name := "Укус"
	var wait := a.windup()
	var width := .57
	var power := a.damage()
	var origin := a.pos
	var kind := 1
	var inside := 0.0
	var echoes:Array[Vector3]=[]
	var missile:=false
	if a.kind=="bandit":
		name="Рубка"
		kind=0
	elif a.kind in ["boar","borer"]:
		name="Таран"
		shape="line"
		wait+=.16
	elif a.kind in ["sentinel","ooze","elder"]:
		name="Толчок"
		shape="disk"
		kind=2
	elif a.kind=="revenant":
		name="Выпад"
		shape="line"
	var style:String=Ecology.Frontier.ROLES.get(a.kind,{}).get("style","")
	match style:
		"ram","ambush","pike":
			shape="line"
			name="Рывок" if style!="pike" else "Клевок"
			width=.42
		"sweep","nocturnal":
			shape="disk"
			name="Вихрь"
			kind=0
		"brace","swerve":
			kind=2
			name="Сминающий удар"
		"mark":
			origin=p
			length=1.14
			shape="disk"
			name="Метка · с места"
	if a.boss:
		var phase := a.health*2<=a.max_health()
		var index := a.sequence%(3 if phase else 2)
		wait=1.18 if phase else 1.35
		power+=4 if phase else 0
		if a.silenced:
			wait+=.23
			power-=5
		if a.boss=="amber":
			if index==1:
				shape="arc"
				origin=a.pos
				length=3.1
				kind=0
				name="Взмах · за спину"
			else:
				name="Соты · покиньте круг"
				length=2.16 if phase else 1.52
				wait+=.22 if phase else 0
		elif a.boss=="roost":
			shape="line" if index!=1 else "arc"
			length=5.1 if index!=1 else 2.65
			width=.88 if phase else .55
			wait-=.29
			name="Пике · в сторону" if index!=1 else "Перья · назад"
			kind=1 if index!=1 else 0
		elif a.boss=="tide":
			var hollow:=index==0 or index==2
			inside=1.32 if hollow else .0
			length=4.8 if hollow else 2.74
			kind=2
			name="Отлив · к ядру" if hollow else "Прилив · отойти"
			wait-=.3 if index==2 else 0
		elif index==2:
			shape="disk"
			inside=1.55
			name="Волна · внутрь"
			kind=2
		elif index==1 and a.boss=="mine":
			name="Обвал · в сторону"
			origin=p
			length=1.42
			shape="disk"
			kind=2
		elif index==1:
			name="Серп · за спину"
			shape="arc"
			kind=0
		elif a.boss=="crypt":
			name="Печать · отойти"
			shape="disk"
			length=2.55
			kind=2
		else:
			width=.84
		# The secondary circles are locked at declaration, never retarget.
		# All parts belong to ONE strike. A machine disables this hazard.
		if not a.silenced:
			var side:=axis.orthogonal()
			var signum:float=-1. if a.sequence%2 else 1.
			match a.boss:
				"mine":
					if index==1:
						name="Оползень · сместитесь вбок"
						var rock:=p+axis*1.98
						echoes.append(Vector3(rock.x,rock.y,1.14))
						if phase:
							rock=p-axis*1.98
							echoes.append(Vector3(rock.x,rock.y,1.14))
				"crypt":
					if index==0:
						name="Саркофаги · в просвет"
						for dir:int in [-1,1]:
							var altar:=a.pos+side*dir*2.88
							echoes.append(Vector3(altar.x,altar.y,1.36 if phase else .93))
				"amber":
					if index!=1:
						name="Соты · между ячейками"
						for ray in 3:
							var mark:=p+axis.rotated(signum*.61+ray*TAU/3.)*(length+.59)
							echoes.append(Vector3(mark.x,mark.y,.84))
				"roost":
					if index!=1:
						name="Шквал · к чистому крылу"
						for row in 3:
							var talon:=a.pos+axis*(1.9+row*1.23)+side*signum*1.34
							echoes.append(Vector3(talon.x,talon.y,.81 if phase else .66))
				"tide":
					if index==1:
						name="Водоворот · обойдите волну"
						var whirl:=a.pos+axis*3.47
						echoes.append(Vector3(whirl.x,whirl.y,1.36 if phase else 1.))
			# After two misses the unsuppressed arena responds to where
			# the adventurer actually moved. Commit the new pattern NOW.
			# Three overlapping circles still deliver only one contact.
			if a.misses>=2 and index==1:
				var lane:=side if a.last_heading.dot(side)>=0 else -side
				match a.boss:
					"mine":
						# Drop a crossfall on the previous escape side. The
						# other side and an advance remain clear.
						var slab:=p+lane*2.35
						echoes.append(Vector3(slab.x,slab.y,1.08))
						name="Скос · в просвет"
					"crypt":
						# The scythe sweeps the opposite half of its arc.
						axis=axis.rotated(.57 if lane==side else -.57)
						length=3.64
						name="Коса · за плечо"
					"amber":
						for sign_x:int in [-1,1]:
							var spill:=a.pos+axis*3.48+lane*sign_x*1.52
							echoes.append(Vector3(spill.x,spill.y,1.08))
						name="Смола · обойдите"
					"roost":
						# A fan with the centre lane deliberately open.
						for wing:int in [-1,1]:
							var crest:=a.pos+axis*3.03+lane*wing*1.36
							echoes.append(Vector3(crest.x,crest.y,1.06))
						name="Веер · в просвет"
					"tide":
						inside=1.13
						length=3.84
						name="Зыбь · внутрь"
				wait+=.16
			if echoes:wait+=.23
	elif a.kind=="bandit" and (a.misses or a.chase>.65) and origin.distance_to(p)>2.35:
		# A thrown knife punishes a straight retreat. The lane is locked
		# before release, dodge to either side. The thrower stays put.
		missile=true
		shape="line"
		name="Метание · вбок"
		width=.41
		wait=.78
		length=7.65
		power=maxi(8,power-3)
		kind=1
	elif a.instance and a.kind in ["scribe","root","ooze","polyp"] and (a.chase>.38 or a.misses or a.sequence%2):
		# Leave a gap between the impact and the predicted retreat mark.
		shape="disk"
		name="Лоза · вбок" if a.kind=="root" else "Двойная метка"
		origin=p
		kind=2
		wait=1.13
		length=1.36
		var seal:=p+axis*2.88
		echoes.append(Vector3(seal.x,seal.y,1.12))
	elif a.instance and a.kind in ["armadillo","ram","crab","gale","drone"] and origin.distance_to(p)>1.9:
		shape="line"
		kind=2 if style in ["brace","swerve"] else 1
		name="Разгон · с линии"
		wait=.94
		length=5.34
		width=.71
	elif a.kind=="bandit" and (a.repels>0 or a.sequence%3==1) and origin.distance_to(p)<2.7:
		name="Финт · тяжёлый эфес"
		kind=2
		wait=1.22
		shape="arc"
		length=2.62
	elif a.kind=="boar" and a.sequence%3==2 and origin.distance_to(p)<2.05:
		name="Клыки · отскок"
		shape="disk"
		kind=0
		length=1.92
		wait=.78
	elif a.kind in ["wolf","bandit","borer"] and (origin.distance_to(p)>1.65 or a.chase>.6 or a.misses):
		shape="line"
		name="Прыжок · в сторону" if a.kind=="wolf" else "Наскок · в сторону"
		length=4.18 if a.kind=="wolf" else 3.92
		width=.5 if a.kind=="wolf" else .62
		wait=.68 if a.kind=="wolf" else .86
		kind=0 if a.kind=="bandit" else 1
		if a.chase>.6:
			length+=.78
			name="Перехват · вбок"
	elif a.kind=="wolf" and a.sequence%2:
		name="Подсечка · назад"
		wait=.56
		kind=0
		length=1.84
	# A flank and a crushing blow are visible well before contact.
	var breaker:=a.repels>0 and (kind==2 or a.kind in ["bandit","boar"] or a.boss!="")
	if breaker:
		name="Пролом · в сторону"
		wait+=.14
	# The first arc is a feint, the true sector is revealed with at
	# least 0.8 s to react. No adjustment of the true strike after that.
	var feint:=name.begins_with("Финт")
	if feint:axis=axis.rotated(.77 if a.id%2 else -.77)
	a.sequence+=1
	a.braced=false
	a.winding=true
	a.dir=axis
	# Separate warnings scheduled on the same frame. Never grant global i-frames.
	var slots:Array[float]=[]
	for other: Dictionary in pending.values():slots.append(other.time)
	slots.sort()
	for when in slots:
		if absf(wait-when)<.26:wait=when+.27
	pending[a.id]={"actor":a,"shape":shape,"origin":origin,"axis":axis,"length":length,"inside":inside,"width":width,
		"echoes":echoes,"missile":missile,"feint":feint,"breaker":breaker,"name":name,"type":kind,"damage":power,"time":wait,"total":wait}

static func contacts(zone: Dictionary, p: Vector2) -> bool:
	for disk:Vector3 in zone.get("echoes",[]):
		if p.distance_squared_to(Vector2(disk.x,disk.y))<=disk.z*disk.z:return true
	var q: Vector2 = p-zone.origin
	if zone.shape=="line":
		var along: float = q.dot(zone.axis)
		return along>=-.16 and along<=zone.length and absf(q.cross(zone.axis))<=zone.width
	if q.length()>zone.length or q.length()<zone.inside:return false
	return zone.shape=="disk" or q.length()<.1 or q.normalized().dot(zone.axis)>=.25

func rush(z:Dictionary,e:Ecology,site:Site,p:Vector2)->void:
	if z.shape!="line" or z.get("missile",false) or z.get("stopped",false):return
	var foe:Ecology.Creature=z.actor
	# Cover the distance in the final portion of the warning. Keep the
	# original lane visible throughout and sweep even on a slow frame.
	var fraction:=clampf(1.-float(z.time)/.24,0.,1.)
	var progress:float=z.get("travel",0.)
	var goal:float=fraction*z.length
	for i in ceili((goal-progress)/.14):
		var step:=minf(goal,progress+.14)
		var next:Vector2=z.origin+z.axis*step
		if not e.allowed(foe,next,site) or e.crowded(foe,next):
			z.stopped=true
			z.length=minf(z.length,progress+.38)
			break
		if next.distance_to(p)<.55:
			z.stopped=true
			z.length=minf(z.length,progress+.72)
			break
		foe.pos=next
		progress=step
	z.travel=progress

func impact(z: Dictionary, e: Ecology, site: Site, p: Vector2, v: Vitals, bag: Dictionary) -> String:
	var foe: Ecology.Creature=z.actor
	z.source=z.origin if z.shape=="line" else foe.pos
	echo=false
	var hit := contacts(z,p) and clear_path(e,site,p,foe.pos)
	if not hit:
		foe.misses+=1
		foe.repels=0
		opening=.88 if not foe.boss else 1.35
		if perks.has("h_circle") and last_cast>0:opening+=.62
		counter_target=foe.id
		feedback.append(["guard",0.0,"Мимо · ответ!"])
		return "Мимо · можно ответить"
	foe.misses=0
	var family:=Arsenal.family(weapon)
	var shield:=family=="shield"
	var dir:=p.direction_to(z.get("source",foe.pos))
	var aligned:=not facing_guard or not dir or facing_guard.dot(dir)>=(.12 if shield else .46)
	if shield and perks.has("h_wing") and facing_guard.dot(dir)>=-.11:aligned=true
	var notice:=""
	opening=0
	if guard>0 and aligned:
		var flank:bool=dir and facing_guard and facing_guard.dot(dir)<.61
		var perfect:=parry_time>0 and family not in ["bow","fists"] and not flank
		var crush:bool=z.type==2 or z.damage>=24
		var strain:=cost(float(z.damage)*(.31 if shield else .57)*(1.42 if crush else 1.)*(.46 if perfect else 1.),v)
		var breaker:bool=z.get("breaker",false)
		if breaker:strain*=1.8
		if flank:strain*=1.48
		if perfect and perks.has("h_buffer") and crush:strain*=.59
		var fails:bool=strain>v.stamina or (crush and not shield and not perfect and held)
		v.exert(minf(v.stamina,strain))
		parry_time=0
		if shield:wear(bag)
		if not held:guard=0
		foe.repels=0 if perfect or fails else foe.repels+1
		if fails:
			notice=break_guard()+" · "
		else:
			var loss:=0.0 if shield else (.14 if family in ["sword","sabre"] else (.82 if family in ["fists","bow"] else .38))
			if flank:loss=maxf(loss,.24)
			if perfect and perks.has("pivot"):cooldown=0
			if perfect:
				echo=weapon=="echo_shield"
				loss*=.35
				reset_rhythm()
			elif breaker:loss=maxf(loss,.35)
			var hp_before_block: float = v.health
			if loss:v.hurt(ceilf(z.damage*loss*(1-v.plating[z.type]/100.)),Vitals.CAUSES[7])
			feedback.append(["guard",0.0,"Парирование" if perfect else ("Блок сбоку" if flank else "Блок")])
			if hp_before_block>v.health:
				feedback.append(["damage",hp_before_block-v.health,""])
			if perfect or not held:
				opening=1.8
				counter_target=foe.id
			if perfect and perks.has("h_redoubt") and shield:recovery=0
			if broken:release()
			return "Парирование · ответ" if perfect else ("Блок сбоку · −%d энергии" if flank else "Блок · −%d энергии")%ceili(strain)
	elif guard>0:notice="Удар со спины · "
	foe.repels=0
	var amount := maxi(1,roundi(z.damage*(1-v.plating[z.type]/100.0)))
	var hp_before_hit: float = v.health
	v.hurt(amount,Vitals.CAUSES[7])
	if notice:feedback.append(["guard",0.0,notice.get_slice(" · ",0)])
	if hp_before_hit>v.health:feedback.append(["damage",hp_before_hit-v.health,""])
	if (amount>=18 or (amount>=11 and heavy and delay>.19)) and target>=0:
		target=-1
		recovery=maxf(.52,recovery)
	return notice+"%s   −%d"%[z.name,amount]

func threats(dt:float, e:Ecology, site:Site, p:Vector2, v:Vitals, bag:Dictionary) -> String:
	var result := ""
	for id:int in rests.keys():
		rests[id]-=dt
		if rests[id]<=0:rests.erase(id)
	for id:int in pending.keys():
		var z:Dictionary=pending[id]
		var a:Ecology.Creature=z.actor
		if a.absent or e.world.land.protected(a.pos):
			interrupt(id,1)
			continue
		z.time-=dt
		if z.time<=.24:rush(z,e,site,p)
		if z.get("feint",false) and z.total-z.time>=.38:
			z.feint=false
			z.name="Эфес · за спину"
			z.time=maxf(.8,z.time)
			z.axis=a.pos.direction_to(p) if p!=a.pos else a.dir
			a.dir=z.axis
		if z.time<=0:
			var pause:=1.16
			if a.boss:pause=1.72 if a.silenced or a.boss=="roost" else 1.05
			elif a.kind=="boar":pause=.92 if a.sequence%3==2 else 1.37
			elif a.kind=="wolf":pause=.71
			elif a.kind=="bandit":pause=.72
			if a.elite and not a.boss:pause*=.82
			interrupt(id,pause)
			result=impact(z,e,site,p,v,bag)
			if v.health<=0:return result
	for a in e.animals:
		if a.poise>0:a.poise=maxf(0,a.poise-dt)
		if a.surge>0:a.surge=maxf(0,a.surge-dt)
		if a.absent or a.id in rests or a.winding or a.braced:continue
		if p.distance_squared_to(a.pos)>36:continue
		if a.regional and not a.instance and a.home.distance_squared_to(p)>144.:continue
		if a.instance and a.boss and a.home.distance_squared_to(p)>49.:continue
		if not a.regional and a.watched and a.anchor.distance_squared_to(p)>169.:continue
		var start:=a.reach()
		if not a.boss and a.kind in ["wolf","borer","bandit"] and (a.alarm>0 or a.sequence%2==0):
			start=3.65
		if a.kind=="bandit" and (a.chase>.65 or a.misses):start=5.7
		if a.instance and not a.boss and a.alarm>0:
			if a.kind in ["scribe","root","ooze","polyp"] and (a.chase>.38 or a.misses or a.sequence%2):
				start=4.8
			elif a.kind in ["armadillo","ram","crab","gale","drone"]:start=3.95
		if p.distance_to(a.pos)<start and e.hostile(a,p,mode) and clear_path(e,site,p,a.pos):
			announce(a,p)
			# Clip the displayed lane at the same obstacle that will stop
			# the charge. A thrown blade needs no body clearance.
			var queued:Dictionary=pending[a.id]
			if queued.shape=="line":
				for n in range(1,ceili(queued.length/.14)+1):
					var at:Vector2=a.pos+queued.axis*n*.14
					var projectile:bool=queued.missile
					var possible:=e.world.clear_at(at,.04) and not site.blocked(at,.04) if projectile else e.allowed(a,at,site)
					if not possible:
						queued.length=minf(queued.length,maxf(.16,(n-1)*.14))
						break
	warning=-1
	countdown=INF
	for z:Dictionary in pending.values():
		if z.time<countdown:
			countdown=z.time
			winding=z.actor
			warning=winding.id
	return result
