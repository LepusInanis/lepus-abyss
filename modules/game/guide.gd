extends RefCounted

# Stable event IDs instead of array offsets so saves tolerate reordered lessons.
const STEPS := {
	"move":["Сдвиньте левый круг или нажмите WASD. Пройдите один метр.", "stick"],
	"zoom":["Нажмите + или −, чтобы изменить масштаб камеры.", "zoom_in"],
	"pickup":["В золотом кольце подберите ветки или гальку кнопкой с топором.", "collect"],
	"pack":["Откройте рюкзак сверху. Здесь видны запасы и снаряжение.", "pack"],
	"craft":["Создайте топор или кирку из дерева в «Ремесле» или выберите готовый инструмент в рюкзаке.", "tab/craft"],
	"extract":["Найдите дерево или валун. Нажимайте топор с паузами до заполнения шкалы.", "collect"],
	"build":["В «Стройке» выберите модуль и место. Подтвердите бирюзовый силуэт.", "build"],
	"till":["Создайте мотыгу из дерева. На ровном месте откройте «Огород» → «Вскопать».", "tab/farm"],
	"sow":["На грядке выберите семена и нажмите «Посадить».", "tab/farm"],
	"water":["Полейте посев в «Огороде». Выйдите из меню, чтобы растение росло.", "tab/farm"],
	"harvest":["Вернитесь к грядке при росте 100% и соберите урожай.", "tab/farm"],
	"cast":["Создайте удочку. У воды выберите «Рыбалка» → «Заброс» → «Без наживки».", "tab/fish"],
	"catch":["Нажимайте и отпускайте «Тянуть». Держите метку в зелёной зоне до улова.", "cast/plain"],
	"skills":["Посмотрите опыт и бонусы на вкладке «Навыки» рюкзака.", "tab/skills"],
	"animal":["Подойдите к зверю или птице на 4 м, чтобы наблюдать за ним.", ""],
	"drink":["Подойдите к берегу. В «Привале» выпейте воды, чтобы восполнить запас.", "break/open"],
	"rest":["Нажмите «Привал» → «Отдохнуть» и дождитесь восстановления сил.", "break/open"],
	"equip":["Создайте оружие в ремесле и возьмите его в руки в рюкзаке.", "pack"],
	"guard":["Нажмите «Блок» перед ударом. Защита действует короткое время.", "block"],
	"dodge":["Нажмите «Уклон» и уйдите с линии атаки.", "evade"],
	"strike":["В радиусе оружия нажмите «Удар». Охоту можно пропустить.", "strike"]
}
var enabled := false
var active := false
var step := "move"
var distance := 0.0

func configure(allow: bool) -> void:
	enabled = allow
	active = allow

func event(key: String, needs: int, hunting: int) -> bool:
	if not active or key != step:
		return false
	var order := STEPS.keys()
	for i in range(order.find(step)+1,order.size()):
		var next: String = order[i]
		if next in ["drink","rest"] and not needs:
			continue
		if next in ["equip","guard","dodge","strike"] and not hunting:
			continue
		step = next
		return true
	step = ""
	active = false
	return true

func encode() -> Array:
	return [enabled,active,step,distance]

func restore(data: Variant) -> bool:
	if not data is Array or data.size()!=4 or not data[0] is bool or not data[1] is bool:
		return false
	if not data[2] is String or (data[2]!="" and not STEPS.has(data[2])):
		return false
	if not data[3] is float or not is_finite(data[3]) or data[3]<0 or data[3]>1:
		return false
	enabled = data[0]
	active = data[1]
	step = data[2]
	distance = data[3]
	return not active or (enabled and step!="")
