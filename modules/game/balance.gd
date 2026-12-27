extends RefCounted

# 0 = loose, 1 = regular, 2 = large. Size follows the rendered style.
const CAMP := {"wood":2,"stone":1}
const LOOSE_RATIO := 0.18
const LARGE_FROM := 0.73
const WORK := [1,12,18]
const POWER := [1,3,4,6] # hands, wood, stone, reinforced
const RECOVERY := [1.15,0.94,0.85,0.77]
const XP := [0,3,5]
const YIELD := [1,4,6]
const CRITICAL := 0.2
const REPAIR := [{"wood":1},{"wood":1,"stone":1},{"board":1,"stone":1}]
const LEGACY_USES := [8,18,36]
const BONUS_CHANCE := 0.4

static func size_of(id: String, style: float) -> int:
	if id in ["-2,-2","0,-2"] or style < LOOSE_RATIO:
		return 0
	return 2 if style >= LARGE_FROM else 1

const GRADES := [
	{"name":"Деревянный", "uses":40, "bonus":1, "extra":{}},
	{"name":"Каменный", "uses":84, "bonus":2, "extra":{"stone":1}},
	{"name":"Усиленный", "uses":144, "bonus":3, "extra":{"board":1,"ingot":1}}
]
const FUEL_SECONDS := 120.0
const FUEL_MAX := 600.0
const PIECES := {
	"camp":["Лагерь",CAMP],
	"base": ["Фундамент", {"stone": 3}],
	"wall": ["Стена", {"wood": 2}],
	"floor": ["Пол", {"wood": 1}],
	"post":["Стойка с балкой", {"wood":2}],
	"roof": ["Крыша", {"wood": 2}],
	"door": ["Дверь", {"wood": 2}],
	"window": ["Окно", {"wood": 2}],
	"fence": ["Забор", {"wood": 2}],
	"chest": ["Сундук", {"wood": 2}],
	"lab": ["Лаборатория", {"wood": 2, "stone": 2}],
	"press": ["Винтовой пресс", {"board": 2, "copper_ring": 1}],
	"forge": ["Кузница", {"wood": 2, "stone": 4}],
	"furnace": ["Печь", {"wood": 1, "stone": 3}],
	"bench": ["Верстак", {"wood": 2, "stone": 1}],
	"fire": ["Костёр", {"wood": 1, "stone": 1}]
}
const RECIPES := {
	# Journeyman methods. These keys double as talent IDs. No old recipe
	# changes inputs, and the same product can still be traded or bought.
	"sm_cast":[{"copper":2,"wood":1},"furnace","copper_ring",5],
	"sm_ingot":[{"ore":3,"wood":1},"furnace","ingot",3],
	"sm_coal":[{"fine_iron":1,"wood":1,"resin":1},"furnace","steel",1],
	"sm_link":[{"fine_iron":1,"copper_ring":4,"wood":1},"forge","armor.mail",1],
	"en_split":[{"board":1},"bench","handle",2],
	"en_planks":[{"wood":2},"bench","board",5],
	"en_haft":[{"ash":1,"board":1,"sinew":1},"bench","ash_haft",3],
	"en_twist":[{"hide":1,"fiber":1},"bench","bag.pouch",1],
	"en_wax":[{"fiber":4,"resin":1},"bench","armor.cloak",1],
	"en_hook":[{"handle":1,"copper_ring":1,"fiber":1},"bench","rod",1,1],
	"en_tower":[{"board":2,"hide":1,"resin":1},"bench","tower",1],
	"ck_cream":[{"radish":2,"fat":1},"fire","stew",3],
	"ck_party":[{"meat":1,"radish":1,"wheat":1},"fire","stew",5],
	"ck_stock":[{"perch":1,"wheat":1},"fire","supper",3],
	"ck_bake":[{"mullet":1,"wheat":1,"fat":1},"fire","supper",5],
	"ck_compote":[{"berry":1,"wheat":1},"fire","stew",2],
	"ck_grain":[{"wood":1,"berry":1},"hand","bait",10],
	"ck_ember":[{"meat":1,"fat":1},"fire","stew",3],
	"ck_larder":[{"meat":2,"resin":1},"fire","stew",4],
	"al_gulf":[{"mullet":1,"shell":1},"lab","elixir.edge",1],
	"al_star":[{"trout":1,"moonstone":1},"lab","elixir.moon",1],
	"al_fir":[{"quartz":1,"resin":1},"lab","elixir.hearth",1],
	"al_focus":[{"radish":1,"scale":1},"lab","elixir.sap",1],
	"al_twin":[{"fat":1,"scale":2},"lab","elixir.edge",2],
	"al_triple":[{"quartz":3,"berry":4},"lab","elixir.sap",3],
	"al_surge":[{"fat":1,"wheat":1},"lab","elixir.tide",1],
	"al_dawn":[{"fat":2,"radish":3},"lab","elixir.hearth",2],
	"an_split":[{"berry":1,"fiber":1},"hand","bait",9],
	"an_pitch":[{"stone":1,"resin":1,"fiber":1},"bench","spinner",1],
	"steel":[{"ore":2,"wood":1,"quartz":1},"furnace","steel",1],
	"heartwood":[{"ash":1,"resin":1},"bench","heartwood",1],
	"temper_axe":[{"heartwood":1,"steel":1,"wood":1},"forge","axe",1,2],
	"brew_tide":[{"berry":1,"wheat":1},"lab","elixir.tide",1],
	"brew_hearth":[{"radish":1,"resin":1},"lab","elixir.hearth",1],
	"brew_edge":[{"fat":1,"scale":1},"lab","elixir.edge",1],
	"brew_river":[{"perch":1,"resin":1},"lab","elixir.edge",1],
	"brew_sap":[{"berry":2,"quartz":1},"lab","elixir.sap",1],
	"brew_moon":[{"moonfish":1,"resin":1},"lab","elixir.moon",1],
	"socket_axe":[{"handle":1,"ingot":1,"wood":1},"forge","axe",1,2],
	"ash_axe":[{"ash_haft":1,"ingot":1,"wood":1},"forge","axe",1,2],
	"ash_haft":[{"ash":1},"bench","ash_haft",2],
	"flux_iron":[{"ore":2,"wood":1,"stone":1},"furnace","fine_iron",2],
	"fine_axe":[{"handle":1,"fine_iron":1,"wood":1},"forge","axe",1,2],
	"fine_sword":[{"handle":1,"fine_iron":2,"wood":1},"forge","sword",1],
	"fine_greaves":[{"fine_iron":2,"wood":1},"forge","armor.greaves_iron",1],
	"batch_iron":[{"ore":2,"wood":1},"furnace","ingot",2],
	"copper":[{"copper_ore":1,"wood":1},"furnace","copper",1],
	"spinner":[{"copper_ring":1,"fiber":1},"bench","spinner",1],
	"copper_ring":[{"copper":1,"wood":1},"furnace","copper_ring",2],
	"handle":[{"ash":1},"bench","handle",2],
	"wood_handle":[{"wood":1},"bench","handle",1],
	"haft_axe":[{"stone":1,"handle":1,"fiber":1},"bench","axe",1,1],
	"bronze_pick":[{"copper_ring":1,"handle":1,"stone":1},"bench","pick",1,2],
	"moon_rod":[{"moonstone":1,"copper_ring":1,"ash":1},"bench","rod",1,2],
	"haft_sword":[{"handle":1,"ingot":2,"wood":1},"forge","sword",1],
	"ingot":[{"ore":1,"wood":1},"furnace","ingot",1],
	"bag.pouch":[{"fiber":3},"hand","bag.pouch",1],
	"bag.frame":[{"board":3,"fiber":4},"bench","bag.frame",1],
	"bag.satchel":[{"fiber":5,"board":1},"bench","bag.satchel",1],
	"bag.creel":[{"fiber":4,"wood":1},"bench","bag.creel",1],
	"armor.hood":[{"fiber":4},"bench","armor.hood",1],
	"armor.cloak":[{"fiber":6},"bench","armor.cloak",1],
	"armor.bracers":[{"hide":1},"bench","armor.bracers",1],
	"armor.pauldrons_leather":[{"hide":2},"bench","armor.pauldrons_leather",1],
	"armor.cuirass_leather":[{"hide":3},"bench","armor.cuirass_leather",1],
	"armor.greaves_iron":[{"ingot":2,"wood":1},"forge","armor.greaves_iron",1],
	"boots":[{"hide":1,"fiber":1},"bench","boots",1],
	"game_stew":[{"meat":1},"fire","stew",1],
	"grain_bait":[{"wheat":1},"hand","bait",8],
	"berry_bait":[{"berry":1},"hand","bait",6],
	"stew":[{"radish":1,"wheat":1},"fire","stew",2],
	"roe":[{"perch":1},"hand","bait",7],
	"crystal_hook":[{"quartz":1,"wood":1},"furnace","bait",12],
	"glue":[{"resin":1,"wood":1},"bench","board",3],
	"shell_bait":[{"shell":1},"hand","bait",5],
	"board":[{"wood":1},"bench","board",2],
	"flask":[{"wood":2,"resin":1},"hand","flask",1],
	"wrap":[{"fiber":2,"berry":1},"hand","wrap",1],
	"fiber":[{"wood":1},"hand","fiber",3],
	"bait":[{"fiber":1},"hand","bait",4]
}
