extends RefCounted

# 0 = loose, 1 = regular, 2 = large. Size follows the rendered style.
const CAMP := {"wood":2,"stone":1}
const LOOSE_RATIO := 0.18
const LARGE_FROM := 0.73
const WORK := [1,12,18]
const POWER := [1,3,4,6] # hands, wood, stone, reinforced
const RECOVERY := [1.15,0.94,0.85,0.77]
const XP := [0,3,5]
const YIELD := [1,2,3]
const BONUS_CHANCE := 0.4

static func size_of(id: String, style: float) -> int:
	if id in ["-2,-2","0,-2"] or style < LOOSE_RATIO:
		return 0
	return 2 if style >= LARGE_FROM else 1

const GRADES := [
	{"name":"Деревянный", "uses":8, "bonus":1, "extra":{}},
	{"name":"Каменный", "uses":18, "bonus":2, "extra":{"stone":1}},
	{"name":"Усиленный", "uses":36, "bonus":3, "extra":{"board":1,"stone":1}}
]
const PIECES := {
	"base": ["Фундамент", {"stone": 2}],
	"wall": ["Стена", {"wood": 2}],
	"floor": ["Пол", {"wood": 1}],
	"roof": ["Крыша", {"wood": 2}],
	"door": ["Дверь", {"wood": 2}],
	"window": ["Окно", {"wood": 2}],
	"fence": ["Забор", {"wood": 1}],
	"chest": ["Сундук", {"wood": 2}],
	"bench": ["Верстак", {"wood": 1, "stone": 1}],
	"fire": ["Костёр", {"wood": 1, "stone": 1}]
}
const RECIPES := {
	"game_stew":[{"meat":1},"fire","stew",1],
	"grain_bait":[{"wheat":1},"hand","bait",8],
	"berry_bait":[{"berry":1},"hand","bait",6],
	"stew":[{"radish":1,"wheat":1},"fire","stew",2],
	"roe":[{"perch":1},"hand","bait",7],
	"crystal_hook":[{"quartz":1},"bench","bait",12],
	"glue":[{"resin":1,"wood":1},"hand","board",3],
	"shell_bait":[{"shell":1},"hand","bait",5],
	"board":[{"wood":1},"bench","board",2],
	"fiber":[{"wood":1},"hand","fiber",3],
	"bait":[{"fiber":1},"hand","bait",4]
}
