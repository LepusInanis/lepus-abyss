extends RefCounted

# Stable IDs are persisted. An empty step means free play between field lessons.
const MODULES := {
	"intro":["move","zoom","pickup","gravel","axe","hand_axe","chop","take_wood","pick","hand_pick","mine","take_stone","wear","placed_camp","switch","placed_fire","fuel","light"],
	"farm":["hand_hoe","till","seed","sow","water","harvest"],
	"fish":["hand_rod","cast","catch"],
	"skills":["skills"],
	"wild":["animal"],
	"survival":["drink","rest"],
	"combat":["equip","guard","dodge","strike"],
	"workshop":["recipe"],
	"repair":["repair"]
}
const STEPS := {
	"move":["Сдвиньте круг или нажмите WASD. Пройдите один метр.","stick"],
	"zoom":["Нажмите + или −. Изменится масштаб камеры.","zoom_in"],
	"pickup":["Подойдите к веткам под стрелкой. Нажмите «Подобрать» для получения дерева.","collect"],
	"gravel":["Подберите гальку под стрелкой. Камень пригодится для лагеря.","collect"],
	"axe":["Сумка → Ремесло → Топор I → Создать. Если топор уже есть, выберите его в сумке.","tab/craft"],
	"hand_axe":["Нажмите топор на панели. Повторное касание убирает его. Назначение — рюкзак → топор → На панель.","hand/axe"],
	"chop":["Подойдите к дереву. Нажимайте «Рубить» с паузой около секунды до падения дерева.","collect"],
	"take_wood":["Подойдите к связке древесины. Нажмите «Подобрать» или F. Материалы попадут в рюкзак.","nearby"],
	"pick":["Сумка → Ремесло → Кирка I → Создать. Готовую кирку выберите в сумке.","tab/craft"],
	"hand_pick":["Выберите кирку на панели или экипируйте в рюкзаке.","hand/pick"],
	"mine":["Подойдите к валуну. Нажимайте «Дробить» с паузами до разрушения валуна.","collect"],
	"take_stone":["Подберите камень кнопкой «Подобрать» или F. Теперь можно строить.","nearby"],
	"wear":["Откройте сумку и выберите кирку. Проверьте остаток прочности над кнопкой ремонта.","tab/pack"],
	"placed_camp":["Палатка → Лагерь → Выбрать место. Поставьте зелёный шатёр на свободной земле.","build"],
	"switch":["Стройка остаётся открытой. Нажмите «Выбор» → «Костёр» → «Выбрать место».","build"],
	"placed_fire":["Перетащите очаг рядом с собой. Подтвердите зелёный контур. Костёр пока не горит.","build"],
	"fuel":["Выйдите из стройки. У очага нажмите «Костёр» → «Добавить дрова».","nearby"],
	"light":["У костра нажмите «Разжечь». Огонь согревает и позволяет готовить.","nearby"],
	"hand_hoe":["Создайте мотыгу из дерева в ремесле и возьмите её с нижней панели.","hand/hoe"],
	"till":["На свободном ровном месте нажмите «Вскопать». Грядка появится под ногами.","collect"],
	"seed":["Над грядкой нажмите название семян, чтобы сменить культуру.","seed"],
	"sow":["Выберите нужные семена и нажмите «Посадить» на пустой грядке.","collect"],
	"water":["Встаньте на посев и нажмите «Полить». Следите за влажностью.","collect"],
	"harvest":["Следите за влагой. На стадии 4/4 нажмите «Собрать» для получения урожая и семян.","collect"],
	"hand_rod":["Создайте удочку в ремесле и возьмите её с нижней панели.","hand/rod"],
	"cast":["У воды нажмите «Рыбалка». Выберите заброс с наживкой или без неё.","collect"],
	"catch":["Зажимайте и отпускайте «Тянуть», удерживая метку в зелёной зоне до улова.","collect"],
	"skills":["Выберите навык в списке. Посмотрите опыт и бонус следующего уровня.","tab/skills"],
	"animal":["Подойдите к зверю под стрелкой на четыре метра для наблюдения.","stick"],
	"drink":["У берега нажмите сердце → «Выпить воды».","break/open"],
	"rest":["Нажмите сердце → «Отдохнуть» и дождитесь восстановления сил.","break/open"],
	"equip":["Создайте оружие в ремесле и возьмите его в руки на панели.","tab/craft"],
	"guard":["Нажмите «Блок». Защита действует короткое время.","block"],
	"dodge":["Нажмите «Уклон», чтобы уйти с линии атаки.","evade"],
	"strike":["Подойдите к добыче и нанесите удар оружием. Охоту можно пропустить.","collect"],
	"recipe":["Выберите доступный рецепт и создайте предмет. У верстака доступны усиленные инструменты.","tab/craft"],
	"repair":["Выберите изношенный инструмент в сумке. Проверьте стоимость и нажмите «Починить».","tab/pack"]
}
var enabled := false
var active := false
var explaining := false
var step := ""
var distance := 0.0
var seen: Array[String] = []

func configure(allow: bool) -> void:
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

func offer(key: String, needs: int, hunting: int) -> bool:
	if not enabled or step or key in seen or not MODULES.has(key) or not "intro" in seen:
		return false
	if (key=="survival" and not needs) or (key=="combat" and not hunting):
		return false
	step = MODULES[key][0]
	active = true
	explaining = true
	return true

func event(key: String, _needs: int, _hunting: int) -> bool:
	if not active or explaining or key!=step:
		return false
	var chapter := section()
	var order: Array = MODULES[chapter]
	var i := order.find(step)+1
	if i<order.size():
		step = order[i]
		explaining = true
	else:
		if chapter not in seen:
			seen.append(chapter)
		step = ""
		active = false
	return true

func encode() -> Array:
	return [enabled,active,step,distance,explaining,seen]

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
		explaining = active
		if section()!="intro":
			seen.append("intro")
	else:
		if not data[4] is bool or not data[5] is Array or data[5].size()>MODULES.size():
			return false
		explaining = data[4]
		for key: Variant in data[5]:
			if not key is String or not MODULES.has(key) or key in seen:
				return false
			seen.append(key)
	return (not step or STEPS.has(step)) and (not active or (enabled and step!="")) and (not explaining or active)
