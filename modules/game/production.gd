extends RefCounted
## A workpiece is only a plan. Even its fuel stays reserved in the bag until
## Journey validates the final transfer. Closing a station discards this state.
const STEPS := {
	"split":["Расколоть", "Разделите полено вдоль волокон."],
	"saw":["Распилить", "Выровняйте торцы заготовки."],
	"haft":["Выстругать рукоять", "Снимите кору и подгоните дерево к ладони."],
	"staff":["Выстругать древко", "Снимите стружку от комля к вершине."],
	"carve":["Вырезать насадку", "Сформируйте рабочий край из оставшейся древесины."],
	"knap":["Обтесать камень", "Сбейте лишние грани, сохранив кромку."],
	"wash":["Промыть", "Отделите тяжёлую железную фракцию от песка."],
	"bind":["Закрепить насадку", "Посадите головку в паз и затяните обвязку."],
	"join":["Собрать", "Подгоните детали, проверьте крепления."],
	"wind":["Натянуть", "Закрепите прочную нить с обеих сторон."],
	"strip":["Разделить волокна", "Вытяните длинные полосы луба."],
	"twist":["Скрутить шнур", "Скручивайте пряди в противоположных направлениях."],
	"cut":["Раскроить", "Разложите материал и вырежьте детали."],
	"stitch":["Прошить", "Стяните края и укрепите шов."],
	"slice":["Нарезать", "Уберите жёсткие части и нарежьте мелко."],
	"mix":["Замешать", "Скатайте небольшие порции наживки."],
	"pot":["В котелок", "Добавьте подготовленные продукты в воду."],
	"serve":["Снять с огня", "Разлейте горячее блюдо по мискам."],
	"load":["Загрузить", "Поместите сырьё в тигель."],
	"fuel":["Добавить дрова", "Одно полено на весь цикл, включая повторный нагрев."],
	"heat":["Раздуть мехи", "Следите за температурой. Лиловая зона даёт лучший результат."],
	"pour":["Залить в форму", "Наклоните тигель над формой, пока расплав не остыл."],
	"mold":["Выбить из формы", "Освободите отливку от песка."],
	"move":["На наковальню", "Перенесите горячий слиток на наковальню."],
	"strike":["Ударить молотом", "Куйте горячую заготовку. Если она потемнеет, верните её в горн."],
	"flip":["Перевернуть", "Поверните металл и обработайте вторую сторону."],
	"quench":["Закалить", "Охладите раскалённую сталь в воде."],
	"grind":["Заточить", "Проведите кромкой по точильному камню."],
}
const METAL := ["sword","dagger","battleaxe","maul","spear","armor.greaves_iron"]
var steps: Array
var index := 0
var heat := 25.0
var ideal := 900.0
var heating := false
var skill := 0.0
var boost := 0.0
var marks: Array[float] = []
var craft_type: String

static func plan(key: String, r: Array) -> Array:
	if r[1]=="furnace":
		return ["load","fuel","heat","pour","mold"]
	if r[1]=="fire":
		return ["slice","pot","serve"]
	var long_handle := key.begins_with("rod") or key=="spear"
	var handle := "staff" if long_handle else "haft"
	if key in METAL or (r.size()==5 and r[4]==2):
		var seq := ["fuel","heat","move","strike","flip","strike"]
		if key not in ["maul","armor.greaves_iron"]:
			seq.append("quench")
			if not long_handle:
				seq.append("grind")
		if key!="armor.greaves_iron":
			seq.append(handle)
		return seq+["join"]
	if r.size()==5:
		return [handle,"knap" if r[4]==1 else "carve","wind" if long_handle else "bind"]
	match key:
		"board": return ["split","saw"]
		"glue": return ["split","saw","join"]
		"fiber": return ["strip","twist"]
		"ore": return ["knap","wash"]
		"club": return ["haft","carve"]
		"bow": return ["staff","wind"]
		"shield": return ["split","saw","join"]
	if r[2]=="bait":
		return ["slice","mix"]
	if "board" in r[0] or "wood" in r[0]:
		return ["saw","cut","stitch","join"]
	return ["cut","stitch"]

static func category(key: String, r: Array) -> String:
	if r[1]=="furnace": return "Литьё"
	if r[1]=="forge": return "Ковка"
	if key=="ore": return "Обработка камня"
	if key in ["board","glue","club"]: return "Деревообработка"
	if key in ["fiber","bag.pouch","boots"] or key.begins_with("armor."): return "Шитьё"
	if r[1]=="fire": return "Кулинария"
	if r[2]=="bait": return "Наживка"
	return "Сборка"

func _init(key: String, r: Array, practice: float, mind: float, grade: int, talent: int) -> void:
	steps = plan(key,r)
	craft_type = category(key,r)
	if r[1]=="furnace": ideal = 1660 if key=="crystal_hook" else 1540
	skill = clampf(practice*0.42+maxi(0,grade)*0.05+talent*0.08,0,0.8)
	boost = mind*0.5+skill

func current() -> String:
	return steps[index] if index<steps.size() else ""

func hot_step() -> bool:
	return current() in ["pour","move","flip","strike","quench"]

func ready() -> bool:
	return not hot_step() or heat>=ideal*0.78

func tick(seconds: float) -> void:
	if seconds<=0 or not is_finite(seconds) or not hot_step():
		return
	if heating:
		heat = minf(ideal*1.2,heat+seconds*ideal*0.46*(1+boost))
	else:
		heat = maxf(25,heat-seconds*ideal*0.039*(1-skill))

func act(id: String) -> bool:
	if id=="reheat" and hot_step() and not heating:
		heating = true
		return true
	if not id or id!=current() or not ready():
		return false
	heating = id=="heat"
	if id in ["strike","quench","pour"]:
		marks.append(clampf(1.0-maxf(0.0,absf(heat/ideal-1.0)-0.08)*5.0+skill,0.0,1.0))
	if id=="strike": heat -= 28.0
	if id in ["quench","mold"]: heat = 25
	index += 1
	return true

func finish() -> float:
	var total := 0.0
	for mark in marks:
		total += mark
	return total/marks.size() if marks else 1.0
