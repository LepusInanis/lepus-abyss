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
	"marmot":{"hp":6,"reach":1.0,"delay":0.66,"damage":4,"speed":2.8,"range":0.0,"loot":{"hide":1,"bone":1},"style":"flee","sound":"cloth"},
	"ibex":{"hp":19,"reach":2.7,"delay":0.89,"damage":17,"speed":2.6,"range":0.0,"loot":{"horn":2,"hide":1},"style":"ram","sound":"bark"},
	"crane":{"hp":9,"reach":2.0,"delay":0.55,"damage":6,"speed":3.3,"range":0.0,"loot":{"feather":4,"sinew":1},"style":"flee","sound":"bird"},
	"marten":{"hp":10,"reach":1.1,"delay":0.42,"damage":6,"speed":3.5,"range":0.0,"loot":{"hide":1,"fang":1},"style":"flank","sound":"bark"},
	"tortoise":{"hp":20,"reach":1.4,"delay":1.12,"damage":11,"speed":0.74,"range":0.0,"loot":{"shell":3,"scale":2},"style":"brace","sound":"step"},
	"lynx":{"hp":27,"reach":3.4,"delay":0.77,"damage":16,"speed":3.18,"range":5.2,"loot":{"hide":1,"fang":2},"style":"ambush","sound":"growl"},
	"heron":{"hp":15,"reach":2.5,"delay":0.68,"damage":10,"speed":2.3,"range":2.7,"loot":{"feather":2,"bait":3},"style":"pike","sound":"bird"},
	"stagbug":{"hp":23,"reach":2.9,"delay":0.96,"damage":16,"speed":1.8,"range":3.2,"loot":{"resin":2,"horn":1},"style":"ram","sound":"crack"},
	"ray":{"hp":18,"reach":2.4,"delay":0.85,"damage":11,"speed":2.7,"range":4.5,"loot":{"scale":4,"fat":1},"style":"sweep","sound":"splash"},
	"hyena":{"hp":19,"reach":1.75,"delay":0.53,"damage":12,"speed":3.5,"range":4.0,"loot":{"hide":1,"fang":2},"style":"pack","sound":"howl"},
	"moth":{"hp":13,"reach":2.3,"delay":1.07,"damage":12,"speed":1.9,"range":4.0,"loot":{"fiber":5,"moonstone":1},"style":"nocturnal","sound":"cloth"},
	"armadillo":{"hp":24,"reach":2.1,"delay":0.93,"damage":13,"speed":1.56,"range":3.7,"loot":{"ore":2,"stone":2},"style":"brace","sound":"stone"},
	"scribe":{"hp":21,"reach":3.1,"delay":1.03,"damage":15,"speed":1.28,"range":5.0,"loot":{"bone":2,"wrap":1},"style":"mark","sound":"wood"},
	"drone":{"hp":15,"reach":2.4,"delay":0.66,"damage":12,"speed":2.64,"range":5.0,"loot":{"resin":2,"bait":1},"style":"flank","sound":"bite"},
	"root":{"hp":24,"reach":2.6,"delay":0.94,"damage":16,"speed":1.1,"range":4.0,"loot":{"ash":2,"fiber":2},"style":"sweep","sound":"wood"},
	"brood":{"hp":66,"reach":4.0,"delay":0.99,"damage":14,"speed":1.7,"range":6.0,"loot":{"resin":4,"horn":2},"style":"mark","sound":"growl"},
	"gale":{"hp":19,"reach":3.4,"delay":0.81,"damage":14,"speed":3.1,"range":5.0,"loot":{"feather":3,"fang":1},"style":"ram","sound":"bird"},
	"ram":{"hp":29,"reach":1.6,"delay":0.87,"damage":17,"speed":2.06,"range":5.0,"loot":{"horn":2,"sinew":2},"style":"brace","sound":"bark"},
	"harrier":{"hp":69,"reach":4.0,"delay":1.0,"damage":17,"speed":2.96,"range":6.0,"loot":{"feather":5,"ash_haft":1},"style":"pike","sound":"howl"},
	"polyp":{"hp":16,"reach":2.8,"delay":1.16,"damage":12,"speed":1.18,"range":5.0,"loot":{"shell":3,"scale":3},"style":"mark","sound":"splash"},
	"crab":{"hp":28,"reach":1.85,"delay":1.1,"damage":17,"speed":1.7,"range":4.0,"loot":{"copper":2,"shell":1},"style":"swerve","sound":"metal"},
	"nautilus":{"hp":76,"reach":4.0,"delay":1.0,"damage":15,"speed":1.5,"range":6.0,"loot":{"moonstone":1,"scale":5},"style":"sweep","sound":"splash"},
	"sentinel":{"hp":7,"reach":2.25,"delay":1.18,"damage":21,"speed":1.12,"range":4.6,"loot":{"stone":3,"heart_shard":1}},
	"elder":{"hp":6,"reach":1.9,"delay":1.08,"damage":15,"speed":1.41,"range":0.0,"loot":{"ash":2,"resin":2}},
	"borer":{"hp":5,"reach":1.42,"delay":.72,"damage":13,"speed":3.15,"range":6.1,"loot":{"copper_ore":2,"fang":1}},
	"ooze":{"hp":3,"reach":1.26,"delay":.95,"damage":9,"speed":1.96,"range":3.7,"loot":{"resin":1,"bait":2}},
	"revenant":{"hp":5,"reach":2.04,"delay":.78,"damage":16,"speed":2.46,"range":6.8,"loot":{"bone":2,"heart_shard":1}},
	"bandit":{"hp":4,"reach":1.83,"delay":.73,"damage":14,"speed":2.32,"range":5.7,"loot":{"fiber":2,"dagger":1}}}
const NOTES := {
	"marmot":"У камней на западном берегу. Ныряет в траву при первых шагах.",
	"ibex":"Ищет соль в кряжах. Бодает обидчика по прямой.",
	"crane":"Бродит у озера. Держится вдали от шумных путников.",
	"marten":"Ловит мышей на опушках. В ответ на удар прыгает вбок.",
	"tortoise":"Панцирь оберегает от клинков и стрел. Уязвима для молота.",
	"lynx":"Ночной охотник. На рассвете засыпает. Уходите вбок.",
	"heron":"Защищает гнездо. Отступает и колет длинным клювом.",
	"stagbug":"Валит молодую поросль. Отбивайте рога дробящим оружием.",
	"ray":"Парит у проток. Укрыться от плавников можно только на расстоянии.",
	"hyena":"У восточной осыпи зовёт сородичей в радиусе семи шагов.",
	"moth":"Иногда выходит к старому маяку. Спит днём. Не входите в круг пыльцы.",
	"armadillo":"Сворачивается перед ударом в шахте. Используйте клевец.",
	"scribe":"Клеймит место, где стоял враг. Покиньте печать в склепе.",
	"drone":"Обходит со стороны незащищённой руки. Не дайте ему подлететь.",
	"root":"Цепляется за ноги кольцом лоз. Рубите волокна.",
	"brood":"Печати смолы сменяются взмахом крыльев. Проколите соты для передышки.",
	"gale":"Пикирует по прямой с балкона. Шагните к краю.",
	"ram":"Разбивает стойку лбом. Используйте остриё.",
	"harrier":"Чередует пикирование и веер перьев. При подрезанном крыле даёт время ответить.",
	"polyp":"Целиться в бегущего не умеет. Следите за кругом волны.",
	"crab":"У причалов резонатора пятится боком. Тяжёлый удар раскалывает панцирь.",
	"nautilus":"Следите за сменой колец. Глушитель уменьшает силу отклика. Ищите окна между волнами.",
	"sentinel":"Охраняет каменные развалины. Тяжёлый замах даёт время отступить. Не преследует далеко.",
	"elder":"Мирный хранитель рощ. Защищается только в ответ на удар.",
	"borer":"Охотится на кряжах. После разгона бросается прямо на цель.",
	"ooze":"Обитает у воды. Перемещается короткими рывками, замирая между прыжками.",
	"revenant":"Днём дремлет в высокогорье. Ночью преследует зашедших на его территорию.",
	"bandit":"Редко встречается на дальних дорогах. Заходит сбоку и отступает после тяжёлой раны."}

# Anchors follow the seeded ridges, lake and forest. Never renumber prior slots.
static func dens(w:RefCounted)->Array:
	var l:RefCounted=w.land
	var out:Array=[]
	for i in 4:
		var sign_x:float=-1 if i%2 else 1
		var woods:Vector2=l.doors.amber+Vector2(sign_x*(13+5*i),9-6*i)
		var rock:Vector2=l.doors.roost+Vector2(sign_x*(10+4*i),14+6*i)
		var bank:Vector2=l.LAKE+Vector2.RIGHT.rotated(.45+i*PI*.5)*10
		out.append_array([["marmot",Vector2(-74-i*9,8+4*(i%2))],["ibex",rock],["crane",bank],
			["marten",woods],["tortoise",bank+Vector2(2,4)],["heron",bank-Vector2(5,2)],
			["stagbug",woods+Vector2(0,6)],["ray",l.doors.tide+Vector2(sign_x*6,7+i*6)]])
		if i<2:
			out.append(["lynx",woods-Vector2(8,3)])
			out.append_array([["hyena",rock-Vector2(6,5)],["hyena",rock-Vector2(9,6)]])
	if w.sample(13,44,2364)<.21:out.append(["moth",l.RUIN+Vector2(11,3)])
	return out

static func sites(world: RefCounted) -> Array:
	var result := []
	var sites := TERRITORIES+TRAILS if world.version>=4 else TERRITORIES
	if world.version>=5:
		sites=sites+HAVENS
	if world.version>=6:sites=sites+dens(world)
	for id in sites.size():
		var kind: String = sites[id][0]
		if kind=="bandit" and world.sample(id,1,811)>=BANDIT_CHANCE:
			continue
		var anchor: Vector2 = sites[id][1]
		if world.version>=7 and kind=="sentinel":anchor=world.land.RUIN+Vector2(0,3)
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
