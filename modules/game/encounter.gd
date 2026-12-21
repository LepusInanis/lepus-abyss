extends RefCounted

const Ecology := preload("res://modules/game/ecology.gd")
const Vitals := preload("res://modules/game/vitals.gd")
const Site := Ecology.Site
const MODES := ["Охота выключена","Ответная защита","Территория"]
const REACH := 2.15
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

func clear_path(e: Ecology, site: Site, p: Vector2, q: Vector2) -> bool:
	for i in range(1,10):
		var at := p.lerp(q,i/10.0)
		if site.blocked(at,0.08) or not e.world.clear_at(at,0.04):
			return false
	return true

func strike(e: Ecology, site: Site, p: Vector2, v: Vitals, grade: int) -> String:
	if mode==0 or recovery>0 or evade>0:
		return "Подождите"
	if v.mode and v.stamina<7:
		return "Переведите дух"
	var distance := REACH
	for a in e.animals:
		if a.absent>0 or a.fish or a.bird:
			continue
		var d := a.pos.distance_to(p)
		if d<=distance and clear_path(e,site,p,a.pos):
			target = a.id
			distance = d
	if target<0:
		return "Подойдите ближе к зверю"
	damage = 2 if grade>=0 else 1
	recovery = 0.62
	delay = 0.26
	if v.mode:
		v.stamina -= 7
	return ""

func dodge(axis: Vector2, facing: Vector2, v: Vitals) -> bool:
	if mode==0 or cooldown>0 or (v.mode and v.stamina<12):
		return false
	target = -1
	evade = 0.3
	cooldown = 1.05
	dash = axis.normalized() if not axis.is_zero_approx() else -facing.rotated(PI/4)
	if v.mode:
		v.stamina -= 12
	return true

func resolve(e: Ecology, site: Site, p: Vector2, bag: Dictionary) -> String:
	var a := e.animals[target]
	target = -1
	if a.absent>0 or p.distance_to(a.pos)>REACH+0.25 or not clear_path(e,site,p,a.pos):
		return "Зверь ушёл от удара"
	a.alarm = 5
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
	if mode==0:
		return ""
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
	if foe.absent>0 or evade>0 or foe.pos.distance_to(p)>1.75 or not clear_path(e,site,p,foe.pos):
		return "Атака миновала"
	v.health -= 12
	if v.health<=0:
		v.health = 25
		grace = 12.0
		return "Вы обессилели. Есть 12 секунд, чтобы отойти."
	return "Удар зверя   −12"
