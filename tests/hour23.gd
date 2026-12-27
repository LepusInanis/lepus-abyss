extends SceneTree
## One simulated hour at normal speed, optional extension to 90 minutes. Use the same calendar policy as
## Main._physics_process: the line advances in fishing, the world in play,
## neither while reading the inventory, talking or deciding on a catch.
## No grants, setters for position, clock or gains, or synthetic encounters.
const Save:=preload("res://modules/core/save_slot.gd")
const Journey:=Save.Journey
const HZ:=20
const DT:=1./HZ
const MARKS:=[900*HZ,1800*HZ,3600*HZ,5400*HZ]
var duration:=3600*HZ
const RODS:=["rod","rod1","rod2"]
const FISH:=["perch","mullet","trout","moonfish"]
var g:=Journey.new("Латунный компас",6,false)
var origin:=g.island.land.CITY
var basic:=false
var no_take:=false
var repeats:=0
var verified:=0
var ticks:=0
var world:=0
var in_line:=0
var baited:=0
var missed:=0
var lost:=0
var kept:=0
var released:=0
var drinks:=0
var sales:=0
var income:=0
var expense:=0
var tally:={}
var bought:={}
var milestones:={}
var marks:=0
var walking:=0.
var margins:={}

func stop()->bool:
	return ticks>=duration

func mark()->void:
	var r:=g.skills.rpg
	var earned:=0
	var tracks:={}
	for track:String in r.tracks:
		if r.tracks[track]:
			earned+=r.tracks[track]
			tracks[track]=[r.tracks[track],r.level(track)]
	assert(r.experience==earned and r.tracks.angler==g.skills.xp.fish)
	assert(g.market.purse==16+income-expense and verified==g.skills.xp.fish)
	assert(g.vitals.health>0)
	print("check ",ticks/(60*HZ)," min · hero ",[r.experience,r.level()]," · fish ",[g.skills.xp.fish,g.skills.level("fish")]," · tracks ",tracks)
	print("  ticks play ",world," line ",in_line," menus ",ticks-world-in_line," · walked ",roundi(walking)," m · water breaks ",drinks," · health, stamina, food, water, fatigue ",g.vitals.encode())
	print("  casts ",g.line.casts," of which baited ",baited," · refused ",missed," · escaped ",lost," · release ",released," · recaptures ",repeats," · kept ",kept," ",tally," · phase ",g.line.phase)
	print("  sold ",sales," fish · gear and supplies ",bought," · sales +",income," · purchases -",expense," · purse ",g.market.purse," · world ",g.clock," · skills ",r.ranks)
	marks+=1

func earned()->void:
	var r:=g.skills.rpg
	for topic:String in ["angler",""]:
		var id:=topic if topic else "hero"
		if not id in milestones and r.level(topic)>1:milestones[id]=ticks*DT

var started:=0
func tick()->void:
	ticks+=1
	if started:
		var wait:=started+ticks*(1000/HZ)-Time.get_ticks_msec()
		if wait>0:OS.delay_msec(wait)
	if ticks in MARKS:mark()

func menu(seconds:float)->void:
	for i in roundi(seconds*HZ):
		if stop():return
		tick()

func play(moving:bool)->void:
	if world%HZ==0:g.update_temperature(0)
	g.advance_time(DT,moving)
	world+=1
	tick()

func walk(p:Vector2)->void:
	var dst:=p+origin
	for i in 560:
		var step:=dst-g.position
		if stop() or step.length()<.045:return
		var prev:=g.position
		g.walk(step.normalized().rotated(PI/4),minf(DT,step.length()/3.7))
		walking+=prev.distance_to(g.position)
		earned()
		play(prev!=g.position)
		if prev==g.position:break
	assert(false,"blocked at "+str(g.position-origin)+" going to "+str(p))

func local(room:String,x:float,z:float)->Vector2:
	var target:Vector3=g.town.transforms[room]*Vector3(x,0,z)
	return Vector2(target.x,target.z)

func register()->void:
	assert(g.origin.begin(g,"haven"))
	assert(g.market.purse==0 and not g.cargo.cells and not g.skills.rpg.experience and not g.island.prepared)
	for p:Vector2 in [Vector2(-4,4),Vector2(-4,-6),Vector2(0,-10),local("guild",0,3.12),local("guild",0,0),local("guild",-2.54,0)]:
		walk(p)
	assert(g.contracts.talk(g,"notice"))
	menu(12.)
	assert(not g.contracts.act(g,"accept","registry","notice"))
	walk(local("guild",.84,-.25))
	assert(g.contracts.talk(g,"warden"))
	menu(8.)
	assert(not g.contracts.act(g,"deliver","registry","warden"))
	assert(g.market.purse==16)
	earned()
	for p:Vector2 in [local("guild",0,0),local("guild",0,6.45),Vector2(5,-6),Vector2(5,9),Vector2(17,9)]:walk(p)

func deal(id:String,buy:bool,n:int)->void:
	if stop() or n<1:return
	var before:=g.market.purse
	var why:=g.market.trade(g,id,buy,n)
	assert(not why,id+" · "+why)
	assert(g.market.purse!=before)
	earned()
	if buy:
		bought[id]=bought.get(id,0)+n
		expense+=before-g.market.purse
	else:
		income+=g.market.purse-before
		if id in FISH:sales+=n
	menu(3.)

func counter()->void:
	walk(local("fishery",0,5.5))
	walk(local("fishery",0,1.65))
	if stop():return
	assert(g.contracts.talk(g,"pilot"))
	menu(4.)
	var m:=g.market
	for species:String in FISH:
		var cash:=m.funds("pilot")
		deal(species,false,mini(g.inventory.get(species,0),cash/m.price(g,species,false)))
	if stop():return
	var stock:Dictionary=m.stalls.pilot.items
	var current:=g.workshop.grade("rod")
	var wanted:=-1
	# Buy an upgrade only from actual deliveries. Sell a worn or broken rod
	# as salvage before replacing it, never by editing its remaining uses.
	for rank in range(0 if basic else 2,-1,-1):
		var key:String=RODS[rank]
		if rank>current and stock[key] and m.purse>=m.price(g,key,true):
			wanted=rank
			break
	if wanted>=0:
		if "rod" in g.workshop.tools:
			var old:String=RODS[g.workshop.tools.rod.grade]
			assert(g.equip("fists"))
			if m.funds("pilot")>=m.price(g,old,false):
				deal(old,false,1)
			else:
				wanted=-1
		if wanted>=0 and not stop():
			deal(RODS[wanted],true,1)
			if not RODS[wanted] in milestones:milestones[RODS[wanted]]=ticks*DT
	if stop():return
	if not g.inventory.get("bag.creel",0) and stock["bag.creel"] and m.purse>=m.price(g,"bag.creel",true):
		deal("bag.creel",true,1)
		if stop():return
		assert(not g.cargo.dress("bag.creel",g.inventory,g.workshop.tools))
	if not basic:
		var n:=mini(6-g.inventory.get("bait",0),mini(stock.bait,m.purse/m.price(g,"bait",true)))
		if n>0 and not g.room("bait",n):deal("bait",true,n)
	if stop():return
	walk(local("fishery",0,5.5))
	walk(Vector2(17,9))
	if g.workshop.grade("rod")>=0:
		assert(g.equip("rod"))
	else:
		# Supplies sold out. Let a real ship arrive, charging the full wait.
		var turn:int=m.stalls.pilot.turn
		while not stop() and m.stalls.pilot.turn==turn:play(false)

func improve()->void:
	var r:=g.skills.rpg
	earned()
	if basic or stop():return
	if r.available("angler")>0 and r.rank("line")<2:
		assert(r.invest("line"))
		menu(6.)

func check_margin(bait:bool)->void:
	var r:=g.skills.rpg
	var rank:=r.rank("line")
	var base:=.145+.025*g.workshop.grade("rod")+(.025 if bait else 0.)
	var practice:=.08*g.skills.effect("fish")+r.bonus("aim")/100.
	var earned_width:=g.line.margin-base-practice
	assert(is_equal_approx(earned_width,.02*rank))
	if rank not in margins:
		margins[rank]=g.line.margin
		print("  first cast at talent rank ",rank," · second ",ticks*DT," · grade ",g.workshop.grade("rod")+1," · bait ",bait," · margin ",g.line.margin," of which talent ",earned_width)

func cast()->void:
	# Return to play between attempts. 1.5 s to turn and get ready, then
	# 2.5 s in the tackle/aiming UI. Fish for every bite. Never inspect a
	# hidden future roll or reject a cast based on the upcoming species.
	for i in 30:
		if stop():return
		play(false)
	if g.vitals.water<60 and g.drink():drinks+=1
	menu(2.5)
	if stop():return
	var bait:bool=g.inventory.get("bait",0)>0
	var why:=g.cast(bait)
	assert(not why,why)
	check_margin(bait)
	if bait:baited+=1
	var reaction:=0
	var reel:=false
	var angle:=0.
	while not stop() and g.line.fish:
		if g.line.phase=="bite":
			reaction+=1
			if reaction==9:assert(g.line.hook())
		if g.line.phase=="fight" and in_line%3==0:
			reel=g.line.tension<g.line.target
			angle=-signf(g.line.direction)
		var status:=g.reel(DT,reel,angle)
		in_line+=1
		tick()
		if stop():return
		if status<0:
			if reaction:lost+=1
			else:missed+=1
			return
		if status==1:
			menu(2.)
			if stop():return
			var fish:=g.line.fish
			var keep:=not no_take and not g.room(fish,1)
			var again:=g.line.pool() in g.line.released
			if again:repeats+=1
			else:verified+=5+g.Angling.SPECIES[fish][2]
			var note:=g.decide_catch(keep)
			assert(note and g.skills.xp.fish==verified)
			if keep:
				tally[fish]=tally.get(fish,0)+1
				kept+=1
			else:released+=1
			g.cargo.sync(g.inventory,g.workshop.tools)
			improve()
			return

func _initialize()->void:
	if "wall" in OS.get_cmdline_user_args():started=maxi(1,Time.get_ticks_msec())
	if "long" in OS.get_cmdline_user_args():duration=MARKS[-1]
	no_take="release" in OS.get_cmdline_user_args()
	basic=no_take or "plain" in OS.get_cmdline_user_args()
	g.guide.configure(false)
	g.encounter.mode=0
	g.vitals.mode=1
	print("Hour23 · ",("release" if no_take else "plain" if basic else "supply")," · version ",g.island.version," · ",origin)
	register()
	while not stop():
		counter()
		if stop() or g.workshop.grade("rod")<0:continue
		walk(Vector2(17,12.85))
		walk(Vector2(32.75,12.85))
		var haul:=kept
		var first:=g.line.casts
		while not stop() and g.workshop.grade("rod")>=0 and kept-haul<6 and g.line.casts-first<40:
			cast()
		walk(Vector2(17,12.85))
		walk(Vector2(17,9))
	assert(marks==MARKS.find(duration)+1 and g.skills.xp.fish>0 and ticks==duration)
	if not basic:assert(margins.has(1) and g.skills.rpg.rank("line")==mini(2,g.skills.rpg.level("angler")-1))
	if no_take:assert(not kept and not sales and repeats>0)
	else:assert(kept>0 and sales>0)
	var restored:=Save.new().decode_text(Save.serialize(g))
	assert(restored and restored.line.released==g.line.released)
	assert(restored.skills.xp==g.skills.xp and restored.skills.rpg.experience==g.skills.rpg.experience)
	assert(restored.market.purse==g.market.purse and restored.skills.rpg.ranks==g.skills.rpg.ranks)
	print("Hour23 OK · milestones seconds ",milestones)
	quit()
