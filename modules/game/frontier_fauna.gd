extends RefCounted
## Generation 1. Slots represent territories, not individual loaded chunks.
## Append future habitats in a new version. Never move saved population IDs.
const Land := preload("res://modules/world/frontier.gd")
const TERRITORIES := [
	["sentinel",Land.RUIN+Vector2(0,3)],
	["elder",Vector2(-145,15)],
	["borer",Vector2(-129,-59)],
	["ooze",Vector2(-113,17)],
	["revenant",Vector2(-151,-158)],
	["deer",Vector2(-128,-9)],["deer",Vector2(-246,43)],["deer",Vector2(-283,111)],
	["deer",Vector2(-242,203)],["deer",Vector2(-154,66)],["deer",Vector2(-191,-71)],
	["rabbit",Vector2(-77,13)],["fox",Vector2(-175,21)],["wolf",Vector2(-211,71)],
	["boar",Vector2(-282,138)],["rabbit",Vector2(-120,136)],
	["ooze",Vector2(-184,193)],["borer",Vector2(-279,-122)],
	["revenant",Vector2(-340,-176)],["elder",Vector2(-237,99)],
	["bandit",Vector2(-117,-5)],["bandit",Vector2(-137,-21)],["bandit",Vector2(-195,8)]]
# New cohorts on the ore route, ridge and lake. No extra unique or
# elite rolls. Far regions remain dormant under the existing AI budget.
const TRAILS := [
	["fox",Vector2(-74,-7)],["rabbit",Vector2(-88,-14)],
	["boar",Vector2(-118,34)],["wolf",Vector2(-148,-9)],
	["ooze",Vector2(-99,23)],["deer",Vector2(-114,-27)],
	["boar",Vector2(-128,-36)],["borer",Vector2(-142,-47)],
	["fox",Vector2(-174,-36)],["rabbit",Vector2(-165,12)],
	["elder",Vector2(-203,35)],["wolf",Vector2(-187,-59)],
	["deer",Vector2(-92,-68)],["boar",Vector2(-213,-20)],
	["borer",Vector2(-194,-116)],["revenant",Vector2(-143,-178)],
	["deer",Vector2(-408,38)],["fox",Vector2(-366,117)],
	["boar",Vector2(-517,-76)],["wolf",Vector2(-603,-115)],
	["borer",Vector2(-773,96)],["deer",Vector2(-655,198)],
	["elder",Vector2(-690,304)],["ooze",Vector2(-401,254)]]
# Wet meadow, inlet, orchard just outside the patrol, dark forest and
# highland ravines. Leave the ferry, main path and dungeon doors clear.
const HAVENS := [
	["rabbit",Vector2(-72,5)],["deer",Vector2(-83,-6)],
	["rabbit",Vector2(-89,15)],["deer",Vector2(-95,19)],
	["deer",Vector2(-94,21)],["fox",Vector2(-112,11)],
	["boar",Vector2(-119,17)],["rabbit",Vector2(-116,-5)],
	["deer",Vector2(-129,-11)],["fox",Vector2(-139,4)],
	["wolf",Vector2(-148,-12)],["revenant",Vector2(-158,-11)],
	["deer",Vector2(-67,-82)],["rabbit",Vector2(-66,-76)],
	["boar",Vector2(-79,-92)],["deer",Vector2(-120,-47)],
	["borer",Vector2(-131,-76)],["rabbit",Vector2(-138,-65)],
	["deer",Vector2(-146,-53)],["fox",Vector2(-150,-33)],
	["revenant",Vector2(-171,-43)],["ooze",Vector2(-183,28)],
	["wolf",Vector2(-223,78)],["rabbit",Vector2(-236,93)]]
const BANDIT_CHANCE := .135
const ALBINO_CHANCE := .025
const REGIONAL_CHANCE := .26
const ELITE_CHANCE := .018
const UNIQUE_CHANCE := .012
const ROLES := {
	"sentinel":{"hp":7,"reach":2.25,"delay":1.18,"damage":21,"speed":1.12,"range":4.6,"loot":{"stone":3,"heart_shard":1}},
	"elder":{"hp":6,"reach":1.9,"delay":1.08,"damage":15,"speed":1.41,"range":0.0,"loot":{"ash":2,"resin":2}},
	"borer":{"hp":5,"reach":1.42,"delay":.72,"damage":13,"speed":3.15,"range":6.1,"loot":{"copper_ore":2,"fang":1}},
	"ooze":{"hp":3,"reach":1.26,"delay":.95,"damage":9,"speed":1.96,"range":3.7,"loot":{"resin":1,"bait":2}},
	"revenant":{"hp":5,"reach":2.04,"delay":.78,"damage":16,"speed":2.46,"range":6.8,"loot":{"bone":2,"heart_shard":1}},
	"bandit":{"hp":4,"reach":1.83,"delay":.73,"damage":14,"speed":2.32,"range":5.7,"loot":{"fiber":2,"dagger":1}}}
const NOTES := {
	"sentinel":"Охраняет каменные развалины. Тяжёлый замах даёт время отступить. Не преследует далеко.",
	"elder":"Мирный хранитель рощ. Защищается только в ответ на удар.",
	"borer":"Охотится на кряжах. После разгона бросается прямо на цель.",
	"ooze":"Обитает у воды. Перемещается короткими рывками, замирая между прыжками.",
	"revenant":"Днём дремлет в высокогорье. Ночью преследует зашедших на его территорию.",
	"bandit":"Редко встречается на дальних дорогах. Заходит сбоку и отступает после тяжёлой раны."}

static func sites(world: RefCounted) -> Array:
	var result := []
	var sites := TERRITORIES+TRAILS if world.version>=4 else TERRITORIES
	if world.version>=5:
		sites=sites+HAVENS
	for id in sites.size():
		var kind: String = sites[id][0]
		if kind=="bandit" and world.sample(id,1,811)>=BANDIT_CHANCE:
			continue
		var anchor: Vector2 = sites[id][1]
		for i in 36:
			var p := anchor+Vector2.RIGHT.rotated(world.sample(id,i,812)*TAU)*(.45+.16*i)
			# Home selection cannot depend on which resource chunks are loaded.
			if world.land.protected(p) or world.land.obstruction(p,.45) or world.ground(p)<.34 or world.land.region(p)!=world.land.region(anchor):
				continue
			# For the new habitats only, test the deterministic resource
			# positions without forcing or pinning a streaming chunk.
			if id>=TERRITORIES.size()+TRAILS.size():
				if world.land.road(p)<2.6:continue
				var blocked := false
				for row:Array in world.land.deposits(world,world.chunk_at(p)):
					if p.distance_squared_to(row[0])<1.3:blocked=true
				for other:Array in result:
					if p.distance_squared_to(other[1])<2.25:blocked=true
				if blocked:continue
			var variant := "common"
			var elite := false
			if id<TERRITORIES.size() and kind=="deer":
				var roll: float = world.sample(id,0,813)
				# One unique candidate per world. Albino colour has no combat bonus.
				if id==7 and world.sample(id,0,814)<UNIQUE_CHANCE:
					variant = "unique"
				elif roll<ALBINO_CHANCE:
					variant = "albino"
				elif roll<ALBINO_CHANCE+REGIONAL_CHANCE:
					variant = "regional"
				else:
					elite = world.sample(id,0,815)<ELITE_CHANCE
			elif id<TERRITORIES.size() and kind in ROLES:
				elite = world.sample(id,0,815)<ELITE_CHANCE
			result.append([kind,p,variant,elite])
			break
	return result
