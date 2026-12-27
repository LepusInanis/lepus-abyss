extends RefCounted

const SKILLS := {
	"alchemy":["Алхимия","Изучайте настои в лаборатории. Практика повышает оценку чистоты."],
	"logging":["Лесное дело", "Добывайте древесину. Уровень увеличивает шанс дополнительной древесины."],
	"mining":["Горное дело", "Разбивайте камни. Повышается шанс дополнительного камня."],
	"building":["Строительство", "Расширяйте поселение. Новый рекорд числа модулей увеличивает опыт. Растёт радиус стройки."],
	"craft":["Ремесло", "Создавайте предметы. Снижается износ инструментов."],
	"farm":["Земледелие", "Собирайте созревший урожай. Посадки растут быстрее."],
	"fish":["Рыбалка", "Вытаскивайте рыбу. Расширяется диапазон натяжения лески."],
	"skinning":["Разделка","Снимайте шкуры ножом. Опыт сокращает время. С уровня 3 берегите сухожилия крупной дичи, с 6 извлекайте больше жира."],
	"explore":["Исследование", "Посещайте новые участки по 6 метров. Растёт радиус сбора."]
}
var rpg := preload("res://modules/game/progression.gd").new()
var xp := {}
var origins := {}
var recent: Array[String] = []
var visited := {}
var record := 0
# Cartography is derived from visits. It cannot pay out repeat exploration
# experience, and loading an old area ID alone doesn't uncover hidden POIs.
var surveyed := {}
func chart_area(point: Vector2) -> void:
	var center:=Vector2i((point/12).round())
	if center.x< -90 or center.x>4 or abs(center.y)>43:return
	for i in range(-2,3):
		for j in range(-2,3):
			if i*i+j*j<=5:surveyed[center+Vector2i(i,j)]=true

func _init() -> void:
	for key: String in SKILLS:
		xp[key] = 0

func award(key: String, amount: int, track: String="", result: String="") -> void:
	if amount<=0:return
	xp[key] += amount
	rpg.earn(track if track else rpg.PRACTICE[key],amount,result if result else SKILLS[key][0],key)

func completed(recipe: String, station: String, quality: float, steps: int, title: String) -> int:
	var route: String = {"lab":"alchemist","forge":"smith","fire":"cook","furnace":"smith"}.get(station,"engineer")
	var reward := 3
	if station in ["forge","lab"] or steps>=6:
		reward += 2+int(steps>=8)
	if quality>=0.9 and station in ["lab","fire","forge","furnace","bench"]:
		reward += 1
	if recent.count(recipe)>=3:
		reward = 0 if steps<=4 and station=="hand" else (2 if steps>=6 and quality>=.9 else 1)
	elif recent.count(recipe)>=2:
		reward=maxi(1,reward/2)
	elif recent.size()==4 and recipe not in recent:
		reward += 1
	recent.append(recipe)
	if recent.size()>4:recent.pop_front()
	award("alchemy" if station=="lab" else "craft",reward,route,title)
	return reward

func level(key: String) -> int:
	return rpg.Pace.level(xp[key],origins.get(key,0))

func next(key: String) -> int:
	return rpg.Pace.threshold(level(key),origins.get(key,0))

func floor_xp(key: String) -> int:
	return rpg.Pace.threshold(level(key)-1,origins.get(key,0))

# Levels keep increasing. Physical effects approach a bounded maximum.
func effect(key: String) -> float:
	var n := level(key) - 1
	return float(n) / (n + 8.0)

func explore(p: Vector2) -> void:
	var cell := Vector2i(((p + Vector2.ONE * 3) / 6).floor())
	var id := "%d,%d" % [cell.x, cell.y]
	if not visited.has(id):
		visited[id] = true
		chart_area(Vector2(cell)*6)
		if visited.size()==1:award("explore",4)
		elif visited.size()%2==0:award("explore",1+rpg.rank("scout"))

func structure(count: int) -> void:
	if count > record:
		record = count
		award("building", 5)

func encode() -> Dictionary:
	return {"origins":origins,"recent":recent,"rpg":rpg.encode(),"xp":xp, "record":record, "visited":visited.keys()}

func restore(data: Variant) -> bool:
	if not data is Dictionary or not data.get("rpg",{}) is Dictionary or not data.has_all(["xp","record","visited"]):
		return false
	if not data.visited is Array or data.visited.size() > 65536 or not data.xp is Dictionary:
		return false
	if not data.record is float or data.record != floorf(data.record) or data.record < 0 or data.record > 1024:
		return false
	record = int(data.record)
	for id: Variant in data.visited:
		if not id is String or id.length() > 20:
			return false
		visited[id] = true
		var tile:=Vector2i(id.get_slice(",",0).to_int(),id.get_slice(",",1).to_int())
		if id=="%d,%d"%[tile.x,tile.y]:chart_area(Vector2(tile)*6)
	for key: String in SKILLS:
		var n: Variant = data.xp.get(key,0.0)
		if not n is float or n < 0 or n > 1e15 or n != floorf(n):
			return false
		xp[key] = int(n)
		if not rpg.Pace.migrate(origins,key,int(n),data.get("origins"),data.get("rpg",{}).get("schema",1)==2):return false
	if not data.get("recent",[]) is Array or data.get("recent",[]).size()>4:return false
	for key: Variant in data.get("recent",[]):
		if not key is String or key.length()>64:return false
		recent.append(key)
	return not data.has("rpg") or rpg.restore(data.rpg)

func benefit(key: String, advance: int=0) -> String:
	return _practice(key,advance).replace(".",",")

func _practice(key:String,advance:int)->String:
	var rank := level(key)-1+advance
	var value := float(rank)/(rank+8)
	match key:
		"skinning": return "−%.1f%% времени разделки"%(value*50)
		"mining","logging":
			return "Шанс добычи +%.1f из 100 · удар +%d"%[100*value*preload("res://modules/game/balance.gd").BONUS_CHANCE,floori(value*3)]
		"building": return "+%.2f м к радиусу"%[value*1.8]
		"alchemy":return "Оценка состава +%.1f из 100"%(value*4.2)
		"craft": return "%.1f%% без износа"%[value*25]
		"farm": return "+%.1f%% к росту"%[value*40]
		"fish": return "Натяжение +%.2f из 100"%[value*8]
		_: return "+%.2f м к сбору"%[value*0.7]
