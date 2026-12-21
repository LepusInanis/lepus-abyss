extends RefCounted

const Ecology := preload("res://modules/game/ecology.gd")
const Vitals := preload("res://modules/game/vitals.gd")
const Site := Ecology.Site
const MODES := ["Охота выключена","Ответная защита","Территория"]
const Arsenal := preload("res://modules/game/arsenal.gd")
var weapon := "fists"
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
var damage := 0
var recovery := 0.0
var evade := 0.0
var cooldown := 0.0
var dash := Vector2.ZERO
var warning := -1
var countdown := 0.0
var grace := 0.0

func cancel() -> void:
	target = -1
	warning = -1
	evade = 0
	guard = 0
	opening = 0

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
	guard_wait = 1.28
	return true

func strike(e: Ecology, site: Site, p: Vector2, v: Vitals) -> String:
	if not mode or target>=0 or recovery>0 or evade>0 or guard>0:
		return "Подождите"
	var w: Dictionary = Arsenal.WEAPONS[weapon]
	if v.stamina<w.cost:
		return "Переведите дух"
	reach = w.reach
	var distance := reach
	for a in e.animals:
		if a.absent>0 or a.fish or a.bird:
			continue
		var d := a.pos.distance_to(p)
		if d<=distance and clear_path(e,site,p,a.pos):
			target = a.id
			distance = d
	if target<0:
		return "Подойдите ближе к зверю"
	charged = opening>0 and counter_target==target
	if charged:
		opening = 0
	damage = w.damage
	if charged and weapon in ["club","dagger","battleaxe"]:
		damage += 1
	recovery = w.period
	delay = w.period * (0.44 if weapon=="bow" else 0.29)
	v.stamina -= w.cost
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
	return true

func resolve(e: Ecology, site: Site, p: Vector2, bag: Dictionary) -> String:
	var a := e.animals[target]
	target = -1
	if a.absent>0 or p.distance_to(a.pos)>reach+0.25 or not clear_path(e,site,p,a.pos):
		return "Зверь ушёл от удара"
	a.alarm = 5
	if a.kind in ["boar","wolf"] and not charged:
		if a.health==1 or weapon=="fists":
			return "Парируйте или уклонитесь, затем бейте"
		damage = mini(damage,a.health-1)
	landed = true
	a.health -= damage
	if a.health>0:
		return "Попадание   ·   %d / 3" % a.health
	a.health = 3
	a.absent = 145
	if warning == a.id:
		warning = -1
	bag.meat = bag.get("meat",0)+1
	return "Дичь   +1"

func advance(dt: float, e: Ecology, site: Site, p: Vector2, v: Vitals, bag: Dictionary) -> String:
	landed = false
	if mode==0:
		return ""
	if not v.mode and recovery<=0 and guard<=0 and evade<=0:
		v.stamina = minf(100,v.stamina+dt*9)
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
	if grace>0:
		return result
	if warning<0:
		for a in e.animals:
			if a.absent<=0 and e.hostile(a,p,mode) and p.distance_to(a.pos)<1.55 and clear_path(e,site,p,a.pos):
				warning = a.id
				countdown = 0.8
				break
		return result
	countdown -= dt
	if countdown>0:
		return result
	var foe := e.animals[warning]
	warning = -1
	grace = 2.0
	if foe.absent<=0 and (evade>0 or (guard>0 and foe.pos.distance_to(p)<=1.75 and clear_path(e,site,p,foe.pos))):
		opening = 3.0
		counter_target = foe.id
		guard = 0
		if evade<=0 and weapon!="shield":
			v.health = maxf(1,v.health-2)
		return "Защита! Ответьте в течение 3 с"
	if foe.absent>0 or foe.pos.distance_to(p)>1.75 or not clear_path(e,site,p,foe.pos):
		return "Атака миновала"
	opening = 0 # Taking another hit loses the previous counter window.
	v.health -= 12
	if v.health<=0:
		v.health = 25
		grace = 12.0
		return "Вы обессилели. Есть 12 секунд, чтобы отойти."
	return "Удар зверя   −12"
