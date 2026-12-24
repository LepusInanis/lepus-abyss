extends RefCounted

const Ecology := preload("res://modules/game/ecology.gd")
const Vitals := preload("res://modules/game/vitals.gd")
const Site := Ecology.Site
const MODES := ["Охота выключена","Ответная защита","Территория"]
const Arsenal := preload("res://modules/game/arsenal.gd")
const LEVEL := {"sentinel":5,"elder":4,"borer":4,"ooze":2,"revenant":5,"bandit":3,"rabbit":1,"deer":2,"fox":2,"boar":3,"wolf":3}
# One partly used item at the front of each stack. Remaining copies are fresh.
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
	target = -1
	stop_windup()
	evade = 0
	guard = 0
	opening = 0

func stop_windup() -> void:
	if winding:
		winding.winding = false
		winding = null
	warning = -1

func clear_path(e: Ecology, site: Site, p: Vector2, q: Vector2) -> bool:
	var steps := maxi(10,ceili(p.distance_to(q)/0.17))
	for i in range(1,steps):
		var at := p.lerp(q,float(i)/steps)
		if site.blocked(at,0.08) or not e.world.clear_at(at,0.04):
			return false
	return true

func block(v: Vitals) -> bool:
	if not mode or evade>0 or guard_wait>0 or v.stamina<9:
		return false
	target = -1
	v.stamina -= 9
	guard = 0.8 if weapon=="shield" else (0.55 if weapon=="sword" else 0.38)
	guard_wait = 0.98 if weapon=="shield" and perks.has("shield") else 1.28
	if weapon=="sword" and perks.has("riposte"):
		guard += 0.15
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
	bag[weapon] -= 1
	if not bag[weapon]:
		weapon = "fists"

func facing(at: Vector2, axis: Vector2) -> bool:
	return axis.is_zero_approx() or at.is_zero_approx() or axis.dot(at.normalized())>=0.33

func select(e: Ecology, site: Site, p: Vector2, axis: Vector2, radius: float) -> int:
	if Ecology.Frontier.Land.protected(p):
		return -1
	var chosen := -1
	var best := INF
	for a in e.animals:
		var delta := a.pos-p
		if Ecology.Frontier.Land.protected(a.pos) or a.absent>0 or a.fish or a.bird or delta.length()>radius or not facing(delta,axis):
			continue
		var score := delta.length()+0.45*(1-axis.dot(delta.normalized()))
		if score<best and clear_path(e,site,p,a.pos):
			chosen = a.id
			best = score
	return chosen

func strike(e: Ecology, site: Site, p: Vector2, v: Vitals, axis: Vector2=Vector2.ZERO) -> String:
	if not mode:
		return "Охота отключена при создании мира"
	if Ecology.Frontier.Land.protected(p):
		return "Городская стража запрещает охоту"
	if target>=0 or recovery>0 or evade>0 or guard>0:
		return "Дождитесь конца движения"
	var w: Dictionary = Arsenal.WEAPONS[weapon]
	if v.stamina<w.cost:
		return "Нужно сил · %d"%w.cost
	reach = w.reach+(2.0 if weapon=="bow" and perks.has("archery") else 0.0)
	target = select(e,site,p,axis,reach)
	if target<0:
		for a in e.animals:
			if not a.absent and not a.fish and not a.bird and p.distance_to(a.pos)<=reach:
				if facing(a.pos-p,axis):
					return "На пути удара преграда"
				return "Повернитесь к зверю"
		return "Подойдите ближе · дальность %.1f м"%reach
	aim = p.direction_to(e.animals[target].pos)
	charged = opening>0 and counter_target==target
	if charged:
		opening = 0
	damage = w.damage
	if charged and weapon in ["club","dagger","battleaxe"]:
		damage += 1
	if charged and perks.has("opening"):
		damage += 1
	recovery = w.period-(0.25 if weapon=="bow" and perks.has("tracking") else 0.0)
	delay = w.period * (0.44 if weapon=="bow" else 0.29)
	v.stamina -= w.cost
	if weapon=="spear" and perks.has("spearwork"):
		v.stamina += 5
	if weapon in ["battleaxe","maul"] and perks.has("heavy"):
		v.stamina += 6
	return ""

func dodge(axis: Vector2, facing: Vector2, v: Vitals) -> bool:
	var weight: float = Arsenal.WEAPONS[weapon].kg
	if not mode or cooldown>0 or v.stamina<12+weight:
		return false
	target = -1
	guard = 0
	evade = 0.3
	cooldown = 1.05+weight*0.08
	dash = axis.normalized() if not axis.is_zero_approx() else -facing.rotated(PI/4)
	v.stamina -= 12+weight
	if perks.has("breathe"): v.stamina += 4
	return true

func resolve(e: Ecology, site: Site, p: Vector2, bag: Dictionary) -> String:
	var a := e.animals[target]
	target = -1
	if not mode or Ecology.Frontier.Land.protected(p) or Ecology.Frontier.Land.protected(a.pos):
		return "Охота запрещена"
	if a.absent>0 or p.distance_to(a.pos)>reach+0.25 or not facing(a.pos-p,aim) or not clear_path(e,site,p,a.pos):
		return "Зверь ушёл от удара"
	a.alarm = 5
	if a.kind in ["boar","wolf"] and not charged:
		if damage>1 and a.health>1:
			damage = mini(damage,a.health-1)
	landed = true
	last_species = a.kind
	last_spot = a.pos
	wear(bag)
	a.health -= damage
	if a.health>0:
		return "Попадание   ·   %d / %d" % [a.health,a.max_health()]
	a.health = a.max_health()
	killed = true
	a.absent = 145
	if warning == a.id:
		stop_windup()
	a.retired = a.variant=="unique"
	var source := "corpse"
	var drops := {"meat":1}
	if a.kind in Ecology.Frontier.ROLES:
		drops = Ecology.Frontier.ROLES[a.kind].loot.duplicate()
		source = "humanoid" if a.kind=="bandit" else "monster"
	elif a.variant=="albino":
		drops.white_hide = 1
	elif a.variant=="regional":
		drops.horn = 1
	if a.elite or a.retired:
		drops.heart_shard = drops.get("heart_shard",0)+1
	loot.drop(a.pos,drops,source,a.kind)
	if source!="corpse":
		return "Противник повержен · обыскать"
	return "Дичь на земле · подойдите и подберите"

func advance(dt: float, e: Ecology, site: Site, p: Vector2, v: Vitals, bag: Dictionary) -> String:
	landed = false
	killed = false
	broken = ""
	if mode==0 or v.health<=0:
		cancel()
		return ""
	if not v.mode and not v.exertion and recovery<=0 and guard<=0 and evade<=0:
		v.stamina = minf(v.max_stamina,v.stamina+dt*9)
	guard = maxf(0,guard-dt)
	guard_wait = maxf(0,guard_wait-dt)
	opening = maxf(0,opening-dt)
	recovery = maxf(0,recovery-dt)
	cooldown = maxf(0,cooldown-dt)
	evade = maxf(0,evade-dt)
	grace = maxf(0,grace-dt)
	var result := ""
	if target>=0:
		delay -= dt
		if delay<=0:
			result = resolve(e,site,p,bag)
	if Ecology.Frontier.Land.protected(p):
		stop_windup()
		return result
	if grace>0:
		return result
	if warning<0:
		for a in e.animals:
			if a.absent<=0 and e.hostile(a,p,mode) and p.distance_to(a.pos)<a.reach() and clear_path(e,site,p,a.pos):
				warning = a.id
				countdown = a.windup()
				winding = a
				a.winding = true
				break
		return result
	countdown -= dt
	if countdown>0:
		return result
	var foe := e.animals[warning]
	stop_windup()
	var contact := foe.reach()+.2
	grace = 2.0
	if foe.absent<=0 and (evade>0 or (guard>0 and foe.pos.distance_to(p)<=contact and clear_path(e,site,p,foe.pos))):
		opening = 3.0
		counter_target = foe.id
		guard = 0
		if evade<=0 and weapon=="shield":
			wear(bag)
		elif evade<=0:
			v.health = maxf(0,v.health-2)
		return "Защита! Ответьте в течение 3 с"
	if foe.absent>0 or Ecology.Frontier.Land.protected(foe.pos) or foe.pos.distance_to(p)>contact or not clear_path(e,site,p,foe.pos):
		return "Атака миновала"
	opening = 0 # Taking another hit loses the previous counter window.
	v.health = maxf(0,v.health-foe.damage())
	return "Удар противника   −%d"%foe.damage()
