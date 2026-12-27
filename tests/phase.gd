extends SceneTree
const Steps := preload("res://tests/production_steps.gd")

const Slot := preload("res://modules/core/save_slot.gd")
const Journey := Slot.Journey
const Site := Journey.Settlement
var checks := 0
var errors := 0

func check(ok: bool, message: String) -> void:
	checks += 1
	if not ok:
		errors += 1
		push_error(message)

func roundtrip(game: Journey) -> Journey:
	var slot := Slot.new("user://phase-test.json")
	check(slot.write(game) == OK, "write v2")
	var loaded := slot.read_game()
	check(loaded != null and not slot.recovered, "load v2")
	for suffix: String in ["", ".bak", ".tmp"]:
		DirAccess.remove_absolute(slot.path + suffix)
	return loaded

func _initialize() -> void:
	run.call_deferred()

func run() -> void:
	buildings()
	crafting()
	farming()
	fishing()
	skills()
	expansion()
	print("%d phase checks, %d failures" % [checks, errors])
	quit(1 if errors else 0)

func buildings() -> void:
	var game := Journey.new("Дом",2)
	game.gather()
	game.gather()
	var s := game.site
	var bag := game.inventory
	var world := game.island
	check(s.place(world, game.position, bag, "base", Vector2.ZERO, 0) != "", "no free base")
	bag.wood = 20
	bag.stone = 20
	for kind: String in ["base", "floor", "door", "window", "wall", "roof", "fence", "chest", "bench", "fire"]:
		var positions := [Vector2.ZERO, Vector2.ZERO, Vector2.DOWN, Vector2.RIGHT, Vector2.UP, Vector2.ZERO, Vector2.LEFT, Vector2(0.4,0), Vector2(-2,0), Vector2(0,2)]
		var turn := 1 if kind in ["window", "fence"] else 0
		if kind == "chest":
			game.position = Vector2(-0.45, 0)
		var reason := s.place(world, game.position, bag, kind, positions[s.parts.size()], turn)
		check(reason == "", kind + reason)
		if reason:
			return
	check(s.blocked(Vector2.DOWN, 0.29), "closed door")
	check(s.toggle(2, game.position) and not s.blocked(Vector2.DOWN, 0.29), "pass through")
	check(not s.toggle(2, Vector2.DOWN), "door can't close on player")
	check(s.transfer(7, bag, "wood", true) and s.dismantle(7, bag) != "", "chest safe")
	var loaded := roundtrip(game)
	if loaded:
		check(loaded.site.parts == s.parts and loaded.inventory == bag, "build state")
	check(s.dismantle(0, bag) != "", "roof support")
	var wood: int = bag.wood
	check(s.dismantle(5, bag) == "" and bag.wood == wood + 1, "partial refund")
	check(s.place(world, game.position, bag, "wall", Vector2.DOWN, 0) != "", "reject overlap")
	check(Site.align("fire", Vector2(0.5,1), 0, true).x == 0.5, "free prop")

func crafting() -> void:
	var g := Journey.new("Кедр",2)
	g.inventory.wood = 25
	g.inventory.stone = 8
	check(Steps.craft(g,"board") != "" and g.inventory.wood == 25, "bench required")
	g.site.add("bench", Vector2(-1,1), 0)
	check(Steps.craft(g,"board") == "" and g.inventory.board == 2, "saw boards")
	check(Steps.craft(g,"axe0")=="", "first axe")
	g.workshop.wear("axe")
	check(Steps.craft(g,"axe0")=="" and g.workshop.tools.axe.spares[0].left==39, "spare retains its distinct condition")
	check(Steps.craft(g,"axe2") != "" and g.inventory.board==2,"forge required even beside bench")
	g.inventory.ingot = 2
	g.site.add("forge", Vector2(1,1), 0)
	check(Steps.craft(g,"axe2")=="" and Steps.craft(g,"axe1") == "", "independent tiers")
	var start: int = g.inventory.wood
	g.gather()
	check(g.inventory.wood == start + 2 and g.workshop.tools.axe.left == 84 and g.workshop.tools.axe.spares[-1].left == 144, "pickup saves wear")
	for tool: String in ["rod", "hoe", "pick", "spade"]:
		check(Steps.craft(g,tool + "0") == "", tool)
	var loaded := roundtrip(g)
	if loaded:
		check(loaded.workshop.tools == g.workshop.tools, "tools persisted")
	for i in 40:
		g.workshop.wear("pick")
	check(g.workshop.grade("pick") < 0, "tool breaks")

func farming() -> void:
	for crop: String in Journey.Garden.CROPS:
		var g := Journey.new("Роса",2)
		g.gather()
		check(g.farm("till",crop) != "", "hoe required")
		Steps.craft(g,"hoe0")
		Steps.craft(g,"spade0")
		g.equip("hoe")
		check(g.farm("till",crop) == "" and g.farm("sow",crop) == "", "plant " + crop)
		check(g.garden.conflict("base",Vector2.ZERO,0), "plot blocks construction")
		check(g.farm("sow",crop) != "" and g.farm("harvest",crop) != "", "no double planting or early harvest")
		g.garden.plots[0].water = 0.0
		g.garden.advance(10, 0.5, g.island)
		check(g.garden.plots[0].growth == 0 and g.farm("water",crop) == "", "drought")
		g.garden.advance(8, 0.5, g.island)
		var restored := roundtrip(g)
		if restored:
			check(restored.garden.plots == g.garden.plots and restored.garden.seeds == g.garden.seeds, "growth persists")
		for t in 180:
			if t == 70:
				g.farm("water",crop)
			g.garden.advance(1,0.5,g.island)
		check(g.farm("harvest",crop) == "" and g.inventory[crop] == 2 and g.garden.seeds[crop] == 4, "harvest " + crop)
		g.equip("spade")
		check(g.farm("dig",crop) == "" and g.garden.plots.is_empty(), "dig empty plot")

func fishing() -> void:
	var g := Journey.new("Сеть",2)
	g.inventory.wood = 2
	Steps.craft(g,"rod0")
	g.equip("rod")
	g.inventory.bait = 1
	g.position = Vector2(-7,0)
	check(g.cast(true) != "" and g.inventory.bait == 1, "no cast inland")
	g.position = Vector2(4,-3)
	check(g.cast(true) == "" and g.inventory.bait == 0 and g.line.gulf, "bait and spot")
	var result := 0
	for frame in 900:
		result = g.reel(1.0/60,true)
		if result: break
	check(result == -1, "one press fails")
	check(g.cast(false) == "", "plain hook")
	for attempt in 100:
		if g.reel(g.line.delay,false)==0: break
		check(not g.cast(false),"retry after refusal")
	var species := g.line.fish
	for frame in 1600:
		if g.line.phase=="bite": assert(g.line.hook())
		result = g.reel(1.0/60,g.line.tension < g.line.target)
		if result: break
	check(result==1 and not g.inventory.get(species,0) and g.decide_catch(true)!="", "manual landing")
	check(result == 1 and g.inventory.get(species) == 1, "land a fish")
	check(g.reel(1.0/60,false) == 0 and g.inventory.get(species) == 1, "no duplicate catch")
	check(Steps.craft(g,"soup_" + species) != "", "fire required")
	g.position = Vector2.ZERO
	g.site.add("fire", Vector2(1,1), 0)
	g.inventory.wood = 1
	g.tend("fuel")
	g.tend("light")
	check(Steps.craft(g,"soup_" + species) == "" and g.inventory.supper > 0, "cook catch")
	var loaded := roundtrip(g)
	if loaded:
		check(loaded.line.casts == g.line.casts and loaded.inventory.supper == g.inventory.supper, "catch persisted")

func skills() -> void:
	var g := Journey.new("Рубеж",2)
	g.gather()
	g.gather()
	check(g.skills.xp.logging == 0 and g.skills.xp.mining == 0, "no pickup XP")
	g.inventory.wood = 20
	g.construct("fence",Vector2.DOWN,0)
	g.site.dismantle(0,g.inventory)
	g.construct("fence",Vector2.DOWN,0)
	check(g.skills.xp.building == 5, "no rebuild XP")
	g.skills.explore(Vector2.ZERO)
	g.skills.explore(Vector2.ONE)
	check(g.skills.xp.explore == 4, "one sector once")
	Steps.craft(g,"hoe0")
	g.inventory.wood = 0
	Steps.craft(g,"hoe0")
	check(g.skills.xp.craft == 3, "failed recipe no XP")
	g.skills.award("mining",2000000000)
	check(g.skills.level("mining") > 999 and g.skills.effect("mining") < 1, "no level ceiling")
	var loaded := roundtrip(g)
	if loaded:
		check(loaded.skills.encode() == g.skills.encode(), "persistent mastery")

func expansion() -> void:
	var g := Journey.new("Даль",2)
	var world := g.island
	var other := Journey.Island.new(world.key,2)
	for x in range(3,-5,-1):
		for z in range(3,-5,-1):
			other.generate_chunk(Vector2i(x,z))
	check(other.objects == world.objects, "v2 unordered chunks")
	var found := {}
	for id in world.objects:
		var point: Vector2 = world.objects[id].at
		found[world.biome(point)] = true
		found[world.find_at(point)] = true
	check(found.has_all(["Горы","Луг","Лес","Побережье","quartz","resin","shell"]), "regional yields")
	for x in range(31,24,-1):
		for z in range(-4,4):
			if world.clear_at(Vector2(x,z),0.29):
				g.position = Vector2(x,z)
				if g.nearest() != "": break
		if g.position.x > 24 and g.nearest() != "": break
	g.inventory.wood = 2
	Steps.craft(g,"axe0")
	Steps.craft(g,"pick0")
	if g.nearest():
		g.equip(g.required(g.nearest()))
	var id := g.gather()
	for i in 18:
		if id: break
		g.advance_time(1.2,false)
		id = g.gather()
	check(g.position.x > 24 and id != "", "explore beyond old limits")
	var loaded := roundtrip(g)
	if loaded:
		check(loaded.position == g.position and loaded.island.version == 2 and not loaded.island.objects.has(id), "persist remote harvest")
	var old := Slot.new("res://tests/fixtures/island-v1.json").read_game()
	var upgraded := roundtrip(old)
	if upgraded:
		check(upgraded.island.version == 1 and upgraded.island.objects == old.island.objects, "legacy generator survives v2 save")
