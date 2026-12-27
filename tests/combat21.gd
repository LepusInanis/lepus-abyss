extends SceneTree
const G:=preload("res://modules/game/journey.gd")
var g:=G.new("Термометр",3)
var errors:=0
func check(ok:bool,key:String)->void:
	if not ok:
		push_error(key)
		errors+=1

func fight(kind:String,count:int,weapon:String,armor:bool)->Array:
	g.encounter=G.Encounter.new()
	g.vitals=G.Vitals.new()
	var c:=g.encounter
	var v:=g.vitals
	c.mode=2
	c.weapon=weapon
	g.inventory[weapon]=1
	v.mode=1
	if armor:v.outfit({"chest":"armor.cuirass_leather","cloak":"armor.cloak","arms":"armor.bracers","feet":"boots","head":"armor.hood","legs":"armor.greaves_iron","shoulders":"armor.pauldrons_leather"},8)
	var e:=g.ecology
	e.animals.clear()
	for n in count:
		var a:=G.Ecology.Creature.new()
		a.id=n
		a.kind=kind
		a.regional=kind in e.Frontier.ROLES
		a.pos=Vector2.RIGHT.rotated(n*.4)
		a.home=a.pos
		a.health=a.max_health()
		e.animals.append(a)
	var hit:=0
	for i in 800:
		if c.recovery<=0:c.strike(e,g.site,Vector2.ZERO,v,Vector2.RIGHT)
		v.exertion=maxf(0,v.exertion-.05)
		v.advance(.05,false)
		c.advance(.05,e,g.site,Vector2.ZERO,v,g.inventory)
		if c.landed:hit+=1
		if v.health<=0 or e.animals.all(func(a):return a.absent>0):
			var row:=[i*.05,hit,roundi(v.health),roundi(v.stamina)]
			print(kind," ×",count," ",weapon," armor=",armor," ",row)
			return row
	push_error("no decision "+kind)
	errors+=1
	return []

func _initialize()->void:
	for kind in ["wolf","boar","bandit"]:
		var fist:=fight(kind,1,"fists",false)
		var sword:=fight(kind,1,"sword",false)
		var kit:=fight(kind,1,"sword",true)
		# A stationary unarmoured exchange now loses to the boar's follow-up.
		check(fist[2]==0 and (sword[2]==0 if kind=="boar" else sword[2]>0) and kit[2]>sword[2],"comparative "+kind)
	check(fight("wolf",2,"sword",false)[2]<fight("wolf",1,"sword",false)[2],"pack")
	var c:=g.encounter
	var a:=g.ecology.animals[0]
	a.absent=0
	a.kind="boar"
	for lane in [0,1]:
		c.announce(a,Vector2.ZERO)
		c.evade=.29
		c.pending[0].time=.01
		g.vitals.health=100
		c.advance(.02,g.ecology,g.site,Vector2(0,lane),g.vitals,g.inventory)
		check((g.vitals.health<100)==(lane==0),"geometry")
		a.pos=Vector2.RIGHT
	check(c.opening>0,"counter window")
	print("Combat21 failures ",errors)
	quit(int(errors>0))
