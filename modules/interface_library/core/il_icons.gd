class_name ILIcons
extends RefCounted
## Icon registry: game id -> Texture2D.
##
##   ILIcons.get_icon(&"wood")              item by its catalog id
##   ILIcons.tool(&"axe", 2)                tool + Codex grade (0 wooden, 1 stone, 2 reinforced)
##   ILIcons.resolve("axe2")                Codex recipe / bag keys work too
##   ILIcons.piece(&"wall"), skill(&"fish"), need(&"water"), action(&"chop"), outfit(&"miner"),
##   ILIcons.station(&"bench"), weapon(&"sword", &"iron")
##
## Icons are 128x128 PNG files with a transparent background and a dark outline baked in,
## stored under icons/<category>/<id>.png. Textures load lazily and are cached; call
## clear_cache() when leaving a screen that showed many of them. An unknown id returns the
## "unknown" icon (never null), so a new item never crashes the inventory.

const ROOT := "res://modules/interface_library/icons/"
const UNKNOWN := &"unknown"
const SIZE := 128

const TOOL_IDS := {&"axe": &"axe", &"pick": &"pick", &"pickaxe": &"pick", &"spade": &"spade", &"shovel": &"spade",
	&"hoe": &"hoe", &"rod": &"rod", &"fishing_rod": &"rod"}

static var _cache := {}


static func has_icon(id: StringName) -> bool:
	return ILIconDB.all().has(resolve(id))


## Turns any game key into an icon id: aliases, "axe2" / "axe" recipe keys, "fish" -> skill etc.
## Returns UNKNOWN when nothing matches.
static func resolve(key: Variant) -> StringName:
	var id := StringName(str(key))
	var db := ILIconDB.all()
	if db.has(id):
		return id
	if ILIconDB.ALIASES.has(id):
		return ILIconDB.ALIASES[id]
	var s := String(id)
	# tool keys: "axe", "axe2", "axe_2", "tool_axe"
	var head := s.trim_suffix("_").rstrip("0123456789").trim_suffix("_").trim_prefix("tool_")
	if TOOL_IDS.has(StringName(head)):
		var grade := 0
		var tail := s.substr(s.rstrip("0123456789").length())
		if tail != "":
			grade = clampi(int(tail), 0, 2)
		return StringName("tool_%s_%d" % [TOOL_IDS[StringName(head)], grade])
	for prefix in ["piece_", "skill_", "need_", "action_", "outfit_", "station_"]:
		if db.has(StringName(prefix + s)):
			return StringName(prefix + s)
	return UNKNOWN


static func path_of(id: StringName) -> String:
	var r := resolve(id)
	if r == UNKNOWN:
		return ROOT + "unknown.png"
	return ROOT + "%s/%s.png" % [ILIconDB.all()[r].category, r]


static func get_icon(id: Variant) -> Texture2D:
	var r := resolve(id)
	if _cache.has(r):
		return _cache[r]
	var tex := _load(path_of(r))
	if tex == null and r != UNKNOWN:
		tex = get_icon(UNKNOWN)
	_cache[r] = tex
	return tex


static func item(id: StringName) -> Texture2D:
	return get_icon(id)


static func tool(tool_id: StringName, grade := 0) -> Texture2D:
	return get_icon(StringName("tool_%s_%d" % [TOOL_IDS.get(tool_id, tool_id), clampi(grade, 0, 2)]))


static func piece(kind: StringName) -> Texture2D:
	return get_icon(StringName("piece_" + kind))


static func station(id: StringName) -> Texture2D:
	return get_icon(StringName("station_" + id))


static func skill(id: StringName) -> Texture2D:
	return get_icon(StringName("skill_" + id))


static func need(id: StringName) -> Texture2D:
	return get_icon(StringName("need_" + id))


static func action(id: StringName) -> Texture2D:
	return get_icon(StringName("action_" + id))


static func outfit(id: StringName) -> Texture2D:
	return get_icon(StringName("outfit_" + id))


static func weapon(kind: StringName, material: StringName = &"iron") -> Texture2D:
	return get_icon(StringName("weapon_%s_%s" % [kind, material]))


## Russian display name ("" for unknown ids).
static func name_of(id: Variant) -> String:
	var r := resolve(id)
	return ILIconDB.all()[r].name if r != UNKNOWN else ""


static func category_of(id: Variant) -> StringName:
	var r := resolve(id)
	return ILIconDB.all()[r].category if r != UNKNOWN else &""


## Default quality index (0 common .. 4 legendary) for frames; see ILStyle.QUALITY.
static func quality_of(id: Variant) -> int:
	var r := resolve(id)
	return ILIconDB.all()[r].quality if r != UNKNOWN else 0


static func list(category: StringName = &"") -> Array[StringName]:
	var out: Array[StringName] = []
	for id: StringName in ILIconDB.all():
		if category == &"" or ILIconDB.all()[id].category == category:
			out.append(id)
	return out


static func categories() -> Array[StringName]:
	var out: Array[StringName] = []
	for c: StringName in ILIconDB.CATEGORIES:
		out.append(c)
	return out


static func clear_cache() -> void:
	_cache.clear()


static func cache_size() -> int:
	return _cache.size()


static func _load(path: String) -> Texture2D:
	if ResourceLoader.exists(path):
		return load(path) as Texture2D
	# fallback for tools and sandboxes that never imported the PNG files
	if FileAccess.file_exists(path):
		var img := Image.load_from_file(path)
		if img != null and not img.is_empty():
			img.generate_mipmaps()
			return ImageTexture.create_from_image(img)
	return null
