extends RefCounted
## One-time grants belong to the new-world path only. A save stores the resolved
## point, never a seed that would reroll the grant or relocate an existing hero.
const CARDS := {
	"wayfarer":["Путник","Остров • спокойно","После шторма уцелел полевой рюкзак. На вас дорожный костюм. Монет нет."],
	"haven":["С нуля · город","Прилив • легко","Без денег и вещей, в белье. Гильдия в порту. С доски слева вручите письмо Сай за 16 монет."],
	"lost":["С нуля · неизвестность","Тракт • трудно","Без денег и вещей, в белье. Подберите ветку у тракта или идите к рынку в порту."],
	"apprentice":["Ученик мастера","Мастерские • спокойно","Дорожный костюм, рюкзак, топор I, 2 дерева и 4 монеты. Уровни зарабатываете сами."]
}
const PORT := preload("res://modules/world/frontier.gd").CITY
var id := "legacy"
var settled := false
var spawn := Vector2.ZERO

func title() -> String:
	return "Прежний старт" if id=="legacy" else CARDS[id][0]

func road(g: RefCounted) -> Vector2:
	# An independent deterministic sample on the open portion of the coast
	# road. The road leads to both loose resources and paid work on the pier.
	for i in 96:
		var x := -66.-floorf(g.island.sample(i,144,20120)*23.)
		var p := Vector2(x,1.25*sin((x+96)*.16))
		if g.island.version>=6:p.y=0
		g.island.stream_around(p)
		if not g.island.clear_at(p,.58):continue
		var safe := true
		for a in g.ecology.animals:
			if a.absent<=0 and (a.kind in ["boar","wolf","borer","sentinel","revenant"] or a.kind in g.Ecology.Frontier.ROLES or a.elite) and p.distance_to(a.pos)<9:
				safe = false
				break
		if safe:return p
	return Vector2(-57,0)

func begin(g: RefCounted, choice: String) -> bool:
	if settled or choice not in CARDS or id!="legacy":return false
	spawn = g.position
	match choice:
		"haven": spawn = g.island.land.CITY+Vector2(0,5)
		"apprentice": spawn = g.island.land.CITY+Vector2(6,-4)
		"lost": spawn = road(g)
	g.island.stream_around(spawn)
	if not g.island.clear_at(spawn,g.RADIUS):return false
	id = choice
	settled = true
	g.position = spawn
	g.town.align(spawn)
	g.identity.style.layers = true
	if choice=="haven" or choice=="lost":
		g.inventory = {"wood":0,"stone":0}
		g.cargo.worn.clear()
	else:
		g.inventory.shirt = 1
		g.cargo.worn.outfit = "shirt"
	if choice=="apprentice":
		g.market.purse = 4
		g.inventory.wood = 2
		g.workshop.tools.axe = {"grade":0,"left":g.Data.GRADES[0].uses}
		g.offer_slot("axe")
	g.cargo.sync(g.inventory,g.workshop.tools)
	if choice!="wayfarer" and g.guide.enabled:
		g.guide.select("roadwork" if choice=="lost" else "orders",g.vitals.mode,g.encounter.mode)
		g.guide.explaining = false
	return true

func encode() -> Dictionary:
	return {"id":id,"at":[spawn.x,spawn.y]}

func restore(row: Variant) -> bool:
	if not row is Dictionary or not row.get("id") is String or (row.id!="legacy" and row.id not in CARDS):
		return false
	if not row.get("at") is Array or row.at.size()!=2:return false
	for n:Variant in row.at:
		if not n is float or not is_finite(n) or absf(n)>1100:return false
	id = row.id
	settled = true
	spawn = Vector2(row.at[0],row.at[1])
	return true
