extends RefCounted
## Slots reference identifiers only. No cloned inventory, item state or extra cooldown clock.
const Card:=preload("res://modules/game/appraisal.gd")
const ARTS:={"wind":"need_stamina","cross_step":"action_evade","brace_again":"action_block","poultice":"need_health"}
const SUPPLIES:=["wrap","spring","berry","radish","stew","supper","broth"]
var slots:Array[String]=["","",""]
var last_note:=""
var field_note:=""

func candidates(g:RefCounted)->Array[String]:
	var ids:Array[String]=[]
	for key:String in ARTS:
		if g.skills.rpg.rank(key):ids.append(key)
	for key:String in g.inventory:
		if g.inventory[key]>0 and allowed(g,key):ids.append(key)
	return ids

func allowed(g:RefCounted,key:String)->bool:
	return not key or key in SUPPLIES or key in ARTS and g.skills.rpg.rank(key)>0 or (key.begins_with("elixir.") and key.get_slice(".",1) in g.elixirs.KINDS and key.trim_suffix(".prime")=="elixir."+key.get_slice(".",1))

func restore(g:RefCounted,row:Variant)->bool:
	if not row is Array or row.size()!=slots.size():return false
	for i in row.size():
		if not row[i] is String or not allowed(g,row[i]) or row[i] and row.find(row[i])!=i:return false
	slots.assign(row)
	return true

func assign(g:RefCounted,index:int,key:String)->bool:
	if index<0 or index>=slots.size() or key and key not in candidates(g):return false
	var old:=slots.find(key)
	if old>=0 and key:slots[old]=slots[index]
	slots[index]=key
	return true

func title(g:RefCounted,key:String)->String:
	return g.skills.rpg.TREE[key].name if key in ARTS else g.Cargo.label(key)

func wait_time(g:RefCounted,key:String)->float:
	if key=="wrap":return g.vitals.treatment
	if key=="poultice":return maxf(g.vitals.treatment,g.skills.rpg.cooldown)
	if key in ARTS:return g.skills.rpg.cooldown
	if key.begins_with("elixir."):return maxf(g.elixirs.cooldown,g.vitals.treatment if key.begins_with("elixir.moon") else 0)
	return 0.

func cost(g:RefCounted,key:String)->String:
	if key=="wind":return "до +%d энергии"%(30+15*g.skills.rpg.rank("spring")+(16*g.skills.rpg.rank("brink") if g.vitals.stamina<20 else 0))
	if key=="cross_step":return "12 энергии"
	if key=="brace_again":return "8 энергии"
	if key=="poultice":return "×%d"%g.inventory.get("berry",0)
	return "×%d"%g.inventory.get(key,0)

func reason(g:RefCounted,key:String)->String:
	var v:RefCounted=g.vitals
	var combat:RefCounted=g.encounter
	if not key or not allowed(g,key):return "Выберите доступный приём"
	if v.health<=0 or g.line.fish:return "Сейчас нельзя применить"
	if key not in ARTS and not g.inventory.get(key,0):return "Нет в сумке"
	var seconds:=wait_time(g,key)
	if seconds>0:return "Восстановление · %d с"%ceili(seconds)
	match key.trim_suffix(".prime"):
		"wind","elixir.tide":
			if v.stamina>=v.max_stamina:return "Энергия восстановлена"
		"cross_step","brace_again":
			var dodge:=key=="cross_step"
			if not combat.mode:return "Бой отключён"
			if combat.stagger or combat.evade or combat.held:return "Завершите движение"
			if (combat.cooldown if dodge else combat.guard_wait)<=0:return "Уклон уже готов" if dodge else "Блок уже готов"
			if v.stamina<(12 if dodge else 8):return "Мало энергии"
		"poultice","wrap","elixir.moon":
			if v.health>=v.max_health:return "Нет ран"
			if key=="poultice" and not g.inventory.get("berry",0):return "Нужны ягоды"
			if key=="wrap" and v.stamina<4-3*g.skills.rpg.rank("restitch"):return "Мало энергии для перевязки"
		"elixir.hearth","elixir.sap","elixir.edge","elixir.focus":
			var kind:=key.get_slice(".",1)
			if kind=="hearth" and not v.mode:return "В этом мире холод не опасен"
			if g.elixirs.power(kind) or kind!="edge" and (g.elixirs.power("hearth") or g.elixirs.power("sap") or g.elixirs.power("focus")):return "Уже действует · "+g.elixirs.status()
		_:
			if Card.locked(g):return "Сначала выйдите из боя"
			if key=="spring" and v.water>=100:return "Нет жажды"
			if key in ["radish","berry"] and v.food>=100 and v.water>=100 and v.health>=v.max_health and not Card.meal_helps(v,Card.meal_details(g.skills.rpg,key)):return "Вы сыты"
	return ""

# Return the refusal, or an empty string after a committed action.
func invoke(g:RefCounted,key:String)->String:
	var why:=reason(g,key)
	if why:return why
	var v:RefCounted=g.vitals
	var before:=[v.health,v.stamina,v.water,v.food,v.fatigue,v.chill,v.heat]
	match key:
		"wind":
			if not g.second_wind():return "Передышка недоступна"
		"cross_step":
			v.exert(12)
			g.encounter.cooldown=0
			g.skills.rpg.cooldown=32
		"brace_again":
			v.exert(8)
			g.encounter.guard_wait=0
			g.skills.rpg.cooldown=26
		"poultice":
			g.inventory.berry-=1
			v.health=minf(v.max_health,v.health+16)
			v.treatment=12
			g.skills.rpg.cooldown=50
		"wrap":why=g.bandage()
		_:
			if key.begins_with("elixir."):why=g.drink_elixir(key)
			else:why=Card.consume(g,key)
	if why:return why
	g.cargo.sync(g.inventory,g.workshop.tools)
	var changes:=PackedStringArray()
	var details:=PackedStringArray()
	var after:=[v.health,v.stamina,v.water,v.food,v.fatigue,v.chill,v.heat]
	for i in before.size():
		var diff:float=after[i]-before[i]
		if absf(diff)>.001:
			var change:String=(("%+.1f"%(diff*(100 if i>=5 else 1))).trim_suffix(".0").replace(".",",")+" "+["ОЗ","энергии","воды","еды","усталости","из 100 холода","из 100 жары"][i])
			changes.append(change)
			if i>1 or diff<0:details.append(change)
	if key.begins_with("elixir.") and g.elixirs.power(key.get_slice(".",1)):
		var data:Array=g.elixirs.describe_active(key.get_slice(".",1))
		changes.insert(0,data[0]+" · "+data[1])
		details.insert(0,data[0]+" · "+data[1])
	if key=="broth":
		changes.insert(0,"до +3 энергии/с в покое на 90 с")
		details.insert(0,changes[0])
	if key=="cross_step":changes.insert(0,"Уклон готов")
	if key=="brace_again":changes.insert(0,"Блок готов")
	last_note=title(g,key)+" · "+"  ".join(changes.slice(0,2))
	field_note=title(g,key)+" · "+"  ".join(details.slice(0,2)) if not details.is_empty() else ""
	return ""

# [icon, label, source and magnitude, expiration, negative]
func effects(g:RefCounted)->Array:
	var rows:=[]
	var v:RefCounted=g.vitals
	for key:String in g.elixirs.active:
		var data:Array=g.elixirs.describe_active(key)
		rows.append([{"edge":"action_chop","sap":"skill_craft","hearth":"action_camp","focus":"need_stamina"}[key],g.elixirs.NAMES[g.elixirs.KINDS.find(key)],"Алхимия · "+data[0],data[1],false])
	if v.mode:
		if v.food<38:rows.append(["need_food","Голод",v.work_comparison(&"need_food"),"Поешьте",true])
		if v.water<32:rows.append(["need_water","Жажда",v.work_comparison(&"need_water"),"Выпейте воды",true])
		if v.fatigue>60:rows.append(["need_fatigue","Усталость",v.work_comparison(&"need_fatigue"),"Отдохните",true])
		if v.chill>0 or v.heat>0:rows.append(["need_temperature","Холод" if v.chill>v.heat else "Жара",v.work_comparison(&"need_temperature"),"К огню" if v.chill>v.heat else "Под крышу",true])
		if v.wet>.01:rows.append(["action_water","Промокание",("Дождь · ощущается на %.1f° холоднее"%(9*v.wet)).replace(".",","),"До сушки",true])
	if g.artisans.fed:rows.append(["broth","Семь вёсел","Походный суп · в покое до +3 энергии/с","%d с"%ceili(g.artisans.fed),false])
	if g.meals:rows.append(["action_eat","Сытость","Горячее блюдо · +1 к добыче и выносливости","×%d"%g.meals,false])
	if g.encounter.grace>0:rows.append(["action_block","Передышка","Защита после перехода · урон врагов 0","%d с"%ceili(g.encounter.grace),false])
	if v.mode and v.warm:rows.append(["action_camp","Очаг","Сушка −5,5 из 100 за секунду, не ниже 20°","Рядом",false])
	elif v.protected and v.mode:rows.append(["action_camp","Кров","Укрытие · температура от 14° до 25°","Внутри",false])
	if g.elixirs.cooldown:rows.append(["action_drink","Перерыв","Алхимия · составы временно недоступны","%d с"%ceili(g.elixirs.cooldown),true])
	if v.treatment:rows.append(["need_health","Заживление","Лечение · перерыв между перевязками","%d с"%ceili(v.treatment),true])
	if g.skills.rpg.cooldown:rows.append(["action_rest","Восстановление","Приёмы · общий перерыв","%d с"%ceili(g.skills.rpg.cooldown),true])
	return rows
