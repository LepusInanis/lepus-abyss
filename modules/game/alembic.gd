extends RefCounted
## Only fictional essences. Batch quality is represented by two compatible
## stock grades, never by a mean that changes when a stack is split or sold.
const KINDS := ["tide","hearth","edge","sap","moon","focus"]
const NAMES := ["Прилив энергии","Светоч","Масло","Глаз мастера","Слёзы луны","Сосновый шаг"]
const COLOR := ["70e7c9","ff9e67","e6cd6f","a4caff","d7a4ff","89dec0"]
const PROFILES := {
	# Dominant component, optimal strength, coarseness of the filter.
	"tide":[0,1,0], "hearth":[1,2,1], "edge":[1,3,2],
	"sap":[0,2,2], "moon":[1,1,1],"focus":[0,3,1]
}
const RANKS := ["clarify","decant","macerate","essence","conserve","distill","catalyst","bloom","water","oiling","quicksilver","sparks","cask"]
const MESH := ["Шёлк","Сетка","Сито"]
var records := {}
var cooldown := 0.0
var active := {}
var last := ""

func power(kind: String) -> int:
	return int(active[kind][1]) if active.has(kind) else 0

func advance(dt: float) -> void:
	if dt<=0 or not is_finite(dt):return
	cooldown=maxf(0,cooldown-dt)
	for key: String in active.keys():
		active[key][0]-=dt
		if active[key][0]<=0:active.erase(key)

func status() -> String:
	var rows := PackedStringArray()
	for key: String in active:
		rows.append("%s %d с"%[NAMES[KINDS.find(key)],ceili(active[key][0])])
	if cooldown:rows.append("Доза через %d с"%ceili(cooldown))
	return " · ".join(rows)

static func describe(key: String) -> String:
	var strong := int(key.ends_with(".prime"))
	var n: int = [60,90][strong]
	match key.get_slice(".",1):
		"focus":return "Пауза после нагрузки истекает на %d%% быстрее · %d с"%[[15,25][strong],n]
		"tide":return "+%d энергии сейчас · перерыв 20 с"%[26,40][strong]
		"hearth":return "+%d° в холод на %d с · перерыв 20 с"%[[7,11][strong],n]
		"edge":return "Труд −%d%% энергии на %d с · перерыв 20 с"%[[16,24][strong],n]
		"sap":return "Оценка реза до +%d из 100 на %d с · перерыв 20 с"%[[12,20][strong],n]
		"moon":return "+%d здоровья сейчас · перерыв 20 с"%[18,28][strong]
	return ""

func apply(g: RefCounted, id: String) -> String:
	if id.trim_suffix(".prime")!="elixir."+id.get_slice(".",1) or id.get_slice(".",1) not in KINDS:
		return "Неизвестный состав"
	if g.inventory.get(id,0)<=0:return "Нет в сумке"
	if g.vitals.health<=0:return "Персонаж без сознания"
	if cooldown>0:return "Следующая доза через %d с"%ceili(cooldown)
	var kind := id.get_slice(".",1)
	var prime := int(id.ends_with(".prime"))
	var r: RefCounted = g.skills.rpg
	var v: RefCounted = g.vitals
	if kind=="tide":
		if v.stamina>=v.max_stamina:return "Энергия восстановлена"
		v.fatigue=maxf(0,v.fatigue-5*r.rank("moonrise"))
		v.stamina=minf(v.max_stamina,v.stamina+[26,40][prime]+5*r.rank("quicksilver"))
	elif kind=="moon":
		if v.health>=v.max_health:return "Нет ран"
		if v.treatment>0:return "Дождитесь окончания перевязки"
		v.health=minf(v.max_health,v.health+[18,28][prime]+6*r.rank("herb"))
		v.treatment=15
	else:
		if kind=="hearth" and not v.mode:return "В этом мире холод не опасен"
		if power(kind) or kind!="edge" and (power("hearth") or power("sap") or power("focus")):
			return "Уже действует · "+status()
		var potency := 1+prime
		var duration: float= (90.0 if prime else 60.0)*(1.0+.1*r.rank("catalyst"))
		if kind=="edge":duration+=10*r.rank("oiling")
		if kind=="hearth":
			potency+=r.rank("sparks")
			v.chill=maxf(0,v.chill-.10*r.rank("reserve"))
		active[kind]=[duration,potency]
	cooldown=maxf(14,20-2*r.rank("distill"))
	g.inventory[id]-=1
	g.cargo.sync(g.inventory,g.workshop.tools)
	last=id
	return ""

func encode() -> Dictionary:
	return {"records":records,"active":active,"cooldown":cooldown}

func restore(data: Variant) -> bool:
	if not data is Dictionary or not data.get("records") is Dictionary or not data.get("active") is Dictionary:return false
	if not data.get("cooldown") is float or not is_finite(data.cooldown) or data.cooldown<0 or data.cooldown>20:return false
	if int(data.active.has("hearth"))+int(data.active.has("sap"))+int(data.active.has("focus"))>1:return false
	cooldown=data.cooldown
	for key: String in data.records:
		var q: Variant=data.records[key]
		if key not in KINDS or not q is float or not is_finite(q) or q!=floorf(q) or q<1 or q>100:return false
		records[key]=int(q)
	for key: String in data.active:
		var row: Variant=data.active[key]
		if key not in ["hearth","edge","sap","focus"] or not row is Array or row.size()!=2:return false
		for n: Variant in row:
			if not n is float or not is_finite(n) or n<=0:return false
		if row[0]>(147 if key=="edge" else 117) or row[1]!=floorf(row[1]) or row[1]>(4 if key=="hearth" else 2):return false
		active[key]=[row[0],int(row[1])]
	return true

func describe_active(kind:String)->Array:
	var amount:=power(kind)
	match kind:
		"focus":return ["Пауза после нагрузки истекает на %d%% быстрее"%(5+10*amount),"%d с"%ceili(active[kind][0])]
		"edge":return ["Труд с инструментом −%d%% энергии"%(8+8*amount),"%d с"%ceili(active[kind][0])]
		"sap":return ["Оценка реза до +%d из 100"%(4+8*amount),"%d с"%ceili(active[kind][0])]
		"hearth":return ["В холод +%d° до 16°"%(3+4*amount),"%d с"%ceili(active[kind][0])]
	return []

static func preview(id:String,r:RefCounted)->String:
	var prime:=int(id.ends_with(".prime"))
	var seconds:=ceili((90 if prime else 60)*(1.+.1*r.rank("catalyst")))
	var suffix:=" · перерыв %d с"%maxi(14,20-2*r.rank("distill"))
	match id.get_slice(".",1):
		"focus":return "Пауза после нагрузки истекает на %d%% быстрее на %d с"%[[15,25][prime],seconds]+suffix
		"tide":return "до +%d энергии"%([26,40][prime]+5*r.rank("quicksilver"))+(" · −%d усталости"%(5*r.rank("moonrise")) if r.rank("moonrise") else "")+suffix
		"moon":return "+%d ОЗ, лечение занято 15 с"%([18,28][prime]+6*r.rank("herb"))+suffix
		"edge":return "Труд с инструментом −%d%% энергии на %d с"%[[16,24][prime],seconds+10*r.rank("oiling")]+suffix
		"hearth":return "+%d° до 16° на %d с"%[[7,11][prime]+4*r.rank("sparks"),seconds]+suffix
		"sap":return "Оценка реза до +%d из 100 на %d с"%[[12,20][prime],seconds]+suffix
	return ""
