extends RefCounted

const Cargo:=preload("res://modules/game/cargo.gd")
const Data:=Cargo.Data
const Craft:=preload("res://modules/game/crafting.gd")
const Slots:={"outfit":"Костюм","head":"Голова","shoulders":"Плечи","chest":"Грудь","arms":"Руки","legs":"Ноги","feet":"Стопы","cloak":"Плащ","back":"Спина","belt_l":"Пояс","extra":"Плечо","profession":"Снасти","hand":"Хват"}

static func slot(key: String) -> String:
	if key in Cargo.ARMOR:return Cargo.ARMOR[key][0]
	if key in Cargo.BAGS:return Cargo.BAGS[key][0]
	if key in Data.Arsenal.LIFE or key in Data.TOOLS:return "hand"
	return ""

static func rank_of(p: Dictionary) -> int:
	return Data.rarity(p.id,p.get("grade",0))

static func quality(p: Dictionary) -> int:
	return p.get("temper",p.get("form",{}).get("quality",50))

static func heading(p: Dictionary) -> String:
	var key: String=p.id
	var title:String=Data.RARITY[rank_of(p)]
	if key in Data.TOOLS:return "%s · %s %d · %d%%"%[title,Data.GRADES[p.grade].name,p.grade+1,quality(p)]
	if key in Data.Arsenal.LIFE:
		var w:Dictionary=Data.Arsenal.WEAPONS[key]
		return "%s · %s %d · %d%%"%[title,w.material,w.tier,quality(p)]
	if key in Cargo.ARMOR:return "%s · %s %d · %d%%"%[title,Data.TEXTILES[key][0],Data.TEXTILES[key][1],quality(p)]
	if key in Cargo.BAGS:return title+" · "+("лоза" if key=="bag.creel" else "парусина")
	if key.begins_with("elixir."):return title+(" · густой состав" if key.ends_with(".prime") else " · настой")
	return title+" · стандарт"

static func equipped(g: RefCounted, key: String, pinned: bool=false) -> Dictionary:
	if key in Data.TOOLS:
		return g.workshop.tools[key].merged({"id":key}) if key in g.workshop.tools else {}
	var id: String=key if pinned else (g.hand if key in Data.Arsenal.LIFE else g.cargo.worn.get(slot(key),""))
	if not id or id=="fists" or id in Data.TOOLS:return {}
	var p:={"id":id}
	if Cargo.limit_of(id):p.merge(Cargo.record(id,0,g.cargo.pieces,g.encounter.durability,g.encounter.temper))
	return p

static func wear(p: Dictionary) -> String:
	var cap:=Craft.capacity(p) if "grade" in p else Cargo.limit_of(p.id)
	return "Прочность %d/%d"%[p.get("left",cap),cap] if cap else ""

static func use_label(g: RefCounted, key: String) -> String:
	if key in Data.Folio.GOODS:return "Изучить"
	if key in g.vitals.NUTRITION:return "Съесть"
	if key=="spring":return "Выпить"
	if key=="wrap":return "Перевязать"
	if key.begins_with("elixir."):return "Применить"
	return ""

static func locked(g: RefCounted) -> bool:
	var f:RefCounted=g.encounter
	return f.target>=0 or f.guard>0 or f.evade>0 or f.recovery>0 or not f.pending.is_empty() or g.line.fish!="" or g.vitals.health<=0

static func consume(g: RefCounted,key: String) -> String:
	if not g.inventory.get(key,0):return "Нет в сумке"
	if locked(g):return "Сначала выйдите из боя и завершите действие"
	if key in Data.Folio.GOODS:return g.learn_print(key)
	if key.begins_with("elixir.") and g.has_method("drink_elixir"):return g.drink_elixir(key)
	if key=="wrap":return g.bandage()
	var v:RefCounted=g.vitals
	if key=="spring":
		if v.water>=100:return "Нет жажды"
		var plan:Dictionary=g.inventory.duplicate()
		plan.spring-=1
		plan.flask=plan.get("flask",0)+1
		var why:String=g.cargo.problem(plan,g.workshop.tools)
		if why:return why
		g.inventory=plan
		v.water=minf(v.water+65+20*g.skills.rpg.rank("cork"),100)
		g.flask_effects()
		return ""
	if key in v.NUTRITION:
		if v.food>=100 and v.health>=v.max_health and v.water>=100 and key not in ["supper","stew","broth"]:
			var extra:=meal_details(g.skills.rpg,key)
			if not meal_helps(v,extra):return "Вы сыты"
		if g.eat(key):return ""
	return "Сейчас нельзя применить"

static func meal_helps(v:RefCounted,extra:Dictionary)->bool:
	return bool((v.stamina<v.max_stamina and extra.stamina) or (v.fatigue and extra.fatigue) or (v.heat and extra.heat))

static func meal_details(r:RefCounted,key:String)->Dictionary:
	var cooked:=key in ["supper","stew","broth"]
	return {
		"stamina":30*r.rank("carbs") if cooked else (8*r.rank("pickle") if key=="radish" else 6*r.rank("ck_water")),
		"fatigue":{"supper":7*r.rank("salt"),"broth":12*r.rank("stewpot"),"stew":12*r.rank("stewpot"),"radish":4*r.rank("ck_wilt")}.get(key,0),
		"chill":{"broth":12*r.rank("bouillon"),"stew":12*r.rank("bouillon"),"supper":8*r.rank("ck_steam")}.get(key,0),
		"heat":9*r.rank("sorbet") if key=="berry" else 0
	}

static func details(g: RefCounted,p: Dictionary,compare: bool=true) -> String:
	var key: String=p.id
	var s:=("%.2f кг   "%(Cargo.tool_grams(key,p)*p.get("n",1)*.001)).replace(".",",")+wear(p)
	if key in Data.Folio.GOODS:return s+"\n"+Data.Folio.page(g,Data.Folio.route(key),true)
	if key=="rule":return s+"\n"+Data.Folio.SHEETS.bench_rule[5]
	if key=="broth":s+="\n"+Data.Folio.SHEETS.broth[5]
	var r:RefCounted=g.skills.rpg
	if key in Data.Arsenal.LIFE:
		var w:Dictionary=Data.Arsenal.WEAPONS[key]
		var damage:=maxi(1,roundi(w.damage*(1.+.0028*(quality(p)-50))))
		s+="\n%s %d · "%[["Руб.","Кол.","Дроб."][w.type],damage]+("%.2f м · %.2f с · база %d энергии"%[w.reach,w.period,w.cost]).replace(".",",")
		s+="\n"+w.style+(" В этом мире охота выключена." if not g.encounter.mode else " При нуле ломается.")
	elif key in Data.TOOLS:
		var grade:int=p.grade
		if key=="rod":s+="\nРыбалка до "+("%.1f"%g.line.reach(grade)).replace(".",",")+" м. Нужна вода."
		else:
			var skill:String={"axe":"logging","pick":"mining"}.get(key,"farm")
			var effort:=6. if key=="axe" else 7.5 if key=="pick" else 4.
			s+=("\n%s · %.1f энергии"%[{"axe":"Деревья","pick":"Камень и руда","spade":"Убрать грядку","hoe":"Вскопать почву"}[key],g.labor(skill,key,effort,p)]).replace(".",",")
			if key in ["axe","pick"]:
				var power:int=Data.Balance.POWER[grade+1]+floori(g.skills.effect(skill)*3)
				if key=="axe":power+=r.rank("splitter")
				if p.has("form") and p.form.quality>=95 and p.form.trim<=55:power+=1
				s+=" · удар %d"%power
				if key=="pick" and r.rank("streak"):s+=" · руда +%d"%r.rank("streak")
		s+="\nДобавка к выходу до %d"%Data.GRADES[grade].bonus
	elif key in Cargo.ARMOR:
		var a:Array=g.vitals.CLOTH[key]
		var f:=Cargo.protection(key,p)
		s+="\n%s · тепло %.2f · от брони −%.1f%% к ходу\nРуб. %.1f · кол. %.1f · дроб. %.1f"%[Slots[slot(key)],a[0],9.*a[1]*f/64.,a[1]*f,a[2]*f,a[3]*f]
		if key in Data.FEATURES:s+="\n"+Data.FEATURES[key]
	elif key in Cargo.BAGS:
		s+="\n%s · %d ячеек"%[Slots[slot(key)],Cargo.size_of(key)]
		if key=="bag.creel":s+=" · рыба, чешуя и снасти"
	elif key in g.vitals.NUTRITION:
		var a:Array=g.vitals.NUTRITION[key].duplicate()
		a[2]+=r.bonus("vitality")
		if key in ["supper","stew","broth"]:
			a[1]+=12*r.rank("stock")
			if key=="supper":a[2]+=12*r.rank("fish_broth")
			else:
				a[1]+=8*r.rank("porridge")
				a[2]+=8*r.rank("ck_peel")
		else:
			a[0]+=10*r.rank("snack")
			if key=="berry":a[1]+=12*r.rank("tea")
			else:a[1]+=7*r.rank("ck_crisp")
		s+=("\nСытость +%d · вода +%d · здоровье до +%.1f"%a).replace(".",",")+". Вне боя."
		var extra:=meal_details(r,key)
		if extra.stamina:s+="\nЭнергия до +%d"%extra.stamina
		if extra.fatigue:s+=" · усталость −%d"%extra.fatigue
		if extra.chill:s+=" · холод −%d"%extra.chill
		if extra.heat:s+=" · жар −%d"%extra.heat
	elif key.begins_with("elixir.") and "elixirs" in g:s+="\n"+g.elixirs.preview(key,r)
	elif key=="spring":s+="\nВода +%d. Нужна ячейка для пустой фляги."%(65+20*r.rank("cork"))
	elif key=="wrap":s+="\nЗдоровье +%d за %d энергии. Перерыв до 15 с."%[26+7*r.rank("linen")+(4*r.rank("field_medic") if g.vitals.food>=65 else 0),4-3*r.rank("restitch")]
	else:
		var uses:=PackedStringArray()
		for recipe: String in g.workshop.recipes:
			if key in g.workshop.recipes[recipe][0]:uses.append(g.workshop.label(recipe))
			if uses.size()==3:break
		s+="\n"+("Изготовление · "+", ".join(uses) if uses else "Для заказов, торговли или обмена")
	if compare:
		var old:=equipped(g,key)
		if old:s+="\n\nСейчас · "+Cargo.label(old.id)+"\n"+heading(old)+"\n"+details(g,old,false)
	return s
