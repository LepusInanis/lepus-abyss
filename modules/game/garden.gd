extends RefCounted

const Island := preload("res://modules/world/island.gd")
const Site := preload("res://modules/game/settlement.gd")
# Growth seconds, evaporation rate, daylight preference.
const CROPS := {
	"radish":[44.0,0.009,1.0],
	"wheat":[83.0,0.006,1.0],
	"berry":[68.0,0.012,0.35]
}
var seeds := {"radish":3,"wheat":3,"berry":3}
var plots: Array[Dictionary] = []
var revision := 0
var forecast_mode := 0
var perks := {}

func index(p: Vector2) -> int:
	for i in plots.size():
		if plots[i].at == p.round():
			return i
	return -1

func conflict(kind: String, p: Vector2, turn: int) -> bool:
	for plot in plots:
		if Site.overlaps(p, Site.half(kind, turn), plot.at, Vector2.ONE * 0.46):
			return true
	return false

func soil(world: Island, site: Site, p: Vector2) -> bool:
	if plots.size() >= 64 or p != p.round() or index(p) >= 0 or not world.clear_at(p, 0.65):
		return false
	for part in site.parts:
		if Site.overlaps(p, Vector2.ONE * 0.46, part.at, Site.half(part.kind,part.turn)):
			return false
	for d: Vector2 in [Vector2.ONE,-Vector2.ONE,Vector2(-1,1),Vector2(1,-1)]:
		var h := world.ground(p + d * 0.45)
		if h < Island.SHORE or absf(h - world.ground(p)) > 0.1:
			return false
	return true

func till(p: Vector2, vigor: int) -> void:
	if vigor==1 and perks.has("soilbed"):vigor=2
	plots.append({"at":p, "crop":"", "water":0.75 if perks.has("mulch") else 0.4, "growth":0.0, "traits":{"vigor":vigor}})
	revision += 1

	if perks.has("winter"):plots.back().water=.90

func plant(i: int, crop: String) -> bool:
	if i < 0 or not CROPS.has(crop) or seeds[crop] < 1 or plots[i].crop != "":
		return false
	seeds[crop] -= 1
	plots[i].crop = crop
	plots[i].growth = 0.15 if perks.has("sprout") else 0.0
	revision += 1
	return true

func water(i: int) -> bool:
	if i < 0 or plots[i].water >= 0.95:
		return false
	plots[i].water = 1.0
	revision += 1
	return true

func stage(plot: Dictionary) -> int:
	return 0 if plot.crop == "" else 1 + int(plot.growth * 3)

func speed(plot: Dictionary, sunlight: float) -> float:
	var crop: Array = CROPS[plot.crop]
	var light := 1.0 - absf(sunlight - crop[2]) * 0.63
	if plot.crop=="berry" and perks.has("canopy"):light=1.
	return light * (1 + 0.12 * plot.traits.vigor) * minf(1.0, plot.water * 4) / crop[0]

func detail(plot: Dictionary, clock: float, skill: float) -> String:
	var rate := speed(plot,smoothstep(-0.1,0.6,sin((clock-0.25)*TAU)))*(1+skill*0.4)
	var eta := "Полейте" if rate<=0 else "≈ %d с"%ceili((1-plot.growth)/rate)
	if plot.growth>=1:
		eta = "Созрело"
	return "%s · %d/4 · влага %d%% · %s · урожай ×%d"%[preload("res://modules/game/catalog.gd").ITEMS[plot.crop],stage(plot),plot.water*100,eta,yield_size(plot)]

func advance(delta: float, clock: float, world: Island) -> void:
	var sunlight := smoothstep(-0.1,0.6,sin((clock-0.25) * TAU))
	for plot in plots:
		if plot.crop == "" or plot.growth >= 1:
			continue
		var crop: Array = CROPS[plot.crop]
		var moist := world.ground(plot.at) < 0.4
		var old := stage(plot)
		var wet: bool = plot.water > 0.2
		var sky := world.forecast(plot.at,clock,forecast_mode)
		if sky==2:plot.water=minf(1,plot.water+delta*.015)
		var local_sun := sunlight*.6 if sky==3 else sunlight
		plot.growth = minf(1,plot.growth+delta*speed(plot,local_sun))
		plot.water = maxf(0, plot.water - delta * crop[1]*(.5 if moist and perks.has("coast") else 1.)*(.5 if sunlight<.1 and perks.has("dew") else 1.) * (0.5 if moist else 1.0) * (0.6 + sunlight * 0.4))
		if stage(plot) != old or wet != (plot.water > 0.2):
			revision += 1

func yield_size(plot: Dictionary) -> int:
	var extra: bool = (plot.crop=="wheat" and perks.has("sickle")) or (plot.crop=="berry" and perks.has("berries"))
	if plot.crop=="radish" and plot.water>.4 and perks.has("roots"):extra=true
	return 2+int(plot.traits.vigor>=3)+int(extra)

func harvest(i: int, bag: Dictionary) -> bool:
	if i < 0 or plots[i].growth < 1:
		return false
	var crop: String = plots[i].crop
	bag[crop] = bag.get(crop,0) + yield_size(plots[i])
	seeds[crop] += 2+int(perks.has("seeds"))
	if crop=="wheat" and plots[i].traits.vigor>=3 and perks.has("grain"):seeds[crop]+=2
	if crop=="berry" and perks.has("perennial"):plots[i].water=maxf(.6,plots[i].water)
	plots[i].crop = ""
	plots[i].growth = 0.0
	revision += 1
	return true

func encode() -> Dictionary:
	var rows := []
	for plot in plots:
		rows.append([plot.at.x,plot.at.y,plot.crop,plot.water,plot.growth,plot.traits])
	return {"seeds":seeds,"plots":rows}

func restore(data: Variant, world: Island, site: Site) -> bool:
	if not data is Dictionary or not data.has_all(["plots","seeds"]) or not data.plots is Array or not data.seeds is Dictionary:
		return false
	for crop: String in CROPS:
		var n: Variant = data.seeds.get(crop)
		if not n is float or n != floorf(n) or n < 0 or n > 1000000:
			return false
		seeds[crop] = int(n)
	for row: Variant in data.plots:
		if not row is Array or row.size() != 6 or not row[2] is String or not row[5] is Dictionary:
			return false
		if row[2] != "" and not CROPS.has(row[2]):
			return false
		for i in [0,1,3,4]:
			if not row[i] is float or not is_finite(row[i]) or absf(row[i]) > 1068:
				return false
		var v: Variant = row[5].get("vigor")
		if not v is float or v != floorf(v) or v < 1 or v > 3:
			return false
		if row[3] < 0 or row[3] > 1 or row[4] < 0 or row[4] > 1 or (row[2] == "" and row[4] != 0):
			return false
		var p := Vector2(row[0],row[1])
		if not soil(world,site,p):
			return false
		till(p, int(v))
		plots.back().traits.vigor=int(v)
		plots.back().crop = row[2]
		plots.back().water = row[3]
		plots.back().growth = row[4]
	return true
