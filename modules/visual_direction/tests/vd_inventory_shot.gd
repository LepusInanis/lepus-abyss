extends SceneTree
## Screenshots of the physical inventory and loot prototypes in a state worth seeing:
## an item selected, half-finished butchering with a refused take, a searched chest.
##   godot --path <sandbox> --rendering-driver opengl3 --resolution 1496x672 \
##     --script res://modules/visual_direction/tests/vd_inventory_shot.gd -- --out=<dir>

func _initialize() -> void:
	var out := "user://shots"
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--out="):
			out = a.trim_prefix("--out=")
	DirAccess.make_dir_recursive_absolute(out)
	DirAccess.remove_absolute(ProjectSettings.globalize_path(VDPreview.SETTINGS))
	var app := VDPreview.new()
	root.add_child(app)
	await process_frame
	var inv := app.inventory_model()
	app.open_panel(&"inventory")
	await process_frame
	var bags := app._panel as VDBags
	bags.selected = String(inv.find("rod"))
	var r := inv.move(String(inv.find("ore_iron")), "bag.herbalist", 0)   # refused: wrong category
	bags.status = String(r.reason)
	bags.status_bad = true
	bags.show_tab(&"")
	await _save(out + "/ui_bags.png")
	app.close_panel()
	await process_frame
	app.open_panel(&"loot")
	await process_frame
	var loot := app._panel as VDLoot
	loot.progress[&"deer"] = 0.62
	loot.show_tab(&"")
	var hide := ""
	for it in inv.in_container("loot_deer"):
		if it.def == "meat":
			loot._take(it.id, "quantity", 2)
		if it.def == "hide_deer":
			hide = it.id
	# fill the carry limit to show a refusal
	inv.give("stone", 7, 1, 0)
	inv.give("ore_copper", 1, 1, 0)
	if hide != "":
		loot._take(hide, "all")
	await _save(out + "/ui_loot_butcher.png")
	loot.source = &"chest"
	loot.progress[&"chest"] = 1.0
	loot.show_tab(&"")
	await _save(out + "/ui_loot_chest.png")
	quit(0)


func _save(path: String) -> void:
	for i in 20:
		await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(path)
	print("shot ", path)
