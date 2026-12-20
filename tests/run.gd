extends SceneTree

const Settings := preload("res://modules/core/settings.gd")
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
