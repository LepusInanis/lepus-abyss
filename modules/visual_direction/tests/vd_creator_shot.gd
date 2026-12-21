extends SceneTree
## Screenshots of the character creator (TASK-ART-010) for the three races, plus a face close-up.
##   godot --path <sandbox> --rendering-driver opengl3 --resolution 1496x672 \
##     --script res://modules/visual_direction/tests/vd_creator_shot.gd -- --out=<dir>
## Saves <out>/creator_<race>.png and <out>/creator_<race>_face.png.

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
	app.open_panel(&"creator")
	await process_frame
	var cr := app._panel as VDCreator
	var seeds := {&"lepus": 11, &"human": 23, &"draconid": 5}
	for race in VDRaces.IDS:
		cr.set_look(VDRaces.random_appearance(race, seeds[race]))
		for face in [false, true]:
			cr.close_up = face
			for i in 45:
				await process_frame
			await RenderingServer.frame_post_draw
			var n := "%s/creator_%s%s.png" % [out, race, "_face" if face else ""]
			root.get_texture().get_image().save_png(n)
			print("shot ", n)
	quit(0)
