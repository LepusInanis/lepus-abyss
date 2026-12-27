extends RefCounted

const Fields:=preload("res://modules/game/field_schools.gd")
const Mastery := preload("res://modules/game/mastery.gd")
var depths := preload("res://modules/game/depths.gd").new()
var guide := preload("res://modules/game/guide.gd").new()
var contracts := preload("res://modules/game/commissions.gd").new()
var origin := preload("res://modules/game/origin.gd").new()
var artisans:=preload("res://modules/game/artisans.gd").new()
var market:=preload("res://modules/game/market.gd").new()
var regions := preload("res://modules/game/regions.gd").new()
var observed: Array[String] = []

# Cards give an honest example for the current time, terrain and equipment.
# Runtime uses the actual living subject, including its form and location.
func study_reach(a: Ecology.Creature) -> float:
	return skills.rpg.observation_radius(a,clock,Fields.sight(self,a))

static func metres(value: float) -> String:
	return ("%.2f"%value).trim_suffix("0").trim_suffix(".0").replace(".",",")+" м"

func local_reach(kind: String = "deer") -> float:
	var a := Ecology.Creature.new()
	a.kind = kind
	a.bird = kind in Ecology.BIRDS
	a.fish = kind in Ecology.AQUATIC
	a.pos = position
	return study_reach(a)

func watch_description() -> String:
	var r := skills.rpg
	var start := local_reach()-r.WATCH_M*r.rank("watch")
	return "Бестиарий · +3 м. База 4 → 7 м.\nОлень здесь и сейчас · %s → %s. В кадре без преград."%[metres(start),metres(start+r.WATCH_M)]

func discover(kind: String, source: String, at: Vector2) -> void:
	if not kind in preload("res://modules/game/encyclopedia.gd").NAMES or not regions.SOURCES.has(source):
		return
	if kind not in observed:
		observed.append(kind)
		skills.rpg.earn("nature",5+5*skills.rpg.rank("study")+Fields.first(self,kind,source))
	elif source=="study" and not regions.sightings.get(kind,{}).get("study",0):
		# A sighting in open water must not spend the first catch bonus.
		var first := Fields.first(self,kind,source)
		if first:skills.rpg.earn("nature",first)
	elif source=="seen" and not (regions.sightings.get(kind,{}).get("seen",0) & (1<<regions.sector(at))):
		skills.rpg.earn("nature",10)
	regions.discover(kind,source,at)

var skills := Mastery.new()

var last_training_xp := -1

func apply_stats() -> void:
	last_training_xp = skills.rpg.experience
	var r := skills.rpg
	r.sync(cargo.worn,meals)
	cargo.limit = r.capacity(Cargo.BASE_LIMIT)
	market.perks=r.ranks
	vitals.road=r.ranks
	vitals.travelling_meal=meals>0 and r.rank("provisions")>0
	encounter.perks = r.ranks
	encounter.rpg = r
	ecology.perks = r.ranks
	garden.perks = r.ranks
	line.perks = r.ranks
	vitals.max_health = r.max_hp()
	vitals.max_stamina = r.max_energy()
	vitals.health = minf(vitals.health,vitals.max_health)
	vitals.stamina = minf(vitals.stamina,vitals.max_stamina)

func second_wind() -> bool:
	var r := skills.rpg
	if not r.rank("wind") or r.cooldown>0 or vitals.stamina>=vitals.max_stamina or vitals.health<=0:
		return false
	vitals.stamina = minf(vitals.max_stamina,vitals.stamina+30+15*r.rank("spring")+(16*r.rank("brink") if vitals.stamina<20 else 0))
	vitals.fatigue=maxf(0,vitals.fatigue-8*r.rank("ascent"))
	r.cooldown = 90-30*r.rank("olympus")
	if clock<.25 or clock>=.75:r.cooldown-=12*r.rank("second_watch")
	if vitals.health<vitals.max_health/3:vitals.fatigue=maxf(0,vitals.fatigue-6*r.rank("deep_draw"))
	return true

const Angling := preload("res://modules/game/angling.gd")
var line := Angling.new()
var meals := 0
const Garden := preload("res://modules/game/garden.gd")
var garden := Garden.new()
const Settlement := preload("res://modules/game/settlement.gd")
var site := Settlement.new()
const Island := preload("res://modules/world/island.gd")
const Crafting := preload("res://modules/game/crafting.gd")
const Data := Crafting.Data
const ITEMS := Data.ITEMS
var workshop := Crafting.new()
const Balance := Data.Balance
const COST := Balance.CAMP
var work := {}
var recovery := 0.0
var hit := false
const SLOT_COUNT := 5
var techniques:=preload("res://modules/game/techniques.gd").new()
var hotbar: Array[String] = ["","","","",""]
var hand := "fists"
var warning := ""
var reason := ""
const RADIUS := 0.29
const REACH := 2.25
const Ecology := preload("res://modules/game/ecology.gd")
var ecology: Ecology
const Vitals := preload("res://modules/game/vitals.gd")
var vitals := Vitals.new()
const Encounter := preload("res://modules/game/encounter.gd")
var encounter := Encounter.new()
var island: Island
var identity := preload("res://modules/game/identity.gd").new()
var look: Array[int] = [0,0,0]
var position := Vector2.ZERO
var direction := Vector2(0.707, 0.707)
var clock: float = 0.36
const Parcel := preload("res://modules/game/parcel.gd")
const Cargo := preload("res://modules/game/cargo.gd")
var cargo := Cargo.new()
var inventory: Dictionary = {"wood": 0, "stone": 0,"bag.field":1}
var removed: Array[String] = []
var camps: Array[Vector2] = []

func _init(world_key: String, version: int = Island.VERSION, clearing: bool=false) -> void:
	island = Island.new(world_key, version, clearing)
	encounter.equipment=cargo
	vitals.equipment=cargo
	market.setup(world_key)
	island.town=town
	town.bind(island.land)
	contracts.center=town.center
	regions.land=island.land
	regions.depths=depths
	site.walls=island.land.WALLS
	site.geology=island.land
	depths.configure(island)
	island.populate()
	regions.zones.append({"bounds":island.land.PATROL,"denied":["gather","attack","build"]})
	position = island.start_point
	ecology = Ecology.new(island)
	regions.zones.append({"bounds":island.land.GUARD,"denied":["gather","attack","build"]})
	island.stream_around(position)

func respawn() -> bool:
	if vitals.health>0:
		return false
	depths.leave(self)
	# Search a bounded spiral around spawn, including worlds built over the start.
	for n in 8192:
		var point := island.start_point+Vector2.RIGHT.rotated(n*2.399963)*sqrt(n)*0.46
		if not island.clear_at(point,RADIUS) or site.blocked(point,RADIUS):
			continue
		var safe := true
		for a in ecology.animals:
			if a.absent<=0 and a.kind in ["wolf","boar"] and point.distance_to(a.pos)<6:
				safe = false
				break
		if not safe:
			continue
		position = point
		town.align(position)
		var rules := encounter.mode
		var training := encounter.practice
		var temper := encounter.temper
		var wear := encounter.durability
		var loot := encounter.loot
		var needs := vitals.mode
		encounter = Encounter.new()
		encounter.equipment=cargo
		encounter.mode = rules
		encounter.practice = training
		encounter.temper = temper
		encounter.durability = wear
		encounter.loot = loot
		encounter.grace = 12
		vitals = Vitals.new()
		vitals.equipment=cargo
		vitals.mode = needs
		apply_stats()
		equip(hand)
		return true
	return false

func walk(axis: Vector2, delta: float) -> void:
	# Camera right (+X, -Z) and down (+X, +Z). Bounded steps prevent tunneling.
	if axis.is_zero_approx():
		return
	var v := axis.limit_length().rotated(-PI / 4)
	direction = v.normalized()
	var step := v * minf(delta, 0.05) * 3.7 * vitals.pace()
	if encounter.evade<=0:
		if encounter.held:step*=.69
		if encounter.draw_time>0:step*=.68
		if encounter.heavy and encounter.recovery>0:step*=.62 if encounter.recovery>.4 else .83
		if encounter.pressure>0 and encounter.mode and not guide.protected_intro():
			# Short, controlled steps recover breath. Running backwards and
			# circling at full speed under pressure have a finite cost.
			if v.length()>.72:
				vitals.exert(delta*(2.5+1.9*vitals.load_factor))
			elif v.length()<=.53 and not vitals.exertion and vitals.mode:
				vitals.stamina=minf(vitals.max_stamina,vitals.stamina+delta*4*vitals.regen())
	if skills.rpg.rank("pass") and not depths.active and not encounter.pending and encounter.target<0 and island.ground(position)>=3:step*=1.07
	if island.land.PORT.has_point(position) and island.land.PORT.has_point(position+step):
		coastal_step(step)
	else:
		for offset: Vector2 in [Vector2(step.x, 0), Vector2(0, step.y)]:
			if island.clear_at(position + offset, RADIUS) and not site.blocked(position + offset, RADIUS):
				position += offset
		town.align(position)
	island.stream_around(position)
	if not depths.active:skills.explore(position)

func at_gate() -> bool:
	return not visit and not guide.protected_intro() and position.distance_to(island.land.GATE)<=2.25 and absf(position.y)<1.15

func nearest() -> String:
	var distance := REACH + skills.effect("explore") * 0.7 + skills.rpg.bonus("sense")
	var radius := distance
	var result := ""
	var preferred := false
	for id in island.nearby(position, radius):
		var obj := island.objects[id]
		if obj.kind == "camp":
			continue
		if guide.active and guide.step in ["pickup","gravel","chop","mine"]:
			if not tutorial_target(id,guide.step):
				continue
		var d := position.distance_to(obj.at)
		if d>radius or not site.reachable(position,obj.at):
			continue
		var matches := required(id)==hand
		if preferred and not matches:
			continue
		if (matches and not preferred) or d<distance or (is_equal_approx(d,distance) and (not result or id<result)):
			preferred = matches
			result = id
			distance = d
	return result

func tutorial_target(id: String, key: String) -> bool:
	if key=="pickup" and island.objects.has("twig-a"):
		return id=="twig-a"
	var kind := "tree" if key in ["pickup","chop"] else "stone"
	return island.objects[id].kind==kind and (size_of(id)==0)==(key in ["pickup","gravel"])

func size_of(id: String) -> int:
	return Balance.size_of(id,island.objects[id].style)

func power(id: String) -> int:
	var tree: bool = island.objects[id].kind=="tree"
	var grade := workshop.grade("axe" if tree else "pick")
	var skill := skills.effect("logging" if tree else "mining")
	var bonus := skills.rpg.rank("splitter") if tree else 0
	var form: Dictionary = workshop.tools.get("axe" if tree else "pick",{}).get("form",{})
	if form and form.quality>=95 and form.trim<=55:bonus+=1
	if island.objects[id].get("resource","") in ["ore","copper_ore"]:
		bonus += skills.rpg.rank("streak")
	return Balance.POWER[grade+1] + floori(skill*3)+bonus+Fields.swing_bonus(self,id)

func required(id: String) -> String:
	if not id or size_of(id)==0:
		return "fists"
	return "axe" if island.objects[id].kind=="tree" else "pick"

func hand_name() -> String:
	if hand=="fists":
		return "Пустые руки"
	return Data.TOOLS.get(hand,ITEMS.get(hand,""))

func needs_tool(id: String) -> String:
	if hand==id and workshop.grade(id)>=0:
		return ""
	if workshop.tools.has(id) and workshop.grade(id)<0:
		return "Сломан инструмент · ремонт в рюкзаке"
	return "Возьмите в руки · "+str(Data.TOOLS[id])

func loot_reachable(a: Vector2,b: Vector2) -> bool:
	if depths.active:return encounter.clear_path(ecology,site,a,b)
	if not site.reachable(a,b):return false
	if island.land.PORT.has_point(a) or island.land.PORT.has_point(b):
		for i in range(1,8):
			if town.blocks(a.lerp(b,i/7.)):return false
	return true

func drop_near() -> String:
	if town.walk.room or town.walk.climbing:return ""
	var required_item: String = {"take_wood":"wood","take_stone":"stone"}.get(guide.step,"") if guide.active else ""
	return encounter.loot.nearest(position,REACH+skills.effect("explore")*0.7,required_item,loot_reachable)

func stock(id: String) -> Dictionary:
	if visit or town.walk.room or town.walk.climbing:
		return {}
	if id.begins_with("chest/"):
		var i := id.get_slice("/",1).to_int()
		if i>=0 and i==site.closest(position,["chest"]):
			return site.parts[i].stock
	elif id in encounter.loot.sources and position.distance_to(encounter.loot.sources[id].at)<=REACH+skills.effect("explore")*0.7 and loot_reachable(position,encounter.loot.sources[id].at):
		return encounter.loot.sources[id].items
	return {}

# All outdoor piles in arm's reach. The row key is presentation only. Each
# individual transfer rechecks the original source, walls and carrying limits.
func nearby_rows(anchor: String) -> Dictionary:
	var records := encounter.loot.sources
	var rows := {}
	if anchor not in records or visit:
		return rows
	var ground: bool = records[anchor].kind=="ground"
	if ground and not stock(anchor):
		return rows
	for id: String in (records.keys() if ground else [anchor]):
		var s: Dictionary = records[id]
		if ground and s.kind!="ground":
			continue
		for item: String in stock(id):
			var key := item+"@"+id if s.has("parcel") else item
			if not key in rows:
				rows[key] = {"id":item,"n":0,"ids":[],"meta":s.get("parcel",{})}
			rows[key].n += s.items[item]
			rows[key].ids.append(id)
	return rows

func pickup_near(anchor: String, key: String="", amount: int=0) -> String:
	var rows := nearby_rows(anchor)
	if not rows or amount<0 or (key and key not in rows):
		return "Предмет недоступен"
	var why := ""
	for entry: String in rows:
		if key and key!=entry:
			continue
		var row: Dictionary = rows[entry]
		var left := amount if amount else int(row.n)
		for id: String in row.ids:
			var n := mini(left,stock(id).get(row.id,0))
			if n<=0:
				continue
			var before: int = stock(id)[row.id]
			var error := pickup(id,row.id,n)
			left -= before-stock(id).get(row.id,0)
			if error:
				why = error
				break
			if not left:
				break
	return why

func room(key: String, amount: int) -> String:
	var plan := inventory.duplicate()
	plan[key] = plan.get(key,0)+amount
	return cargo.problem(plan,workshop.tools)

func pickup(id: String, key: String="", amount: int=0) -> String:
	var source := stock(id)
	if source.is_empty() or (key and not key in source) or amount<0:
		return "Предмет недоступен"
	var obj: Dictionary = encounter.loot.sources.get(id,{})
	if obj.has("parcel"):
		var txn := Parcel.new(self)
		var why := txn.receive(obj.parcel)
		if not why:
			why = txn.commit(self,true)
		if not why:
			encounter.loot.sources.erase(id)
		return why
	var moved := 0
	var reason := ""
	for item: String in source.keys():
		if key and item!=key:
			continue
		var n := mini(source[item],amount) if amount else int(source[item])
		var lo := 0
		var hi := n
		while lo<hi:
			var mid := ceili((lo+hi)/2.0)
			if room(item,mid):
				hi = mid-1
			else:
				lo = mid
		if lo<n:
			reason = room(item,lo+1)
		if lo:
			inventory[item] = inventory.get(item,0)+lo
			source[item] -= lo
			moved += lo
			if not source[item]:
				source.erase(item)
	if moved and id in encounter.loot.sources:
		var record: Dictionary = encounter.loot.sources[id]
		discover(record.species,"loot",record.at)
	if source.is_empty() and id in encounter.loot.sources and not encounter.loot.can_cut(id):
		encounter.loot.sources.erase(id)
	if reason:
		return ("Взято %d · "%moved if moved else "")+reason
	return ""

func cut_problem(id: String) -> String:
	var loot := encounter.loot
	if visit or town.walk.room or town.walk.climbing or not encounter.mode or not loot.can_cut(id) or not loot_reachable(position,loot.sources[id].at) or loot.sources[id].at.distance_to(position)>REACH:
		return "Разделка недоступна"
	if hand!="dagger" or encounter.target>=0 or encounter.guard>0:
		return "Нужен нож для шкуры в руке"
	return ""

# New carcasses keep two independent, irreversible cuts. Old saves already
# exposed meat and variant items, so their remaining cut never grants them twice.
func cut_cost(id: String) -> float:
	var row: Dictionary = encounter.loot.sources.get(id,{})
	var large:bool=row.get("species","") in ["wolf","deer","boar"]
	var discount:=2*skills.rpg.rank("p_tendon") if large else skills.rpg.rank("p_brace")
	if encounter.remaining("dagger")>=33:discount+=skills.rpg.rank("p_shear")
	return maxf(1,snappedf((6.0 if large else 4.0)*(1.0-.36*skills.effect("skinning"))-discount,.1))

func knife_safe(id:String,part:String)->bool:
	return part=="meat" and skills.rpg.rank("p_back") and encounter.remaining("dagger")==1 and encounter.loot.sources.get(id,{}).get("body",{}).get("skin",false)

func extra_cuts(species:String, part:String, first:bool, preserve:bool, items:Dictionary)->void:
	var r:=skills.rpg
	if part=="skin":
		if species in ["marmot","marten"] and preserve and r.rank("p_fine"):items.fiber=1
		if species=="deer" and first and r.rank("p_cord"):items.fiber=1
		if species in ["marten","lynx"] and not first and r.rank("p_lining"):items.hide+=1
		if species in ["fox","rabbit"] and preserve and r.rank("p_roll"):items.wrap=1
		if species in ["boar","deer"] and not first and r.rank("p_river"):items.bait=4
		if species=="tortoise" and preserve and r.rank("p_lamella"):items.scale+=2
		if species=="stagbug":
			if first and r.rank("p_plate"):items.scale=2
			elif not first and r.rank("p_wax"):items.resin=1
	else:
		if species in ["rabbit","marmot"] and not first and r.rank("p_flies"):items.bait=2
		if species in ["fox","marten"] and first and r.rank("p_gut"):items.sinew=1
		if "fang" in items and preserve and r.rank("p_hook"):items.bait=3
		if species=="tortoise" and not first and r.rank("p_lamp"):items.fat=1
		if species in ["lynx","hyena"] and first and r.rank("p_point"):items.fang+=1
		if species=="ibex" and not first and r.rank("p_glue"):items.bone=1
		if species=="boar" and preserve and r.rank("p_spur"):items.fang+=1
		if species in ["wolf","deer"] and not first and r.rank("p_shank"):items.bone=items.get("bone",0)+2
		if species=="ibex" and first and r.rank("p_rack"):items.meat+=1
		if "bone" in items and preserve and r.rank("p_marrow"):items.fat=items.get("fat",0)+1
		if species in ["wolf","hyena"] and not first and r.rank("p_tail"):items.meat+=1

func cut(id: String, part: String="skin", careful: bool=false) -> String:
	var reason := cut_problem(id)
	if reason:
		return reason
	var loot := encounter.loot
	var source: Dictionary = loot.sources[id]
	var legacy := not source.has("body")
	var body: Dictionary = source.get("body",{})
	if part not in ["skin","meat"] or (legacy and part!="skin") or body.get(part,false):
		return "Часть уже отделена"
	# Only the first cut can preserve the untouched side of a fresh carcass.
	# The two irreversible flags survive pickup, save and re-entry.
	var preserve: bool = careful and not legacy and not body.skin and not body.meat
	if preserve and breath(cut_cost(id)):return breath(cut_cost(id))
	var items := {}
	var large: bool = source.species in ["wolf","deer","boar"]
	var r := skills.rpg
	if legacy or part=="skin":
		var hide: int = loot.CUTS[source.species].get("hide",0)
		if hide:
			items.hide = hide+int(r.rank("carve")>0)
		if body.get("variant")=="albino":
			items.white_hide = 1+int(r.rank("pelt")>0)
		for cover in ["feather","scale"]:
			if cover in loot.CUTS[source.species]:
				items[cover] = loot.CUTS[source.species][cover]
	if legacy or part=="meat":
		for key: String in loot.CUTS[source.species]:
			if key not in ["hide","feather","scale"]:
				items[key] = loot.CUTS[source.species][key]
		if not legacy:
			items.meat = 1+int(large and r.rank("anatomy")>0)
		if body.get("elite",false) or body.get("variant")=="unique":
			items.heart_shard = 1
		if body.get("variant")=="regional":
			items.horn = items.get("horn",0)+1
		if skills.level("skinning")>=3 and large:
			items.sinew = items.get("sinew",0)+1
		if skills.level("skinning")>=6 and source.species in ["rabbit","fox","deer"]:
			items.fat = items.get("fat",0)+1
		if r.rank("tallow") and large:
			items.fat = items.get("fat",0)+1
		if r.rank("marrow") and "bone" in items:
			items.bone += 1
		if r.rank("sinew") and "sinew" in items:
			items.sinew += 1
	if not legacy:
		if part=="skin":
			if source.species=="fox" and r.rank("brush"):items.fiber=1
			if preserve and r.rank("awl"):items.bone=1
			if source.species=="rabbit" and not body.meat and r.rank("hare"):items.hide+=1
			if source.species=="boar" and r.rank("sole"):items.sinew=1
		else:
			if source.species=="boar":items.fat+=r.rank("lard")
			if source.species=="wolf":items.fang+=r.rank("hound")
			if source.species=="deer":items.horn+=r.rank("antler")
			if not large and not body.skin:items.meat+=r.rank("fillet")
	if preserve:
		for key: String in ["meat","hide","feather","scale"]:
			if key in items:
				items[key]+=1
				break
	if not legacy:extra_cuts(source.species,part,not body.skin and not body.meat,preserve,items)
	for key: String in items:
		if source.items.get(key,0)+items[key]>loot.LIMIT:
			return "Заберите прежнюю добычу"
	for key: String in items:
		source.items[key] = source.items.get(key,0)+items[key]
	if preserve:vitals.exert(cut_cost(id))
	if not legacy:
		body[part] = true
	source.cut = legacy or body.meat and body.skin
	if not legacy and body.skin and part=="meat" and large and r.rank("p_ration"):vitals.stamina=minf(vitals.max_stamina,vitals.stamina+3)
	if not knife_safe(id,part):encounter.wear(inventory)
	if not inventory.dagger:
		hand = "fists"
		assign_slot(hotbar.find("dagger"),"")
	skills.award("skinning",6 if legacy else 3)
	return ""

# One debit per confirmed contact. Winding up or canceling has no cost.
# Tool mass is in kg. Large deposits take longer and demand a heavier swing.
func labor(skill: String, tool: String, effort: float, preview: Dictionary={}) -> float:
	var grade: int = preview.grade if preview else maxi(0,workshop.grade(tool))
	var active: Dictionary = preview if preview else workshop.tools.get(tool,{})
	var mass := Cargo.tool_grams(tool,active)*0.001 if tool else 0.0
	var shape := 1.0/vitals.efficiency()
	var economy := 1.0-0.25*skills.rpg.stat("strength")
	if skill=="mining" and cargo.worn.get("chest")=="armor.apron":economy*=.86
	if skill in ["building","logging"] and cargo.worn.get("arms")=="armor.gloves":economy*=.88
	if skill in ["logging","mining"]:
		economy *= 1.0-0.2*skills.rpg.rank("stroke")
	elif skill=="building" and skills.rpg.rank("scaffold"):
		economy *= 2.0/3
	elif skill=="farm" and skills.rpg.rank("furrow"):
		economy *= 0.5
	if skill=="logging" and meals and skills.rpg.rank("logger"):economy*=.75
	if skill=="mining" and (clock<.25 or clock>=.75) and skills.rpg.rank("coldrock"):economy*=.8
	if tool and elixirs.power("edge"):
		economy*=.92-.08*elixirs.power("edge")
	if active.has("form"):
		economy *= 1.04-.08*active.form.quality/100.0-active.form.trim*.0007
	var demand := (effort+mass)*shape*economy*(1-0.12*grade)*(1-0.3*skills.effect(skill))
	return snappedf(demand*(1.0 if vitals.mode else 0.45),0.1)

func swing_cost(id: String) -> float:
	var tree: bool = island.objects[id].kind=="tree"
	return labor("logging" if tree else "mining","axe" if tree else "pick",5.0+size_of(id)+(0.0 if tree else 1.5))*Fields.demand(self,id)

func breath(cost: float) -> String:
	return "Нужно "+("%.1f"%cost).trim_suffix(".0").replace(".",",")+" энергии · передохните" if vitals.stamina<cost else ""

func cut_duration()->float:
	var base := 3.0*(1.0-0.5*skills.effect("skinning")+skills.rpg.bonus("agility")/100.0)
	return maxf(0.4,(base*(1.0-0.25*skills.rpg.rank("quickcut"))-0.25*skills.rpg.rank("paring"))*.55)

func finish_rest(sleeping:bool)->void:
	vitals.recover(sleeping)
	Yard.rest(self,sleeping)
	if not sleeping:
		vitals.fatigue = maxf(0,vitals.fatigue-15*skills.rpg.rank("camping"))
		vitals.health = minf(vitals.max_health,vitals.health+8*skills.rpg.rank("forage"))
	vitals.health = minf(vitals.max_health,vitals.health+skills.rpg.bonus("vitality"))

func resource_bonus(items:Dictionary,item:String,tree:bool,size:int,loot:String="")->void:
	if tree and size==2:
		items[item] += skills.rpg.rank("timber")
	if tree and (item=="ash" or loot=="resin") and skills.rpg.rank("bark"):
		items.fiber = 1
	if item=="stone" and size==2 and skills.rpg.rank("geode"):
		items.quartz = items.get("quartz",0)+1
	var r:=skills.rpg
	if tree and size==1 and r.rank("kindling"):items.wood=items.get("wood",0)+1
	if tree and size==2 and r.rank("wedges"):items.fiber=items.get("fiber",0)+1
	if item=="ash" and r.rank("sapwood"):items.resin=items.get("resin",0)+1
	if item=="stone" and size==1:items.stone+=r.rank("shale")
	if item=="copper_ore" and size==2:items.copper_ore+=r.rank("seam")
	if item=="ore" and r.rank("vein"):items.stone=items.get("stone",0)+1

func gather() -> String:
	hit = false
	if visit:
		reason = "Город находится под охраной" if not visit.rules.allowed("gather",visit.point()) else "Здесь нет ресурсов"
		return ""
	reason = ""
	var id := nearest()
	if not id or recovery>0:
		return ""
	warning = ""
	if not regions.allowed("gather",island.objects[id].at):
		reason = "В охраняемой зоне добыча запрещена"
		return ""
	var tree: bool = island.objects[id].kind=="tree"
	var item:String=island.objects[id].get("resource","wood" if tree else "stone")
	var skill := "logging" if tree else "mining"
	var tool := "axe" if tree else "pick"
	var size := size_of(id)
	var amount: int = 2 if id in ["-2,-2","twig-a"] else Balance.YIELD[size]
	if not size:
		reason = room(item,amount)
		if reason:
			return ""
	if size>0:
		reason = needs_tool(tool)
		if not reason:
			reason = breath(swing_cost(id))
		if reason:
			return ""
	hit = true
	var grade := workshop.grade(tool)
	if size>0:
		vitals.exert(swing_cost(id))
		work[id] = work.get(id,0)+power(id)
		recovery = Balance.RECOVERY[grade+1]*Fields.recovery(self,id)
		if grade>=0:
			tool_use(tool)
		if work[id]<Balance.WORK[size]:
			return ""
		work.erase(id)
		skills.award(skill,Balance.XP[size])
		if island.sample(removed.size(),0,152)<skills.effect(skill)*Balance.BONUS_CHANCE:
			amount += 1
		if meals>0:
			meals -= 1
			apply_stats()
			amount += 1
		var loot := island.find_at(island.objects[id].at)
		var items := {item:amount}
		if loot:
			items[loot] = 1
		resource_bonus(items,item,tree,size,loot)
		Fields.extras(self,id,items)
		encounter.loot.drop(island.objects[id].at,items)
	else:
		inventory[item] = inventory.get(item,0)+amount
	removed.append(id)
	island.erase(id)
	return id

func add_camp(p: Vector2) -> String:
	if depths.active:return "В подземелье нет места лагерю"
	if not regions.allowed("build",p):return ""
	for plot in garden.plots:
		if p.distance_to(plot.at) < 1.65:
			return ""
	if not island.clear_at(p, 1.0) or site.closest(p, Settlement.PIECES.keys(), 2.2) >= 0:
		return ""
	for i in 8:
		var h := island.ground(p + Vector2.RIGHT.rotated(TAU * i / 8) * 0.94)
		if h < Island.SHORE or absf(h - island.ground(p)) > 0.21:
			return ""
	var id := "camp%d" % camps.size()
	camps.append(p)
	island.insert(id, "camp", p, 0.0)
	return id

func build() -> String:
	for item: String in COST:
		if inventory[item] < COST[item]:
			return ""
	for i in 8:
		var id := add_camp(position + direction.rotated(TAU * i / 8) * 1.65)
		if not id.is_empty():
			for item: String in COST:
				inventory[item] -= COST[item]
			skills.structure(camps.size() + site.parts.size())
			return id
	return ""

func by_fire() -> bool:
	for part in site.parts:
		if part.kind=="fire" and part.lit and part.fuel>0 and position.distance_to(part.at)<=Settlement.INTERACTION_RANGE and site.reachable(position,part.at):
			return true
	return false

func tend(action: String) -> String:
	var index := site.closest(position,["fire"])
	if index<0:
		return "Подойдите к костру"
	var fire := site.parts[index]
	match action:
		"fuel":
			if fire.fuel+Balance.FUEL_SECONDS>Balance.FUEL_MAX:
				return "Дров достаточно"
			if inventory.wood<1:
				return "Нужна древесина"
			inventory.wood -= 1
			fire.fuel = minf(Balance.FUEL_MAX,fire.fuel+Balance.FUEL_SECONDS+30*skills.rpg.rank("hearth"))
		"light":
			if fire.fuel<=0 or fire.lit:
				return "Сначала добавьте дрова"
			fire.lit = true
			site.revision += 1
		"out":
			if not fire.lit:
				return "Костёр уже потушен"
			fire.lit = false
			site.revision += 1
		_: return "Нет действия"
	return ""

func sheltered() -> bool:
	if island.land.covered(position):return true
	if town.walk.room or by_fire() or site.closest(position, ["camp"]) >= 0 or Yard.roof(self,position):
		return true
	for p in camps:
		if position.distance_to(p) < 2.5:
			return true
	return false

func equipment() -> Array[String]:
	var items: Array[String] = []
	for key: String in Data.TOOLS:
		if workshop.tools.has(key):
			items.append(key)
	if encounter.mode:
		for key: String in Data.Arsenal.WEAPONS:
			if inventory.get(key,0)>0:
				items.append(key)
	return items

func assign_slot(index: int, item: String) -> bool:
	if index<0 or index>=SLOT_COUNT or (item and item not in equipment()):
		return false
	var other := hotbar.find(item) if item else -1
	if other>=0:
		hotbar[other] = hotbar[index]
	hotbar[index] = item
	return true

func offer_slot(key: String) -> void:
	if key not in hotbar and key in equipment() and "" in hotbar:
		hotbar[hotbar.find("")] = key

func equip(key: String) -> bool:
	if encounter.target>=0 or encounter.guard>0 or line.fish!="":
		return false
	if key in Data.TOOLS:
		if workshop.grade(key)<0:
			return false
	elif key!="fists" and (not encounter.mode or not Data.Arsenal.WEAPONS.has(key) or inventory.get(key,0)<=0):
		return false
	if key!=hand and (encounter.pending or encounter.pressure>0):
		var mass:=maxf(Data.Arsenal.WEAPONS[encounter.weapon].kg,Data.Arsenal.WEAPONS.get(key,{}).get("kg",0.))
		if mass>=2.4:
			encounter.lockout=.18+mass*.095
			encounter.recovery=maxf(encounter.recovery,encounter.lockout)
	hand = key
	encounter.weapon = "fists" if key in Data.TOOLS else key
	return true

const District := preload("res://modules/game/district.gd")
var visit: District # Legacy isolated preview fixtures
var town := District.new(true,true)

func at_market() -> bool:
	if not visit and contracts.neighbor(self) in market.STORES:return true
	return visit.at_stall() if visit else island.land.PORT.has_point(position) and town.at_stall() and position.distance_to(island.land.CITY+town.stall())<=2.65

func coastal_step(step: Vector2) -> void:
	town.align(position)
	var w:=town.walk
	if not site.blocked(position+step,RADIUS) and not island.land.obstruction(position+step,RADIUS):
		w.move(Vector3(step.x,0,step.y))
		position=island.land.CITY+town.point()
		town.facing=direction


const Yard := preload("res://modules/game/workshop_yard.gd")
const Alembic := preload("res://modules/game/alembic.gd")
var elixirs := Alembic.new()

func drink_elixir(key: String) -> String:
	var issue := elixirs.apply(self,key)
	if not issue:guide.event("use_elixir")
	return issue

func station_ready(id: String) -> bool:
	if id=="hand":return true
	if visit or town.walk.room or town.walk.climbing or depths.active:return false
	if id=="fire":return by_fire()
	return id in Data.STATIONS and site.closest(position,[id])>=0

# Only the open camera is transient. A paid jig can resume at any equivalent
# station. Live inventory, quantities and tool wear are committed exactly once.
const Production := preload("res://modules/game/production.gd")
var order := ""
var workpiece: Production
var jobs := {}
var job_serial := 0
var finish_label := ""

func encode_jobs() -> Dictionary:
	var rows := {}
	for key: String in jobs:
		rows[key] = jobs[key].encode()
	var data := {"serial":job_serial,"rows":rows}
	if elixirs.records or elixirs.active or elixirs.cooldown:data.elixirs=elixirs.encode()
	return data

func restore_jobs(data: Variant) -> bool:
	if not data is Dictionary:
		return false
	if data.is_empty():
		return true
	if not data.get("serial") is float or not is_finite(data.serial) or data.serial<0 or data.serial>1e12 or floorf(data.serial)!=data.serial:
		return false
	if not data.get("rows") is Dictionary or data.rows.size()>workshop.recipes.size():
		return false
	if data.has("elixirs") and not elixirs.restore(data.elixirs):return false
	job_serial = int(data.serial)
	var used := []
	for key: String in data.rows:
		if key not in workshop.recipes or (key in Crafting.Schools.NODES and not skills.rpg.rank(key)):
			return false
		var row: Variant = data.rows[key]
		if not row is Dictionary or not row.get("joinery") is bool or not row.get("amount") is float:
			return false
		var plan := make_order(key,row.joinery,row.amount>workshop.recipes[key][3])
		if not plan.restore(row) or plan.serial>job_serial or plan.serial in used:
			return false
		used.append(plan.serial)
		jobs[key] = plan
	return true

func make_order(key: String, joinery: bool, simmer: bool) -> Production:
	var r: Array = workshop.recipes[key]
	var track := "alchemy" if r[1]=="lab" and "alchemy" in skills.xp else "craft"
	var piece := Production.new(key,r,skills.effect(track),skills.rpg.stat("mind"),Yard.grade(self,r[1]),
		skills.rpg.rank("temper") if r[1] in ["forge","furnace"] else 0,joinery,simmer)
	piece.perks = skills.rpg.ranks.duplicate()
	if r[1] in ["lab","bench"] and Yard.grade(self,r[1])%2:
		if r[1]=="bench":piece.precision+=8*skills.rpg.rank("roofline")
		else:piece.skill+=.06*skills.rpg.rank("skylight")
	for talent: String in Alembic.RANKS:
		var strength := skills.rpg.rank(talent)
		if strength:piece.perks[talent]=strength
	if piece.solution in elixirs.records:
		piece.recipe_tip="Запись · лучшая проба %d%%"%elixirs.records[piece.solution]
		piece.saw_sample=3
		if piece.perks.has("al_notebook"):
			piece.form.state.zones[0]=piece.profile()[1]
		if piece.perks.has("al_mirror") and elixirs.records[piece.solution]>=95:
			piece.form.state.mode=piece.profile()[2]
	piece.precision += skills.rpg.stat("aim")*16
	if piece.station=="bench" and piece.yard_grade>=2 and inventory.get("rule",0):piece.precision+=7
	if piece.station=="forge":
		piece.precision += 12*skills.rpg.rank("jig")
	if piece.station=="bench":
		piece.precision += 10*skills.rpg.rank("fixture")
	return piece

func work_label(key: String) -> String:
	var r: Array = workshop.recipes[key]
	if key in jobs:
		var p: Production = jobs[key]
		return "Забрать изделие" if not p.current() else "Продолжить · шаг %d/%d"%[p.index+1,p.steps.size()]
	var extra := " · 6 опыта ремесла" if r[1]=="forge" else ""
	return "%s · %d действ.%s"%[Production.category(key,r),Production.plan(key,r,skills.rpg.rank("joinery")>0).size(),extra]

func begin_order(key: String) -> bool:
	if order or craft_problem(key):
		return false
	order = key
	finish_label = ""
	if key in jobs:
		workpiece = jobs[key]
		# Keep completed marks and locked costs. Re-evaluate the current tools
		# and practice on resuming, the same as after a full restart.
		var refreshed := make_order(key,workpiece.skilled,workpiece.bonus>0)
		workpiece.boost = refreshed.boost
		workpiece.precision = refreshed.precision
		workpiece.skill = refreshed.skill
		workpiece.perks = refreshed.perks
		workpiece.yard_grade = refreshed.yard_grade
		workpiece.recipe_tip = refreshed.recipe_tip
	else:
		workpiece = make_order(key,skills.rpg.rank("joinery")>0,skills.rpg.rank("simmer")>0)
	return true

func cancel_order() -> void:
	if workpiece:
		workpiece.heating = false
	order = ""
	workpiece = null

# The visible price and the committed debit must agree after yard and survival bonuses.
func work_energy(action:String)->float:
	var cost := workpiece.effort(action)
	if cost and workpiece.station!="hand":
		cost*=Yard.labor(self,workpiece.station,action)
	return cost/vitals.efficiency()

func step_order(seconds: float, action: String="") -> String:
	if not order or not is_finite(seconds) or seconds<0:
		return "Нет работы"
	var issue := craft_problem(order)
	if issue:
		cancel_order()
		return issue
	workpiece.tick(seconds)
	if not action:
		return "В работе"
	if workpiece.current():
		var cost := work_energy(action)
		if breath(cost):return breath(cost)
		var boost := elixirs.power("sap")
		if boost and workpiece.cut_score<1:workpiece.cut_score=minf(1,workpiece.cut_score+.04+.08*boost)
		if not workpiece.act(action):
			return "Нужен нагрев" if not workpiece.ready() else "Проверьте действие"
		if cost:
			vitals.exert(cost)
			workpiece.form.state.effort+=cost
		if not workpiece.serial:
			job_serial += 1
			workpiece.serial = job_serial
			for item: String in workpiece.paid:
				inventory[item] -= workpiece.paid[item]
			jobs[order] = workpiece
		if workpiece.current():
			return "В работе"
	elif action!="claim":
		return "Изделие уже подготовлено"
	var result := craft(order)
	cancel_order()
	return result

func extra_product(key: String) -> int:
	if key in jobs and jobs[key].extra_vial:return jobs[key].extra_vial
	if key in jobs and not jobs[key].current() and jobs[key].loss():return -jobs[key].loss()
	if key in jobs and not jobs[key].current():
		var w: Production=jobs[key]
		if key=="stew" and w.perks.has("ck_broth") and w.finish()>=.95:return 1
		if key=="soup_trout" and w.perks.has("ck_roe") and w.finish()>=.9:return 1
		if w.station=="hand" and "berry" in w.paid and "mix" in w.steps and w.form.state.prep and w.perks.has("ck_mash"):return 2
	if key=="fiber":
		return skills.rpg.rank("fiberwork")
	if key=="board" and key in jobs and not jobs[key].current() and jobs[key].finish()>=0.9:
		return skills.rpg.rank("sawyer")
	return 0

func output_problem(key: String, pending: bool) -> String:
	var recipe: Array = workshop.recipes[key]
	var result: String = jobs[key].output(recipe[2]) if pending else recipe[2]
	var plan := inventory.duplicate()
	var tools := workshop.tools.duplicate()
	if not pending:
		for item: String in recipe[0]:
			plan[item] -= recipe[0][item]
	if recipe.size()==5:
		Crafting.make_tool(tools,recipe)
	else:
		var n: int = jobs[key].amount if pending else recipe[3]+int(recipe[1]=="fire" and skills.rpg.rank("simmer")>0)
		plan[result] = plan.get(result,0)+n+extra_product(key)
		if pending and jobs[key].salvage_fiber():plan.fiber=plan.get("fiber",0)+1
	return cargo.problem(plan,tools)

func learn_print(id:String)->String:
	return Data.Folio.study(self,id)

func missing_print(key:String)->bool:
	return key in Data.Folio.SHEETS and key not in artisans.known

func craft_problem(key: String) -> String:
	if key not in workshop.recipes:
		return "Рецепт неизвестен"
	if missing_print(key):return "Не изучено · "+Data.Folio.SHEETS[key][1]
	if key in Crafting.Schools.NODES and not skills.rpg.rank(key):
		return "Талант · "+Crafting.Schools.NODES[key].name
	var recipe: Array = workshop.recipes[key]
	if recipe[2] in Data.Arsenal.LIFE and not encounter.mode:
		return "В этом мире охота отключена"
	if Yard.borrowed(self,recipe[1]):return Yard.DENIED
	var pending := key in jobs
	if not pending and jobs.size()>=4:
		return "В мастерских занято 4 места · завершите заготовку"
	var problem := workshop.problem(key,inventory,recipe[1] if station_ready(recipe[1]) else "",pending)
	if problem:
		return problem
	if recipe[1]=="forge":
		if skills.xp.craft<6:
			return "Нужно 6 опыта ремесла"
	var result: String = recipe[2]
	if (result in Cargo.BAGS or result in Cargo.ARMOR) and inventory.get(result,0)>0:
		return "Уже есть"
	return "" if pending and jobs[key].current() else output_problem(key,pending)

func station_allowance(station:String,tool:bool)->int:
	var grade:=Yard.grade(self,station)
	if tool:return 3*skills.rpg.rank("vise_base") if station=="bench" and grade>=2 else 0
	return 4*skills.rpg.rank("guild_shop") if grade==3 else 0

func craft(key: String) -> String:
	var reason := craft_problem(key)
	if reason:
		return reason
	if order!=key or not workpiece or workpiece.current() or not key in jobs:
		return "Завершите все операции"
	var r: Array = workshop.recipes[key]
	var product := workpiece.output(r[2])
	var quality := workpiece.finish()
	if product!=r[2]:
		r=r.duplicate()
		r[2]=product
		inventory[product]=inventory.get(product,0)+workpiece.amount+extra_product(key)
	else:
		workshop.apply_recipe(key,inventory,workpiece.bonus+extra_product(key))
	if workpiece.solution:
		var kind := workpiece.solution
		elixirs.records[kind]=maxi(elixirs.records.get(kind,0),roundi(100*quality))
	contracts.made(r[2],quality,mini(r[3],workpiece.amount-workpiece.loss()))
	if workpiece.salvage_fiber():inventory.fiber=inventory.get("fiber",0)+1
	finish_label = " · %d%%"%roundi(quality*100)
	if workpiece.solution or workpiece.station=="furnace" or key=="heartwood":finish_label+=" · %s ×%d"%[ITEMS[product],workpiece.amount+extra_product(key)]
	if r.size()==5:
		var tool: Dictionary = workshop.tools[r[2]]
		var extra := 3 if workpiece.skilled and ("handle" in r[0] or "ash" in r[0]) else 0
		extra+=station_allowance(r[1],true)
		extra += durability_allowance(r[1],true)
		tool.left = mini(tool.left,roundi(tool.left*(0.8+quality*0.2))+extra)
		if r[1]!="hand":
			var trim := workpiece.form.trim("ash_haft" in r[0] or "heartwood" in r[0] or "ash" in r[0])
			tool.form={"quality":roundi(quality*100),"trim":trim}
			tool.left=maxi(1,tool.left-roundi(trim*.00065*tool.left))
		finish_label += " · прочность %d"%tool.left
	elif Cargo.limit_of(r[2]):
		var cap:=Cargo.limit_of(r[2])
		var left := roundi(cap*(0.8+quality*0.2))
		left=mini(cap,left+station_allowance(r[1],false))
		left = mini(cap,left+durability_allowance(r[1],false))
		Cargo.post(r[2],inventory[r[2]]-1,{"left":left,"temper":roundi(quality*100)},cargo.pieces,encounter.durability,encounter.temper)
		finish_label += " · прочность %d"%left
	elif r[1]=="fire" or r[2]=="bait":
		finish_label += " · порций %d"%(workpiece.amount+extra_product(key))
	if workpiece.loss():finish_label += " · потеря 1"
	if workpiece.salvage_fiber():finish_label+=" · шнур +1"
	jobs.erase(key)
	offer_slot(r[2])
	var craft_xp:=skills.completed(key,r[1],quality,workpiece.steps.size(),workshop.label(key))
	finish_label += " · +%d опыта"%craft_xp
	# Renew builder practice through quality production. Never reward a
	# started job, a duplicate claim or a hand-made item in town.
	if craft_xp>=3 and quality>=.85 and r[1]!="hand":
		var facility:=Yard.grade(self,r[1])
		if facility:
			skills.award("building",facility,"builder","Оснастка мастерской")
			finish_label+=" · мастерская +%d"%facility
	return ""

func plot_action() -> String:
	var i := garden.index(position)
	if i<0:
		return "till"
	var plot := garden.plots[i]
	if not plot.crop:
		return "dig" if hand=="spade" else "sow"
	return "harvest" if plot.growth>=1 else "water"

func farm(action: String, crop: String) -> String:
	if depths.active:return "Нужна открытая почва"
	var p := position.round()
	var i := garden.index(p)
	match action:
		"till":
			if not garden.soil(island,site,p):
				return "Нужна свободная ровная земля"
			if needs_tool("hoe"):
				return needs_tool("hoe")
			var cost := labor("farm","hoe",4.0)
			if breath(cost):
				return breath(cost)
			vitals.exert(cost)
			garden.till(p, tool_use("hoe"))
		"sow":
			if not garden.plant(i,crop):
				return "Нет семян или грядка занята"
		"water":
			if not garden.water(i):
				return "Почва уже влажная"
			garden.network(i)
			if skills.rpg.rank("irrigate"):
				for axis: Vector2 in [Vector2.LEFT,Vector2.RIGHT,Vector2.UP,Vector2.DOWN]:
					garden.water(garden.index(p+axis))
		"harvest":
			if i>=0 and garden.plots[i].growth>=1:
				var plot := garden.plots[i]
				var problem := room(plot.crop,garden.yield_size(plot))
				if problem:
					return problem
			if not garden.harvest(i,inventory):
				return "Растение ещё растёт"
			skills.award("farm", 6)
		"dig":
			if i < 0 or garden.plots[i].crop != "":
				return "Можно убрать только пустую грядку"
			if needs_tool("spade"):
				return needs_tool("spade")
			var cost := labor("farm","spade",4.0)
			if breath(cost):
				return breath(cost)
			vitals.exert(cost)
			tool_use("spade")
			garden.plots.remove_at(i)
			garden.revision += 1
		_: return "Нет действия"
	return ""

func cast_error(bait: bool, point: Vector2=Vector2.INF, rig: String="plain") -> String:
	if visit:
		return "Здесь рыбалка запрещена" if not visit.rules.allowed("fish",visit.point()) else "Нет водоёма"
	if line.fish:
		return "Сначала завершите предыдущий заброс"
	if bait: rig="bait"
	if rig not in Angling.RIGS: return "Выберите оснастку"
	if rig!="plain" and inventory.get(rig,0)<=0:
		return "Нужно в сумке · "+ITEMS[rig]
	if needs_tool("rod"):
		return needs_tool("rod")
	if not regions.allowed("fish",position):
		return "В городе ловите рыбу с разрешённого причала"
	line.perks = skills.rpg.ranks
	line.skill = skills.effect("fish")
	if point==Vector2.INF:
		if not line.near_water(island,position):
			return "Найдите открытый берег"
		point = line.spot
	if not point.is_finite() or position.distance_to(point)>line.reach(workshop.grade("rod")):
		return "Слишком далеко от удочки"
	if position.distance_to(point)<0.8 or island.ground(point)>=-0.08:
		return "Направьте снасть в воду"
	if not site.reachable(position,point) or not regions.allowed("fish",point):
		return "Выберите открытый участок воды"
	for i in range(1,9):
		var p := position.lerp(point,i/9.0)
		if island.ground(p)>island.ground(position)+0.6:
			return "Берег преграждает путь"
	line.set_spot(island,point)
	return ""

func cast(bait: bool, point: Vector2=Vector2.INF, weather: int=0, rig: String="plain") -> String:
	if bait: rig="bait"
	var why := cast_error(bait,point,rig)
	if why:
		return why
	var climate := island.forecast(line.spot,clock,weather)
	line.coached = guide.active and guide.step in ["cast","hooked"]
	if not line.cast(island,position,clock,workshop.grade("rod"),bait,climate,rig):
		return "Подойдите к воде"
	cast_bonus(rig)
	return ""

func cast_bonus(rig:String)->void:
	line.margin += skills.effect("fish")*0.08+skills.rpg.bonus("aim")/100.0+skills.rpg.rank("line")*0.02
	if rig in ["bait","berry"] and not (skills.rpg.rank("baitsave") and line.casts%3==0):
		inventory[rig] -= 1

func reel(delta: float, active: bool, angle: float=0) -> int:
	var result := line.step(delta,active,angle)
	if result<0:
		cancel_fishing()
	return result

func cancel_fishing() -> void:
	if line.phase=="fight":
		tool_use("rod")
	if line.phase!="landed":
		line.close()

func decide_catch(keep: bool) -> String:
	if line.phase!="landed":
		return ""
	var kind := line.fish
	var text := "Улов" if keep else "Отпущена рыба"
	if keep:
		var overflow := {}
		if room(kind,1):
			overflow[kind]=1
			text = "Нет места · улов на берегу"
		else:
			inventory[kind] = inventory.get(kind,0)+1
		if line.clean:
			if room("scale",1):
				overflow.scale=1
				text+=" · чешуя на берегу"
			else:
				inventory.scale=inventory.get("scale",0)+1
				text+=" · чешуя +1"
		if overflow:encounter.loot.drop(position,overflow)
	if keep or not skills.rpg.rank("release"):
		tool_use("rod")
	discover(kind,"study",line.spot)
	if line.result(keep):
		skills.award("fish",5+Angling.SPECIES[kind][2])
	else:
		text += " · повторная поимка, без опыта"
	return "%s · %s, %d см"%[text,ITEMS[kind],line.length_cm]

var uses := 0

func tool_use(tool: String) -> int:
	var grade := workshop.grade(tool)
	if grade < 0 or hand!=tool:
		return 0
	warning = ""
	uses += 1
	if island.sample(uses,1,153)<wear_saving(tool):
		return Data.GRADES[grade].bonus
	var bonus := workshop.wear(tool)
	var left: int = workshop.tools[tool].left
	if not left:
		hand = "fists"
		warning = "Сломан инструмент · ремонт в рюкзаке"
	elif left <= Crafting.capacity(workshop.tools[tool]) * Balance.CRITICAL:
		warning = "Малая прочность · осталось %d"%left
	return bonus

func build_range() -> float:
	var radius:=4.5 + skills.effect("building") * 1.8 + skills.rpg.rank("survey")
	if skills.rpg.rank("ladder") and site.closest(position,["post"],2.5)>=0:radius+=.8
	if skills.rpg.rank("measure") and site.closest(position,["bench"])>=0:radius+=1
	if skills.rpg.rank("reach_arm") and site.closest(position,["press"])>=0:radius+=1.2
	return radius

func build_cost(kind: String) -> Dictionary:
	var price: Dictionary = Settlement.PIECES[kind][1].duplicate()
	var skill: String = {"base":"mason","forge":"yard","post":"beam","window":"stud","wall":"stud"}.get(kind,"")
	if skill and skills.rpg.rank(skill):
		var key := "stone" if kind in ["base","forge"] else "wood"
		price[key] -= 1
	var trade:String={"roof":"lath","door":"lintel","fence":"walling","chest":"rack","lab":"glass","press":"screw","furnace":"stove","bench":"joints"}.get(kind,"")
	if trade and skills.rpg.rank(trade):
		var material:="stone" if kind in ["lab","furnace"] else ("board" if kind=="press" else "wood")
		price[material]-=1
	if kind in ["forge","furnace"] and skills.rpg.rank("kiln") and site.closest(position,["base"],2.5)>=0:
		price.stone-=1
	if kind=="lab" and skills.rpg.rank("stone_sink") and site.closest(position,["furnace"])>=0:price.wood-=1
	return price

func effort_at(kind:String,p:Vector2)->float:
	var cost := labor("building","",6.0 if kind in ["base","forge","furnace"] else 3.0)
	if kind=="base" and skills.rpg.rank("corner") and site.closest(p,["base"],2.01)>=0:cost*=.5
	if kind in ["window","wall"] and skills.rpg.rank("stiles") and site.closest(p,["base"],1.01)>=0:cost*=.5
	if kind=="door" and skills.rpg.rank("hinge") and site.closest(p,["wall"],2.01)>=0:cost=0
	if kind=="floor" and skills.rpg.rank("paving") or kind=="fence" and skills.rpg.rank("railway") and site.closest(p,["fence"],2.01)>=0:cost=labor("building","",1)
	if kind=="roof" and skills.rpg.rank("crane"):
		cost = 0
	return cost

func construct(kind: String, p: Vector2, turn: int) -> String:
	if depths.active:return "Под землёй нельзя строить"
	if garden.conflict(kind,p,turn):
		return "Здесь грядка"
	var cost:=effort_at(kind,p)
	if breath(cost):
		return breath(cost)
	var reason := site.place(island, position, inventory, kind, p, turn, build_range(), build_cost(kind))
	if reason == "":
		vitals.exert(cost)
		skills.structure(site.parts.size() + camps.size())
	return reason

func update_temperature(weather: int) -> void:
	garden.forecast_mode=weather
	vitals.outfit(cargo.worn,cargo.mass(inventory,workshop.tools)*.001)
	if depths.active:
		vitals.climate(.25,1,0,false,true)
		return
	var covered := site.closest(position,["roof","camp"],1.4)>=0 or (sheltered() and not by_fire())
	vitals.climate(clock,island.ground(position),island.forecast(position,clock,weather),by_fire(),covered or not town.walk.room.is_empty())
	if vitals.temperature<16 and ecology.journal.warmth(self):vitals.temperature=minf(16,vitals.temperature+2)
	if vitals.temperature>24 and cargo.worn.has("head") and skills.rpg.rank("sun_hat"):vitals.temperature=maxf(24,vitals.temperature-4)
	if vitals.temperature<12 and cargo.worn.has("chest"):vitals.temperature+=3*skills.rpg.rank("quilt")
	if elixirs.power("hearth") and vitals.temperature<16:
		vitals.temperature=minf(16,vitals.temperature+3+4*elixirs.power("hearth"))

func eat(item: String) -> bool:
	if preload("res://modules/game/appraisal.gd").locked(self):return false
	var cooked := item in ["supper","stew","broth"]
	if not (cooked or item in ["radish","berry"]) or inventory.get(item,0)<=0:
		return false
	inventory[item] -= 1
	if cooked:
		meals += 3+skills.rpg.rank("ration")
		apply_stats()
	vitals.eat(cooked,item)
	if item=="broth":artisans.fed=90.
	var r := skills.rpg
	if cooked:
		vitals.water = minf(100,vitals.water+12*r.rank("stock"))
		vitals.stamina = minf(vitals.max_stamina,vitals.stamina+30*r.rank("carbs"))
		if item=="supper":
			meals+=r.rank("smoke")
			vitals.fatigue=maxf(0,vitals.fatigue-7*r.rank("salt"))
			vitals.health = minf(vitals.max_health,vitals.health+12*r.rank("fish_broth"))
		else:
			vitals.water=minf(100,vitals.water+8*r.rank("porridge"))
			vitals.chill=maxf(0,vitals.chill-.12*r.rank("bouillon"))
			vitals.fatigue = maxf(0,vitals.fatigue-12*r.rank("stewpot"))
	else:
		vitals.food = minf(100,vitals.food+10*r.rank("snack"))
		if item=="radish":vitals.stamina=minf(vitals.max_stamina,vitals.stamina+8*r.rank("pickle"))
		if item=="berry":
			vitals.heat=maxf(0,vitals.heat-.09*r.rank("sorbet"))
			vitals.water = minf(100,vitals.water+12*r.rank("tea"))
	Crafting.Schools.meal(vitals,item,r.ranks)
	vitals.health = minf(vitals.max_health,vitals.health+skills.rpg.bonus("vitality"))
	return true

func drink() -> bool:
	# Fresh water can be collected from shoreline springs.
	for i in 12:
		if island.ground(position+Vector2.RIGHT.rotated(i*TAU/12)*2.6)<0:
			vitals.water = 100
			vitals.heat=maxf(0,vitals.heat-.1*skills.rpg.rank("cold_spring"))
			if inventory.get("flask",0):
				var plan := inventory.duplicate()
				plan.flask -= 1
				plan.spring = plan.get("spring",0)+1
				if not cargo.problem(plan,workshop.tools):
					inventory.flask -= 1
					inventory.spring = inventory.get("spring",0)+1
			return true
	if inventory.get("spring",0) and vitals.water<100:
		var plan := inventory.duplicate()
		plan.spring -= 1
		plan.flask = plan.get("flask",0)+1
		if cargo.problem(plan,workshop.tools):return false
		inventory.spring -= 1
		inventory.flask = inventory.get("flask",0)+1
		vitals.water = minf(100,vitals.water+65+20*skills.rpg.rank("cork"))
		flask_effects()
		return true
	return false

func flask_effects()->void:
	if vitals.heat>0:vitals.stamina=minf(vitals.max_stamina,vitals.stamina+10*skills.rpg.rank("salt_tab"))
	vitals.heat=maxf(0,vitals.heat-.18*skills.rpg.rank("canteen"))

func rest_duration(sleeping:bool)->float:
	if not sleeping:return 2.5
	return 3.5-skills.rpg.rank("shelter_cot") if Yard.roof(self,position) else 5.

func bandage() -> String:
	if vitals.health<=0 or vitals.health>=vitals.max_health:return "Нет ран"
	if not inventory.get("wrap",0):return "Нужна повязка · шнур и ягоды"
	if vitals.treatment>0:return "Следующая перевязка через %d с"%ceili(vitals.treatment)
	var critical:=vitals.health<30
	inventory.wrap -= 1
	vitals.health = minf(vitals.max_health,vitals.health+26+7*skills.rpg.rank("linen"))
	vitals.treatment = 11 if critical and skills.rpg.rank("knots") else 15
	var r:=skills.rpg
	if not sheltered() and not town.walk.room and not depths.active:vitals.fatigue=maxf(0,vitals.fatigue-5*r.rank("trail_wrap"))
	if vitals.food>=65:vitals.health=minf(vitals.max_health,vitals.health+4*r.rank("field_medic"))
	if r.rank("camp_doctor") and Yard.roof(self,position):vitals.treatment=7
	if depths.active:vitals.stamina=minf(vitals.max_stamina,vitals.stamina+12*r.rank("below"))
	vitals.exert(4-3*skills.rpg.rank("restitch"))
	return ""

func advance_time(delta: float, moving: bool) -> void:
	if last_training_xp!=skills.rpg.experience:
		apply_stats()
	elixirs.advance(delta)
	skills.rpg.cooldown = maxf(0,skills.rpg.cooldown-delta)
	vitals.exertion = maxf(0,vitals.exertion-delta*[1.,1.15,1.25][elixirs.power("focus")])
	if not moving and not vitals.exertion and vitals.health>0:
		var regen := skills.rpg.bonus("endurance")+2*skills.rpg.rank("stride")
		if artisans.fed:regen+=3.
		if "feet" not in cargo.worn:regen+=1.5*skills.rpg.rank("tread")
		if depths.active:regen+=2*skills.rpg.rank("bivouac")
		if vitals.warm:
			if clock<.25 or clock>=.75:regen+=3*skills.rpg.rank("watch_fire")
			if skills.rpg.rank("hearthstone") and Yard.roof(self,position):regen+=4
		if (not vitals.mode or guide.protected_intro()) and not encounter.mode:
			regen += 9.0
		elif guide.protected_intro() and vitals.mode:
			regen += 8.0
		vitals.stamina = minf(vitals.max_stamina,vitals.stamina+delta*regen*vitals.regen())
	depths.advance(delta,position)
	contracts.advance(self,delta)
	market.advance(delta)
	artisans.advance(self,delta)
	encounter.loot.advance(delta)
	for part in site.parts:
		if part.lit:
			var burn:=delta
			if skills.rpg.rank("flue") and Yard.roof(self,part.at):burn*=.75
			if (clock<.25 or clock>=.75) and skills.rpg.rank("bank_fire"):burn*=.8
			part.fuel = maxf(0,part.fuel-burn)
			if not part.fuel:
				part.lit = false
				site.revision += 1
	recovery = maxf(0,recovery-delta)
	clock = fposmod(clock+delta/480.0,1.0)
	ecology.aggression = 0 if guide.protected_intro() else encounter.mode
	ecology.advance(delta,clock,position,site)
	garden.advance(delta*(1+skills.effect("farm")*0.4+skills.rpg.rank("soil")*0.1),clock,island)
	if not guide.protected_intro():
		vitals.advance(delta,moving)

func wear_saving(tool:String)->float:
	var preserve := skills.effect("craft")*0.25+0.1*skills.rpg.rank("brace")
	if tool=="axe" and skills.rpg.rank("field_whet"):preserve+=.16
	if tool=="pick":
		preserve += 0.25*skills.rpg.rank("wedge")
	return preserve

func durability_allowance(station:String,tool:bool)->int:
	if station=="hand" and tool:return 5*skills.rpg.rank("axle")
	if station=="forge" and not tool:return 3*skills.rpg.rank("harden")
	return 0
