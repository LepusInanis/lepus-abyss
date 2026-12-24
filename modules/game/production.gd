extends RefCounted
## Operations are data. Parts, marks and completed cuts belong to a particular
## mobile jig. The clock only advances with the work surface in view.
const STEPS := {
	"clamp":["Закрепить","Положите бревно между упорами."],
	"mark":["Разметить","Протяните чертилку вдоль линейки до засечки."],
	"seat":["Вставить рукоять","Проденьте готовую рукоять в проушину."],
	"fit":["Подогнать","Снимите стамеской стружку с шипа."],
	"batch":["Подготовить шихту","Переложите промытую руду в тигель."],
	"cool":["Остудить","Проведите клещами по ободу формы для охлаждения."],
	"simmer":["Прогреть","Переставьте котелок на тлеющие угли."],
	"claim":["Забрать","Освободите место в сумке, затем заберите изделие."],
	"split":["Расколоть", "Разделите полено вдоль волокон."],
	"saw":["Распилить", "Выровняйте торцы заготовки."],
	"haft":["Выстругать рукоять", "Снимите кору и подгоните дерево к ладони."],
	"staff":["Выстругать древко", "Снимите стружку от комля к вершине."],
	"carve":["Вырезать насадку", "Сформируйте рабочий край из оставшейся древесины."],
	"knap":["Обтесать камень", "Сбейте лишние грани, сохранив кромку."],
	"wash":["Промыть", "Отделите тяжёлую руду от песка."],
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
	"heat":["Раздуть мехи", "Следите за температурой. Светлая зона даёт лучший результат."],
	"pour":["Залить в форму", "Наклоните тигель над формой, пока расплав не остыл."],
	"mold":["Выбить из формы", "Освободите отливку от песка."],
	"move":["На наковальню", "Перенесите горячий слиток на наковальню."],
	"strike":["Ударить молотом", "Куйте горячую заготовку. Если она потемнеет, верните её в горн."],
	"flip":["Перевернуть", "Поверните металл и обработайте вторую сторону."],
	"quench":["Закалить", "Охладите раскалённую заготовку в воде."],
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

var perks := {}
var serial := 0
var precision := 18.0
var cut_score := 1.0
var bonus := 0
var skilled := false
var corrected := false
var second_fix := false
var station := ""
var recipe := ""
var paid := {}
var amount := 1

static func plan(key: String, r: Array, joinery: bool=false) -> Array:
	if r[1]=="furnace":
		var flow := ["load","wash","batch"] if "ore" in r[0] or "copper_ore" in r[0] else ["load"]
		return flow+["fuel","heat","pour","cool","mold"]
	if r[1]=="fire":
		return ["slice","pot","simmer","serve"]
	var long_handle := key.begins_with("rod") or key=="spear"
	var handle := "staff" if long_handle else "haft"
	if r[1]=="forge":
		var seq := ["fuel","heat","move","strike","flip","strike"]
		if key not in ["maul","armor.greaves_iron"]:
			seq.append("quench")
			if not long_handle:
				seq.append("grind")
		if key!="armor.greaves_iron":
			seq.append("seat" if "handle" in r[0] else handle)
		return seq+["join"]
	if key=="spinner":
		return ["bind","join"]
	if key=="moon_rod":
		return ["staff","fit","wind","join"]
	if key in ["haft_axe","bronze_pick"]:
		return ["knap","seat","bind"]
	if r.size()==5:
		return [handle,"knap" if r[4]==1 else "carve","wind" if long_handle else "bind"]
	var bench := ["clamp"] if joinery else ["clamp","mark"]
	match key:
		"board": return bench+["split","saw"]
		"handle","wood_handle": return bench+["haft","fit"]
		"glue": return bench+["split","saw","join"]
		"fiber": return ["strip","twist"]
		"club": return ["haft","carve"]
		"bow": return ["staff","wind"]
		"shield": return bench+["split","saw","join"]
	if r[2]=="bait":
		return ["slice","mix"]
	if "board" in r[0] or "wood" in r[0]:
		return ["saw","cut","stitch","join"]
	return ["cut","stitch"]

static func category(key: String, r: Array) -> String:
	if r[1]=="furnace": return "Литьё" if key=="copper_ring" else "Плавка"
	if r[1]=="forge": return "Ковка"
	if key in ["board","handle","wood_handle","glue","club"]: return "Деревообработка"
	if key in ["fiber","bag.pouch","boots"] or key.begins_with("armor."): return "Шитьё"
	if r[1]=="fire": return "Кулинария"
	if r[2]=="bait": return "Наживка"
	return "Сборка"

func _init(key: String, r: Array, practice: float, mind: float, grade: int, talent: int, joinery: bool=false, cooking: bool=false) -> void:
	recipe = key
	station = r[1]
	skilled = joinery
	bonus = int(cooking and station=="fire")
	amount = int(r[3])+bonus
	paid = r[0].duplicate()
	steps = plan(key,r,skilled)
	craft_type = category(key,r)
	if station=="furnace":
		ideal = {"copper":1120,"copper_ring":1120,"crystal_hook":1660}.get(key,1540)
	skill = clampf(practice*0.42+maxi(0,grade)*0.05+talent*0.08,0,0.8)
	boost = mind*0.5+skill
	precision = 18+mind*12+skill*14

func encode() -> Dictionary:
	return {"id":serial,"materials":paid,"amount":amount,"station":station,"steps":steps.slice(0,index),"marks":marks,"heat":heat,"corrected":corrected,"second_fix":second_fix,"joinery":skilled}

func restore(d: Variant) -> bool:
	if not d is Dictionary or not d.has_all(["id","materials","amount","station","steps","marks","heat","corrected","joinery"]):
		return false
	if not d.id is float or not is_finite(d.id) or d.id<1 or d.id>1e12 or d.id!=floorf(d.id):
		return false
	if not d.joinery is bool or not d.corrected is bool or d.station!=station or not d.materials is Dictionary or d.materials.size()!=paid.size():
		return false
	for item: String in paid:
		if not d.materials.get(item) is float or d.materials[item]!=paid[item]:
			return false
	if not d.amount is float or d.amount!=amount or not d.steps is Array or not d.marks is Array:
		return false
	if not d.heat is float or not is_finite(d.heat) or d.heat<25 or d.heat>ideal*1.2+0.01:
		return false
	if d.steps.is_empty() or d.steps.size()>steps.size() or steps.slice(0,d.steps.size())!=d.steps:
		return false
	if d.marks.size()!=d.steps.size():
		return false
	for score: Variant in d.marks:
		if not score is float or not is_finite(score) or score<0 or score>1:
			return false
		marks.append(score)
	serial = int(d.id)
	index = d.steps.size()
	corrected = d.corrected
	if not d.get("second_fix",false) is bool or (d.get("second_fix",false) and not corrected):
		return false
	second_fix = d.get("second_fix",false)
	heat = d.heat
	return true

func can_correct() -> bool:
	var bonus_fix := (station in ["forge","furnace"] and perks.has("salvage")) or (station=="bench" and perks.has("truing"))
	return (not corrected or (bonus_fix and not second_fix)) and not marks.is_empty() and marks.min()<0.92 and current() in ["join","bind","mold","fit","grind"]

func current() -> String:
	return steps[index] if index<steps.size() else ""

func hot_step() -> bool:
	return current() in ["pour","move","flip","strike","quench"]

func ready() -> bool:
	return not hot_step() or heat>=ideal*(0.7 if perks.has("tongs") else 0.78)

func pump() -> void:
	if hot_step():
		heat = minf(ideal*1.2,heat+ideal*0.10*(1.4 if perks.has("draft") else 1.0))

func tick(seconds: float) -> void:
	if seconds<=0 or not is_finite(seconds) or not hot_step():
		return
	if heating:
		heat = minf(ideal*1.2,heat+seconds*ideal*0.46*(1+boost))
	else:
		heat = maxf(25,heat-seconds*ideal*0.039*(1-skill))

func act(id: String) -> bool:
	if id=="correct" and can_correct():
		marks[marks.find(marks.min())] = 1.0
		second_fix = corrected
		corrected = true
		return true
	if id=="reheat" and hot_step() and not heating:
		heating = true
		return true
	if not id or id!=current() or not ready():
		return false
	heating = id=="heat"
	var score := cut_score
	cut_score = 1
	if id in ["strike","quench","pour"]:
		score *= clampf(1.0-maxf(0.0,absf(heat/ideal-1.0)-0.08)*5.0+skill,0.0,1.0)
	marks.append(score)
	if id=="strike": heat = maxf(25,heat-(10.0 if perks.has("hammer") else 28.0))
	if id in ["quench","cool","mold"]: heat = 25
	index += 1
	return true

func finish() -> float:
	var total := 0.0
	for mark in marks:
		total += mark
	return 0.55*total/marks.size()+0.45*float(marks.min()) if marks else 1.0
