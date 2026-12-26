extends RefCounted
## Five sections of a hot blank, in material coordinates. Turning the billet
## changes the worked face *and* left/right. The contour is sampled by the UI.
const DIES := {
	"nameless_sword":[5,3,5,2,1],"armor.aegis":[6,4,5,4,6],
	"iron_battleaxe":[6,4,3,4,4],"iron_maul":[4,4,3,4,4],
	"steel_sword":[5,4,3,2,1], "steel_spear":[1,4,5,3,1],
	"steel_maul":[6,5,3,5,6], "warpick":[1,2,4,4,2], "steel_warpick":[1,1,5,4,2],
	"dirk":[3,4,2,1,1], "steel_dirk":[4,5,2,1,1],
	"sabre":[3,2,4,3,1], "steel_sabre":[3,2,5,4,1],
	"armor.mail":[3,5,6,5,3], "armor.scale":[4,6,5,6,4], "armor.helm":[2,4,6,4,2],
	"armor.gauntlets":[4,4,2,4,4], "armor.sabatons":[2,3,5,4,3],
	"axe":[2,3,2,4,5], "battleaxe":[5,4,2,4,5],
	"pick":[1,2,4,2,1], "maul":[4,5,3,5,4], "hoe":[2,2,3,5,4],
	"spade":[2,2,4,5,3], "spear":[2,4,3,2,1], "sword":[4,3,3,2,1],
	"dagger":[3,4,3,2,1], "armor.greaves_iron":[5,4,3,3,4], "rod":[4,3,2,2,2]
}
var die: Array
var state := {
	"zones":[3,3,3,3,3], "blows":[0,0], "stress":0, "mode":0,
	"air":1, "force":1, "slag":0, "grain":1, "joint":0, "cut":0,
	"fuel":0.0, "elapsed":0.0, "effort":0.0, "prep":0
}
const MAXIMA := {"stress":9,"mode":2,"air":2,"force":2,"slag":7,"grain":1,"joint":1,"cut":1,"prep":1}

func _init(item: String) -> void:
	die = DIES.get(item,[])

func restore(d: Variant) -> bool:
	if not d is Dictionary or d.size()!=state.size():return false
	for key: String in state:
		var v: Variant = d.get(key)
		if key in ["zones","blows"]:
			if not v is Array or v.size()!=state[key].size():return false
			for i in v.size():
				var n: Variant = v[i]
				if not n is float or not is_finite(n) or n!=floorf(n):return false
				if key=="zones" and (n<1 or n>6):return false
				if key=="blows" and (n<0 or n>1e9):return false
				state[key][i] = int(n)
		else:
			if not v is float or not is_finite(v) or v<0 or v>MAXIMA.get(key,1e9):return false
			if key in MAXIMA:
				if v!=floorf(v) or (key=="force" and v<1):return false
				state[key] = int(v)
			else:state[key] = v
	return true

func error() -> int:
	var deviation := 0
	for i in die.size():
		deviation+=absi(die[i]-state.zones[i])
	return deviation

func blow(at: int, turned: bool, heat: float, skill: float) -> void:
	var i := 4-at if turned else at
	var width: int = state.zones[i]
	var power: int = state.force if heat+skill*0.12>=0.9 else 1
	if state.mode==2:
		# Planishing relieves strain but moves the metal slowly.
		state.stress = maxi(0,state.stress-1)
		width += signi(die[i]-width)
	else:
		width += power if state.mode==0 else -power
		if absi(width-die[i])>absi(state.zones[i]-die[i]) or heat>1.13+skill*.1:
			state.stress = mini(9,state.stress+1)
	state.zones[i] = clampi(width,1,6)
	state.blows[int(turned)]+=1

func penalty(skill: float) -> float:
	return minf(0.32,(error()*.03+state.stress*.045)*(1.0-.45*skill))

func trim(ash: bool) -> int:
	# Grams removed from the base blank. Never increases reserved mass.
	return (0 if ash else 55)+(65 if state.joint else 0)

static func valid_finish(t: Dictionary) -> bool:
	if not t.has("form"):return true
	var f: Variant = t.form
	if not f is Dictionary or f.size()!=2:return false
	for k: String in ["trim","quality"]:
		var v: Variant = f.get(k)
		if not (v is float or v is int) or not is_finite(v) or v!=floorf(v) or v<0 or v>(120 if k=="trim" else 100):return false
	return true
