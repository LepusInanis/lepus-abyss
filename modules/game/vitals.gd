extends RefCounted

const MODES := ["Спокойный","Поход","Экспедиция"]
var mode := 0
var max_health := 100.0
var max_stamina := 100.0
var exertion := 0.0

func exert(cost: float) -> void:
	stamina = maxf(0,stamina-cost)
	exertion = 1.2
	if mode:
		fatigue = minf(100,fatigue+.017*cost)
		water = maxf(0,water-.012*cost*(1+heat))

var health := 100.0
var stamina := 100.0
var food := 100.0
var water := 100.0
var fatigue := 0.0
var temperature := 18.0

# Exposure is a dose, not instantaneous damage from a weather roll.
var wet := 0.0
var chill := 0.0
var heat := 0.0
var insulation := 0.0
var load_factor := 0.0
var plating := Vector3.ZERO # edge / point / impact
var soaking := false
var protected := false
var warm := false
var treatment := 0.0
var cause := ""
const CAUSES := ["","Голод","Обезвоживание","Истощение","Переохлаждение","Перегрев","Несколько причин","Атака противника"]
const NUTRITION := {"broth":[62,37,8],"berry":[10,16,1],"radish":[22,9,3],"stew":[68,14,12],"supper":[55,24,15]}
const CLOTH := {
	"armor.angler":[0.045,1,1,0],
	"armor.scout":[0.115,4,3,2],
	"armor.apron":[0.11,4,2,8],
	"armor.gloves":[0.092,4,2,1],
	"armor.laces":[0.06,2,2,0],
	"armor.strap":[0.015,2,1,1],
	"armor.sash":[0.045,3,3,0],
	"armor.mantle":[0.48,3,2,2],
	"armor.aegis":[0.16,14,13,21],
	"armor.gambeson":[0.34,8,4,10],
	"armor.mail":[0.1,22,11,6],
	"armor.scale":[0.14,19,17,12],
	"armor.cap":[0.15,1,1,1],
	"armor.helm":[0.07,9,6,5],
	"armor.gauntlets":[0.07,7,6,4],
	"armor.sandals":[0.03,1,0,1],
	"armor.sabatons":[0.08,6,5,4],
	"shirt":[.10,0,0,0],"armor.hood":[.11,3,1,1],"armor.cloak":[.25,2,0,1],
	"armor.pauldrons_leather":[.09,6,4,3],"armor.cuirass_leather":[.18,15,9,7],
	"armor.bracers":[.04,4,2,2],"armor.greaves_iron":[.05,12,10,6],"boots":[.10,3,2,2]
}
var road:Dictionary={}
var light_step:=false
var travelling_meal:=false
var equipment: RefCounted

var oiled_hat:=false
var trail_wraps:=false

func outfit(worn: Dictionary, mass: float) -> void:
	insulation = 0
	oiled_hat=worn.get("head")=="armor.angler"
	trail_wraps=worn.get("legs")=="armor.scout"
	plating = Vector3.ZERO
	for id: String in worn.values():
		if id in CLOTH:
			var c: Array = CLOTH[id]
			insulation += c[0]
			var factor: float = equipment.protection(id,equipment.record(id,0,equipment.pieces,{},{})) if equipment else 1.
			plating += Vector3(c[1],c[2],c[3])*factor
	light_step=road.has("dry_trail") and worn.has("feet")
	load_factor = clampf(mass/40.0,0,1)+plating.x/64.0

	if road.has("pack_lace") and worn.has("back"):load_factor*=.85

func climate(clock: float, altitude: float, sky: int, fire: bool, sheltered: bool) -> void:
	var day := -cos(clock*TAU)
	temperature = 19+day*13-altitude*2.4+float([0,0,-5,-12,-2][sky])
	protected = sheltered
	warm = fire
	soaking = sky in [2,3] and not sheltered
	if protected:temperature = clampf(temperature,14,25)
	if warm:temperature = maxf(temperature,20)

func efficiency() -> float:
	return efficiency_excluding(&"")

# Compare the current state with that same state minus one need.
# Use the same clamp and order of operations as the actual work cost.
func efficiency_excluding(skip: StringName) -> float:
	if not mode:return 1.0
	var factor := 1.0
	if skip!=&"need_food":factor-=.19*clampf((38-food)/38,0,1)
	if skip!=&"need_water":factor-=.14*clampf((32-water)/32,0,1)
	if skip!=&"need_fatigue":factor-=.22*clampf((fatigue-60)/40,0,1)
	if skip!=&"need_temperature":factor-=.20*maxf(chill,heat)
	return maxf(.50,factor)

func ratio_label(value: float) -> String:
	return ("%.1f"%(100.0*value)).trim_suffix(".0").replace(".",",")+" %"

func work_comparison(key: StringName) -> String:
	var actual := efficiency()
	var relieved := efficiency_excluding(key)
	var current := ratio_label(actual)
	var separate := 0
	if mode:
		separate = int(food<38)+int(water<32)+int(fatigue>60)+int(maxf(chill,heat)>0)
	var result := "Эффективность работы "+ratio_label(relieved)+" → "+current
	if separate>1:
		result = "Сейчас "+current+" · без этого штрафа "+ratio_label(relieved)
	if actual==relieved:
		result = "Работа · "+current+" (достигнут предел)"
	elif current==ratio_label(relieved):
		result = "Работа · "+current+" (меньше 0,1 %)"
	if key in [&"need_water",&"need_food"] and minf(food,water)<25:
		result+="\nПосле снятия · темп "+ratio_label(regen())+" → "+ratio_label(regen_excluding(key))
	if key==&"need_water" and water<24:
		result+="\nПредел энергии "+("%.1f"%energy_ceiling()).trim_suffix(".0").replace(".",",")+" → "+str(roundi(max_stamina))
	return result

func regen_excluding(skip:StringName)->float:
	var fed := 100.0 if skip==&"need_food" else food
	var hydrated := 100.0 if skip==&"need_water" else water
	return efficiency_excluding(skip)*(1 if not mode else (.35+.65*minf(1,minf(fed,hydrated)/25)))

func regen() -> float:
	return regen_excluding(&"")

func energy_ceiling()->float:
	return max_stamina*(.66+.34*minf(1,water/24)) if mode else max_stamina

func warning() -> String:
	if not mode:return ""
	var labels := PackedStringArray()
	if food<25:labels.append(CAUSES[1])
	if water<25:labels.append("Жажда")
	if fatigue>78:labels.append("Сон")
	if chill>.22:labels.append("Холод")
	if heat>.22:labels.append("Жара")
	if wet>.55 and chill<=.22:labels.append("Промокание")
	return " · ".join(labels)

func hurt(amount: float, source: String) -> void:
	if health<=0:return
	if equipment and amount>0 and source==CAUSES[7]:equipment.wear_armor()
	health = maxf(0,health-amount)
	if health<=0:cause = source

func advance(delta: float, moving: bool) -> void:
	treatment = maxf(0,treatment-delta)
	if mode == 0 or health<=0:return
	var rate := 1.0 if mode == 1 else 1.8
	var work := float(exertion>0)
	var effort := 1.0+.32*float(moving)+.46*work
	var damp := .011*(.75 if oiled_hat else 1.)*(1-.7*insulation) if soaking else -.007
	if damp>0 and road.has("damp_cloak") and equipment and equipment.worn.has("cloak"):damp*=.5
	wet = clampf(wet+delta*(-.055 if warm else (-.023 if protected else damp)),0,1)
	var felt := temperature+insulation*12-wet*9+work*4
	var cold := clampf((8-felt)/18,0,1)
	var hot := clampf((felt-28)/14,0,1)
	chill = clampf(chill+delta*((cold-.32)/65 if cold>.32 else (-.06 if warm else -.009)),0,1)
	heat = clampf(heat+delta*((hot-.55)/34 if hot>.55 else -.012),0,1)
	food = maxf(0,food-delta*rate*effort*(1+cold*.55)/15*(.85 if moving and travelling_meal else 1.))
	water = maxf(0,water-delta*rate*effort*(1+hot*.9)/12)
	fatigue = minf(100,fatigue+delta*rate*(effort-(.08 if moving and trail_wraps else 0.))*(1+cold*.32+hot*.24)/17)
	var ceiling := energy_ceiling()
	if moving:stamina = maxf(0,stamina-delta*(.38+cold*(.275 if road.has("cold_stride") else .55)+1.5*(1-efficiency()))*(.85 if light_step and wet<.01 else 1.))
	elif not exertion:stamina = minf(ceiling,stamina+delta*8*regen())
	stamina = minf(stamina,ceiling)
	var drain := 0.0
	var origin := 0
	for i in 5:
		if [food,water,100-fatigue,1-chill,1-heat][i]<=0:
			drain += [.38,.67,.32,.51,.56][i]
			origin = 6 if origin else i+1
	if drain>0:
		hurt(delta*minf(1.35,drain),CAUSES[origin])
	elif not moving and not exertion and efficiency()>.91:
		health = minf(max_health,health+delta*.22)

func pace() -> float:
	return (1-.09*load_factor)*(1.0 if not mode else clampf(.7+stamina*.015,.7,1)*(.6+.4*efficiency()))

func eat(cooked: bool, id: String="") -> void:
	var stats: Array = NUTRITION.get(id,NUTRITION.supper if cooked else NUTRITION.radish)
	food = minf(100,food+stats[0])
	water = minf(100,water+stats[1])
	health = minf(max_health,health+stats[2])

func recover(sleeping: bool) -> void:
	stamina = max_stamina
	fatigue = maxf(0,fatigue-(90 if sleeping else 18))
	if sleeping or (food>0 and water>0 and maxf(chill,heat)<.9):
		health = minf(max_health,health+(40 if sleeping else 6))

func exposure() -> Array:
	return [wet,chill,heat,treatment,CAUSES.find(cause)]

func resume_exposure(row: Variant) -> bool:
	if not row is Array or row.size()!=5:return false
	for i in 5:
		if not row[i] is float or not is_finite(row[i]) or row[i]<0 or row[i]>[1,1,1,15,7][i]:return false
	if floorf(row[4])!=row[4] or (row[4] and health>0):return false
	wet=row[0]
	chill=row[1]
	heat=row[2]
	treatment=row[3]
	cause=CAUSES[int(row[4])]
	return true

func encode() -> Array:
	# Hundredths suffice for the UI, and survive JSON exchange exactly.
	return [mode,maxi(1,roundi(health*100)) if health>0 else 0,roundi(stamina*100),roundi(food*100),roundi(water*100),roundi(fatigue*100)]

func restore(row: Variant) -> bool:
	if not row is Array or row.size()!=6:
		return false
	for i in row.size():
		var v: Variant = row[i]
		if not v is float or not is_finite(v) or v!=floorf(v) or v<0 or v>[2,13500,14500,10000,10000,10000][i]:
			return false
	mode = int(row[0])
	health = row[1]/100.0
	stamina = row[2]/100.0
	food = row[3]/100.0
	water = row[4]/100.0
	fatigue = row[5]/100.0
	return true
