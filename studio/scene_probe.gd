extends SceneTree
const View = preload("res://studio/studio_view.gd")

func _initialize() -> void:
	call_deferred("probe")

func probe() -> void:
	var app := VDPreview.new()
	root.add_child(app)
	await process_frame
	app.set_look(&"B", false, VDQuality.LOW)
	await process_frame
	var hero := app.location.hero as Node3D
	assert(hero and app.location.style == &"B")
	for id in View.IDS:
		var model := View.instance(id, 0)
		hero.add_child(model)
		var player := model.find_children("*", "AnimationPlayer", true, false)[0] as AnimationPlayer
		if id not in ["deer", "sentinel"]:
			assert(View.mount_spear(model, WeaponLibrary.create(&"spear")))
			player.play(&"thrust_spear")
		await process_frame
		assert(model.is_inside_tree() and model.global_position.is_equal_approx(hero.global_position))
		model.free()
	app.queue_free()
	await process_frame
	print("C03 PREVIEW PASS")
	quit()
