extends RefCounted
## A side passage tied to the seed, never the cycle. Old drops keep their
## coordinates across renewals. Only the puzzle and the treasure roll rotate.
const SITES:={
	"mine":[Vector3i(12,-6,1),Vector3i(1,8,-1)],
	"crypt":[Vector3i(-9,-12,-1),Vector3i(-10,-3,-1)],
	"amber":[Vector3i(-13,9,-1),Vector3i(-13,-12,-1)],
	"roost":[Vector3i(16,-7,1),Vector3i(-4,-7,-1)],
	"tide":[Vector3i(-9,8,1),Vector3i(-9,-8,1)]}
const OBJECTS:={
	"mine":["Штольня проходчика","Пробить шов","Извлечь клин"],
	"crypt":["Имена усопших","Колокол солнца","Колокол луны"],
	"amber":["Заброшенная пасека","Снять сот","Подставить чашу"],
	"roost":["Почтовый мост","Взять парус","Поднять сигнал"],
	"tide":["Сбитый такт","Нажать поршень","Открыть сброс"]}
const REWARDS:={
	"mine":{"fine_iron":1,"copper":1},"crypt":{"moonstone":1,"bone":2},
	"amber":{"elixir.edge":1,"resin":3},"roost":{"ash_haft":1,"sinew":3},"tide":{"spring":1,"shell":3}}
const PRIZES:={"mine":"fault_warpick","crypt":"echo_shield"}
const CHANCE:=.075

var key:String
var side:int
var origin:Vector2
var mouth:Vector2
var points:Array[Vector2]=[]
var bounds:Rect2
var world:RefCounted

func _init(w:RefCounted,id:String,base:Vector2,cells:Dictionary)->void:
	key=id
	world=w
	var site:Vector3i=SITES[id][int(w.sample(0,int(base.x),2390)<.5)]
	side=site.z
	origin=base
	mouth=Vector2(site.x+.5+side*.5,site.y)
	var axis:=Vector2(side,0)
	points=[mouth+axis*9,mouth+axis*6.5+Vector2.UP*2,mouth+axis*6.5+Vector2.DOWN*2]
	bounds=Rect2(mouth,Vector2.ZERO)
	# Four metre flight and a high landing. Sign indicates ascent direction.
	for x in 11:
		var breadth:=1 if x<4 else (2 if x in [4,10] else 4)
		for y in range(-breadth,breadth):
			var cell:=Vector2i((mouth+axis*(x+.5)+Vector2(0,y)).floor())
			assert(cell not in cells)
			cells[cell]=(x+1)*side
			bounds=bounds.merge(Rect2(Vector2(cell),Vector2.ONE))

func near(g:RefCounted)->int:
	for i in points.size():
		var p:=origin+points[i]
		if g.position.distance_to(p)<1.6 and g.loot_reachable(g.position,p):return i
	return -1

func lucky(cycle:int)->bool:
	return key in PRIZES and world.sample(cycle,int(origin.x),2391)<CHANCE

func reward(cycle:int)->Dictionary:
	var bag:Dictionary=REWARDS[key].duplicate()
	if lucky(cycle):bag[PRIZES[key]]=1
	return bag

func scale_order(cycle:int)->Array:
	var start:=int(world.sample(cycle,int(origin.x),2392)<.5)+1
	return [start,3-start,start] if world.sample(cycle,int(origin.x),2393)<.5 else [start,3-start,3-start]

func read_inscription(cycle:int)->String:
	match key:
		"crypt":
			var tune:=PackedStringArray()
			for i in scale_order(cycle):tune.append("луна" if i==2 else "солнце")
			return "Помяните стражу · "+" → ".join(tune)
		"mine":return "В дневнике штейгера · спустить воду насосом и пробить шов киркой"
		"amber":return "Пчёлы любят дым. Вскройте соты внизу, соберите остаток голыми руками."
		"roost":return "Крылатая почта стихла. Найдите парус и запустите его против ветра."
	return "Чтобы погасить прилив, дайте напор в обе трубы. Давите поршень до половины дважды."

# Reading, two actions, solve, inscription. Each save has one monotone claim.
func operate(g:RefCounted,index:int,run:Dictionary,boss_down:bool)->String:
	var stage:=int(run.get("script",0))
	if stage==5:return ""
	if index==0:
		if stage==4:
			if not boss_down:return "Хозяин жив · победите его и вернитесь к печати"
			run.script=5
			g.encounter.loot.drop(origin+points[0],reward(run.cycle),"cache")
			return "Наследие мастера · заберите находку" if lucky(run.cycle) else "Печать снята · заберите находку"
		if stage==0:run.script=1
		return read_inscription(run.cycle)
	if stage==0:return "На площадке есть надпись · прочтите её"
	if stage==4:return "Вернитесь к печати"
	match key:
		"mine":
			if not run.get("machine",false):return "Выработка затоплена · найдите насос"
			if stage==1:
				if index!=1:return "Клин зажат в породе. Разбейте шов."
				if g.hand!="pick" or g.workshop.grade("pick")<0:return "Возьмите исправную кирку"
				g.tool_use("pick")
				run.script=2
				return "Противовес опустился · выньте клин"
			if index!=2:return "Теперь выньте клин"
		"crypt":
			if index!=scale_order(run.cycle)[stage-1]:
				run.script=1
				return "Глухой отклик · повторите напев с начала"
			if stage<3:
				run.script=stage+1
				return "Чистый звук · %d из 3"%stage
		"amber":
			if not run.get("machine",false):return "Рой вьётся у чаши · вскройте соты внизу"
			if stage==1:
				if index!=2:return "Нектар разольётся. Сначала подставьте чашу."
				run.script=2
				return "Не проткните сот · снимите его пустыми руками"
			if index!=1 or g.hand!="fists":return "Освободите руки и снимите сот"
		"roost":
			if stage==1:
				if index!=1:return "Нет ткани · найдите парус у стены"
				run.script=2
				return "Найдите мачту и повернитесь в сторону лестницы"
			if index!=2 or g.direction.x*side>-.5:return "У мачты посмотрите на лестницу · поймайте ветер"
		"tide":
			if stage<3:
				if index!=1:
					run.script=1
					return "Пар уходит. Снова поднимите давление."
				if g.vitals.stamina<17:return "Передохните · нужно 17 энергии"
				g.vitals.stamina-=17.
				run.script=stage+1
				return "Трубы гудят · откройте сброс" if stage==2 else "Давление 50% · ещё 17 энергии"
			if index!=2:
				run.script=1
				return "Перегрузка · давление сброшено"
	run.script=4
	return "Печать дрогнула · вернитесь к надписи после победы над хозяином"
