extends RefCounted

const Journey := preload("res://modules/game/journey.gd")
const NAMES := {
	"marmot":"Скальный сурок",
	"ibex":"Пепельный козерог",
	"crane":"Сизый журавль",
	"marten":"Медовая куница",
	"tortoise":"Цинковая черепаха",
	"lynx":"Сумеречная рысь",
	"heron":"Клювач заводей",
	"stagbug":"Сучкорог",
	"ray":"Летучий скат",
	"hyena":"Зубоскал",
	"moth":"Лунный шелкопряд",
	"armadillo":"Кварцевый броненосец",
	"scribe":"Архивариус",
	"drone":"Капельник",
	"root":"Ловчий корень",
	"brood":"Мать янтаря",
	"gale":"Ветрорез",
	"ram":"Громовая овца",
	"harrier":"Каменная пустельга",
	"polyp":"Колокольник",
	"crab":"Медная клешня",
	"nautilus":"Сборщик эхо","sentinel":"Страж маяка","elder":"Хранитель рощи","borer":"Медный бурильщик",
	"ooze":"Озёрная слизь","revenant":"Сумрачный странник","bandit":"Разбойник","perch":"Окунь","trout":"Форель","mullet":"Кефаль","moonfish":"Лунник","wolf":"Волк","fox":"Лиса","deer":"Олень","boar":"Кабан","rabbit":"Кролик","robin":"Малиновка","gull":"Чайка"}
var entries := {}
var groups := ["Все разделы"]

func add(id: String, group: String, title: String, body: String, icon: String, links: Array=[]) -> void:
	if group not in groups:
		groups.append(group)
	entries[id] = {"group":group,"title":title,"body":body,"icon":icon,"links":links}

func search(query: String, group: int) -> Array[String]:
	var result: Array[String] = []
	for key: String in entries:
		var item: Dictionary = entries[key]
		if group!=0 and item.group!=groups[group]:
			continue
		if (item.title+" "+item.body+" "+item.group).findn(query.strip_edges())!=-1 or query.strip_edges()=="":
			result.append(key)
	return result

func cost(data: Dictionary) -> String:
	var parts := PackedStringArray()
	for id: String in data:
		parts.append("%s ×%d"%[Journey.ITEMS[id],data[id]])
	return ", ".join(parts)

func _init(g: Journey) -> void:
	add("lessons","Управление","Журнал уроков","Нажмите на задание или откройте паузу → Журнал уроков. Листайте шаги до начала. Смена урока сохраняет место. «Отложить» возвращает к свободной игре. Добудьте недостающее и продолжите через паузу. Отдельные задания зависят от правил мира.","camp",["controls","pickup"])
	add("belt","Управление","Быстрые действия и эффекты","Нажмите + на экране или откройте Портрет → Эффекты. Укажите ячейку и припас из сумки или изученный приём. Нажмите значок на ходу, на компьютере — F1–F3. Красный обод означает недоступность. Цифра в центре показывает секунды до готовности, снизу виден расход или остаток. Приёмы делят один перерыв. Между дозами и перевязками тоже нужна пауза. Значки под полосой сил открывают источник и срок действия.","need_stamina",["hero","alchemy","survival"])
	add("hero","Управление","Вкладки героя","Портрет или H открывает героя. Изменения характеристик применяются после подтверждения. В «Развитии» видны опыт и бонусы от практики. Коснитесь узла карты талантов, чтобы увидеть требования. Перетаскивайте карту и меняйте масштаб двумя пальцами.","explore",["survival","skill/craft","equipment"])
	add("equipment","Управление","Снаряжение","Выберите вещь в сумке. Наденьте или перетащите её на подходящий значок справа. Коснитесь надетой вещи, чтобы снять. Панель внизу принимает оружие и инструменты. Чтобы освободить руки, коснитесь предмета повторно на панели. Наденьте сумку. Выберите сумку или «Все», затем стопку, количество и пустую ячейку. Для поиска и сортировки откройте «Фильтры». В сундуке 24 ячейки. Перетащите предмет или коснитесь ячеек по очереди. Выброшенные вещи лежат 30 минут игрового времени. Перегруз блокирует получение вещей.","shield",["combat","tool/axe"])
	add("orders","Управление","Заказы Прилива","К северу от фонтана войдите в гильдию. Доска слева, отчёты принимает Сай справа. Одна выплата за вылазку, для трофея нужна печать. Первое письмо без боя. У горожан в домах свои заказы и лавки. Монеты указаны в сумке и ничего не весят. Договоры видны в паузе. На карточке нажмите «Карта». Ромб отмечает цель, круг — район поиска, стрелка — направление. После выполнения вернитесь к получателю. «Следить» меняет цель, «Не следить» убирает её с обеих карт. Обычные заказы обновляются, принятые остаются в журнале. Можно передавать вещи по одной. Отказ приостанавливает договор, переданные вещи остаются у заказчика в счёт заказа. За наградой приходите только один раз. У каждой лавки свой запас и касса. Ищите инструменты у кузнеца, одежду у портной, удочку у рыбака. Товар привозят и раскупают с течением игрового времени.","letter",["item/shirt","item/boots"])
	if g.island.land.modern:
		for id:String in g.contracts.FILES:
			var job:=g.contracts.offer(id)
			if id=="tonics" and "elixir.tide" not in g.ITEMS:continue
			add("case/"+id,"Заказы",job[2],g.contracts.PEOPLE[job[0]][0]+" · "+str(job[5])+" мон.\n"+job[7]+"\n"+g.contracts.summary(g,id),"letter",["orders","chart"])
	var route:="Коснитесь конверта у мини-карты, выберите договор и нажмите «Карта»."
	var objective:=g.contracts.target(g)
	if objective:
		var action:="Ищите в пределах круга" if objective.radius else "Идите к ромбу"
		if g.depths.active and objective.get("dungeon","")!=g.depths.active:action="Сначала выйдите наружу"
		route="«%s». %s · %s. Стрелка на краю карты показывает направление по прямой."%[g.contracts.offer(g.contracts.tracking)[2],action,objective.label]
	add("chart","Управление","Карта и животные",route+" Коснитесь мини-карты вверху справа. Двигайте карту пальцем, меняйте масштаб щипком, кнопками или колесом. Совместите прицел и место назначения, нажмите «Флажок». Повторите у метки, чтобы убрать её. Золотые области в разделе «Животные» подтверждены, синие известны по слухам.","explore",["orders","inn","observe"])
	add("inn","Управление","Город и трактир","На западном настиле следуйте по ответвлению. У парных башен идите на восток через ворота. Западный прилавок принимает улов и материалы, продаёт слитки. Трактир и мастерские открыты. Вернитесь тем же путём. Добыча вокруг города запрещена.","camp",["controls"])
	if g.island.land.modern:
		add("streets","Управление","Улицы Прилива","В кварталах %d жителей выходят на смены и прогулки. Коснитесь имени для разговора. Вывеска указывает на открытый дом. Двери остальных домов и складов (%d) заперты на засов. Мастера и доска доступны даже ночью."%[g.town.streets.ROUTES.size(),g.town.walk.private_lots.size()],"explore",["inn"])
	add("controls","Управление","Передвижение","Круг или WASD — движение. Мышью удерживайте левую кнопку. Ведите по миру для поворота и наклона. Два пальца меняют масштаб и направление. На ПК используйте среднюю кнопку и колесо. Пауза → Камера или V открывает настройки для улицы или дома. Рюкзак открывает I, героя — H. 1–5 берут или убирают предмет. Рюкзак → предмет → На панель для назначения или очистки. Перетащите значок на соседний для обмена. Tab открывает рюкзак, G меняет семена. Проведите по списку для прокрутки. Книга открывает занятия. Настройки → Сдвинуть HUD позволяет перетаскивать и масштабировать элементы.","explore",["lessons","pickup","combat"])
	add("pickup","Управление","Добыча","На земле видны все стопки в пределах досягаемости. Возьмите часть или всё доступное. Для разделки экипируйте нож для шкуры. Коснитесь надписи над объектом, нажмите E или правую кнопку мыши. Ветки и камень подбирайте вручную. После рубки, добычи камня или охоты подойдите к свёртку и коснитесь названия добычи или нажмите F. Шкала показывает работу над деревом или залежью. Обычный объект требует %d ед. работы, большой — %d. Экипируйте топор для дерева и кирку для камня. Руками собирайте только мелкие находки."%[g.Balance.WORK[1],g.Balance.WORK[2]],"axe",["tool/axe","tool/pick"])
	add("expedition_note","Управление","Надписи и сигналы","В новых мирах ищите лестницы на приподнятые площадки. Их очертания появятся на карте после первого посещения. Сначала прочтите надпись у дальней стены. Вернитесь к ней после решения и победы над хозяином. Содержимое печати сохраняется при выходе и загрузке. Задачи и находки обновляются с подземельем.","heart_shard",["depths","provenance"])
	add("depths","Управление","Подземелья","Входы отмечаются при разведке. Карта показывает выход и срок обновления. 1 сутки = 8 минут в мире. Пока вы внутри, состав не обновится. В шахте уклоняйтесь поперёк тарана. В склепе покиньте печать. На волне безопасен внутренний круг. Ищите боковые проходы. Механизм ослабляет местного стража и убирает дополнительные круги удара до обновления. Уступайте дорогу пике и выходите из смолы. На отливе держитесь у ядра. Трофеи и материалы забирайте вручную.","ore",["combat","survival","expedition_note"])
	add("combat","Управление","Бой и защита","J — удар, K — блок, Shift — уклон. На экране доступны те же действия. Перед атакой зверя выйдите за контур или блокируйте. Зелёный центр волны безопасен. Ответьте за 1,8 с. Тяжёлый удар срывает замах обычного врага. Щит или K держите до удара, повернувшись к врагу. В начале блока можно парировать. Силы уходят, особенно от тяжёлых попаданий. Сбейте панцирь клевцом. Копью нужен разбег и место за спиной. Герой → Лечить расходует повязку. Попадание изнашивает оружие, отражение удара — щит. При нуле здоровья возродитесь без потери вещей. Охота доступна только по правилам мира.","shield",["arms/shield","observe"])
	add("survival","Выживание","Привал","%s. «Пить» наполняет флягу у воды, в пути расходует 650 мл. «Лечить» — повязка раз в 15 с. Голод, жажда и усталость замедляют работу. В дождь промокаете, в жару быстрее теряете воду. Предельные состояния смертельны и суммируются. См. Герой → Эффекты. Спите у огня, под крышей или в лагере. Удары, стройка и обработка земли тратят силы. Остановитесь для восстановления. Укрытие и огонь помогают согреться. Для перекуса нужны овощи, ягоды или готовое блюдо."%g.vitals.MODES[g.vitals.mode],"fire",["build/fire","recipe/stew"])
	add("camp","Строительство","Лагерь","Стройка → Лагерь или C. Нужна ровная площадка. Материалы — "+cost(g.COST)+". Можно спать. Для готовки поставьте костёр, добавьте дерево и разожгите огонь.","camp",["survival","build/bench"])
	add("cast","Рыбалка","Заброс","У берега выберите заброс. Перед забросом переключайте слой воды. Кефаль и лунник держатся наверху, окунь в толще, форель любит глубокое дно. Внизу выдерживайте паузу минимум 0,62 с. Подсеките при всплеске. Подматывайте и ослабляйте натяжение при рывке. Наживка привлекает окуня, ягоды — кефаль. Расход за заброс. Блесна многоразовая. Подмотка с паузами привлекает хищника. На голый крючок клюёт редко. Проводка у дна длиннее, у поверхности короче. Золотая черта над натяжением показывает сохранность чешуи. За бережное вываживание крупной рыбы получите чешую для масла.","rod",["tool/rod","recipe/bait","recipe/spinner"])
	for key: String in g.Data.TOOLS:
		var tip: String = {"axe":"Ускоряет рубку.","pick":"Разбивает валуны.","rod":"Нужна у воды.","hoe":"Готовит грядку на ровном месте.","spade":"Убирает пустую грядку."}[key]
		var tiers := PackedStringArray()
		for grade: Dictionary in g.Data.GRADES:
			tiers.append("%s — %d применений"%[grade.name,grade.uses])
		add("tool/"+key,"Инструменты",g.Data.TOOLS[key],tip+" Выберите в рюкзаке или на панели. Ремонт в рюкзаке стоит "+cost(g.Balance.REPAIR[g.workshop.tools.get(key,{"grade":0}).grade])+".\n"+"\n".join(tiers),key,["recipe/"+key+"0","recipe/"+key+"2"])
	add("refine","Рецепты","Чистота и выход","Мехи сжимают воздух для раздувания углей. Тигель держит расплав перед заливкой в форму. "+g.make_order("ingot",false,false).preview()+". "+g.make_order("batch_iron",false,false).preview()+". С камнем флюс связывает шлак. "+g.make_order("flux_iron",false,false).preview()+". Из чистого железа выкуйте топор, меч или поножи. При закалке резкое охлаждение сохраняет кромку, а мягкий отпуск снимает часть заломов.","fine_iron",["recipe/flux_iron","recipe/batch_iron","recipe/fine_axe","recipe/fine_sword","recipe/fine_greaves"])
	add("work","Рецепты","Руда, литьё и ковка","Добудьте руду киркой за западным мостом или купите в городе. Уберите серые камни из лотка с рудой, загрузите тигель и добавьте полено. Уберите огонь у метки. Удерживайте тигель до заполнения формы. У наковальни раздайте участки с плюсом и вытяните с минусом. Касайтесь пяти зон. Правьте заломы, переверните деталь через «Далее». Щипцами переверните деталь, при сборке совместите риски. Слишком горячо — уберите огонь, остыло — подогрейте. Точная температура повышает начальную прочность. Вложенные материалы остаются в работе до продолжения.","forge",["item/ore","recipe/ingot","recipe/dagger","talent/temper"])
	add("control/work","Рецепты","Оснастка мастерской","«Точно» удерживает жар и заменяет сложный жест нажатием «Подогнать». На верстаке коснитесь полосы без сучка и следуйте волокнам. Скол экономит силы. На чистом железе тонкая струя помогает получить сталь. Для клинка с заломами выберите мягкий отпуск. Для твёрдого ясеня нужен рубанок. Топорище тяжелее, зато меньше износ. Клин крепче, вязка легче. У готового инструмента в сумке видны масса, качество и прочность.","handle",["recipe/ash_haft","recipe/socket_axe","recipe/ash_axe","work"])
	add("alchemy","Рецепты","Алхимическая проба","У своей лаборатории откройте обе пробы. Звенящая нота идёт первой. Совместите уровень колбы с золотой чертой. Размер искр подсказывает фильтр. Одна примесь исправима перед разливом. Густой состав получается от 90% чистоты, талант снижает порог. Одновременно действуют одно масло и один настой. Дозы принимают вручную с общим перерывом 20 с. Слёзы луны также делят перерыв с перевязкой. Пробы сохраняются в рецептах.","lab",["build/lab","recipe/brew_tide","recipe/brew_edge","recipe/brew_sap"])
	add("yard","Строительство","Склад и своя мастерская","В городе пользуйтесь услугами мастера у чужой станции. За городом поставьте верстак или печь из дерева и камня. Встаньте рядом со станцией и сундуком. Откройте рецепт без части материалов и перенесите недостающее одним касанием. Крыша над станцией добавляет 5% навыка. Винтовой пресс в пределах 2,8 м без преград добавляет 10% и открывает оправку в крытой кузнице. У проб стали и сердцевины порог 85%. Ниже получаются обычные железо и рукоять.","press",["build/bench","build/press","build/roof","build/chest","recipe/steel","recipe/heartwood"])
	add("leather","Рецепты","Выделка и крепления","На верстаке размягчите шкуру для сапог и стёганки. Детали доспехов уплотните. Вырежьте выкройку, затем отметьте три точки крепления напротив проушин из латуни. Повторное касание убирает заклёпку. Для кожи лучше шов крестом. Выделка и совпадение креплений влияют на качество и начальную прочность.","hide",["item/hide","recipe/armor.bracers","recipe/boots","yard"])
	add("careful","Рецепты","Первый надрез","В окне туши выберите «Бережно». Решите, что отделить первым. Только первая нетронутая часть даст больше материала. Понадобятся силы и время, нож износится на единицу. При перерыве результат прежнего надреза остаётся в туше.","hide",["pickup","skill/skinning"])
	for key: String in g.workshop.recipes:
		var r: Array = g.workshop.recipes[key]
		var links := []
		var reason := g.craft_problem(key)
		if key in g.Crafting.Schools.NODES:links.append("talent/"+key)
		var steps := PackedStringArray()
		for id: String in g.Production.plan(key,r):
			steps.append(g.Production.STEPS[id][0])
		if r[1]=="bench" and "hide" in r[0]:links.push_front("leather")
		if r[1] in ["forge","furnace"] or key=="ore":
			links.push_front("work")
			if key in ["batch_iron","flux_iron","ingot"] or "fine_iron" in r[0]:links.append("refine")
		for ingredient: String in r[0]:
			links.append("item/"+ingredient)
		if r[1]!="hand":
			links.push_front("build/"+r[1])
		add("recipe/"+key,"Рецепты",g.workshop.label(key),"Материалы — "+cost(r[0])+".\n"+g.Data.STATIONS[r[1]].title+" · "+g.Data.STATIONS[r[1]].at+". "+g.work_label(key)+"\n"+" → ".join(steps)+"\n"+reason,r[2],links)
	add("provenance","Предметы","Редкость и состояние","%s. Категорию задают происхождение и рецепт. Эпическая экипировка сочетает ремесло и редкое сырьё. Легендарное наследие мастеров иногда встречается в подземельях новых миров. Ступень задаёт конструкция. Качество зависит от работы. Урон и защита учитывают качество. Защита изношенной брони падает, оружие при нуле ломается. Почините выбранную вещь из сумки. На прилавке i открывает сравнение без покупки. При продаже снаряжение разбирают."%", ".join(g.Data.RARITY),"steel_sabre",["equipment","arms/steel_sabre","item/armor.scale"])
	for key: String in g.ITEMS:
		var links := []
		var uses := PackedStringArray()
		for id: String in g.workshop.recipes:
			var r: Array = g.workshop.recipes[id]
			if key in r[0] or key==r[2]:
				links.append("recipe/"+id)
				uses.append(g.workshop.label(id))
		if key in ["wood","stone"]:
			links.push_front("pickup")
		if key in g.garden.CROPS:
			links.push_front("plant/"+key)
		if key in g.line.SPECIES:
			links.push_front("fish/"+key)
		if key in g.Data.Arsenal.WEAPONS:
			links.push_front("arms/"+key)
		var note := "В рюкзаке ×%d · %s"%[g.inventory.get(key,0),g.Data.RARITY[g.Data.rarity(key)]]
		if key.begins_with("elixir."):
			links.push_front("alchemy")
			note+="\n"+g.elixirs.describe(key)
			var kind:=key.get_slice(".",1)
			if kind in g.elixirs.records:note+="\nЛучшая проба · %d%%"%g.elixirs.records[kind]
		if key in g.Cargo.ARMOR:note+="\n"+preload("res://modules/game/appraisal.gd").details(g,{"id":key},false)
		if uses:
			note += "\nСвязанные рецепты — "+", ".join(uses.slice(0,6))
		add("item/"+key,"Предметы",g.ITEMS[key],note,key,links)
	for key: String in g.site.PIECES:
		var piece: Array = g.site.PIECES[key]
		var rule := "Сетка 2 м." if key not in g.site.LOOSE else "Можно выключить сетку."
		if key in ["wall","door","window"]:
			rule += " Нужен край фундамента."
		var links := ["item/"+piece[1].keys()[0],"skill/building"]
		if key in g.Data.STATIONS:
			rule += " "+g.Data.STATIONS[key].purpose
			for id: String in g.workshop.recipes:
				if g.workshop.recipes[id][1]==key:
					links.append("recipe/"+id)
		if key in ["press","roof","chest","bench"]:links.push_front("yard")
		if key=="press":rule+=" Мастерская получает +10% навыка в пределах 2,8 м."
		if key=="lab":links.push_front("alchemy")
		if key=="fire":
			rule += " Рядом с костром нажмите «Костёр». Одно дерево даёт %d с огня. Разожгите вручную. Тушение сохранит остаток."%(g.Balance.FUEL_SECONDS+30*g.skills.rpg.rank("hearth"))
		if key=="roof":
			rule += " Положите пол или фундамент. Начните у стены или стойки. До 3 секций через общие рёбра. Перед разбором проверьте опору."
		if key=="post":
			rule += " Балка с опорой на пол или фундамент для больших пролётов."
		add("build/"+key,"Строительство",piece[0],cost(g.build_cost(key))+". "+rule+"\nB открывает стройку. Коснитесь почвы, выберите поворот (R) и подтвердите зелёный контур. Демонтаж возвращает половину с округлением вниз.",key,links)
	for key: String in g.garden.CROPS:
		var crop: Array = g.garden.CROPS[key]
		add("plant/"+key,"Растения",g.ITEMS[key],"Базовый срок — %d с. Возьмите мотыгу. Вскопайте, выберите семена, посадите и полейте на месте. %s Урожай — 2–3 шт. и 2 семени. Сейчас семян %d."%[crop[0],"Переносит сумерки." if crop[2]<1 else "Предпочитает солнечный свет.",g.garden.seeds[key]],key,["tool/hoe","item/"+key])
	for key: String in g.line.SPECIES:
		var fish: Array = g.line.SPECIES[key]
		add("fish/"+key,"Рыбалка",fish[0],"%s · %s\nУдочка и необязательная наживка. Для ухи отнесите рыбу к огню."%[fish[1],g.line.HABITATS[key]],key,["cast","recipe/soup_"+key])
	add("observe","Животные","Полевые заметки","Подойдите к животному на 4 м в открытом месте. Запись появится после наблюдения. Охота не требуется.","animals",["controls"])
	for key in g.observed:
		var facts: Dictionary = g.regions.sightings.get(key,{})
		var labels := PackedStringArray()
		var mask := 0
		for source: String in facts:
			labels.append(g.regions.SOURCES[source])
			if source!="rumour":
				mask |= int(facts[source])
		var sources := ", ".join(labels) if labels else "Личное наблюдение"
		var land:=preload("res://modules/world/frontier.gd")
		var places:=PackedStringArray()
		for n in range(1,land.NAMES.size()):
			if mask & (1<<(8+n)):places.append(land.NAMES[n])
		if not places.is_empty():sources+="\nМатерик · "+", ".join(places)
		add("animal/"+key,"Животные",NAMES[key],sources+"\nМини-карта → Животные. Золото — подтверждённые области. Синим отмечены слухи.","animals",["observe"])
		entries["animal/"+key].map = mask
		if key in Journey.Ecology.Frontier.NOTES and (facts.has("seen") or facts.has("combat")):
			entries["animal/"+key].body += "\n"+Journey.Ecology.Frontier.NOTES[key]
	var r := g.skills.rpg
	add("progression","Навыки","Уровни и таланты","Портрет → Таланты. Общие очки идут в характеристики, очки профессий открывают таланты. Выберите специальность и ведите по карте. Масштаб меняют два пальца. Требования через «или» дают разные пути. Перед бесплатным сбросом закончите заготовки, рыбалку и разгрузите сумки.","explore")
	for id: String in r.TREE:
		var t: Dictionary = r.TREE[id]
		add("talent/"+id,"Навыки",t.name,"%s · %s. Рангов %d. %s"%[r.TRACKS[t.track],t.effect,t.cap,r.requires(id)],"explore",["progression"])
	for key: String in g.skills.SKILLS:
		add("skill/"+key,"Навыки",g.skills.SKILLS[key][0],"%s\nУровень %d · опыт %d / %d\n%s"%[g.skills.SKILLS[key][1],g.skills.level(key),g.skills.xp[key],g.skills.next(key),g.skills.benefit(key)],key,["controls","pickup"])
	for key: String in g.Data.Arsenal.WEAPONS:
		var links := ["combat"]
		if key in g.workshop.recipes:
			links.append("recipe/"+key)
		add("arms/"+key,"Оружие",g.Data.Arsenal.WEAPONS[key].name,g.Data.Arsenal.describe(key)+"\n"+g.encounter.MODES[g.encounter.mode],key,links)
