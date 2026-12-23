extends RefCounted

# Stable IDs are persisted. An empty step means free play between field lessons.
const MODULES := {
	"intro":["move","zoom","pickup","gravel","axe","hand_axe","chop","take_wood","pick","hand_pick","mine","take_stone","wear","placed_camp","switch","placed_fire","fuel","light"],
	"farm":["hand_hoe","till","seed","sow","water","harvest"],
	"fish":["hand_rod","cast","hooked","catch"],
	"skills":["skills"],
	"wild":["animal"],
	"survival":["drink","rest"],
	"combat":["equip","guard","dodge","strike"],
	"workshop":["recipe"],
	"repair":["repair"],
	"hud":["panel","camera","pack_panel","pause_panel","save"],
	"bags":["bags","stack","move_stack","tidy"],
	"bar":["find_gear","pin_item","slot","use_slot","put_away"],
	"loot":["open_drop","take_drop"],
	"bench":["at_bench","stock","board"],
	"smelt":["ore","at_furnace","loaded","ingot"],
	"forge":["at_forge","forged"],
	"cook":["at_fire","cooked"],
	"skin":["knife","carcass","cut","claim"],
	"hero":["summary","attributes","tracks","talents","node"],
	"bestiary":["notes"],
	"trade":["stall","deal"],
	"travel":["atlas","cross"],
	"roof":["placed_base","bearing","placed_roof"],
	"city":["city","inside","upstairs","home"],
	"layout":["preferences","layout","layout_done"],
	"building":["site","turn","built","another"]
}
# Title, emblem, orientation before the first tap. IDs also index the journal.
const CHAPTERS := {
	"intro":["Первые шаги","camp","Книга открывает занятия, палатка — стройку. Внизу панель предметов. Если не хватает материалов, отложите урок. Журнал доступен из паузы."],
	"hud":["Экран и сохранение","explore","Портрет открывает героя. Книга ведёт к занятиям, палатка к стройке, сумка к вещам. Справа ↻ меняет камеру, + и − меняют масштаб. Пауза открывает журнал уроков."],
	"layout":["Настройка экрана","explore","В настройках можно сменить руку, размер кнопок и контраст. Стиль B или C и смена ночью выбираются отдельно от качества. Настройки внешности тоже здесь."],
	"loot":["Добыча на земле","wood","Срубите дерево или разбейте валун. Название и число над свёртком открывают именно его. Оставшиеся вещи ждут на месте, пока идёт таймер."],
	"bags":["Сумки и вес","bag.field","Вверху два предела — ячейки и общий вес. Сумка тоже весит. Наденьте её через «Снаряжение». Вкладки переключают сумки, «Все» показывает их рядом. Нужна стопка и свободная ячейка."],
	"bar":["Быстрая панель","axe","Приготовьте инструмент. Его можно взять из сумки или назначить на панель. Перетащите значок на соседний для обмена. Цифры 1–5 работают как касание."],
	"repair":["Износ и ремонт","pick","Полоска показывает износ. Коснитесь инструмента в сумке для точных чисел. Нужны материалы из карточки. Если инструмент цел, сначала поработайте им."],
	"building":["Строительство","camp","Палатка открывает каталог. Перетаскивайте контур, «Сетка» меняет привязку доступных объектов. Красный контур объясняет препятствие. Выход отменяет только предпросмотр."],
	"workshop":["Ручная сборка","axe","Книга → Ручное создание. Приготовьте полено. Если инструменты уже есть, сделайте шнур. Переносите от лиловой метки к мятной. «?» объясняет шаг. Выход сохраняет вложенные материалы в заготовке."],
	"bench":["Деревообработка","bench","Поставьте верстак через палатку → Станции или найдите его в городе. Для бруса возьмите полено. Сверяйте материалы и условия в рецепте."],
	"smelt":["Переплавка","furnace","С киркой пересеките западный мост. К северу от настила есть железо. Возьмите руду и полено. Затем плавьте в печи. Огонь можно убрать и включить снова. Лиловый участок шкалы даёт лучший результат."],
	"forge":["Ковка","forge","Возьмите слиток, дерево и исправный топор для подгонки. Проверьте требуемый опыт в рецепте. Печь даёт слитки, кузница придаёт форму. В мирном мире доступны поножи и инструменты."],
	"cook":["Кулинария","fire","Зажгите костёр. Для ухи подойдёт пойманная рыба. Для овощной похлёбки возьмите редис и пшеницу. Дрова сгорают только при горении."],
	"farm":["Огород","hoe","Подготовьте мотыгу через книгу → Ручное создание. Кнопки у земли меняются с состоянием грядки. Лопата убирает пустую грядку. Время идёт в мире, закройте меню."],
	"fish":["Рыбалка","rod","Сделайте удочку через книгу → Ручное создание. Подойдите к воде. Наживка облегчает вываживание. Подсеките при всплеске и ослабляйте натяжение при рывках."],
	"survival":["Потребности","fire","Нажмите портрет героя. В обзоре видны запасы воды и еды. Перекус требует еды, сон — лагеря или огня. Отдых доступен и в пути."],
	"combat":["Охота и защита","shield","Сделайте дубину у верстака. Щит на экране включает блок, двойная стрелка — уклон, клинок — удар. Следите за запасом сил и предупреждением зверя."],
	"skin":["Разделка","dagger","Скуйте кинжал. Добудьте зверя и подойдите к туше. Для разделки нужен кинжал в руке. Действие расходует прочность один раз."],
	"hero":["Герой и таланты","explore","Портрет открывает обзор. Сумки показывают экипировку, эффекты — усиления, связи — репутацию, итоги — статистику. Для урока очки тратить не нужно."],
	"skills":["Практика","logging","Действия развивают навыки. Посмотрите уровень, опыт и следующий бонус, не расходуя очков талантов."],
	"wild":["Наблюдение","animals","Подойдите к зверю без препятствий и держите его в поле зрения. Убивать его не нужно. Появление зверя за кадром не считается."],
	"bestiary":["Бестиарий и карта","animals","Сначала понаблюдайте за зверем. В справочнике поиск работает по названию и тексту. Раздел «Животные» содержит только ваши открытия. На карте отмечены известные районы."],
	"trade":["Торговля","ingot","В городе от входа идите на запад к лавке. Принесите улов, урожай или древесину. Продайте товар, чтобы купить слиток. Лавке нужны деньги и товар, а вам место в сумках."],
	"roof":["Крыша и опоры","roof","В стройке поставьте фундамент, на него стену или стойку, сверху крышу. Можно продлить её на три соседние секции по ребру. До разбора последней опоры добавьте другую."],
	"travel":["За пролив","explore","Карта открывается из паузы. При начальной камере запад — влево вверх. Найдите настил у западного берега. На другом конце дороги — город. В глуши ищите следы древних построек."],
	"city":["Город и этажи","camp","От центра острова пройдите западный мост, следуйте по дороге к башням. В городе есть мастерские, рынок и трактир. Рубить и копать в окрестностях города нельзя."]
}
const STEPS := {
	"move":["Потяните круглый стик или нажмите WASD. Пройдите метр.","stick"],
	"zoom":["Нажмите + или −. Изменится масштаб камеры.","zoom_in"],
	"pickup":["Подойдите к веткам под стрелкой и нажмите надпись над ними.","collect"],
	"gravel":["У стрелки нажмите «Подобрать». Камень нужен для лагеря.","collect"],
	"axe":["Откройте книгу. Для топора I нажмите «Создать» и соберите детали.","tab/craft"],
	"hand_axe":["Нажмите топор на панели. Ещё раз — убрать. Назначить можно в сумке.","hand/axe"],
	"chop":["У дерева нажимайте «Рубить» с паузой в секунду.","collect"],
	"take_wood":["Нажмите «Дерево ×…» над связкой или F, затем «Взять всё доступное».","nearby"],
	"pick":["Книга → Кирка I. Пройдите шаги сборки.","tab/craft"],
	"hand_pick":["Выберите кирку на панели или экипируйте в рюкзаке.","hand/pick"],
	"mine":["Подойдите к валуну. Нажимайте «Дробить» с паузами до разрушения валуна.","collect"],
	"take_stone":["Нажмите «Камень ×…» над добычей или F, затем «Взять всё доступное».","nearby"],
	"wear":["Откройте сумку и коснитесь кирки. Полоса и числа покажут прочность.","tab/pack"],
	"placed_camp":["Палатка → Лагерь → Выбрать место. Поставьте зелёный шатёр на свободной земле.","build"],
	"switch":["Стройка остаётся открытой. Нажмите «Выбор» → «Костёр» → «Выбрать место».","build"],
	"placed_fire":["Перетащите очаг рядом с собой. Подтвердите зелёный контур. Костёр пока не горит.","build"],
	"fuel":["Выйдите из стройки. Коснитесь надписи над очагом, затем добавьте дрова.","nearby"],
	"light":["У костра нажмите «Разжечь». Огонь согревает и позволяет готовить.","nearby"],
	"hand_hoe":["Создайте мотыгу из дерева вручную и возьмите её с нижней панели.","hand/hoe"],
	"till":["На свободном ровном месте нажмите «Вскопать». Грядка появится под ногами.","collect"],
	"seed":["Над грядкой нажмите название семян, чтобы сменить культуру.","seed"],
	"sow":["Выберите нужные семена и нажмите «Посадить» на пустой грядке.","collect"],
	"water":["Встаньте на посев и нажмите «Полить». Следите за влажностью.","collect"],
	"harvest":["Следите за влагой. На стадии 4/4 нажмите «Собрать» для получения урожая и семян.","collect"],
	"hand_rod":["Создайте удочку вручную и возьмите её с нижней панели.","hand/rod"],
	"cast":["У воды нажмите «Рыбалка». Выберите заброс с наживкой или без неё.","collect"],
	"hooked":["Дождитесь всплеска и сразу подсекайте.","collect"],
	"catch":["Тяните в мятном секторе, отпускайте при рывке. Решите, оставить улов или выпустить.","collect"],
	"skills":["Портрет → Развитие. Выберите профессию и сравните бонусы от практики.","break/open"],
	"animal":["Подойдите к зверю под стрелкой на четыре метра для наблюдения.","stick"],
	"drink":["У берега нажмите портрет → «Выпить воды».","break/open"],
	"rest":["Нажмите портрет → «Отдохнуть» и дождитесь восстановления сил.","break/open"],
	"equip":["Возьмите оружие в сумке или на панели. Дубину делают у верстака.","pack"],
	"guard":["Нажмите значок щита. Защита действует короткое время.","block"],
	"dodge":["Нажмите двойную стрелку, чтобы уйти с линии атаки.","evade"],
	"strike":["Подойдите к добыче и нанесите удар в сторону зверя кнопкой с клинком.","strike"],
	"recipe":["Книга → Ручное создание. Завершите сборку любого простого предмета.","tab/craft"],
	"repair":["Сумка → изношенный инструмент → Карточка предмета → Починить.","pack"],
	"panel":["Нажмите портрет слева. В обзоре видны опыт, здоровье и запас сил.","break/open"],
	"camera":["Нажмите ↻ и поверните камеру. Наклон под крышей хранится отдельно.","view"],
	"pack_panel":["Откройте сумку. Сверху указаны занятые ячейки и вес со всеми вещами.","pack"],
	"pause_panel":["Крайняя кнопка справа в ряду меню ставит игру на паузу. Откройте её.","pause"],
	"save":["Нажмите «Сохранить». Чтобы выйти с записью мира, используйте «Сохранить и выйти».","pause"],
	"bags":["Коснитесь сумки. В верхней строке проверьте оба лимита — ячейки и вес.","pack"],
	"stack":["Выберите стопку в сумке. Вкладки сверху меняют сумку.","pack"],
	"move_stack":["Укажите количество кнопками − и +. Коснитесь пустой ячейки или перетащите стопку.","pack"],
	"tidy":["Нажмите «Собрать». Игра объединит стопки и заново разложит вещи.","pack"],
	"find_gear":["В сумке коснитесь инструмента или оружия, которое хотите назначить.","pack"],
	"pin_item":["Нажмите «На панель» у выбранного предмета.","pack"],
	"slot":["Выберите ячейку. Назначение можно отменить кнопкой «Убрать с панели».","pack"],
	"use_slot":["Закройте меню и возьмите предмет с нижней панели. Подсветка показывает выбор.",""],
	"put_away":["Коснитесь активной ячейки ещё раз, чтобы освободить руки.",""],
	"open_drop":["Нажмите надпись над добычей на земле. Так открывается один свёрток.","nearby"],
	"take_drop":["Выберите количество кнопками − и +, затем возьмите часть стопки или всё.","nearby"],
	"at_bench":["Коснитесь «Изготовить» над верстаком. Если его нет, постройте через палатку.","nearby"],
	"board":["Выберите брус. Расколите дерево вдоль волокон, затем распилите заготовку.","nearby"],
	"stock":["Выберите брус. Перенесите дерево с лиловой метки на мятную. Можно коснуться меток по очереди.","nearby"],
	"ore":["Возьмите кирку за западный мост. Разбейте жилу железа и коснитесь свёртка. Руду также продают в городе.","collect"],
	"loaded":["Выберите железный слиток. Перетащите руду в печь или коснитесь обеих меток.","nearby"],
	"at_furnace":["С рудой и поленом нажмите «Переплавить» над печью.","nearby"],
	"ingot":["Добавьте дрова, нагрейте и залейте в форму.","nearby"],
	"at_forge":["Нажмите «Ковать» над кузницей. Проверьте слитки, дерево, опыт и топор.","nearby"],
	"forged":["Нагрейте слиток, куйте обе стороны. Если остыл, нажмите «Подогреть». Завершите сборку.","nearby"],
	"at_fire":["Коснитесь горящего костра и выберите «Готовить». Если он погас, разожгите.","nearby"],
	"cooked":["Выберите блюдо. Нарежьте продукты, положите в котелок и снимите с огня.","nearby"],
	"knife":["Возьмите кинжал в руки через сумку или панель.","hand/dagger"],
	"carcass":["После охоты коснитесь «Разделать» над тушей, пока она не исчезла.","nearby"],
	"cut":["Нажмите «Разделать кинжалом». Дождитесь завершения работы.","nearby"],
	"claim":["Возьмите материалы из разделанной туши. Остаток хранится до конца таймера.","nearby"],
	"summary":["Нажмите портрет. В обзоре видны уровень, опыт и свободные очки.","break/open"],
	"attributes":["Коснитесь характеристики. Кнопки + и − меняют прогноз. Списание только после подтверждения.","break/open"],
	"tracks":["Откройте «Развитие». Каждая профессия даёт собственный опыт и очки талантов.","break/open"],
	"talents":["Выберите «Таланты». Двумя пальцами меняйте масштаб, одним двигайте карту.","break/open"],
	"node":["Коснитесь узла для просмотра требований. «Изучить» потратит очко пути.","break/open"],
	"notes":["Книга → Справочник. Найдите имя замеченного зверя и откройте статью с картой.","journal"],
	"atlas":["Откройте паузу и выберите «Карта». Север сверху, запад слева.","pause"],
	"cross":["От середины острова идите на запад через мост и сойдите на другой берег.","stick"],
	"placed_base":["Поставьте фундамент на ровной земле через меню стройки.","build"],
	"bearing":["На фундамент установите стойку в центре или стену по краю.","build"],
	"placed_roof":["Поставьте крышу на опору. Продлевайте по соседним основаниям, до трёх секций по ребру.","build"],
	"stall":["У западного прилавка города нажмите «Торговать».",""],
	"deal":["Укажите размер партии. Продайте ресурс из сумки или купите товар.",""],
	"city":["Пройдите на запад по настилу и дороге. Коснитесь «Пройти ворота» у двух башен.","nearby"],
	"inside":["Пройдите через дверь в здание с лестницей. Камера сохранит наклон.",""],
	"upstairs":["Следуйте к метке ↑ и пройдите по лестнице на второй этаж.",""],
	"home":["Спуститесь, выйдите из здания и вернитесь на площадь к входу. Нажмите «За ворота».",""],
	"preferences":["Нажмите паузу, затем «Настройки».","pause"],
	"layout":["Выберите настройку расположения HUD. Перетащите нужный элемент.","pause"],
	"layout_done":["Кнопки − и + меняют размер. Подтвердите расположение кнопкой «Готово».","pause"],
	"site":["Палатка → выберите доступную постройку → «Выбрать место».","build"],
	"turn":["Поверните контур кнопкой «Поворот».","build"],
	"built":["Перетащите контур на свободное место. Если он зелёный, нажмите «Поставить».","build"],
	"another":["«Выбор» меняет объект без выхода из стройки. Нажмите «Выбор» или «Выйти».","build"]
}
var enabled := false
var active := false
var explaining := false
var bookmarks := {} # chapter -> next stable step ID
var skipped: Array[String] = []
var step := ""
var distance := 0.0
var seen: Array[String] = []

func configure(allow: bool) -> void:
	bookmarks.clear()
	skipped.clear()
	enabled = allow
	active = allow
	step = "move" if allow else ""
	distance = 0
	seen.clear()
	explaining = allow

func section() -> String:
	for key: String in MODULES:
		if step in MODULES[key]:
			return key
	return ""

func protected_intro() -> bool:
	return active and step in MODULES.intro

func available(key: String, needs: int, hunting: int) -> bool:
	return key in MODULES and (key!="survival" or needs!=0) and (key not in ["combat","skin"] or hunting!=0)

func select(key: String, needs: int, hunting: int, restart: bool=false) -> bool:
	if not enabled or not available(key,needs,hunting):
		return false
	if step:
		bookmarks[section()] = step
	if restart:
		bookmarks.erase(key)
		skipped.erase(key)
		seen.erase(key)
		if key=="intro":
			distance = 0
	step = bookmarks.get(key,MODULES[key][0])
	bookmarks.erase(key)
	active = true
	explaining = restart and key=="intro" and step=="move"
	return true

func event(key: String, skip: bool=false) -> bool:
	if not active or explaining or key!=step:
		return false
	var chapter := section()
	if skip and chapter not in skipped:
		skipped.append(chapter)
	var order: Array = MODULES[chapter]
	var i := order.find(step)+1
	if i<order.size():
		step = order[i]
	else:
		if chapter not in seen:
			seen.append(chapter)
		step = ""
		active = false
	return true

func encode() -> Array:
	# Keep the six fields understood by older schema 9 builds.
	var intro := section()=="intro"
	return [enabled,active and intro,step if intro else "",distance,explaining and intro,["intro"] if "intro" in seen else []]

func journal() -> Dictionary:
	return {"v":1,"step":step,"active":active,"marks":bookmarks,"seen":seen,"skipped":skipped}

func read_journal(data: Variant) -> bool:
	if not data is Dictionary or data.get("v")!=1 or not data.get("step") is String or not data.get("active") is bool:
		return false
	if not data.get("marks") is Dictionary or data.marks.size()>MODULES.size():
		return false
	for id: String in data.marks:
		if id not in MODULES or not data.marks[id] is String or data.marks[id] not in MODULES[id]:
			return false
	for field: String in ["seen","skipped"]:
		if not data.get(field) is Array or data[field].size()>MODULES.size():
			return false
		var entries: Array[String] = []
		for id: Variant in data[field]:
			if not id is String or id not in MODULES or id in entries:
				return false
			entries.append(id)
		if field=="seen":
			seen = entries
		else:
			skipped = entries
	if (data.step and (not enabled or data.step not in STEPS)) or (data.active and not data.step):
		return false
	if (step or data.step in MODULES.intro) and (data.step!=step or data.active!=active):
		return false
	step = data.step
	active = data.active
	bookmarks = data.marks
	return section() not in bookmarks

func restore(data: Variant) -> bool:
	if not data is Array or data.size() not in [4,6] or not data[0] is bool or not data[1] is bool:
		return false
	if not data[2] is String or not data[3] is float or not is_finite(data[3]) or data[3]<0 or data[3]>1:
		return false
	enabled = data[0]
	active = data[1]
	step = data[2]
	distance = data[3]
	if data.size()==4:
		step = {"pack":"axe","craft":"axe","extract":"hand_axe","build":"placed_camp"}.get(step,step)
		explaining = active and step=="move"
		if section()!="intro":
			seen.append("intro")
	else:
		if not data[4] is bool or not data[5] is Array or data[5].size()>MODULES.size():
			return false
		explaining = data[4] and step=="move"
		for key: Variant in data[5]:
			if not key is String or not MODULES.has(key) or key in seen:
				return false
			seen.append(key)
	return (not step or STEPS.has(step)) and (not active or (enabled and step!="")) and (not explaining or active)
