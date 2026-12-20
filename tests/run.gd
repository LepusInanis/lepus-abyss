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
	var island := Island.new("Берег")
	island.populate()
	var other := Island.new("Берег")
	for x in [1, 0, -1, -2]:
		for z in [1, 0, -1, -2]:
			other.generate_chunk(Vector2i(x, z))
	check(island.objects == other.objects, "chunk order independent")
	check(island.clear_at(Vector2.ZERO, 0.3), "dry unobstructed spawn")
	check(not island.clear_at(Vector2(1.05, -1.6), 0.3), "stone collision")
	check(not island.clear_at(Vector2(12, -5), 0.3), "water collision")
	check(island.ground(Vector2(-6, 8)) == other.ground(Vector2(-6, 8)), "shared vertex")
	check(island.sample(3, 2, 1) != Island.new("B").sample(3, 2, 1), "seed changes samples")
	var game := SaveSlot.Journey.new("Лагуна")
	check(game.build().is_empty(), "no free camp")
	check(game.gather() == "-2,-2" and game.gather() == "0,-2", "gather starter resources")
	check(game.gather().is_empty() and game.inventory == {"wood": 2, "stone": 1}, "no duplicate drops")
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
	file.store_string('{"version":2,"generator":1}')
	file.close()
	check(slot.read_game() == null and slot.write(game) == ERR_UNAVAILABLE, "protect future saves")
	DirAccess.remove_absolute(slot.path)
	DirAccess.remove_absolute(slot.path + ".bak")
	var settings := Settings.new()
	const PATH := "user://test-settings.cfg"
	settings.cap = 60
	settings.quality = 3
	check(settings.write(PATH) == OK, "write configuration")
	settings = Settings.new()
	settings.read(PATH)
	check(settings.cap == 60 and settings.quality == 3, "load configuration")
	DirAccess.remove_absolute(ProjectSettings.globalize_path(PATH))
	print("%d checks, %d failures" % [checks, failures])
	quit(1 if failures else 0)
