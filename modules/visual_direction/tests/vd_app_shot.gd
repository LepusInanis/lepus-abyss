extends SceneTree
## Screenshots of the Visual Preview app (HUD and menu prototypes) at the Pixel 10 Pro XL aspect.
##   godot --path <sandbox> --rendering-driver opengl3 --resolution 1496x672 \
##     --script res://modules/visual_direction/tests/vd_app_shot.gd -- --out=<dir> \
##     [--shots=hud,inventory,build,character:gear,...] [--style=A] [--night] [--q=1] [--diag] [--sheet]
## Each shot: open the panel (or none for "hud"), wait, save <out>/ui_<name>.png.

func _initialize() -> void:
	var args := {"out": "user://shots", "shots": "hud"}
	for a in OS.get_cmdline_user_args():
		var kv := a.trim_prefix("--").split("=")
		args[kv[0]] = kv[1] if kv.size() > 1 else "1"
	DirAccess.make_dir_recursive_absolute(args.out)
	for f in [VDPreview.SETTINGS, VDDiagnostics.PENDING, VDDiagnostics.CRASHED]:
		DirAccess.remove_absolute(ProjectSettings.globalize_path(f))
	var app := VDPreview.new()
	root.add_child(app)
	await process_frame
	app.set_look(StringName(args.get("style", "B")), args.has("night"), int(args.get("q", "2")), StringName(args.get("time", "")))
	while app.is_warming():
		await process_frame
	app.location.snap_look()
	if args.has("diag"):
		app._toggle_diag()
	var fails := 0
	for shot in String(args.shots).split(","):
		if shot == "sheet":
			app._sheet.visible = true
			app._layout_top()
		elif shot != "hud":
			var parts := shot.split(":")   # panel[:tab]
			app.open_panel(StringName(parts[0]))
			if app._panel == null:
				fails += 1
				printerr("panel missing: ", shot)
			elif parts.size() > 1:
				await process_frame
				if app._panel.has_method("set_track"):
					app._panel.set_track(parts[1])   # talent direction
				elif app._panel.has_method("select"):
					app._panel.select(StringName(parts[1]))   # bestiary / gallery entry
				else:
					app._panel.show_tab(StringName(parts[1]))
		for i in 30:
			await process_frame
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png("%s/ui_%s.png" % [args.out, shot.replace(":", "_")])
		print("shot ui_", shot)
		app._sheet.visible = false
		app.close_panel()
	var d := app.diag.report()
	print("diag ok fps_avg=", d.get("fps_avg", 0), " software=", d.software_renderer)
	quit(fails)
