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
	for id in TERRITORIES.size():
		var kind: String = TERRITORIES[id][0]
		if kind=="bandit" and world.sample(id,1,811)>=BANDIT_CHANCE:
			continue
		var anchor: Vector2 = TERRITORIES[id][1]
		for i in 36:
			var p := anchor+Vector2.RIGHT.rotated(world.sample(id,i,812)*TAU)*(.45+.16*i)
			# Home selection cannot depend on which resource chunks are loaded.
			if Land.protected(p) or Land.obstruction(p,.45) or world.ground(p)<.34 or Land.region(p)!=Land.region(anchor):
				continue
			var variant := "common"
			var elite := false
			if kind=="deer":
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
			elif kind in ROLES:
				elite = world.sample(id,0,815)<ELITE_CHANCE
			result.append([kind,p,variant,elite])
			break
	return result
