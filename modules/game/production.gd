extends RefCounted
## Operations are data. Parts, marks and completed cuts belong to a particular
## mobile jig. The clock only advances with the work surface in view.
const Schools := preload("res://modules/game/trade_schools.gd")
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
	"split":["Снять стружку", "Ведите инструмент вдоль волокон."],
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
	return recipe in ["armor.gambeson","boots","armor.angler","armor.scout","armor.apron","armor.laces","armor.gloves","armor.strap","armor.sash","armor.mantle","en_twist"]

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
	if d.mode!=1 and "ash" not in paid and current()!="split" and not perks.has("en_rail"):loss_q+=.08
	if d.mode==1 and current()=="split" and d.cut:loss_q=maxf(0,loss_q-.15)
	if knot(d.mode) and not d.cut and perks.has("en_knot"):loss_q*=.5
	if yard_grade>=2:loss_q*=.6
	return clampf(1-loss_q*(1.0-.45*skill),.15,1)

func wash_grade() -> float:
	var score := 0.67 if recipe=="flux_iron" else 0.36
	for i in 3:
		if form.state.slag & (1<<i):score+=.22
	if form.state.slag&1 and perks.has("sm_rake"):score+=.15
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
		"flux_iron":return "2 слитка без потерь · от 85% очищенные (+7 из 100 при ковке), иначе обычные"
	if station=="forge" and "fine_iron" in paid:return "Чистый металл · качество +7 из 100, мягче правка"
	return ""

func alloy() -> float:
	if recipe!="steel":return 1
	# A broad pour tolerates dirt, a narrow pour favours a clean charge.
	var removed:=0
	for k in 3:removed+=int(bool(form.state.slag & (1<<k)))
	if form.state.prep:
		if removed==2 and perks.has("sm_stream"):removed=3
		return .42+.193*removed
	return .66+.07*removed

func contact() -> float:
	if station!="forge" or form.die.is_empty():return 0
	var moment:=0
	for i in 5:moment+=(i-2)*(form.state.zones[i]-form.die[i])
	var penalty:=minf(.13,absf(moment)*.01)
	if "armor." in recipe or recipe=="fine_greaves" or recipe=="sm_link":
		if perks.has("sm_plate"):penalty*=.5
	if (recipe.begins_with("pick") or recipe.ends_with("maul")) and perks.has("sm_counter"):penalty*=.67
	return penalty

func profile() -> Array:
	return Alembic.PROFILES.get(solution,[])

func threshold() -> float:
	return .90-.05*int(perks.get("essence",0)) if station=="lab" else .85

func output(id: String) -> String:
	if current() or sealed_quality<0:return id
	if station=="lab":return id+".prime" if rich else id
	if not rich:return {"sm_coal":"ingot","heartwood":"handle","steel":"ingot","flux_iron":"ingot"}.get(recipe,id)
	return id

func seal() -> void:
	sealed_quality=finish()
	rich=sealed_quality+1e-6>=threshold()
	if station=="lab":
		extra_vial=int(sealed_quality>=.95 and perks.get("decant",0)>0)

func purity() -> int:
	if station!="lab":return 0
	var bonus_q := int(perks.get("clarify",0))+int(yard_grade>=2)
	if "perch" in paid or "moonfish" in paid or "scale" in paid or "mullet" in paid or "trout" in paid:bonus_q+=int(perks.get("water",0))
	if perks.has("al_sap") and "resin" in paid:bonus_q+=1
	if perks.has("al_scale") and "scale" in paid:bonus_q+=2
	if perks.has("al_bind") and marks.size()>=2 and marks[0]==1 and marks[1]==1:bonus_q+=1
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
		"assay":
			if d.grain==target[0]:return 1
			if solution=="tide" and perks.has("al_spring"):return .65
			if "moonfish" in paid and perks.has("al_bed"):return .70
			return .39
		"infuse":
			var drops:int=d.zones[0]-target[1]
			if solution=="sap" and drops==1 and perks.has("al_juice"):return .9
			if solution=="hearth" and drops==-1 and perks.has("al_dry"):return 1
			return 1.0-.33*absi(drops)
		"strain":
			var offset:int=d.mode-target[2]
			var loss_q:=.29*absi(offset)
			if offset<0 and perks.has("al_dregs") or offset==1 and perks.has("al_baffle"):loss_q*=.5
			return 1.0-loss_q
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
		if not key.ends_with("maul") and not r[2].begins_with("armor."):
			seq.append("quench")
			if not long_handle:
				seq.append("grind")
		if not r[2].begins_with("armor."):
			seq.append("seat" if "handle" in r[0] or "ash_haft" in r[0] or "heartwood" in r[0] else handle)
		return seq+["join"]
	if key=="bone_dirk":return ["knap","carve","bind"]
	if key=="stone_maul":return ["knap","haft","bind"]
	if key.begins_with("copper_") and r[1]=="bench":
		if "handle" in r[0]:return ["grind","seat","bind"]
		return [handle,"grind","fit","join"]
	if key=="en_hook":return ["seat","fit","wind","join"]
	if key in ["armor.angler","armor.scout","armor.apron","armor.laces","armor.gloves","armor.strap","armor.sash","armor.mantle","en_twist"]:return ["cut","stitch"]
	if key=="en_tower":return ["saw","cut","stitch","join"]
	if key in ["spinner","an_pitch","cork_spinner"]:
		return ["bind","join"]
	if key=="moon_rod":
		return ["staff","fit","wind","join"]
	if key in ["haft_axe","bronze_pick"]:
		return ["knap","seat","bind"]
	if r.size()==5:
		return [handle,"knap" if r[4]==1 else "carve","wind" if long_handle else "bind"]
	var bench := ["clamp"] if joinery else ["clamp","mark"]
	match key:
		"press_board","board","en_planks": return bench+["split","saw"]
		"handle","wood_handle","ash_haft","heartwood","en_split","en_haft": return bench+["haft","fit"]
		"bench_rule":return bench+["saw","fit","join"]
		"glue": return bench+["split","saw","join"]
		"flask":return ["saw","carve","join"]
		"wrap":return ["cut","bind"]
		"fiber": return ["strip","twist"]
		"club","oak_battleaxe": return ["haft","carve"]
		"bow","barbed_bow": return ["staff","wind"]
		"longbow":return bench+["split","staff","fit","wind"]
		"tower","rim_shield":return bench+["split","saw","join"]
		"shield": return bench+["split","saw","join"]
	if r[2]=="bait":
		return ["slice","mix"]
	if "board" in r[0] or "wood" in r[0]:
		return ["saw","cut","stitch","join"]
	return ["cut","stitch"]

static func category(key: String, r: Array) -> String:
	if r[1]=="lab":return "Алхимия"
	if "hide" in r[0] and r[1]=="bench":return "Кожевенное дело"
	if r[1]=="furnace": return "Литьё" if r[2]=="copper_ring" else "Плавка"
	if r[1]=="forge": return "Ковка"
	if key in ["bench_rule","press_board","en_split","en_haft","en_planks","barbed_bow","rim_shield","oak_battleaxe","board","handle","wood_handle","ash_haft","glue","club","heartwood","longbow","tower","bow","shield"]: return "Деревообработка"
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
	if key in ["handle","heartwood","en_haft","ash_haft"]:form.state.grain=0
	yard_grade=maxi(0,grade)
	steps = plan(key,r,skilled)
	craft_type = category(key,r)
	if station=="furnace":
		ideal = {"sm_cast":1120,"copper":1120,"copper_ring":1120,"crystal_hook":1660}.get(key,1540)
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
	if station=="fire" and current()=="serve" and perks.has("ck_lid"):
		return not corrected and marks[1]<1
	var small:=current()=="join" and station=="bench" and perks.has("en_recut")
	return (not corrected or (bonus_fix and not second_fix)) and not marks.is_empty() and marks.min()<(.99 if small else .92) and current() in ["join","bind","mold","fit","grind"]

func current() -> String:
	return steps[index] if index<steps.size() else ""

func hot_step() -> bool:
	return current() in ["pour","move","flip","strike","quench"]

func ready() -> bool:
	return not hot_step() or heat>=ideal*(0.7 if perks.has("tongs") else 0.78)

func pump() -> void:
	if hot_step():
		var ceiling:=maxf(ideal,heat) if perks.has("sm_pump") else ideal*1.2
		heat = minf(ceiling,heat+ideal*0.10*(1.4 if perks.has("draft") else 1.0))

func tick(seconds: float) -> void:
	if seconds<=0 or not is_finite(seconds):return
	form.state.elapsed+=seconds
	if not hot_step():return
	if heating:
		var flow: float = [.53,1.0,1.65][form.state.air]
		if station=="forge" and form.state.air==2 and perks.has("sm_duct"):flow*=1.25
		form.state.fuel+=seconds*flow
		var ceiling := ideal if (station=="furnace" and perks.has("crucible")) else ideal*1.2
		if station=="forge" and form.state.air==0 and perks.has("sm_valve"):ceiling=maxf(ideal,heat)
		heat = minf(ceiling,heat+seconds*ideal*0.46*(1+boost)*flow)
	else:
		heat = maxf(25,heat-seconds*ideal*(.0155 if station=="forge" and perks.has("banked") else .031)*(1-skill))

func turned() -> bool:
	return "flip" in steps.slice(0,index)

func effort(id: String) -> float:
	var cost := 0.75
	if station=="lab":
		var charge := 2.0 if id=="correct" and form.state.stress>=perks.get("macerate",0) else (0.0 if id=="correct" else 1.5)
		if id=="assay" and "perch" in paid and perks.has("al_wave"):charge*=.5
		if id=="strain" and "quartz" in paid and perks.has("al_crystal"):charge*=.5
		if id=="infuse" and solution=="tide" and perks.has("al_drop"):charge*=.25
		if id=="bottle" and not bad_samples() and perks.has("al_stopper"):charge=0
		if id=="correct" and bad_samples()==1 and perks.has("al_sieve"):charge*=.5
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
	if id.begins_with("shape/") and form.state.mode!=2 and form.state.force==1 and heat>=ideal*.9 and perks.has("sm_light"):cost*=.65
	if id=="slice" and fish_dish() and perks.has("ck_gut"):cost/=3
	if id=="carve" and perks.has("en_drill"):cost*=.5
	if id=="stitch" and not "hide" in paid and perks.has("en_needle"):cost*=.4
	if id=="join" and recipe in ["tower","shield","en_tower"] and perks.has("en_joint"):cost*=.25
	if id=="fixture" and perks.has("vise"):cost*=.5
	if id=="saw" and perks.has("bladeguide"):cost*=.67
	if id=="haft" and perks.has("bending"):cost*=.5
	return snappedf(cost*(1-.32*skill),.1)

func salvage_fiber() -> bool:
	return not current() and "cut" in steps and "hide" not in paid and paid.get("fiber",0)>=3 and form.state.prep==1 and finish()>=(.81 if perks.has("warp") else .91)

func loss() -> int:
	if amount<2 or finish()>=yield_floor():return 0
	return int(station in ["furnace","fire"] or recipe in ["press_board","board","handle","ash_haft","glue","en_planks","en_split","en_haft"])

func profile_penalty()->float:
	var factor:=.8 if "fine_iron" in paid else 1.
	if armor_job() and perks.has("apron"):factor*=.67
	if recipe.ends_with("sword") or recipe.ends_with("sabre") or recipe.ends_with("dirk"):
		if perks.has("pattern"):factor-=.25
	return form.penalty(skill)*factor

func reason() -> String:
	if station=="forge" and index>=3:
		var shape:=roundi(100*profile_penalty())
		var balance:=roundi(100*contact())
		if not shape and not balance:return "Форма и баланс в норме"
		return "Форма −%d%% · баланс −%d%%"%[shape,balance]
	if marks and marks.min()<.92:
		return "Правка · "+STEPS[steps[marks.find(marks.min())]][0]
	return "В работе №%d"%serial if serial else "Списание при первом действии"

func pour_error(level:float)->float:
	var offset:=level-1
	if offset>0 and perks.has("sm_rim"):offset=maxf(0,offset-.15)
	return absf(offset)*120

func fitting_tolerance(base:float)->float:
	return base+96*deg_to_rad(15) if perks.has("dowel") else base

func simmer_tolerance()->float:
	var span:=precision
	if fish_dish() and perks.has("ck_pan"):span+=.64*46
	if "meat" in paid and perks.has("ck_crust"):span*=2
	return span

func fish_dish() -> bool:
	return station=="fire" and (recipe.begins_with("soup_") or "perch" in paid or "mullet" in paid)

func has_jig() -> bool:
	return skill>=.15 or perks.has("sm_draw")

func armor_job() -> bool:
	return recipe.begins_with("armor.") or recipe in ["fine_greaves","sm_link"]

func act(id: String) -> bool:
	if id=="fixture":
		if current()!="strike" or not ready() or not has_jig() or form.die.is_empty():return false
		var count:=0
		for i in form.die.size():
			if form.die[i]!=form.state.zones[i] or form.state.stress>0:
				form.state.mode=2
				form.blow(4-i if turned() else i,turned(),heat/ideal,skill)
				count+=1
				if count==(3 if perks.has("sm_draw") else 2):break
		if not count:return false
		heating=false
		heat=maxf(25.0,heat-26)
		return true
	if id.begins_with("shape/"):
		var slot := id.get_slice("/",1)
		if slot not in ["0","1","2","3","4"] or current()!="strike" or not ready() or form.die.is_empty():return false
		heating = false
		var power:int=form.state.force
		var j:=4-slot.to_int() if turned() else slot.to_int()
		var gap:int=form.die[j]-form.state.zones[j]
		if perks.has("sm_pair") and ((gap==1 and form.state.mode==0) or (gap==-1 and form.state.mode==1)):
			form.state.force=1
		form.blow(slot.to_int(),turned(),heat/ideal,skill)
		form.state.force=power
		if perks.has("sm_spine") and form.state.mode==2:form.state.stress=maxi(0,form.state.stress-1)
		var cooling:=float(8 if perks.has("hammer") else 16)*power
		if armor_job() and turned() and perks.has("sm_metal"):cooling*=.5
		heat = maxf(25,heat-cooling)
		return true
	if id=="correct" and can_correct():
		if station=="fire":
			marks[1]=1
			corrected=true
			return true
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
	# Closing the face records the manual strikes. Never invent a strike
	# (or silently use the precision planisher) for a bare advance command.
	if id=="strike" and not form.state.blows[int(turned())]:return false
	heating = id=="heat"
	var score := cut_score
	if station=="lab":score=clampf(test_sample(id),.10,1.0)
	cut_score = 1
	if id in ["strike","quench","pour"]:
		score *= clampf(1.0-maxf(0.0,absf(heat/ideal-1.0)-(.13 if id=="quench" and perks.has("sm_salt") else .08))*5.0+skill,0.0,1.0)
	if id=="wash" and recipe=="flux_iron":score=minf(score,wash_grade())
	if id=="batch":score*=alloy()
	if carpentry():
		planed=true
		score*=cut_value()
	if id in ["saw","haft","staff","split"] and station=="bench":
		var follows: bool = bool(form.state.grain)==("ash" not in paid)
		if not follows:score*=maxf(.75 if id=="staff" and perks.has("en_curve") else 0,.49+.4*skill)
		if form.state.cut and "ash" in paid:score*=1-(.31-.3*skill)*(.5 if perks.has("en_ash") else 1.)
		if follows and id=="haft" and "ash" in paid and perks.has("en_guides"):score=maxf(score,.86)
	if id=="pot" and "wheat" in paid and not form.state.grain and not perks.has("ck_root"):
		score*=.42+.3*skill
	if leather():
		if id=="cut" and form.state.prep!=int(flexible()):
			score*=maxf(.75 if form.state.prep and perks.has("en_soft") else 0.,.49+.3*skill)
		if id=="stitch":
			var missed:=3-eyelet_fit()+absi(form.state.zones.count(4)-3)
			if perks.has("en_seam"):missed=maxi(0,missed-1)
			score*=maxf(.44,1-.21*missed)
	elif id=="cut" and form.state.prep and not perks.has("en_fold"):
		# A nested pattern salvages twine, but an inaccurate placement risks
		# cutting across both panels. Ordinary single cuts are more forgiving.
		score=clampf(1-(1-score)*1.35,0,1)
	if id=="stitch" and form.state.joint!=int("hide" in paid) and not perks.get("cask",0):
		score*=.825+.19*skill if perks.has("stitcher") and "hide" in paid else .65+.38*skill
	if id in ["mix","simmer"] and form.state.prep!=int("meat" in paid or "berry" in paid):
		score*=maxf(.90 if station=="fire" and perks.has("ember") else 0.,.72+.25*skill)
	if id=="join" and station=="bench" and perks.has("mortise"):score=maxf(.5,score)
	marks.append(Schools.grade(self,id,score))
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
		result-=profile_penalty()+contact()
		if "quench" in steps and index>steps.find("quench"):
			# Slow cooling relieves stress but comes at an edge cost.
			if form.state.prep:result+=minf(.1,form.state.stress*.04)-(0 if perks.has("sm_oil") else .025)
			else:result-=minf(.08,form.state.stress*.02)
	if station=="lab":result+=.025*purity()+.10*skill
	if station=="forge":
		result+=.07*float("fine_iron" in paid)+.04*float("steel" in paid)+.025*float("heartwood" in paid)
	return clampf(result,.12,1.0)
