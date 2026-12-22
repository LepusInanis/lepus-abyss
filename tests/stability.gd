extends SceneTree
const Steps := preload("res://tests/production_steps.gd")

const Save := preload("res://modules/core/save_slot.gd")
const Journey := Save.Journey
var slot := Save.new("user://stability-only.json")
var errors := 0
var checks := 0

func check(ok: bool, message: String) -> void:
	checks += 1
	if not ok:
		errors += 1
		push_error(message)

func _initialize() -> void:
	run.call_deferred()

func run() -> void:
	for key: String in ["Лагуна","Ноль","7","桜","Дальний берег","🜁"]:
		var game := Journey.new(key,2)
		game.gather()
		game.gather()
		Steps.craft(game,"hoe0")
		game.equip("hoe")
		game.farm("till","wheat")
		game.farm("sow","wheat")
		game.farm("water","wheat")
		game.construct("fence",Vector2.UP,0)
		var rng := RandomNumberGenerator.new()
		rng.seed = game.island.salt
		var axis := Vector2.ZERO
		var consistent := true
		for i in 1200:
			if i % 37 == 0:
				axis = Vector2.RIGHT.rotated(rng.randf_range(-PI,PI))
			game.walk(axis,0.045)
			game.advance_time(0.045,true)
			if i % 12 == 0:
				game.gather()
			if i % 73 == 0:
				game.build()
			if i % 97 == 0:
				game.construct("chest",game.position + game.direction * 1.65,i%4)
			if not game.island.clear_at(game.position,Journey.RADIUS) or game.site.blocked(game.position,Journey.RADIUS):
				consistent = false
		check(consistent, "no traversal into obstacles " + key)
		check(slot.write(game) == OK,"write long sequence")
		var saved := slot.read_game()
		check(saved != null and not slot.recovered, "read main slot " + key)
		if saved:
			check(saved.site.parts == game.site.parts and saved.island.objects == game.island.objects
				and saved.garden.plots == game.garden.plots and saved.position == game.position
				and saved.inventory == game.inventory and saved.skills.encode() == game.skills.encode(),
				"identical state " + key)
	# Corruption tests start with an independent slot. Unchanged writes now
	# preserve the previous distinct state instead of rotating it away.
	for suffix: String in ["",".bak",".tmp"]:
		DirAccess.remove_absolute(slot.path + suffix)
	var valid := Journey.new("Запас",2)
	check(slot.write(valid) == OK and slot.write(valid) == OK,"backup ready")
	var baseline: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(slot.path))
	var mutations := {"parts":[["door",0,0,6,false,{}]],"position":[999,0],"tools":{"axe":{"grade":4,"left":1}},
		"skills":{"xp":{}},"garden":{"seeds":{},"plots":[]},"removed":["unknown"],"items":{"wood":-1,"stone":0}}
	for key: String in mutations:
		var bad := baseline.duplicate(true)
		bad[key] = mutations[key]
		var file := FileAccess.open(slot.path,FileAccess.WRITE)
		file.store_string(JSON.stringify(bad))
		file.close()
		var recovered := slot.read_game()
		check(recovered != null and slot.recovered and recovered.island.key == "Запас","reject invalid " + key)
		check(slot.write(valid) == OK and slot.read_game() != null and not slot.recovered, "restore main slot " + key)
	for suffix: String in ["",".bak",".tmp"]:
		DirAccess.remove_absolute(slot.path + suffix)
	print("%d stability checks, %d failures" % [checks,errors])
	quit(1 if errors else 0)
