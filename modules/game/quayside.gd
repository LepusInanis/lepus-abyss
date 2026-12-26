extends RefCounted
## Closed properties have solid walls, bolted doors and no sign, station
## or interaction proxy. Positions are metres relative to the fountain.
const HOMES:=[
	Vector2(-11,-24),Vector2(-11,-16),Vector2(11,-23),Vector2(20,-24),
	Vector2(28,-17),Vector2(28,-8),Vector2(-28,-19),Vector2(-28,17),
	Vector2(-25,25),Vector2(-5,25),Vector2(24,24),Vector2(26,16)]
const DEPOTS:=[3,6,8,10]
# Name, role, species, sex, professional kit, activity on arrival, phase
# offset, duty start, round trips (4 = all day), local route. Endpoints
# inside a public building use its doorway transform.
const ROUTES:=[
	["Тора","Дозорная",&"draconid","f","medium","idle",7,0,4,[[-32,1],[-13,1],[-6,1],[-6,-8],[5,-8]]],
	["Гар","Страж",&"human","m","heavy","idle",43,0,4,[[30,0],[12,0],[5,0],[5,9],[17,9]]],
	["Шёлк","Страж",&"lepus","m","medium","idle",91,0,4,[[-8,28],[-8,14],[18,14],[18,26]]],
	["Лин","Курьер",&"lepus","f","traveler","idle",0,91,2,[[-11,-20],[-7,-20],[-7,-6],[0,-6],"guild"]],
	["Юта","Пекарь",&"human","f","smith","eat",0,84,2,[[-11,-12],[-11,-5.5],[-14,-5.5],"tavern"]],
	["Нар","Моряк",&"draconid","m","fisher","idle",0,130,2,[[26,12.85],[17,12.85],[17,8],"fishery"]],
	["Суна","Рабочая",&"lepus","f","smith","rest",0,104,2,[[24,20],[20,20],[14,15],[9,15]]],
	["Акей","Погонщик",&"human","m","traveler","eat",0,145,2,[[-28,13],[-15,13],[-13,5],[-13,-3.5],"tavern"]],
	["Мика","Прядильщица",&"human","f","","idle",0,140,2,[[-25,21],[-21,21],[-21,14],[-14,14],[-14,7]]],
	["Нови","Горожанин",&"lepus","m","","eat",0,98,2,[[11,-19],[8,-19],[8,-5],[4,-5]]],
	["Тиг","Путешественник",&"draconid","m","light","idle",0,143,2,[[28,-4],[28,1],[9,1],[4,1],[4,-7],[0,-7],"guild"]],
	["Фара","Красильщица",&"draconid","f","","idle",0,136,2,[[-5,21],[-5,9],[-8,9]]],
	["Юн","Посыльный",&"human","m","light","rest",0,80,2,[[20,-20],[10,-20],[10,-8],[13,-6]]],
	["Мирр","Перевозчик",&"lepus","m","traveler","idle",0,77,2,[[-28,-15],[-24,-15],[-24,-20],[-24,-20]]],
	["Айра","Паломница",&"human","f","traveler","rest",0,149,2,[[28,-13],[24.8,-13],[24.8,-2.5],[5,-2.5],[5,5]]],
	["Кал","Ночной дозор",&"draconid","m","heavy","idle",0,338,2,[[11,-19],[7,-19],[7,-6],[-8,-6],[-8,0],[-31,0]]],
	["Лис","Рыбак",&"human","m","fisher","eat",0,305,2,[[26,13],[19,13],[19,8],"fishery"]],
	["Вера","Разносчица",&"lepus","f","traveler","idle",0,159,2,[[-3,21],[0,21],[0,6],[3.75,6],[3.75,4]]],
	["Дори","Старьевщик",&"draconid","m","traveler","idle",0,104,2,[[21.5,20],[20,20],[17,13],[12,9],[12,5]]],
	["Вей","Наёмница",&"lepus","f","medium","rest",0,324,2,[[-11,-12],[-9,-10],[-5,-10],[3,-10]]],
	["Эри","Фонарщица",&"lepus","f","light","idle",0,364,1,[[-11,-20],[-7,-20],[-7,-6],[0,-6],"guild"]],
	["Зор","Мельник",&"draconid","m","smith","eat",0,8,1,[[-5,21],[-5,9],[-8,9]]],
	["Соль","Картограф",&"human","f","traveler","rest",0,396,1,[[20,-20],[10,-20],[10,-8],[13,-6]]],
	["Брус","Кладовщик",&"lepus","m","heavy","idle",0,351,1,[[24,20],[20,20],[14,15],[9,15]]]
]

var routes:Array[Dictionary]=[]
static func lots() -> Array[Rect2]:
	var result:Array[Rect2]=[]
	for i in HOMES.size():
		var extent:=Vector2(2.8,2.4) if i in DEPOTS else Vector2(2.35,2.22)
		result.append(Rect2(HOMES[i]-extent,extent*2.))
	return result

func setup(town:RefCounted)->void:
	for row:Array in ROUTES:
		var line:=PackedVector2Array()
		var room:=""
		var threshold:=0.
		var path:=PackedFloat32Array([0.])
		for pt:Variant in row[9]:
			if pt is Array:
				line.append(Vector2(pt[0],pt[1]))
			else:
				room=pt
				var depth:float=town.walk.plans[room].depth*.5
				for z:float in [depth+2.36,depth,depth-.84]:
					var door:Vector3=town.transforms[room]*Vector3(0,0,z)
					line.append(Vector2(door.x,door.z))
		for j in range(1,line.size()):
			path.append(path[-1]+line[j-1].distance_to(line[j]))
		if room:threshold=path[-2]
		routes.append({"line":line,"dist":path,"room":room,"threshold":threshold})

func sample(i:int,clock:float) -> Dictionary:
	var row:Array=ROUTES[i]
	var day:=fposmod(clock*480.-float(row[7]),480.)
	if day>=float(row[8])*120.:return {}
	var beat:=fposmod(day+float(row[6]),120.)
	var route:=routes[i]
	var dist:PackedFloat32Array=route.dist
	var line:PackedVector2Array=route.line
	var length:=dist[-1]
	var duty:=minf(43.,length/(1.45+.13*(i%4)))
	var f:=clampf(beat/duty,0.,1.) if beat<=60 else 1.-clampf((beat-60.)/duty,0.,1.)
	var j:=clampi(dist.bsearch(f*length),1,dist.size()-1)
	var at:=line[j-1].lerp(line[j],inverse_lerp(dist[j-1],dist[j],f*length))
	var moving:=f>0 and f<1
	var dir:=(line[j]-line[j-1]).normalized()*(-1 if beat>60 and f>0 else 1)
	var clip:="walk_free"
	var task:="out" if beat<60 else "back"
	if not moving:
		var wait:=fposmod(beat,60.)-duty
		task="visit" if f else "home"
		clip=row[5] if f else "idle"
		if i in [0,1,2,15]:
			# Check the approaches from both sides of the watch post.
			dir=dir.rotated(.83*sin((beat-duty)*.31))
			task="watch"
		elif f and route.room:
			# Face the clerk/counter, then leave the doorway. The schedule
			# uses world time only, including after a long trip or a reload.
			dir=dir.rotated(.53 if i in [3,4,5,20] else -.53)
			if wait<1.:clip="interact"
			elif wait<6. and i in [3,5,7,10,16,20]:task="report"
			elif wait>=14.:clip="idle"
		elif f and i in [6,8,11,13,17,18,21,22,23]:
			task="delivery"
			if wait<1.6:clip="pickup"
			elif wait<3.:clip="interact"
			elif wait>10:clip="idle"
		elif not f and row[8]<4:
			dir=-dir
			if wait<1.:clip="interact"
			elif wait<11. and day<120.:clip="eat"
			elif wait<15.:clip="rest"
	return {"at":at,"dir":dir,"clip":clip,"task":task,
		"room":route.room if f*length>route.threshold else ""}
