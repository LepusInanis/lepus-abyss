extends SceneTree
## Screenshots of the interface demos (needs a display / xvfb):
##   godot --path <sandbox> --rendering-driver opengl3 --resolution 1280x720 \
##       --script res://modules/interface_library/tests/il_shot.gd -- --out=/abs/dir
## Writes il_hud.png, il_bag.png, il_tutorial.png, il_scale125.png, il_gallery.png, il_gallery_small.png.

var out := ""


func _initialize() -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--out="):
			out = a.substr(6)
	if out == "":
		out = OS.get_user_data_dir()
	DirAccess.make_dir_recursive_absolute(out)
	_run.call_deferred()


func _wait(n: int) -> void:
	for i in n:
		await process_frame


func _save(name: String) -> void:
	await RenderingServer.frame_post_draw
	root.get_viewport().get_texture().get_image().save_png(out.path_join(name))
	print("shot ", name)


func _run() -> void:
	var demo: Node = load("res://modules/interface_library/demo/il_inventory_demo.tscn").instantiate()
	root.add_child(demo)
	await _wait(20)
	demo.hp.set_value(54)
	demo.toasts.item(&"wood", 3)
	demo.toasts.message("Новый рецепт: Брус", &"action_recipes", ILStyle.GOLD)
	await _wait(25)
	await _save("il_hud.png")
	demo._toggle_bag()
	await _wait(6)
	demo._show_tip(demo.grid.slots[10])
	await _wait(6)
	await _save("il_bag.png")
	demo._toggle_bag()
	demo.tut_step = 1
	demo._tutorial_next()
	await _wait(10)
	await _save("il_tutorial.png")
	demo.tutorial.hide()
	ILStyle.ui_scale = 1.25
	demo.ui.theme = ILStyle.theme()
	demo._build_ui()
	await _wait(6)
	demo._toggle_bag()
	await _wait(6)
	await _save("il_scale125.png")
	ILStyle.ui_scale = 1.0
	demo.queue_free()
	await _wait(2)
	var gal: Node = load("res://modules/interface_library/demo/il_icon_gallery.tscn").instantiate()
	root.add_child(gal)
	await _wait(10)
	await _save("il_gallery.png")
	gal.set_icon_size(40)
	await _wait(6)
	await _save("il_gallery_small.png")
	quit()
