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

func soil(world: Island, site: Site, p: Vector2, existing:=false) -> bool:
	if plots.size() >= 64 or p != p.round() or index(p) >= 0 or not world.clear_at(p, 0.65):
		return false
	for part in site.parts:
		if Site.overlaps(p, Vector2.ONE * 0.46, part.at, Site.half(part.kind,part.turn)):
			return false
	for d: Vector2 in [Vector2.ONE,-Vector2.ONE,Vector2(-1,1),Vector2(1,-1)]:
		var h := world.ground(p + d * 0.45)
		if h < Island.SHORE or absf(h - world.ground(p)) > (.22 if existing or "field_terrace" in perks else .1):
			return false
	return true

func till(p: Vector2, vigor: int) -> void:
	if vigor==1 and perks.has("soilbed"):vigor=2
	plots.append({"at":p, "crop":"", "water":0.75 if perks.has("mulch") else 0.4, "growth":0.0, "traits":{"vigor":vigor}})
	revision += 1

	if perks.has("winter"):plots.back().water=.90

# Capture neighbour benefits at sowing. They are part of the planting,
# not a per-frame search or a bonus that changes while collecting a row.
const CONDITIONS:=["hedge","pollinated","bundle","irrigated"]
func seed_source(crop:String)->String:
	if not crop in CROPS:return ""
	if seeds[crop]>0:return crop
	if not "field_seedbank" in perks:return ""
	var best:=""
	for key:String in CROPS:
		if seeds[key]>=4 and (not best or seeds[key]>seeds[best]):best=key
	return best

func plant(i: int, crop: String) -> bool:
	var source:=seed_source(crop)
	if not source or i<0 or i>=plots.size() or plots[i].crop:return false
	seeds[source]-=1 if source==crop else 4
	var plot:=plots[i]
	plot.crop=crop
	var prev:String=plot.traits.get("last","")
	var initial:=.15 if perks.has("sprout") else 0.
	if plot.water>=.7 and "field_mulchbed" in perks:initial+=.08
	if prev and prev!=crop and crop=="wheat" and "field_switch" in perks:initial+=.12
	if prev=="wheat" and crop=="radish" and "field_loose" in perks:initial+=.16
	if prev=="berry" and crop=="berry" and "field_graft" in perks:initial+=.11
	var nearby:={}
	for other in plots:
		if not other.crop or plot.at==other.at or plot.at.distance_squared_to(other.at)>2.:continue
		nearby[other.crop]=true
		if other.growth>=1.:
			if "field_hedge" in perks and other.crop=="berry":plot.traits.hedge=true
			if "field_bundles" in perks and other.crop==crop and crop=="wheat":plot.traits.bundle=true
		elif other.growth>=.5 and other.crop!=crop and "field_pollinate" in perks:plot.traits.pollinated=true
	if nearby.size()>=2 and "field_nursery" in perks:initial+=.2
	plot.growth=initial
	revision+=1
	return true

func water(i: int) -> bool:
	if i < 0 or i>=plots.size() or plots[i].water >= 0.95:
		return false
	plots[i].water = 1.0
	if plots[i].crop=="radish" and "field_compost" in perks:plots[i].traits.irrigated=true
	revision += 1
	return true

func network(i:int)->void:
	var p:Vector2=plots[i].at
	if "field_channels" in perks:
		for axis:Vector2 in [Vector2.ONE,-Vector2.ONE,Vector2(-1,1),Vector2(1,-1)]:water(index(p+axis))
	if "field_drain" in perks and plots[i].crop=="radish":
		for axis:Vector2 in [Vector2.LEFT,Vector2.RIGHT]:
			if index(p+axis)>=0:
				water(index(p+axis))
				water(index(p+axis*2))

func stage(plot: Dictionary) -> int:
	return 0 if plot.crop == "" else 1 + int(plot.growth * 3)

func speed(plot: Dictionary, sunlight: float) -> float:
	var crop: Array = CROPS[plot.crop]
	var light := 1.0 - absf(sunlight - crop[2]) * 0.63
	if plot.crop=="berry" and perks.has("canopy"):light=1.
	if plot.crop=="wheat" and "field_germ" in perks:light=maxf(.7,light)
	if plot.crop=="radish" and plot.growth<.33 and "field_shade" in perks:light=maxf(.65,light)
	if plot.crop=="berry" and plot.growth>=.66 and plot.traits.vigor>=2 and "field_canes" in perks:light*=1.2
	if plot.traits.has("hedge"):light*=1.1
	var water_level:float=plot.water
	if plot.crop=="wheat" and "field_shells" in perks:water_level+=.08
	return light * (1 + 0.12 * plot.traits.vigor) * minf(1.0, water_level * 4) / crop[0]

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
		if sky==2:plot.water=minf(1,plot.water+delta*(.0255 if "field_furrows" in perks else .015))
		var local_sun := sunlight*.6 if sky==3 else sunlight
		var greenhouse:=1.24 if sky==3 and plot.growth<.33 and "field_hothouse" in perks else 1.
		plot.growth = minf(1,plot.growth+delta*speed(plot,local_sun)*greenhouse)
		var protection:=.8 if sunlight>.8 and "field_summer" in perks else 1.
		plot.water = maxf(0, plot.water - delta * protection * crop[1]*(.5 if moist and perks.has("coast") else 1.)*(.5 if sunlight<.1 and perks.has("dew") else 1.) * (0.5 if moist else 1.0) * (0.6 + sunlight * 0.4))
		if stage(plot) != old or wet != (plot.water > 0.2):
			revision += 1

func yield_size(plot: Dictionary) -> int:
	var extra: bool = (plot.crop=="wheat" and perks.has("sickle")) or (plot.crop=="berry" and perks.has("berries"))
	if plot.crop=="radish" and plot.water>.4 and perks.has("roots"):extra=true
	return 2+int(plot.traits.vigor>=3)+int(extra)+int(plot.traits.has("bundle"))

func harvest(i: int, bag: Dictionary) -> bool:
	if i < 0 or plots[i].growth < 1:
		return false
	var crop: String = plots[i].crop
	bag[crop] = bag.get(crop,0) + yield_size(plots[i])
	seeds[crop] += 2+int(perks.has("seeds"))
	if crop=="wheat" and plots[i].traits.vigor>=3 and perks.has("grain"):seeds[crop]+=2
	if crop=="berry" and perks.has("perennial"):plots[i].water=maxf(.6,plots[i].water)
	var traits:Dictionary=plots[i].traits
	if "field_stubble" in perks and crop=="wheat":plots[i].water=maxf(.3,plots[i].water)
	if traits.has("irrigated"):plots[i].water=minf(1.,plots[i].water+.2)
	if traits.has("pollinated"):seeds[crop]+=1
	if crop=="radish" and plots[i].water>=.6 and "field_storage" in perks:seeds[crop]+=2
	if crop=="berry" and traits.vigor>=2 and "field_cuttings" in perks:seeds[crop]+=2
	if "field_rotation" in perks and traits.has("last") and traits.last!=crop:traits.vigor=mini(3,traits.vigor+1)
	traits.last=crop
	for key:String in CONDITIONS:traits.erase(key)
	seeds[crop]=mini(1000000,seeds[crop])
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
		# Terracing changes the ground once. A talent refund must not
		# make that saved plot or the full save impossible to load.
		if not soil(world,site,p,true):
			return false
		till(p, int(v))
		plots.back().traits.vigor=int(v)
		if row[5].has("last"):
			if not row[5].last is String or row[5].last not in CROPS:return false
			plots.back().traits.last=row[5].last
		for key:String in CONDITIONS:
			if not row[5].has(key):continue
			if not row[5][key] is bool or not row[5][key] or not row[2]:return false
			if key=="bundle" and row[2]!="wheat" or key=="irrigated" and row[2]!="radish":return false
			plots.back().traits[key]=true
		plots.back().crop = row[2]
		plots.back().water = row[3]
		plots.back().growth = row[4]
	return true
