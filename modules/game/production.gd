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
const Profile := preload("res://modules/game/profile.gd")
var form: Profile
var assisted := false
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
			seq.append("seat" if "handle" in r[0] or "ash_haft" in r[0] else handle)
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
		"handle","wood_handle","ash_haft": return bench+["haft","fit"]
		"glue": return bench+["split","saw","join"]
		"flask":return ["saw","carve","join"]
		"wrap":return ["cut","bind"]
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
	if key in ["board","handle","wood_handle","ash_haft","glue","club"]: return "Деревообработка"
	if key in ["fiber","bag.pouch","boots"] or key.begins_with("armor."): return "Шитьё"
	if r[1]=="fire": return "Кулинария"
	if r[2]=="bait": return "Наживка"
	return "Сборка"

func _init(key: String, r: Array, practice: float, mind: float, grade: int, talent: int, joinery: bool=false, cooking: bool=false) -> void:
	form = Profile.new(r[2])
	recipe = key
	station = r[1]
	skilled = joinery
	bonus = int(cooking and station=="fire")
	amount = int(r[3])+bonus
	paid = r[0].duplicate()
	if key=="handle":form.state.grain=0
	steps = plan(key,r,skilled)
	craft_type = category(key,r)
	if station=="furnace":
		ideal = {"copper":1120,"copper_ring":1120,"crystal_hook":1660}.get(key,1540)
	skill = clampf(practice*0.42+maxi(0,grade)*0.05+talent*0.08,0,0.8)
	boost = mind*0.5+skill
	precision = 18+mind*12+skill*14

func encode() -> Dictionary:
	return {"profile":form.state,"id":serial,"materials":paid,"amount":amount,"station":station,"steps":steps.slice(0,index),"marks":marks,"heat":heat,"corrected":corrected,"second_fix":second_fix,"joinery":skilled}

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
	return not d.has("profile") or form.restore(d.profile)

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
	if seconds<=0 or not is_finite(seconds):return
	form.state.elapsed+=seconds
	if not hot_step():return
	if heating:
		var flow: float = [.53,1.0,1.65][form.state.air]
		form.state.fuel+=seconds*flow
		var ceiling := ideal if assisted else ideal*1.2
		heat = minf(ceiling,heat+seconds*ideal*0.46*(1+boost)*flow)
	elif not assisted:
		heat = maxf(25,heat-seconds*ideal*0.031*(1-skill))

func turned() -> bool:
	return "flip" in steps.slice(0,index)

func effort(id: String) -> float:
	var cost := 0.75
	if id.begins_with("shape/"):
		cost = 2.4 if form.state.mode==2 else 1.3*form.state.force
	elif id=="strike":cost = 0.0 if form.state.blows[int(turned())] else 1.3
	elif id=="fixture":cost = 3.4
	elif id=="correct":cost = 2
	elif id in ["saw","split","haft"]:cost = 1.7 if form.state.cut else 1.2
	elif id=="reheat":cost = 1.5
	return snappedf(cost*(1-.32*skill),.1)

func salvage_fiber() -> bool:
	return not current() and "cut" in steps and paid.get("fiber",0)>=3 and form.state.prep==1 and finish()>=.91

func loss() -> int:
	if amount<2 or finish()>=.72:return 0
	return int(station in ["furnace","fire"] or recipe in ["board","handle","ash_haft","glue"])

func reason() -> String:
	if station=="forge" and index>=3:
		return "Контур −%d%% · заломы %d"%[roundi(100*form.penalty(skill)),form.state.stress]
	if marks and marks.min()<.92:
		return "Правка · "+STEPS[steps[marks.find(marks.min())]][0]
	return "В работе №%d"%serial if serial else "Списание при первом действии"

func act(id: String) -> bool:
	if id=="fixture":
		if current()!="strike" or not ready() or skill<.15 or form.die.is_empty():return false
		var count:=0
		for i in form.die.size():
			if form.die[i]!=form.state.zones[i] or form.state.stress>0:
				form.state.mode=2
				form.blow(4-i if turned() else i,turned(),heat/ideal,skill)
				count+=1
				if count==2:break
		if not count:return false
		heating=false
		heat=maxf(25.0,heat-26)
		return true
	if id.begins_with("shape/"):
		var slot := id.get_slice("/",1)
		if slot not in ["0","1","2","3","4"] or current()!="strike" or not ready() or form.die.is_empty():return false
		heating = false
		form.blow(slot.to_int(),turned(),heat/ideal,skill)
		heat = maxf(25,heat-(8 if perks.has("hammer") else 16)*form.state.force)
		return true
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
	# Older step drivers send a strike rather than a zone. Charge the same
	# effort and work the nearest mismatched section once with a light planisher.
	if id=="strike" and not form.state.blows[int(turned())]:
		for i in form.die.size():
			if form.die[i]!=form.state.zones[i]:
				form.state.mode=2
				form.blow(4-i if turned() else i,turned(),heat/ideal,skill)
				break
	heating = id=="heat"
	var score := cut_score
	cut_score = 1
	if id in ["strike","quench","pour"]:
		score *= clampf(1.0-maxf(0.0,absf(heat/ideal-1.0)-0.08)*5.0+skill,0.0,1.0)
	if id in ["saw","haft","split"] and station=="bench":
		var follows: bool = bool(form.state.grain)==("ash" not in paid)
		if not follows:score*=.49+.4*skill
		if form.state.cut and "ash" in paid:score*=.69+.3*skill
	if id=="pot" and "wheat" in paid and not form.state.grain:
		score*=.42+.3*skill
	if id=="cut" and form.state.prep:
		# A nested pattern salvages twine, but an inaccurate placement risks
		# cutting across both panels. Ordinary single cuts are more forgiving.
		score=clampf(1-(1-score)*1.35,0,1)
	if id=="stitch" and form.state.joint!=int("hide" in paid):
		score*=.65+.38*skill
	if id in ["mix","simmer"] and form.state.prep!=int("meat" in paid or "berry" in paid):
		score*=.72+.25*skill
	marks.append(score)
	if id=="strike": heat = maxf(25,heat-(10.0 if perks.has("hammer") else 28.0))
	if id in ["quench","cool","mold"]: heat = 25
	index += 1
	return true

func finish() -> float:
	var total := 0.0
	for mark in marks:
		total += mark
	var result := 0.55*total/marks.size()+0.45*float(marks.min()) if marks else 1.0
	if station=="forge" and index>=3:result-=form.penalty(skill)
	return maxf(.12,result)
