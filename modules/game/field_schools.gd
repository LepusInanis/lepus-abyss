extends RefCounted
## Each of the four branches can be entered from its legacy root or a
## neighbouring practice. These nodes affect physical actions, not previews.
const NODES:={
	"field_bankwatch":{"track":"nature","name":"Срез берега","type":"passive","cap":1,"routes":[["plume"]],"effect":"Изучайте журавлей, цапель и черепах ещё на 3 м."},
	"field_dam":{"track":"nature","name":"По кромке","type":"passive","cap":1,"routes":[["field_bankwatch"],["field_shadows"]],"effect":"За маршрутную запись у воды ещё 4 опыта."},
	"field_lee":{"track":"nature","name":"Под ветром","type":"passive","cap":1,"routes":[["field_dam"]],"effect":"Первое наблюдение зверя даёт 4 дополнительных очка в дождь или снег."},
	"field_wool":{"track":"nature","name":"Обрывки шерсти","type":"passive","cap":1,"routes":[["field_lee"],["field_paws","field_bankwatch"]],"effect":"После рубки дерева с гнездом получаете перо (одно дерево из четырёх)."},
	"field_reeds":{"track":"nature","name":"Камышовая маскировка","type":"passive","cap":1,"routes":[["field_wool"],["field_lee","field_pattern"]],"effect":"У берега гнездящиеся цапли и скаты замечают вас на 1 м ближе."},
	"field_signs":{"track":"nature","name":"Чтение следов","type":"key","cap":1,"routes":[["field_reeds","field_bankwatch"],["field_wool","field_lichen"]],"effect":"На маршруте помечаете в журнале следы соседних зверей в 12 м. Точных координат нет."},
	"field_shadows":{"track":"nature","name":"Контур ветвей","type":"passive","cap":1,"routes":[["recognise"]],"effect":"В лесу изучайте животных ещё на 2 м."},
	"field_paws":{"track":"nature","name":"Подушечки лап","type":"passive","cap":1,"routes":[["field_shadows"],["field_pinion"]],"effect":"Покой и сон зверей добавляют 3 опыта к маршрутной записи."},
	"field_claw":{"track":"nature","name":"Кошачья тропа","type":"passive","cap":1,"routes":[["field_paws"]],"effect":"Ночью рыси обнаруживают вас на 1,2 м ближе."},
	"field_lichen":{"track":"nature","name":"Под цвет скал","type":"passive","cap":1,"routes":[["field_claw"],["field_hoof","field_shadows"]],"effect":"Гиены и бурильщики замечают вас на 0,8 м ближе."},
	"field_winterfur":{"track":"nature","name":"Густая шерсть","type":"passive","cap":1,"routes":[["field_lichen"],["field_claw","field_ring"]],"effect":"Наблюдая козерога или барана согреваетесь на 2 °C, в холодных горах на 90 с."},
	"field_lull":{"track":"nature","name":"Выждать","type":"key","cap":1,"routes":[["field_winterfur","field_shadows"],["field_lichen","field_predation"]],"effect":"После записи в пути в течение 12 с дикие звери держат дистанцию на 1 м короче. Не действует на потревоженных."},
	"field_pinion":{"track":"nature","name":"Силуэт в небе","type":"passive","cap":1,"routes":[["dusk"]],"effect":"Изучайте горных птиц и ночных мотыльков ещё на 3 м."},
	"field_hoof":{"track":"nature","name":"Соль под копытом","type":"passive","cap":1,"routes":[["field_pinion"],["field_spore"]],"effect":"Запись выше 3 м даёт ещё 4 опыта."},
	"field_pattern":{"track":"nature","name":"Смена окраса","type":"passive","cap":1,"routes":[["field_hoof"]],"effect":"Особые окрасы различимы на 5 м дальше."},
	"field_predation":{"track":"nature","name":"Из засады","type":"passive","cap":1,"routes":[["field_pattern"],["field_shake","field_pinion"]],"effect":"Наблюдение за живой охотой или бегством даёт ещё 5 опыта в пути."},
	"field_rut":{"track":"nature","name":"Гон","type":"passive","cap":1,"routes":[["field_predation"],["field_pattern","field_lee"]],"effect":"На рассвете или в сумерках за маршрутную запись возвращается 6 единиц энергии."},
	"field_bestiary":{"track":"nature","name":"Атлас видов","type":"key","cap":1,"routes":[["field_rut","field_pinion"],["field_predation","field_tidebook"]],"effect":"Раскрывает добычу наблюдаемых животных в бестиарии без охоты и разделки."},
	"field_spore":{"track":"nature","name":"Взвесь спор","type":"passive","cap":1,"routes":[["oldstone"]],"effect":"Изучайте крупных насекомых и хранителей ещё на 3 м."},
	"field_shake":{"track":"nature","name":"Горное эхо","type":"passive","cap":1,"routes":[["field_spore"],["field_bankwatch"]],"effect":"Редкие и элитные особи дают 8 дополнительных очков за маршрутную запись."},
	"field_ring":{"track":"nature","name":"Круги на воде","type":"passive","cap":1,"routes":[["field_shake"]],"effect":"Первая поимка нового вида даёт ещё 6 опыта натуралиста."},
	"field_tidebook":{"track":"nature","name":"Приливный журнал","type":"passive","cap":1,"routes":[["field_ring"],["field_dam","field_spore"]],"effect":"В пути за наблюдение между 22 и 4 часами получаете ещё 4 опыта."},
	"field_campnote":{"track":"nature","name":"Попутные записи","type":"passive","cap":1,"routes":[["field_tidebook"],["field_ring","field_claw"]],"effect":"При переходе на соседнюю станцию нужна дистанция 24 м вместо 30 м."},
	"field_guide":{"track":"nature","name":"Проводник","type":"key","cap":1,"routes":[["field_campnote","field_spore"],["field_tidebook","field_wool"]],"effect":"За маршрутную запись нового вида сектора вне города получаете ещё 3 опыта исследователя."},
	"field_bud":{"track":"gather","name":"Рубка по волокну","type":"passive","cap":1,"routes":[["sapwood"]],"effect":"На первом ударе по ясеню сила рубки выше на 2."},
	"field_knife":{"track":"gather","name":"Лубяной нож","type":"passive","cap":1,"routes":[["field_bud"],["field_whet"]],"effect":"Из обычного дерева на склоне выше 3 м получаете ещё один шнур."},
	"field_drip":{"track":"gather","name":"Надрез","type":"passive","cap":1,"routes":[["field_knife"]],"effect":"Сбор найденной в дереве смолы удваивает её количество."},
	"field_saw":{"track":"gather","name":"Засечка","type":"passive","cap":1,"routes":[["field_drip"],["field_backcut","field_bud"]],"effect":"Большое дерево с уже сделанным надрубом требует на 14% меньше энергии."},
	"field_rain":{"track":"gather","name":"После ливня","type":"passive","cap":1,"routes":[["field_saw"],["field_drip","field_faces"]],"effect":"Во время дождя удар по дереву восстанавливается на 12% быстрее."},
	"field_resin":{"track":"gather","name":"Подсочка","type":"key","cap":1,"routes":[["field_rain","field_bud"],["field_saw","field_grubs"]],"effect":"Обычная древесина на горном участке даёт дополнительную смолу даже без случайной находки."},
	"field_whet":{"track":"gather","name":"Оселок","type":"passive","cap":1,"routes":[["logger"]],"effect":"Топор имеет ещё 16% шанса избежать износа."},
	"field_backcut":{"track":"gather","name":"Подпил","type":"passive","cap":1,"routes":[["field_whet"],["field_picktip"]],"effect":"При оставшихся 6 единицах работы или меньше рубка сильнее на 2."},
	"field_knots":{"track":"gather","name":"Бессучковая часть","type":"passive","cap":1,"routes":[["field_backcut"]],"effect":"При добыче крупного ясеня также получаете единицу дров."},
	"field_grubs":{"track":"gather","name":"Короед","type":"passive","cap":1,"routes":[["field_knots"],["field_gravel","field_whet"]],"effect":"Под корой крупных деревьев находите наживку."},
	"field_waste":{"track":"gather","name":"Сухие сучья","type":"passive","cap":1,"routes":[["field_grubs"],["field_knots","field_grip"]],"effect":"На солнце в дневные часы рубка обычной древесины требует на 12% меньше энергии."},
	"field_charcoal":{"track":"gather","name":"Лесной углежог","type":"key","cap":1,"routes":[["field_waste","field_whet"],["field_grubs","field_quarry"]],"effect":"Закончив рубку рядом с горящим костром, добавляете 12 секунд горения, до вместимости костра."},
	"field_picktip":{"track":"gather","name":"Узкое остриё","type":"passive","cap":1,"routes":[["vein"]],"effect":"При первом ударе по медной руде сила выше на 2."},
	"field_gravel":{"track":"gather","name":"Подножье","type":"passive","cap":1,"routes":[["field_picktip"],["field_chips"]],"effect":"Мелкая осыпь под крупной железной жилой даёт ещё один камень."},
	"field_faces":{"track":"gather","name":"Плоскость скола","type":"passive","cap":1,"routes":[["field_gravel"]],"effect":"Если на камне осталось до 5 работы, сила кирки выше на 2."},
	"field_quarry":{"track":"gather","name":"Каменоломня","type":"passive","cap":1,"routes":[["field_faces"],["field_salts","field_picktip"]],"effect":"Следующий удар кирки по обычному камню готов на 12% быстрее."},
	"field_frost":{"track":"gather","name":"Морозобой","type":"passive","cap":1,"routes":[["field_quarry"],["field_faces","field_drip"]],"effect":"В снегопад на добычу руды нужно на 20% меньше энергии."},
	"field_crystal":{"track":"gather","name":"Щётка кристаллов","type":"key","cap":1,"routes":[["field_frost","field_picktip"],["field_quarry","field_point"]],"effect":"Отделяете кварц от лунного камня и крупных медных жил."},
	"field_chips":{"track":"gather","name":"Мелкая крошка","type":"passive","cap":1,"routes":[["coldrock"]],"effect":"У среднего камня с природным кварцем находите второй кристалл."},
	"field_salts":{"track":"gather","name":"Намыв","type":"passive","cap":1,"routes":[["field_chips"],["field_bud"]],"effect":"С валунов на берегу собираете ракушки."},
	"field_grip":{"track":"gather","name":"Баланс рукояти","type":"passive","cap":1,"routes":[["field_salts"]],"effect":"Средняя жила руды требует на 16% меньше энергии."},
	"field_point":{"track":"gather","name":"Клин в трещине","type":"passive","cap":1,"routes":[["field_grip"],["field_knife","field_chips"]],"effect":"После первого удара по крупному камню сила кирки выше на 1."},
	"field_glow":{"track":"gather","name":"Серебристая пыль","type":"passive","cap":1,"routes":[["field_point"],["field_grip","field_knots"]],"effect":"Ночью удар по лунному камню сильнее на 3."},
	"field_panning":{"track":"gather","name":"Промывка","type":"key","cap":1,"routes":[["field_glow","field_chips"],["field_point","field_saw"]],"effect":"Промываете шлих. Из трети крупных валунов извлекаете медную руду, если рядом есть вода."},
	"field_mulchbed":{"track":"farmer","name":"Подстилка","type":"passive","cap":1,"routes":[["canopy"]],"effect":"Семена на влажной грядке от 70% начинают рост ещё на 8% раньше."},
	"field_shade":{"track":"farmer","name":"Под пологом","type":"passive","cap":1,"routes":[["field_mulchbed"],["field_stubble"]],"effect":"На старте рост редиса ночью не падает ниже 65% от дневного."},
	"field_hedge":{"track":"farmer","name":"Живая изгородь","type":"passive","cap":1,"routes":[["field_shade"]],"effect":"Зрелые ягодные кусты дают соседним посадкам +10% к скорости."},
	"field_canes":{"track":"farmer","name":"Опора","type":"passive","cap":1,"routes":[["field_hedge"],["field_compost","field_mulchbed"]],"effect":"Ягоды на плодородной почве в конце созревания растут на 20% быстрее."},
	"field_pollinate":{"track":"farmer","name":"Перекрёстное опыление","type":"passive","cap":1,"routes":[["field_canes"],["field_hedge","field_cuttings"]],"effect":"Посадка рядом с цветущей культурой другого вида даёт ещё 1 семя при сборе."},
	"field_nursery":{"track":"farmer","name":"Рассадник","type":"key","cap":1,"routes":[["field_pollinate","field_mulchbed"],["field_canes","field_loose"]],"effect":"Посадка у двух разных культур даёт ещё 20% начального роста."},
	"field_stubble":{"track":"farmer","name":"Жнивьё","type":"passive","cap":1,"routes":[["perennial"]],"effect":"После жатвы пшеницы грядка сохраняет минимум 30% влаги."},
	"field_compost":{"track":"farmer","name":"Перегной","type":"passive","cap":1,"routes":[["field_stubble"],["field_shells"]],"effect":"Редис при поливе впитывает воду в запас. После сбора возвращает 20% влаги."},
	"field_switch":{"track":"farmer","name":"Поздний посев","type":"passive","cap":1,"routes":[["field_compost"]],"effect":"При смене культуры на грядке пшеница всходит сразу на 12%."},
	"field_loose":{"track":"farmer","name":"Рыхлая земля","type":"passive","cap":1,"routes":[["field_switch"],["field_storage","field_stubble"]],"effect":"После пшеницы редис всходит сразу на 16%."},
	"field_graft":{"track":"farmer","name":"Черенок","type":"passive","cap":1,"routes":[["field_loose"],["field_switch","field_channels"]],"effect":"Пересадка ягод после ягод начинает сезон на 11% раньше."},
	"field_rotation":{"track":"farmer","name":"Севооборот","type":"key","cap":1,"routes":[["field_graft","field_stubble"],["field_loose","field_bundles"]],"effect":"При сборе урожая после смены культуры плодородие растёт на 1, вплоть до 3."},
	"field_shells":{"track":"farmer","name":"Семенная оболочка","type":"passive","cap":1,"routes":[["grain"]],"effect":"В сухой почве зёрна растут так, словно влажность выше на 8 делений из 100."},
	"field_storage":{"track":"farmer","name":"Отбор","type":"passive","cap":1,"routes":[["field_shells"],["field_furrows"]],"effect":"Редис, собранный при влаге от 60%, даёт ещё два семени."},
	"field_cuttings":{"track":"farmer","name":"Отводки","type":"passive","cap":1,"routes":[["field_storage"]],"effect":"Ягоды на почве с плодородием от 2 дают ещё два семени."},
	"field_bundles":{"track":"farmer","name":"Снопы","type":"passive","cap":1,"routes":[["field_cuttings"],["field_summer","field_shells"]],"effect":"Новая пшеница рядом со зрелой даёт один дополнительный колос при жатве."},
	"field_germ":{"track":"farmer","name":"Закалённое зерно","type":"passive","cap":1,"routes":[["field_bundles"],["field_cuttings","field_hedge"]],"effect":"Вторая половина дня меньше влияет на рост пшеницы. Не менее 70% дневной скорости."},
	"field_seedbank":{"track":"farmer","name":"Обмен семенами","type":"key","cap":1,"routes":[["field_germ","field_shells"],["field_bundles","field_drain"]],"effect":"Вместо отсутствующих семян автоматически расходуете четыре семени наиболее обильного сорта."},
	"field_furrows":{"track":"farmer","name":"Борозды","type":"passive","cap":1,"routes":[["soilbed"]],"effect":"В дождь грядки впитывают на 70% больше воды."},
	"field_summer":{"track":"farmer","name":"Летний пар","type":"passive","cap":1,"routes":[["field_furrows"],["field_mulchbed"]],"effect":"При ярком солнце открытые грядки испаряют на 20% меньше воды."},
	"field_channels":{"track":"farmer","name":"Канавы","type":"passive","cap":1,"routes":[["field_summer"]],"effect":"Ручной полив также орошает ближайшие диагональные грядки."},
	"field_drain":{"track":"farmer","name":"Водоотвод","type":"passive","cap":1,"routes":[["field_channels"],["field_shade","field_furrows"]],"effect":"Вода при поливе редиса передаётся по ряду на две грядки в каждую сторону."},
	"field_hothouse":{"track":"farmer","name":"Ранний урожай","type":"passive","cap":1,"routes":[["field_drain"],["field_channels","field_switch"]],"effect":"Молодые ростки в снегопад растут быстрее на 24%."},
	"field_terrace":{"track":"farmer","name":"Террасы","type":"key","cap":1,"routes":[["field_hothouse","field_furrows"],["field_drain","field_canes"]],"effect":"Разрешает грядки на пологих склонах с перепадом до 22 см вместо 10 см."}
}


const ART:={
	"field_bankwatch":"shell","field_dam":"need_water","field_lee":"outfit_traveler",
	"field_wool":"fiber","field_reeds":"outfit_fisher","field_signs":"action_map",
	"field_shadows":"mushroom_glow","field_paws":"action_sleep","field_claw":"gear_lantern",
	"field_lichen":"outfit_miner","field_winterfur":"need_temperature","field_lull":"action_rest",
	"field_pinion":"gem_sapphire","field_hoof":"gem_moonstone","field_pattern":"gem_abyssite",
	"field_predation":"action_shoot","field_rut":"need_stamina","field_bestiary":"action_info",
	"field_spore":"mushroom_brown","field_shake":"gem_amethyst","field_ring":"trout",
	"field_tidebook":"moonfish","field_campnote":"gear_backpack","field_guide":"skill_explore",
	"field_bud":"tool_axe_2","field_knife":"fiber","field_drip":"resin",
	"field_saw":"action_chop","field_rain":"action_water","field_resin":"piece_lantern",
	"field_whet":"stone","field_backcut":"action_split","field_knots":"wood",
	"field_grubs":"bait","field_waste":"piece_fire","field_charcoal":"ore_coal",
	"field_picktip":"ore_copper","field_gravel":"ore_iron","field_faces":"tool_pick_0",
	"field_quarry":"action_mine","field_frost":"need_temperature","field_crystal":"ore_crystal",
	"field_chips":"quartz","field_salts":"shell","field_grip":"tool_pick_2",
	"field_point":"tool_pick_1","field_glow":"gem_moonstone","field_panning":"skill_mining",
	"field_mulchbed":"seed_radish","field_shade":"piece_roof","field_hedge":"piece_fence",
	"field_canes":"berry","field_pollinate":"seed_berry","field_nursery":"action_sow",
	"field_stubble":"wheat","field_compost":"tool_watering_can","field_switch":"action_rotate",
	"field_loose":"tool_hoe_1","field_graft":"seed_berry","field_rotation":"skill_farm",
	"field_shells":"seed_wheat","field_storage":"radish","field_cuttings":"action_harvest",
	"field_bundles":"wheat","field_germ":"action_sow","field_seedbank":"action_pack",
	"field_furrows":"action_water","field_summer":"need_water","field_channels":"action_dig",
	"field_drain":"tool_spade_2","field_hothouse":"piece_window","field_terrace":"action_till"
}

# Trail notebook. A marker is written only on genuine, line-of-sight
# observations. Restrict repeats both by position and by species, in game
# seconds. The ecology clock stops for menus, time off line and dungeons.
var last_position:=Vector2.INF
var last_tick:=-1000
var species_ticks:Dictionary[String,int]={}

func encode()->Array:
	return [last_position.x,last_position.y,last_tick,species_ticks.duplicate()] if last_position.is_finite() else []

func restore(data:Variant,tick:int)->bool:
	if not data is Array:return false
	if data.is_empty():return true
	if data.size()!=4 or not data[3] is Dictionary:return false
	for i in 3:
		if typeof(data[i]) not in [TYPE_FLOAT,TYPE_INT] or not is_finite(data[i]):return false
	if absf(data[0])>1068 or absf(data[1])>504 or data[2]<0 or data[2]>tick or data[2]!=floorf(data[2]):return false
	for id:Variant in data[3]:
		var n:Variant=data[3][id]
		if not id is String or not id in preload("res://modules/game/encyclopedia.gd").NAMES:return false
		if typeof(n) not in [TYPE_FLOAT,TYPE_INT] or not is_finite(n) or n<0 or n>data[2] or n!=floorf(n):return false
		species_ticks[id]=int(n)
	last_position=Vector2(data[0],data[1])
	last_tick=int(data[2])
	return true

func eligible(g:RefCounted,kind:String)->bool:
	var now:int=g.ecology.ticks
	if g.depths.active or now-last_tick<150 or now-species_ticks.get(kind,-1000)<450:return false
	var distance:=24. if "field_campnote" in g.ecology.perks else 30.
	return not last_position.is_finite() or last_position.distance_squared_to(g.position)>=distance*distance

func warmth(g:RefCounted)->bool:
	return "field_winterfur" in g.ecology.perks and g.island.biome(g.position)=="Горы" and (
		species_ticks.get("ibex",-1000)>=g.ecology.ticks-450 or species_ticks.get("ram",-1000)>=g.ecology.ticks-450)

func study(g:RefCounted,a:RefCounted,new_sector:bool)->void:
	if not eligible(g,a.kind) or a.absent or a.retired or a.instance:return
	var p:Dictionary=g.ecology.perks
	if last_position.is_finite():
		var points:=8
		var h:float=g.island.ground(g.position)
		if a.state in ["rest","sleep","idle"] and "field_paws" in p:points+=3
		if a.state in ["flee","hunt"] and "field_predation" in p:points+=5
		if (a.elite or a.variant!="common") and "field_shake" in p:points+=8
		if h>=3 and "field_hoof" in p:points+=4
		if h<.55 and "field_dam" in p:points+=4
		var hour:float=g.clock*24.
		if (hour<4. or hour>=22.) and "field_tidebook" in p:points+=4
		if ((hour>=5 and hour<8) or (hour>=18 and hour<21)) and "field_rut" in p:
			g.vitals.stamina=minf(g.vitals.max_stamina,g.vitals.stamina+6)
		var title:String=preload("res://modules/game/encyclopedia.gd").NAMES[a.kind]
		g.skills.rpg.earn("nature",points,"Маршрут · "+title)
		if new_sector and "field_guide" in p and not g.island.land.protected(g.position):
			g.skills.award("explore",3)
		if "field_signs" in p:
			for other in g.ecology.animals:
				if other.retired or other.absent or other.fish or other.pos.distance_squared_to(g.position)>144:continue
				if other.kind!=a.kind:g.discover(other.kind,"track",other.pos)
	last_position=g.position
	last_tick=g.ecology.ticks
	species_ticks[a.kind]=last_tick

func awareness(a:RefCounted,p:Dictionary,g:RefCounted,radius:float)->float:
	if radius<=0. or a.instance or a.kind in ["bandit","sentinel"]:return radius
	if "field_lull" in p and g.ticks-last_tick<=60:radius-=1.
	if "field_claw" in p and a.kind=="lynx" and g.nightfall:radius-=1.2
	if "field_lichen" in p and a.kind in ["hyena","borer"]:radius-=.8
	if "field_reeds" in p and a.kind in ["heron","ray"] and g.world.ground(a.pos)<.85:radius-=1.
	return maxf(1.3,radius)

static func sight(g:RefCounted,a:RefCounted)->float:
	var p:Dictionary=g.ecology.perks
	var bonus:=0.
	if "field_bankwatch" in p and a.kind in ["crane","heron","tortoise"]:bonus+=3.
	if "field_shadows" in p and g.island.biome(a.pos)=="Лес":bonus+=2.
	if "field_pinion" in p and a.kind in ["gale","harrier","moth"]:bonus+=3.
	if "field_pattern" in p and a.variant!="common":bonus+=5.
	if "field_spore" in p and a.kind in ["elder","stagbug","drone","brood"]:bonus+=3.
	return bonus

static func first(g:RefCounted,kind:String,source:String)->int:
	var p:Dictionary=g.ecology.perks
	if source=="study" and kind in g.line.HABITATS and "field_ring" in p:return 6
	if source=="seen" and "field_lee" in p and not g.depths.active and g.island.forecast(g.position,g.clock,g.garden.forecast_mode) in [2,3]:return 4
	return 0

static func item(obj:Dictionary)->String:
	return obj.get("resource","wood" if obj.kind=="tree" else "stone")

static func swing_bonus(g:RefCounted,id:String)->int:
	var p:Dictionary=g.skills.rpg.ranks
	var key:=item(g.island.objects[id])
	var done:int=g.work.get(id,0)
	var left:int=g.Balance.WORK[g.size_of(id)]-done
	var extra:=0
	if not done:
		if key=="ash" and "field_bud" in p:extra+=2
		if key=="copper_ore" and "field_picktip" in p:extra+=2
	if key in ["ash","wood"] and left<=6 and "field_backcut" in p:extra+=2
	if key=="stone" and left<=5 and "field_faces" in p:extra+=2
	if key=="stone" and done and g.size_of(id)==2 and "field_point" in p:extra+=1
	if key=="moonstone" and (g.clock<.25 or g.clock>=.75) and "field_glow" in p:extra+=3
	return extra

static func demand(g:RefCounted,id:String)->float:
	var p:Dictionary=g.skills.rpg.ranks
	var key:=item(g.island.objects[id])
	var effort:=1.
	if key in ["wood","ash"]:
		if g.size_of(id)==2 and id in g.work and "field_saw" in p:effort*=.86
		if key=="wood" and "field_waste" in p and .25<=g.clock and g.clock<.75 and g.island.forecast(g.position,g.clock,g.garden.forecast_mode)==1:effort*=.88
	elif key in ["ore","copper_ore","moonstone"]:
		if "field_grip" in p and g.size_of(id)==1:effort*=.84
		if "field_frost" in p and g.island.forecast(g.position,g.clock,g.garden.forecast_mode)==3:effort*=.8
	return effort

static func recovery(g:RefCounted,id:String)->float:
	var p:Dictionary=g.skills.rpg.ranks
	var key:=item(g.island.objects[id])
	if key=="stone" and "field_quarry" in p:return .88
	if key in ["wood","ash"] and "field_rain" in p and g.island.forecast(g.position,g.clock,g.garden.forecast_mode)==2:return .88
	return 1.

static func extras(g:RefCounted,id:String,items:Dictionary)->void:
	var p:Dictionary=g.skills.rpg.ranks
	var obj:Dictionary=g.island.objects[id]
	var key:=item(obj)
	var large:bool=g.size_of(id)==2
	var point:Vector2=obj.at
	if obj.kind=="tree":
		if "field_wool" in p and g.island.sample(floori(point.x),floori(point.y),2898)<.25:items.feather=items.get("feather",0)+1
		if key=="wood" and "field_knife" in p and g.island.ground(point)>3.:items.fiber=items.get("fiber",0)+1
		if "field_drip" in p and "resin" in items:items.resin*=2
		if key=="wood" and "field_resin" in p and g.island.biome(point)=="Горы":items.resin=items.get("resin",0)+1
		if key=="ash" and large and "field_knots" in p:items.wood=items.get("wood",0)+1
		if large and "field_grubs" in p:items.bait=items.get("bait",0)+1
		if "field_charcoal" in p and g.by_fire():
			for part:Dictionary in g.site.parts:
				if part.kind=="fire" and part.lit and g.position.distance_to(part.at)<=g.Settlement.INTERACTION_RANGE and g.site.reachable(g.position,part.at):
					part.fuel=minf(g.Balance.FUEL_MAX,part.fuel+12.)
					break
	else:
		if large and "field_gravel" in p and key=="ore":items.stone=items.get("stone",0)+1
		if "field_crystal" in p and (key=="moonstone" or (large and key=="copper_ore")):items.quartz=items.get("quartz",0)+1
		if key=="stone" and not large and "quartz" in items and "field_chips" in p:items.quartz+=1
		if key=="stone" and "field_salts" in p and g.island.ground(point)<.55:items.shell=items.get("shell",0)+1
		if key=="stone" and large and "field_panning" in p and g.island.sample(floori(point.x),floori(point.y),2899)<1./3.:
			for i in 8:
				if g.island.ground(point+Vector2.RIGHT.rotated(TAU*i/8)*6)<0:
					items.copper_ore=items.get("copper_ore",0)+1
					break
