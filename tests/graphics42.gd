extends SceneTree
const Settings := preload("res://modules/core/settings.gd")
const Guard := preload("res://modules/core/render_guard.gd")
func _initialize() -> void:
	var path := "user://trial-%d"%randi()
	var config := Settings.new()
	var g := Guard.new(path)
	for i in 4:
		config.quality = i
		config.apply(root)
		assert(config.budget(false)==i and config.budget(true)==mini(i,2))
	assert(g.begin(config))
	assert(config.write(path)==OK)
	var retry := Guard.new(path)
	retry.boot(config,path)
	assert(retry.recovered and config.quality==0 and not config.detailed)
	assert(retry.previous.preset=="Ultra")
	assert(g.begin(config))
	for i in 155:
		g.tick(0.1,config,null)
	assert(g.validated(config))
	config.quality = 3
	assert(not g.validated(config))
	assert(not g.pending and not FileAccess.file_exists(path+".pending"))
	for suffix in ["",".failed",".ok"]:
		DirAccess.remove_absolute(ProjectSettings.globalize_path(path+suffix))
	print("4 budgets, interrupted trial and healthy trial OK")
	quit()
