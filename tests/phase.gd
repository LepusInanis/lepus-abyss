extends SceneTree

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
	print("%d phase checks, %d failures" % [checks, errors])
	quit(1 if errors else 0)

func buildings() -> void:
	var game := Journey.new("Дом")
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
	var g := Journey.new("Кедр")
	g.inventory.wood = 25
	g.inventory.stone = 8
	check(g.craft("board") != "" and g.inventory.wood == 25, "bench required")
	g.site.add("bench", Vector2(-1,1), 0)
	check(g.craft("board") == "" and g.inventory.board == 2, "saw boards")
	check(g.craft("axe0") == "" and g.craft("axe0") != "", "prevent waste")
	check(g.craft("axe2") == "" and g.craft("axe1") != "", "upgrade only")
	var start: int = g.inventory.wood
	g.gather()
	check(g.inventory.wood == start + 5 and g.workshop.tools.axe.left == 35, "quality and wear")
	for tool: String in ["rod", "hoe", "pick", "spade"]:
		check(g.craft(tool + "0") == "", tool)
	var loaded := roundtrip(g)
	if loaded:
		check(loaded.workshop.tools == g.workshop.tools, "tools persisted")
	for i in 8:
		g.workshop.wear("pick")
	check(g.workshop.grade("pick") < 0, "tool breaks")
