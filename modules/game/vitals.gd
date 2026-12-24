extends RefCounted

const MODES := ["Спокойный","Поход","Экспедиция"]
var mode := 0
var max_health := 100.0
var max_stamina := 100.0
var exertion := 0.0

func exert(cost: float) -> void:
	stamina = maxf(0,stamina-cost)
	exertion = 1.2

var health := 100.0
var stamina := 100.0
var food := 100.0
var water := 100.0
var fatigue := 0.0
var temperature := 18.0

func climate(clock: float, altitude: float, sky: int, fire: bool, sheltered: bool) -> void:
	var day := -cos(clock*TAU)
	var weather := float([0,0,-5,-12,-2][sky])
	temperature = 17 + day*9 - altitude*2.4 + weather
	if sheltered:
		temperature = maxf(temperature,12)
	if fire:
		temperature = maxf(temperature,20)

func advance(delta: float, moving: bool) -> void:
	if mode == 0 or health<=0:
		return
	var scale := 1.0 if mode == 1 else 1.8
	var cold := clampf((8-temperature)/16,0,1)
	var heat := clampf((temperature-21)/5,0,1)
	var effort := 1.25 if moving else 1.0
	food = maxf(0,food-delta*scale*effort*(1+cold*0.45)/15)
	water = maxf(0,water-delta*scale*effort*(1+heat*0.5)/12)
	fatigue = minf(100,fatigue+delta*scale*effort*(1+cold*0.3)/17)
	var drained := food<12 or water<12 or fatigue>91
	if moving:
		stamina = maxf(0,stamina-delta*(0.38+cold*0.55+float(drained)))
	elif not exertion:
		stamina = minf(max_stamina,stamina+delta*(2.0 if drained else 8.0))
	if food==0 or water==0 or fatigue==100:
		health = maxf(0,health-delta*0.45)
	elif not moving and not drained:
		health = minf(max_health,health+delta*0.22)

func pace() -> float:
	if not mode:
		return 1.0
	return clampf(0.7+stamina*0.015,0.7,1.0)

func eat(cooked: bool) -> void:
	food = minf(100,food+(55 if cooked else 22))
	water = minf(100,water+(24 if cooked else 9))
	health = minf(max_health,health+(15 if cooked else 3))

func recover(sleeping: bool) -> void:
	stamina = max_stamina
	fatigue = maxf(0,fatigue-(90 if sleeping else 18))
	health = minf(max_health,health+(40 if sleeping else 6))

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
