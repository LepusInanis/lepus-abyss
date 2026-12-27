extends RefCounted

const Island := preload("res://modules/world/island.gd")
const HABITATS := {"perch":"тихий залив или озеро","trout":"глубина, чаще в дождь","mullet":"открытый берег","moonfish":"ночью у любого берега"}
const SPECIES := {
	"perch":["Окунь","обычный",2],
	"mullet":["Кефаль","обычная",3],
	"trout":["Форель","необычная",6],
	"moonfish":["Лунник","редкий",15]
}
const HABITS := {"perch":"плывёт ровно","trout":"резко рвётся","mullet":"ищет укрытие","moonfish":"резко меняет курс"}
const LENGTH := {"perch":24,"mullet":32,"trout":34,"moonfish":38}
var perks := {}
const RIGS := ["plain","bait","berry","spinner"]
const LAYERS := ["По месту","У поверхности","В толще","У дна"]
# The cast is made at a physical spot. Select the water column separately.
# A shallow shelf cannot sustain a deep predator, even on bottom tackle.
var layer := 0
var rig := "plain"
var threshold := 0.0
var attraction := 0.0
var trailing := false
var travel := 0.0
var streak := 0.0
var pause := 0.0
var pulses := 0
var cadence := 0.0
var wear := 0.0
var clean := false
var reserve_line := false
var surge_phase := 0.0
var coached := false
var spot := Vector2.ZERO
var origin := Vector2.ZERO
var fish := ""
var tension := 0.28
var target := 0.42
var margin := 0.16
var progress := 0.12
var elapsed := 0.0
var held := false
var pulls := 0
var casts := 0
var gulf := false
var lake := false
var phase := ""
var delay := 0.0
var fight := 0.0
var slack := 0.0
var escape := 0.0
var steer := 0.0
var direction := 0.0
var burst := false
var why := ""
var skill := 0.0
var deep := false
var released := {}
var length_cm := 0
var record := {}

func set_spot(world: Island, q: Vector2) -> void:
	spot = q
	lake = spot.x < -55
	gulf = not lake and q.distance_to(Vector2(12,-5)) < 9
	deep = world.ground(q)<-0.52

func near_water(world: Island, p: Vector2) -> bool:
	if fish:
		return true
	for step in range(2, 9):
		for i in 16:
			var q := p + Vector2.RIGHT.rotated(TAU * i / 16) * step * 0.5
			if world.ground(q) < -0.08:
				set_spot(world,q)
				return true
	return false

func place_name() -> String:
	return "Западное озеро" if lake else ("Залив" if gulf else "Морской берег")

func reach(grade: int) -> float:
	return 4.4+0.7*grade+skill*1.8+.8*int(perks.has("castline"))

# The local pool remembers the released representative of a species until
# removed. Its biography survives a restart. No GPS coordinates are exposed.
func pool() -> String:
	return "%s/%d/%d"%[fish,floori(spot.x/12),floori(spot.y/12)]

func cast(world: Island, p: Vector2, clock: float, grade: int, bait: bool, climate: int=0, tackle: String="plain") -> bool:
	if tackle not in RIGS or grade < 0 or fish or p.distance_to(spot)>reach(grade) or world.ground(spot)>=-0.08:
		return false
	origin = p
	casts += 1
	var roll := world.sample(int(spot.x * 10),int(spot.y * 10),casts + 43)
	var night := clock < 0.25 or clock > 0.75
	rig = "bait" if bait else tackle
	var trout_window := [0.0,-.07,.05,.16 if deep else -.04]
	var rare:=night_chance(grade,rig=="bait")
	if deep and climate==2 and perks.has("an_drizzle"):trout_window[layer]+=.09
	if night and roll < rare:
		fish = "moonfish"
	elif roll < (0.35 if gulf or lake else 0.14)+(0.13 if deep else 0.0)+(0.1 if climate==2 else 0.0)+(0.25 if rig=="spinner" else 0.0)+trout_window[layer]:
		fish = "trout"
	else:
		fish = "perch" if gulf or lake else "mullet"
	margin = 0.145 + grade * 0.025 + (0.025 if bait else 0.0)
	if not deep and rig=="berry" and perks.has("an_fruit"):margin+=.03
	reserve_line=fish=="moonfish" and perks.has("an_soft")
	elapsed = 0
	tension = 0.28
	target = 0.42
	progress = 0.12
	pulls = 0
	held = false
	phase = "wait"
	why = ""
	# Spot and cast serial seed one threshold. FPS or repeated tapping cannot
	# reroll it. A short retrieve then a pause draws predators, not mullet.
	threshold = world.sample(floori(spot.x*10),floori(spot.y*10),casts+731)
	delay = (7.0 if rig=="plain" else 3.5)+world.sample(casts,27,4)*2.2
	travel = 0.0
	streak = 0.0
	pause = 0.0
	pulses = 0
	wear = 0
	clean = false
	cadence = 0
	surge_phase = TAU*world.sample(casts,142,839)
	trailing = false
	var base: Dictionary = {
		"plain":[0.22,0.18,0.09,0.05], "bait":[0.84,0.66,0.71,0.73],
		"berry":[0.32,0.89,0.08,0.11],"spinner":[0.08,0.03,0.07,0.08]}
	attraction = base[rig][SPECIES.keys().find(fish)]
	attraction += 0.025*grade+0.09*skill+0.04*float(pool() in released)
	if fish=="trout" and climate==2: attraction += 0.05
	if rig=="plain":attraction*=.6
	if rig=="spinner":delay+=1.3
	if layer!=0:
		var preferred: int = {"moonfish":1,"mullet":1,"perch":2,"trout":3 if deep else 2}[fish]
		var aligned := preferred==layer
		attraction = clampf(attraction+(.12 if aligned else -.09),.025,.94)
		delay += .6*(layer-1)
		if layer==3 and rig=="spinner":delay+=.8
	if layer==3 and perks.has("an_sink"):delay-=.5
	if rig=="plain":
		if not deep and perks.has("an_tip"):delay-=1
		if lake and perks.has("an_lake"):delay-=1.4
		if layer==2 and perks.has("an_plain"):attraction=minf(.28,attraction+.09)
		else:attraction=minf(.19,attraction)
	if gulf and fish=="perch" and perks.has("an_cove"):attraction+=.10
	fight = 0
	escape = 0
	slack = 0
	steer = 0
	direction = 0
	burst = false
	length_cm = released.get(pool(),LENGTH[fish]+roundi((world.sample(casts,24,55)-0.5)*8))
	return true

func hook() -> bool:
	if phase!="bite":
		return false
	phase = "fight"
	if pulses>=2 and perks.has("an_trail"):progress+=.10
	if elapsed-delay<=.45 and perks.has("an_sweep"):tension=target
	return true

func float_point() -> Vector2:
	if phase=="wait":
		var p := origin.lerp(spot,smoothstep(0,0.56,elapsed))
		if rig=="spinner":
			p = p.lerp(origin,travel*0.24)
			p += origin.direction_to(spot).orthogonal()*sin(elapsed*7)*0.1*float(held)
		return p
	var end := spot.lerp(origin,travel*0.24)
	if phase=="fight":
		var side := origin.direction_to(spot).orthogonal()
		return end.lerp(origin,progress*0.24)+side*(direction*0.26+steer*0.12)
	return end

func close() -> void:
	phase = ""
	fish = ""
	held = false

func result(keep: bool) -> bool:
	var id := pool()
	var first := id not in released
	if keep:
		released.erase(id)
	elif not first or released.size()<4096:
		released[id] = length_cm
	else:
		first = false
	record[fish] = maxi(length_cm,record.get(fish,0))
	close()
	return first

func interest() -> float:
	if rig!="spinner":
		return attraction
	if fish=="mullet":
		return attraction+travel*(.18 if layer==1 and perks.has("an_flat") else .09)
	var chase := minf(1.0,travel*1.3)
	# A weighted spoon at depth needs a long pause to sink into reach.
	if layer==3 and deep and not pulses:chase*=.38
	if not pulses:return attraction+0.17*chase
	return attraction+0.22*chase+0.30*cadence+(0.12 if perks.has("twitch") else 0.0)

func clean_limit() -> float:
	return .65 if pulses>=2 and perks.has("an_scales") else .46

func retrieve_hint() -> String:
	if layer==3 and deep:return "Глубина · тяните секунду и отпускайте на 0,7 с"
	if layer==1:return "Верх · короткие рывки и паузы по полсекунды"
	return "Толща · чередуйте подмотку и паузы по 0,7 с"

func approach(dt: float, reel: bool) -> void:
	if rig=="spinner" and elapsed>=0.56:
		if reel:
			if not held: pause = 0.0
			streak += dt
			travel = minf(1.0,travel+dt/3.0)
		else:
			pause += dt
			var pause_min:=.25 if layer==1 and perks.has("an_flash") else .32
			if layer==3 and deep:pause_min=.42 if perks.has("floorline") else .62
			if pause>=pause_min:
				# Spamming and holding forever do not count as short pulls.
				if streak>=(.22 if perks.has("spoon") else .36) and streak<=(2.0 if layer==3 and perks.has("an_jig") else 1.65):
					pulses+=1
					var span := 1.12 if fish=="trout" and deep else (.48 if fish=="moonfish" else .73)
					cadence=minf(2,cadence+clampf(1.37-absf(streak-span)*1.5,.20,1.0))
				streak = 0
		held = reel
	trailing = elapsed>delay*(.33 if perks.has("beacon") and rig=="spinner" else .55) and (coached or threshold<interest()+0.16)

# 1 = landed and waiting for an explicit decision, -1 = escaped, 0 = active.
func step(delta: float, reel: bool, angle: float=0) -> int:
	if not fish or phase=="landed":
		return 0
	elapsed += delta
	if phase=="wait":
		approach(delta,reel)
		if elapsed>=delay:
			if (not coached or rig=="plain") and threshold>=minf(0.96,interest()):
				why = "Рыба отвернулась · попробуйте другую оснастку или место"
				if rig=="spinner" and not pulses:
					why = "Нет погони · подтягивайте блесну коротко и делайте паузы"
				return -1
			held = false
			phase = "bite"
		return 0
	if phase=="bite":
		if elapsed>delay+2.25+skill+float(perks.has("strike_time")):
			why = "Поклёвка пропущена · подсеките при всплеске"
			return -1
		return 0
	if reel and not held:
		pulls += 1
	held = reel
	fight += delta
	steer = clampf(angle,-1,1)
	var surge := maxf(0,sin(fight*3.0+surge_phase))
	burst = false
	target = 0.49+0.125*sin(fight*1.65)
	direction = sin(fight*1.12)
	var force := 0.0
	match fish:
		"trout","moonfish":
			burst = surge>0.72
			force = (.21 if fish=="trout" and perks.has("surge") else .32)*surge
			target -= 0.11*surge
			direction = sin(fight*2.7)
			if fish=="moonfish":
				direction=sin(fight*4.4+surge_phase)
				target+=.09*direction
				if burst and reel:force+=.1
		"mullet":
			direction = 1.0 if fmod(fight,5.0)<2.5 else -1.0
			var tendency := 0.25+steer*direction*0.65-(0.43 if reel else 0.0)
			if tendency<0 and perks.has("gill"):tendency*=1.6
			if tendency>0 and perks.has("current"): tendency *= 0.5
			escape = maxf(0,escape+delta*tendency)
	var counter := -steer*direction
	var winding:=.635 if held else -.49
	if fish=="moonfish" and counter>.5 and perks.has("an_eclipse"):force*=.5
	if fish=="trout" and burst and not held and perks.has("an_drift"):winding-=.11
	if tension<.2 and held and perks.has("an_loop"):winding*=1.25
	tension = clampf(tension + delta * (winding+force+counter*0.14),0,1)
	var inside := absf(tension-target)<=margin
	# A rough landing still yields the fish, but not the useful intact scales.
	if not inside:wear+=delta*(2 if tension>.84 else 1)*(.5 if counter>.5 and perks.has("an_web") else 1.)
	slack = slack+delta if tension<0.035 else 0.0
	var pace:=.24+.07*counter
	if counter>.5 and burst and deep and perks.has("an_reverse"):pace+=.09
	if counter>.5 and progress>=.88 and perks.has("an_net"):pace*=2
	progress = clampf(progress + delta * (pace if inside else (-.026 if perks.has("silk") else -.052)),0,1)
	if tension>=1 and reserve_line and counter>.5:
		reserve_line=false
		progress=maxf(0,progress-.25)
		tension=.68
	if tension>=1:
		why = "Обрыв · натяжение предельное, отпустите подмотку при рывке"
	elif slack>(2.5 if perks.has("slack") else 1.65):
		why = "Сход · слишком долго провисала леска"
	elif escape>=(1.3 if not deep and perks.has("an_reeds") else 1.0):
		why = "Рыба ушла в укрытие · отклоняйте удилище против рывка"
	elif fight>=(23 if fish=="moonfish" and perks.has("longfight") else 18):
		why = "Рыба устала бороться и освободилась · удерживайте натяжение"
	elif progress>=1 and pulls>=2:
		clean=wear<=clean_limit() and length_cm>=LENGTH[fish]
		phase = "landed"
		held = false
		return 1
	return -1 if why else 0

func encode() -> Dictionary:
	var landed := [fish,length_cm,spot.x,spot.y] if phase=="landed" else []
	var result := {"layer":layer,"released":released,"record":record,"landed":landed}
	if clean and phase=="landed":result.clean=true
	return result

func valid_size(id: String, n: Variant) -> bool:
	return id in SPECIES and n is float and is_finite(n) and n==floorf(n) and absi(int(n)-LENGTH[id])<=4

func restore(d: Variant, world: Island, p: Vector2) -> bool:
	if not d is Dictionary or not d.get("released") is Dictionary or not d.get("record") is Dictionary or not d.get("landed") is Array or d.released.size()>4096:
		return false
	var value: Variant=d.get("layer",0.0)
	if not value is float or not is_finite(value) or value<0 or value>=LAYERS.size() or value!=floorf(value):return false
	layer=int(value)
	for key: String in d.released:
		var parts := key.split("/")
		if parts.size()!=3 or not parts[1].is_valid_int() or not parts[2].is_valid_int() or not valid_size(parts[0],d.released[key]):
			return false
		released[key] = int(d.released[key])
	for id: String in d.record:
		if not valid_size(id,d.record[id]):
			return false
		record[id] = int(d.record[id])
	if not d.get("clean",false) is bool:return false
	clean=d.get("clean",false)
	var l: Array = d.landed
	if clean and not l:return false
	if l.is_empty():
		return true
	if l.size()!=4 or not l[0] is String or not valid_size(l[0],l[1]) or not l[2] is float or not l[3] is float:
		return false
	var at := Vector2(l[2],l[3])
	if not at.is_finite() or p.distance_to(at)>7.61 or world.ground(at)>-0.07:
		return false
	if clean and int(l[1])<LENGTH[l[0]]:return false
	origin = p
	set_spot(world,at)
	fish = l[0]
	length_cm = int(l[1])
	phase = "landed"
	return true

func night_chance(grade:int,bait:bool)->float:
	var rare := 0.02 + 0.02 * grade + (0.12+0.10*float(perks.has("night_line")) if bait else 0.0)
	if layer==1:
		rare+=.04
		if rig=="berry" and perks.has("an_silver"):rare+=.06
	return rare*.7 if layer==3 else rare
