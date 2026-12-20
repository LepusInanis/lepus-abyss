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
