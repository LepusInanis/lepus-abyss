extends SceneTree

const Settings := preload("res://modules/core/settings.gd")
const Island := preload("res://modules/world/island.gd")
const SaveSlot := preload("res://modules/core/save_slot.gd")
var failures: int = 0
var checks: int = 0

func check(ok: bool, description: String) -> void:
	checks += 1
	if not ok:
		failures += 1
		push_error(description)

func _initialize() -> void:
	run.call_deferred()

func run() -> void:
	check_legacy_world()
	check_settlement_fixture()
	var island := Island.new("Берег",1)
	island.populate()
	var other := Island.new("Берег",1)
	for x in [1, 0, -1, -2]:
		for z in [1, 0, -1, -2]:
			other.generate_chunk(Vector2i(x, z))
	check(island.objects == other.objects, "chunk order independent")
	check(island.clear_at(Vector2.ZERO, 0.3), "dry unobstructed spawn")
	check(not island.clear_at(Vector2(1.05, -1.6), 0.3), "stone collision")
	check(not island.clear_at(Vector2(12, -5), 0.3), "water collision")
	check(island.ground(Vector2(-6, 8)) == other.ground(Vector2(-6, 8)), "shared vertex")
	check(island.sample(3, 2, 1) != Island.new("B").sample(3, 2, 1), "seed changes samples")
	var game := SaveSlot.Journey.new("Лагуна",2)
	check(game.build().is_empty(), "no free camp")
	check(game.gather() == "-2,-2" and game.gather() == "0,-2", "gather starter resources")
	check(game.gather().is_empty() and game.inventory == {"bag.field":1,"wood": 2, "stone": 1}, "no duplicate drops")
	check(game.build() == "camp0" and game.inventory.wood == 0, "camp consumes resources")
	game.walk(Vector2.UP, 0.05)
	check(game.position.x < 0 and game.position.y < 0, "camera relative movement")
	var slot := SaveSlot.new("user://test-journey.json")
	check(slot.write(game) == OK and slot.write(game) == OK, "save and rotate")
	var loaded := slot.read_game()
	check(loaded != null and loaded.position == game.position and loaded.camps == game.camps
		and loaded.inventory == game.inventory and loaded.island.objects == game.island.objects, "round trip")
	var file := FileAccess.open(slot.path, FileAccess.WRITE)
	file.store_string("{")
	file.close()
	check(slot.read_game() != null and slot.recovered, "recover backup")
	file = FileAccess.open(slot.path, FileAccess.WRITE)
	file.store_string('{"version":999,"generator":1}')
	file.close()
	check(slot.read_game() == null and slot.write(game) == ERR_UNAVAILABLE, "protect future saves")
	DirAccess.remove_absolute(slot.path)
	DirAccess.remove_absolute(slot.path + ".bak")
	var settings := Settings.new()
	const PATH := "user://test-settings.cfg"
	settings.cap = 60
	settings.volume = 2
	settings.sensitivity = 2
	settings.contrast = true
	settings.quality = 3
	check(settings.write(PATH) == OK, "write configuration")
	settings = Settings.new()
	settings.read(PATH)
	check(settings.cap == 60 and settings.quality == 3, "load configuration")
	check(settings.volume==2 and settings.sensitivity==2 and settings.contrast,"device preferences")
	DirAccess.remove_absolute(ProjectSettings.globalize_path(PATH))
	print("%d checks, %d failures" % [checks, failures])
	quit(1 if failures else 0)

func check_legacy_world() -> void:
	# Fixed input independent of the current writer. Keep it through migrations.
	var saved := SaveSlot.new("res://tests/fixtures/island-v1.json").read_game()
	check(saved != null, "load v1 fixture")
	if not saved:
		return
	check(saved.position == Vector2(-0.5, -0.4) and saved.clock == 0.75, "v1 location and time")
	check(saved.inventory == {"bag.field":1,"wood": 2, "stone": 0} and saved.island.objects.has("camp0"), "v1 items and camp")
	check(saved.island.objects.size() == 146 and not saved.island.objects.has("-8,-2"), "v1 object delta")
	var rock: Dictionary = saved.island.objects.get("-6,8", {})
	check(rock.get("kind") == "stone" and rock.at.is_equal_approx(Vector2(-5.306595, 9.256124)), "v1 anchor rock")
	check(is_equal_approx(saved.island.ground(Vector2(-9, 10)), 1.182), "v1 terrain")

func check_settlement_fixture() -> void:
	var state := SaveSlot.new("res://tests/fixtures/island-v2.json").read_game()
	check(state != null, "load v2 fixture")
	if not state:
		return
	check(state.island.version == 2 and state.removed.size() == 2 and state.site.parts.size() == 3, "v2 world")
	check(state.site.parts[1].open and state.site.parts[2].stock.wood == 1, "v2 door and chest")
	check(state.garden.plots[0].crop == "wheat" and state.garden.plots[0].traits.vigor == 2
		and is_equal_approx(state.garden.plots[0].water,0.91), "v2 garden")
	check(state.workshop.tools.hoe.left == 80 and state.skills.record == 3 and state.uses == 1, "v2 wear and record")
	check(state.inventory.trout == 1 and state.line.casts == 3 and state.meals == 2 and state.skills.xp.fish == 11, "v2 fishing")
