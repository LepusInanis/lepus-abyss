extends RefCounted

const Journey := preload("res://modules/game/journey.gd")
const VERSION := 16
var path: String
var recovered: bool = false
var checked_path := ""
var unsupported: bool = false

func _init(filename: String = "user://island.json") -> void:
	path = ProjectSettings.globalize_path(filename)

func exists() -> bool:
	return FileAccess.file_exists(path) or FileAccess.file_exists(path + ".bak")

static func serialize(game: Journey) -> String:
	var surface:=game.depths.entrance if game.depths.active else game.position
	var locations := []
	for p in game.camps:
		locations.append([p.x, p.y])
	var record := {
		"contracts":game.contracts.encode(),
		"origin":game.origin.encode(),
		"market":game.market.encode(),
		"artisans":game.artisans.encode(),
		"tool_high":game.workshop.counter,
		"areas":game.island.discoveries.keys(),
		"pins":game.island.flags.map(func(point:Vector2)->Array:return [point.x,point.y]),
		"benchwork":game.encode_jobs(),"angling":game.line.encode(),
		"visit": game.visit.encode() if game.visit else (game.town.encode() if game.town.walk.room else null),
		"version": VERSION, "identity":game.identity.encode(), "cargo":game.cargo.encode(game.inventory,game.workshop.tools), "clearing": game.island.prepared, "generator": game.island.version, "seed": game.island.key,
		"regions":game.regions.encode(), "observed":game.observed, "techniques":game.techniques.slots,"hotbar":game.hotbar, "loot":game.encounter.loot.encode(), "durability":game.encounter.durability, "weapon":game.hand, "work":game.work, "guide": game.guide.encode(), "lessons":game.guide.journal(), "look": game.look, "depths":game.depths.encode(game.position),"wildlife": (game.depths.surface if game.depths.active else game.ecology).encode(),
		"combat":[game.encounter.practice,game.encounter.temper],"exposure":game.vitals.exposure(),"vitals": game.vitals.encode(), "encounters": game.encounter.mode,
		"position": [surface.x,surface.y], "time": game.clock,
		"items": game.inventory, "removed": game.removed, "camps": locations, "parts": game.site.encode(), "tools": game.workshop.tools,
		"garden": game.garden.encode(), "casts": game.line.casts, "meals": game.meals,
		"skills": game.skills.encode(), "uses": game.uses
	}
	return JSON.stringify(record, "", true, true)

func write(game: Journey) -> Error:
	if unsupported:
		return ERR_UNAVAILABLE
	var data := serialize(game)
	if data.to_utf8_buffer().size() > 4194304:
		return ERR_OUT_OF_MEMORY
	if not recovered and FileAccess.file_exists(path + ".bak") and read_text(path) == data:
		return OK
	var tmp := path + ".tmp"
	var file := FileAccess.open(tmp, FileAccess.WRITE)
	if not file:
		return FileAccess.get_open_error()
	file.store_string(data)
	file.flush()
	var error := file.get_error()
	file.close()
	if error != OK or FileAccess.get_file_as_string(tmp) != data:
		return ERR_FILE_CANT_WRITE
	var source:=path+".bak" if recovered else path
	var backup:=path+".pre16"
	if (checked_path!=path or recovered) and FileAccess.file_exists(source):
		var previous:=read_text(source)
		var prev:Variant=JSON.parse_string(previous)
		if prev is Dictionary and number(prev.get("version")) and prev.version==14:backup=path+".pre15"
		if prev is Dictionary and number(prev.get("version")) and prev.version==13:backup=path+".pre14"
		if prev is Dictionary and number(prev.get("version")) and prev.version==12:backup=path+".pre13"
		if prev is Dictionary and number(prev.get("version")) and prev.version<12:backup=path+(".pre10" if prev.version<10 else (".pre11" if prev.version==10 else ".pre12"))
		if prev is Dictionary and number(prev.get("version")) and prev.version<VERSION and not FileAccess.file_exists(backup):
			if DirAccess.copy_absolute(source,backup+".tmp")!=OK or read_text(backup+".tmp")!=previous:return ERR_FILE_CANT_WRITE
			if DirAccess.rename_absolute(backup+".tmp",backup)!=OK:return ERR_FILE_CANT_WRITE
	if FileAccess.file_exists(path) and not recovered:
		error = DirAccess.rename_absolute(path, path + ".bak")
		if error != OK:
			return error
	error = DirAccess.rename_absolute(tmp, path)
	if error == OK:
		checked_path=path
		recovered = false
	return error

func read_game() -> Journey:
	checked_path=""
	unsupported = false
	recovered = false
	var game := decode(path)
	if not game and not unsupported:
		game = decode(path + ".bak")
		recovered = game != null
	return game

func number(v: Variant) -> bool:
	return (v is float or v is int) and is_finite(v)

func coords(v: Variant) -> bool:
	return v is Array and v.size() == 2 and number(v[0]) and number(v[1]) \
		and v[0]>= -1068 and v[0]<=48 and absf(v[1])<=504

static func read_text(source: String, limit: int = 4194304) -> String:
	var file := FileAccess.open(source, FileAccess.READ)
	if not file or file.get_length() <= 0 or file.get_length() > limit:
		return ""
	var bytes := file.get_buffer(file.get_length())
	if bytes.size() != file.get_length() or bytes.size() > limit or bytes.has(0):
		return ""
	var result := bytes.get_string_from_utf8()
	return result if result.to_utf8_buffer() == bytes else ""

func decode(source: String) -> Journey:
	return decode_text(read_text(source))

func decode_text(data: String) -> Journey:
	if data.is_empty() or data.to_utf8_buffer().size() > 4194304:
		return null
	var json := JSON.new()
	if json.parse(data) != OK or not json.data is Dictionary:
		return null
	var d: Dictionary = json.data
	if not d.has_all(["version", "generator"]):
		return null
	if not number(d.version) or not number(d.generator):
		return null
	if d.version!=floorf(d.version) or d.version<1 or d.version>VERSION or d.generator!=floorf(d.generator) or d.generator<1 or d.generator>Journey.Island.VERSION:
		unsupported = true
		return null
	if not d.has_all(["seed", "position", "time", "items", "removed", "camps"]):
		return null
	if not d.seed is String or d.seed.length() > 48 or d.seed.is_empty() or not coords(d.position):
		return null
	if not number(d.time) or d.time < 0 or d.time >= 1 or not d.items is Dictionary:
		return null
	if not d.removed is Array or not d.camps is Array or d.camps.size() > 576:
		return null
	if d.removed.size() > 65536 or d.seed.contains("\n") or d.seed.contains("\r"):
		return null
	if d.version >= 2 and not d.has_all(["parts","tools","garden","casts","meals","skills","uses"]):
		return null
	if d.version>=5 and not d.get("clearing") is bool:
		return null
	if d.generator>=3 and d.version<5:
		return null
	var game := Journey.new(d.seed,int(d.generator),d.get("clearing",false) if d.version>=5 else false)
	if d.version>=11:
		if not game.origin.restore(d.get("origin")):return null
		if not game.contracts.restore(d.get("contracts")):return null
		game.inventory.clear()
	else:
		game.origin.settled = true
	if d.version >= 4:
		if not game.guide.restore(d.get("guide")):
			return null
		if d.version>=9 and d.has("lessons") and not game.guide.read_journal(d.lessons):
			return null
	else:
		# Existing players can start lessons explicitly. Keep v3 needs and hunting.
		game.guide.enabled = true
	if d.version >= 3:
		if not d.has_all(["vitals","wildlife","encounters"]):
			return null
		if not d.get("look") is Array or d.look.size() != 3:
			return null
		for i in 3:
			var v: Variant = d.look[i]
			if not number(v) or v != floorf(v) or v < 0 or v >= [5,7,3][i]:
				return null
			game.look[i] = int(v)
		var mode: Variant = d.encounters
		if not number(mode) or mode != floorf(mode) or mode<0 or mode>2:
			return null
		game.encounter.mode = int(mode)
		if not game.vitals.restore(d.vitals) or (d.version>=12 and not game.vitals.resume_exposure(d.get("exposure"))):
			return null
		if not game.ecology.restore(d.wildlife,d.version<12):
			return null
	if not d.items.has_all(["wood","stone"]) or not game.workshop.restore(d.get("tools", {}),d.version<5):
		return null
	for key: String in d.items:
		if not Journey.ITEMS.has(key):
			return null
		var count: Variant = d.items.get(key)
		if not number(count) or count < 0 or count > 100000 or floorf(count) != count:
			return null
		game.inventory[key] = int(count)
	if d.version>=7:
		if d.version>=9 and (not d.get("identity") is Dictionary or not d.identity.has("style")):
			return null
		if d.version>=12 and not game.encounter.training(d.get("combat"),game.inventory):return null
		if not game.identity.restore(d.get("identity")):
			return null
		if (d.version<11 and not d.items.has("bag.field")) or not game.cargo.restore(d.get("cargo"),game.inventory,game.workshop.tools):
			return null
	else:
		game.cargo.sync(game.inventory,game.workshop.tools)
	if d.version>=6:
		var species: Variant = d.get("observed",[])
		if not species is Array or species.size()>preload("res://modules/game/encyclopedia.gd").NAMES.size():
			return null
		for kind: Variant in species:
			if not kind is String or kind in game.observed or kind not in preload("res://modules/game/encyclopedia.gd").NAMES:
				return null
			game.observed.append(kind)
		if d.has("regions") and not game.regions.restore(d.regions,game.observed):
			return null
		if not game.encounter.loot.restore(d.get("loot",{"serial":0.0,"rows":{}})):
			return null
		if not d.get("durability") is Dictionary:
			return null
		for key: String in d.durability:
			var life: Variant = d.durability[key]
			if not Journey.Data.Arsenal.LIFE.has(key) or game.inventory.get(key,0)<1:
				return null
			if not number(life) or life!=floorf(life) or life<1 or life>Journey.Data.Arsenal.LIFE[key]:
				return null
			game.encounter.durability[key] = int(life)
	for key: String in ["casts","meals"]:
		var n: Variant = d.get(key,0)
		if not number(n) or n < 0 or n > 2147483647 or n != floorf(n):
			return null
	if d.version>=4:
		if not d.get("weapon") is String or (d.weapon!="fists" and not game.equip(d.weapon)):
			return null
	if d.version>=6 and d.has("hotbar"):
		if not d.hotbar is Array or d.hotbar.size()!=Journey.SLOT_COUNT:
			return null
		for i in Journey.SLOT_COUNT:
			var item: Variant = d.hotbar[i]
			if not item is String or (item!="" and (item in game.hotbar or not game.assign_slot(i,item))):
				return null
	else:
		game.offer_slot(game.hand)
		for item in game.equipment():
			game.offer_slot(item)
	game.line.casts = int(d.get("casts",0))
	game.meals = int(d.get("meals",0))
	game.position = Vector2(d.position[0], d.position[1])
	game.clock = d.time
	for id: Variant in d.removed:
		if not id is String or not game.island.erase(id):
			return null
		game.removed.append(id)
		if game.island.distant.size()>64:game.island.prune(Vector2i.ZERO)
	if d.version>=4:
		if not d.get("work") is Dictionary or d.work.size()>4096:
			return null
		for id: String in d.work:
			var value: Variant = d.work[id]
			if not game.island.resolve_resource(id) or not number(value) or value!=floorf(value):
				return null
			if value<1 or value>=Journey.Balance.WORK[game.size_of(id)]:
				return null
			game.work[id] = int(value)
			if game.island.distant.size()>64:game.island.prune(Vector2i.ZERO)
	for p: Variant in d.camps:
		if not coords(p) or game.add_camp(Vector2(p[0], p[1])).is_empty():
			return null
	if d.version >= 2 and not game.site.restore(d.get("parts"), game.island, game.position):
		return null
	if not Journey.Parcel.validate(game,d.get("tool_high",0)):
		return null
	if d.has("skills") and not game.skills.restore(d.skills):
		return null
	game.garden.perks=game.skills.rpg.ranks
	if d.has("garden") and not game.garden.restore(d.garden, game.island, game.site):
		return null
	if d.version>=15 and not game.techniques.restore(game,d.get("techniques")):return null
	if d.version>=10 and not game.restore_jobs(d.get("benchwork")):
		return null
	game.apply_stats()
	game.skills.record = maxi(game.skills.record, game.camps.size() + game.site.parts.size())
	var uses: Variant = d.get("uses",0)
	if not number(uses) or uses != floorf(uses) or uses < 0 or uses > 1e15:
		return null
	game.uses = int(uses)
	if d.version>=8:
		if not d.has("visit"):
			return null
		if d.visit!=null:
			var origin:=Journey.District.restore(d.visit)
			if not origin:return null
			if origin.walk.open_world:
				if not origin.city or not origin.walk.room or game.position.distance_to(game.island.land.CITY+origin.point())>.0001:return null
				origin.bind(game.island.land)
				game.town=origin
				game.island.town=origin
				game.direction=origin.facing
			else:
				if game.guide.protected_intro() or game.vitals.health<=0:return null
				if d.version>=10 and game.position.distance_to(game.island.land.GATE)>2.6:return null
				if not game.town.migrate(origin):return null
				game.position=game.island.land.CITY+game.town.point()
				game.direction=game.town.facing
	game.town.align(game.position)
	game.contracts.mark(game)
	if d.version>=10:
		if not game.market.restore(d.get("market"),d.version<11,d.version>=13,d.version>=14,d.version>=15,d.has("artisans")):return null
		if not d.get("areas") is Array or d.areas.size()>Journey.Island.Land.NAMES.size():return null
		for key:Variant in d.areas:
			if not key is String or str(key.to_int())!=key or key.to_int()<0 or key.to_int()>=Journey.Island.Land.NAMES.size():return null
			game.island.discoveries[key]=true
	if d.has("artisans"):
		if not game.artisans.restore(game,d.artisans):return null
	elif d.version>=16:return null
	else:
		for key:String in Journey.Data.Folio.INHERITED:game.artisans.known[key]=true
	if d.has("pins"):
		if not d.pins is Array or d.pins.size()>32:return null
		for pin:Variant in d.pins:
			if not coords(pin):return null
			var point:=Vector2(pin[0],pin[1])
			if point in game.island.flags:return null
			game.island.flags.append(point)
	if d.version>=10 and d.has("angling"):
		if not game.line.restore(d.angling,game.island,game.position):
			return null
		if game.line.fish and (game.hand!="rod" or game.visit or game.line.casts<1 or game.vitals.health<=0):
			return null
	game.island.focus=Vector2i.MAX
	game.island.stream_around(game.position)
	if not game.island.clear_at(game.position, Journey.RADIUS):
		return null
	if d.version>=12 and not game.depths.restore(game,d.get("depths")):return null
	if not game.contracts.compatible(game):return null
	return game
