extends RefCounted
## Operations are data. Parts, marks and completed cuts belong to a particular
## mobile jig. The clock only advances with the work surface in view.
const Alembic := preload("res://modules/game/alembic.gd")
const STEPS := {
	"assay":["Проба","Откройте обе пробы, чтобы увидеть свойства. Выберите ведущую ноту."],
	"infuse":["Сила настоя","Измените число капель до метки на колбе."],
	"strain":["Осадок","Подберите фильтр по размеру искр. Слишком мелкий удержит полезные искры."],
	"bottle":["Стабилизация","Проверьте осадок. Исправьте ошибку или запечатайте состав."],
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
var yard_grade := 0
var solution := ""
var recipe_tip := ""
var sealed_quality := -1.0
var extra_vial := 0
var rich := false
var saw_sample := 0
var planed := false

# Three continuous cutting lanes are visible on the real blank. A split
# favours yield, a planed handle must avoid both the knots and the sapwood.
func leather() -> bool:
	return station=="bench" and "hide" in paid and current() in ["cut","stitch"]

func flexible() -> bool:
	return recipe in ["armor.gambeson","boots"]

func eyelets() -> Array:
	if recipe=="boots":return [0,1,3]
	if recipe=="armor.cuirass_leather":return [0,2,4]
	if recipe=="armor.pauldrons_leather":return [1,2,3]
	if recipe=="armor.gambeson":return [1,3,4]
	return [0,3,4]

func eyelet_fit() -> int:
	var matches:=0
	for i:int in eyelets():
		if form.state.zones[i]==4:matches+=1
	return matches

func carpentry() -> bool:
	return station=="bench" and current() in ["split","haft","staff"]

func knot(row: int) -> bool:
	var start := (recipe.hash()+serial+index)%3
	return row==start or ("ash" in paid and row==(start+2)%3)

func cut_value() -> float:
	var d:=form.state
	var loss_q:=.48 if knot(d.mode) else .0
	if d.cut and knot(d.mode):loss_q+=.23
	if d.mode!=1 and "ash" not in paid and current()!="split":loss_q+=.08
	if d.mode==1 and current()=="split" and d.cut:loss_q=maxf(0,loss_q-.15)
	if yard_grade>=2:loss_q*=.6
	return clampf(1-loss_q*(1.0-.45*skill),.15,1)

func wash_grade() -> float:
	var score := 0.67 if recipe=="flux_iron" else 0.36
	for i in 3:
		if form.state.slag & (1<<i):score+=.22
	return minf(1,score+.20*float(perks.has("flux"))+.30*skill)

# Shared by the recipe book and the live yield display.
func yield_floor() -> float:
	if recipe in ["glue","flux_iron"]:return 0 if recipe=="flux_iron" or perks.has("glueline") else .72
	if station=="fire" and perks.has("potluck") or station=="furnace" and perks.has("ladle"):return .60
	if recipe in ["handle","ash_haft"] and perks.has("lathe"):return .58
	return .72

func preview() -> String:
	match recipe:
		"ingot":return "1 слиток · без риска потерь"
		"batch_iron":return "Экономия дров · 2 слитка, ниже %d%% лишь 1"%roundi(100*yield_floor())
		"flux_iron":return "2 слитка без потерь · от 85% очищенные (+7 п. п. при ковке), иначе обычные"
	if station=="forge" and "fine_iron" in paid:return "Чистый металл · +7 п. п. качества, мягче правка"
	return ""

func alloy() -> float:
	if recipe!="steel":return 1
	# A broad pour tolerates dirt, a narrow pour favours a clean charge.
	var removed:=0
	for k in 3:removed+=int(bool(form.state.slag & (1<<k)))
	if form.state.prep:return .42+.193*removed
	return .66+.07*removed

func contact() -> float:
	if station!="forge" or form.die.is_empty():return 0
	var moment:=0
	for i in 5:moment+=(i-2)*(form.state.zones[i]-form.die[i])
	return minf(.13,absf(moment)*.01)

func profile() -> Array:
	return Alembic.PROFILES.get(solution,[])

func threshold() -> float:
	return .90-.05*int(perks.get("essence",0)) if station=="lab" else .85

func output(id: String) -> String:
	if current() or sealed_quality<0:return id
	if station=="lab":return id+".prime" if rich else id
	if not rich:return {"heartwood":"handle","steel":"ingot","flux_iron":"ingot"}.get(recipe,id)
	return id

func seal() -> void:
	sealed_quality=finish()
	rich=sealed_quality+1e-6>=threshold()
	if station=="lab":
		extra_vial=int(sealed_quality>=.95 and perks.get("decant",0)>0)

func purity() -> int:
	if station!="lab":return 0
	var bonus_q := int(perks.get("clarify",0))+int(yard_grade>=2)
	if "perch" in paid or "moonfish" in paid or "scale" in paid:bonus_q+=int(perks.get("water",0))
	if "berry" in paid or "wheat" in paid or "radish" in paid:bonus_q+=int(perks.get("bloom",0))
	return bonus_q

func bad_samples() -> int:
	var bad := 0
	for i in marks.size():
		if marks[i]<.95:bad+=1
	return bad

func test_sample(id: String) -> float:
	var d := form.state
	var target := profile()
	match id:
		"assay":return 1.0 if d.grain==target[0] else .39
		"infuse":return 1.0-.33*absi(d.zones[0]-target[1])
		"strain":return 1.0-.29*absi(d.mode-target[2])
	return 1.0

func sample_issue() -> String:
	var d := form.state
	if current()=="assay":return "Ведущая нота · "+("справа" if profile()[0] else "слева")
	if current()=="infuse":return "Капель %d · нужно %d"%[d.zones[0],profile()[1]]
	if current()=="strain":return "Лучший фильтр · "+Alembic.MESH[profile()[2]]
	if bad_samples():return "Примесей %d · правок %d"%[bad_samples(),1+int(perks.get("macerate",0))-int(d.stress)]
	return "Осадок удалён"

static func plan(key: String, r: Array, joinery: bool=false) -> Array:
	if r[1]=="lab":return ["assay","infuse","strain","bottle"]
	if r[1]=="furnace":
		var flow := ["load","wash","batch"] if "ore" in r[0] or "copper_ore" in r[0] else ["load"]
		return flow+["fuel","heat","pour","cool","mold"]
	if r[1]=="fire":
		return ["slice","pot","simmer","serve"]
	var long_handle := key.begins_with("rod") or key.ends_with("spear")
	var handle := "staff" if long_handle else "haft"
	if r[1]=="forge":
		var seq := ["fuel","heat","move","strike","flip","strike"]
		if not key.ends_with("maul") and not key.begins_with("armor."):
			seq.append("quench")
			if not long_handle:
				seq.append("grind")
		if not key.begins_with("armor."):
			seq.append("seat" if "handle" in r[0] or "ash_haft" in r[0] or "heartwood" in r[0] else handle)
		return seq+["join"]
	if key=="bone_dirk":return ["knap","carve","bind"]
	if key=="stone_maul":return ["knap","haft","bind"]
	if key.begins_with("copper_") and r[1]=="bench":
		if "handle" in r[0]:return ["grind","seat","bind"]
		return [handle,"grind","fit","join"]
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
		"handle","wood_handle","ash_haft","heartwood": return bench+["haft","fit"]
		"glue": return bench+["split","saw","join"]
		"flask":return ["saw","carve","join"]
		"wrap":return ["cut","bind"]
		"fiber": return ["strip","twist"]
		"club": return ["haft","carve"]
		"bow": return ["staff","wind"]
		"longbow":return bench+["split","staff","fit","wind"]
		"tower":return bench+["split","saw","join"]
		"shield": return bench+["split","saw","join"]
	if r[2]=="bait":
		return ["slice","mix"]
	if "board" in r[0] or "wood" in r[0]:
		return ["saw","cut","stitch","join"]
	return ["cut","stitch"]

static func category(key: String, r: Array) -> String:
	if r[1]=="lab":return "Алхимия"
	if "hide" in r[0] and r[1]=="bench":return "Кожевенное дело"
	if r[1]=="furnace": return "Литьё" if key=="copper_ring" else "Плавка"
	if r[1]=="forge": return "Ковка"
	if key in ["board","handle","wood_handle","ash_haft","glue","club","heartwood","longbow","tower","bow","shield"]: return "Деревообработка"
	if key in ["fiber","bag.pouch","boots"] or key.begins_with("armor."): return "Шитьё"
	if r[1]=="fire": return "Кулинария"
	if r[2]=="bait": return "Наживка"
	return "Сборка"

func _init(key: String, r: Array, practice: float, mind: float, grade: int, talent: int, joinery: bool=false, cooking: bool=false) -> void:
	form = Profile.new(r[2])
	recipe = key
	station = r[1]
	if station=="lab":
		solution=r[2].get_slice(".",1)
		form.state.grain=0
		form.state.zones[0]=1
	skilled = joinery
	bonus = int(cooking and station=="fire")
	amount = int(r[3])+bonus
	paid = r[0].duplicate()
	if key in ["handle","heartwood"]:form.state.grain=0
	yard_grade=maxi(0,grade)
	steps = plan(key,r,skilled)
	craft_type = category(key,r)
	if station=="furnace":
		ideal = {"copper":1120,"copper_ring":1120,"crystal_hook":1660}.get(key,1540)
	skill = clampf(practice*0.42+maxi(0,grade)*0.05+talent*0.08,0,0.8)
	boost = mind*0.5+skill
	precision = 18+mind*12+skill*14

func encode() -> Dictionary:
	return {"seal":[sealed_quality,rich,extra_vial],"planed":planed,"profile":form.state,"id":serial,"materials":paid,"amount":amount,"station":station,"steps":steps.slice(0,index),"marks":marks,"heat":heat,"corrected":corrected,"second_fix":second_fix,"joinery":skilled}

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
	if not d.get("planed",false) is bool:return false
	planed=d.get("planed",false)
	if d.has("profile") and not form.restore(d.profile):return false
	if station=="lab" and (form.state.zones[0]>3 or form.state.stress>3):return false
	if "seal" in d:
		var s: Variant=d.seal
		if not s is Array or s.size()!=3 or not s[0] is float or not is_finite(s[0]) or not s[1] is bool or not s[2] is float or s[2] not in [0.0,1.0]:return false
		if current():
			if s[0]!=-1 or s[1] or s[2]:return false
		else:
			if s[0]<.12 or s[0]>1 or (s[2] and (station!="lab" or s[0]<.95)):return false
			if s[1] and s[0]+1e-6<(.80 if station=="lab" else .85):return false
		sealed_quality=s[0]
		rich=s[1]
		extra_vial=int(s[2])
	elif not current():seal()
	return true

func can_correct() -> bool:
	if station=="lab":return current()=="bottle" and bad_samples()>0 and form.state.stress<1+int(perks.get("macerate",0))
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
		var ceiling := ideal if assisted or (station=="furnace" and perks.has("crucible")) else ideal*1.2
		heat = minf(ceiling,heat+seconds*ideal*0.46*(1+boost)*flow)
	elif not assisted:
		heat = maxf(25,heat-seconds*ideal*(.0155 if station=="forge" and perks.has("banked") else .031)*(1-skill))

func turned() -> bool:
	return "flip" in steps.slice(0,index)

func effort(id: String) -> float:
	var cost := 0.75
	if station=="lab":
		var charge := 2.0 if id=="correct" and form.state.stress>=perks.get("macerate",0) else (0.0 if id=="correct" else 1.5)
		return charge*(1-.15*perks.get("conserve",0))*(1-.3*skill)
	if id.begins_with("shape/"):
		cost = 2.4 if form.state.mode==2 else 1.3*form.state.force
	elif id=="strike":cost = 0.0 if form.state.blows[int(turned())] else 1.3
	elif id=="fixture":cost = 3.4
	elif id=="correct":cost = 2
	elif id in ["saw","split","haft","staff"]:cost = .8 if form.state.cut else 1.4
	elif id=="reheat":cost = 1.5
	if station=="forge":
		if id=="reheat" and perks.has("evenheat"):return 0
		if id.begins_with("shape/") and form.state.force>=2 and perks.has("anvil"):cost*=.75
		if id=="correct" and perks.has("mandrel"):cost*=.5
	if id=="fixture" and perks.has("vise"):cost*=.5
	if id=="saw" and perks.has("bladeguide"):cost*=.67
	if id=="haft" and perks.has("bending"):cost*=.5
	return snappedf(cost*(1-.32*skill),.1)

func salvage_fiber() -> bool:
	return not current() and "cut" in steps and "hide" not in paid and paid.get("fiber",0)>=3 and form.state.prep==1 and finish()>=(.81 if perks.has("warp") else .91)

func loss() -> int:
	if amount<2 or finish()>=yield_floor():return 0
	return int(station in ["furnace","fire"] or recipe in ["board","handle","ash_haft","glue"])

func reason() -> String:
	if station=="forge" and index>=3:
		return "Форма −%d%% · баланс −%d%%"%[roundi(100*form.penalty(skill)),roundi(100*contact())]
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
		if station=="lab":
			form.state.stress+=1
			marks[marks.find(marks.min())]=1
			return true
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
	if station=="lab":score=clampf(test_sample(id),.10,1.0)
	cut_score = 1
	if id in ["strike","quench","pour"]:
		score *= clampf(1.0-maxf(0.0,absf(heat/ideal-1.0)-0.08)*5.0+skill,0.0,1.0)
	if id=="wash" and recipe=="flux_iron":score=minf(score,wash_grade())
	if id=="batch":score*=alloy()
	if carpentry():
		planed=true
		score*=cut_value()
	if id in ["saw","haft","staff","split"] and station=="bench":
		var follows: bool = bool(form.state.grain)==("ash" not in paid)
		if not follows:score*=.49+.4*skill
		if form.state.cut and "ash" in paid:score*=.69+.3*skill
	if id=="pot" and "wheat" in paid and not form.state.grain:
		score*=.42+.3*skill
	if leather():
		if id=="cut" and form.state.prep!=int(flexible()):score*=.49+.3*skill
		if id=="stitch":
			var missed:=3-eyelet_fit()+absi(form.state.zones.count(4)-3)
			score*=maxf(.44,1-.21*missed)
	elif id=="cut" and form.state.prep:
		# A nested pattern salvages twine, but an inaccurate placement risks
		# cutting across both panels. Ordinary single cuts are more forgiving.
		score=clampf(1-(1-score)*1.35,0,1)
	if id=="stitch" and form.state.joint!=int("hide" in paid) and not perks.get("cask",0):
		score*=.825+.19*skill if perks.has("stitcher") and "hide" in paid else .65+.38*skill
	if id in ["mix","simmer"] and form.state.prep!=int("meat" in paid or "berry" in paid):
		score*=maxf(.90 if station=="fire" and perks.has("ember") else 0.,.72+.25*skill)
	if id=="join" and station=="bench" and perks.has("mortise"):score=maxf(.5,score)
	marks.append(score)
	if id=="strike": heat = maxf(25,heat-(10.0 if perks.has("hammer") else 28.0))
	if id in ["quench","cool","mold"]: heat = 25
	index += 1
	if not current():seal()
	return true

func finish() -> float:
	if sealed_quality>=0:return sealed_quality
	var total := 0.0
	for mark in marks:
		total += mark
	var result := 0.55*total/marks.size()+0.45*float(marks.min()) if marks else 1.0
	if station=="forge" and index>=3:
		var factor:=.8 if "fine_iron" in paid else 1.
		if recipe.begins_with("armor.") and perks.has("apron"):factor*=.67
		if recipe.ends_with("sword") or recipe.ends_with("sabre") or recipe.ends_with("dirk"):
			if perks.has("pattern"):factor-=.25
		result-=form.penalty(skill)*factor+contact()
		if "quench" in steps and index>steps.find("quench"):
			# Slow cooling relieves stress but comes at an edge cost.
			if form.state.prep:result+=minf(.1,form.state.stress*.04)-.025
			else:result-=minf(.08,form.state.stress*.02)
	if station=="lab":result+=.025*purity()+.10*skill
	if station=="forge":
		result+=.07*float("fine_iron" in paid)+.04*float("steel" in paid)+.025*float("heartwood" in paid)
	return clampf(result,.12,1.0)
