extends SceneTree
## Renders the art-direction comparison shots (same camera for every style).
##   godot --path <sandbox> --rendering-driver opengl3 --resolution 1496x672 \
##     --script res://modules/visual_direction/tests/vd_shot.gd -- --out=<dir> [--set=styles|night|quality|zoom]

func _initialize() -> void:
	var args := {"out": "user://shots", "set": "styles"}
	for a in OS.get_cmdline_user_args():
		var kv := a.trim_prefix("--").split("=")
		args[kv[0]] = kv[1] if kv.size() > 1 else "1"
	DirAccess.make_dir_recursive_absolute(args.out)
	var loc := VDLocation.new()
	loc.style = &"A"
	root.add_child(loc)
	var cam := VDCamera.new()
	cam.target = loc.hero
	root.add_child(cam)
	var shots := []
	match String(args.set):
		"styles":
			for s in [&"A", &"B", &"C"]:
				shots.append([s, false, VDQuality.HIGH, 27.0, "style_%s_day" % s])
		"night":
			for s in [&"A", &"B", &"C"]:
				shots.append([s, true, VDQuality.HIGH, 27.0, "style_%s_night" % s])
		"zoom":
			for s in [&"A", &"B", &"C"]:
				shots.append([s, false, VDQuality.HIGH, 13.0, "style_%s_close" % s])
		"quality":
			for q in 4:
				shots.append([StringName(args.get("style", "B")), false, q, 27.0, "quality_%s" % VDQuality.NAMES[q]])
		_:
			shots.append([StringName(args.get("style", "A")), args.has("night"), int(args.get("q", "2")), float(args.get("dist", "27")), args.get("name", "shot")])
	for s in shots:
		loc.configure(s[0], s[1], s[2])
		cam.target = loc.hero
		cam.distance = s[3]
		cam.snap()
		for i in 4:
			await process_frame
		await RenderingServer.frame_post_draw
		var img := root.get_texture().get_image()
		img.save_png("%s/%s.png" % [args.out, s[4]])
		print("shot ", s[4], " ", loc.describe(), " draw=", Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME),
			" tris=", Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME))
	quit()
