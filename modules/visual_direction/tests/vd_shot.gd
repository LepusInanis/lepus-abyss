extends SceneTree
## Renders the art-direction comparison shots (same camera for every style).
##   godot --path <sandbox> --rendering-driver opengl3 --resolution 1496x672 \
##     --script res://modules/visual_direction/tests/vd_shot.gd -- --out=<dir> [--set=styles|night|quality|zoom]

const HERO_FAR := Vector2(2.0, 6.0)


func _initialize() -> void:
	var args := {"out": "user://shots", "set": "styles"}
	for a in OS.get_cmdline_user_args():
		var kv := a.trim_prefix("--").split("=")
		args[kv[0]] = kv[1] if kv.size() > 1 else "1"
	DirAccess.make_dir_recursive_absolute(args.out)
	VDNature.use_flora = not args.has("no-flora")
	VDQuality.simulate_mobile = args.has("mobile")   # mobile caps (light budget, no glow)
	await process_frame   # nodes added earlier are not ready yet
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
		"looks":
			# TASK-ART-009A: looks B / C (+ auto) x day / evening / night, and B / C on LOW
			for t in [&"day", &"evening", &"night"]:
				for st in [&"B", &"C"]:
					shots.append([st, t, VDQuality.HIGH, 27.0, "look_%s_%s" % [st, t]])
			for st in [&"B", &"C"]:
				shots.append([st, &"evening", VDQuality.LOW, 27.0, "look_%s_evening_LOW" % st])
		"occlusion":
			# hero behind the house / forge / inside the house: occlusion off vs on (same frame)
			var st := StringName(args.get("style", "B"))
			var h: Vector2 = VDLocation.PLACES[&"house"][0]
			var f: Vector2 = VDLocation.PLACES[&"forge"][0]
			for spot in [["house_behind", h + Vector2(0.6, -3.2)], ["house_inside", h + Vector2(0.8, 0.4)], ["forge_behind", f + Vector2(0.4, -2.4)]]:
				for on in [false, true]:
					shots.append([st, false, VDQuality.HIGH, 18.0, "occl_%s_%s" % [spot[0], "on" if on else "off"], spot[1], on])
		_:
			shots.append([StringName(args.get("style", "A")), args.has("night"), int(args.get("q", "2")), float(args.get("dist", "27")), args.get("name", "shot")])
	for s in shots:
		if s[1] is StringName:
			loc.configure(s[0], s[1] == &"night", s[2], s[1])
		else:
			loc.configure(s[0], s[1], s[2])
		cam.target = loc.hero
		cam.distance = s[3]
		if s.size() > 5:
			var p: Vector2 = s[5]
			loc.hero.position = Vector3(p.x, VDLocation.height(p.x, p.y), p.y)
		cam.snap()
		for i in 4:
			await process_frame
		if s.size() > 6:
			var occ := loc.occlusion
			occ.enabled = false
			var p: Vector2 = s[5]
			var at := Vector3(p.x, VDLocation.height(p.x, p.y), p.y)
			loc.hero.position = at if s[6] else Vector3(HERO_FAR.x, 0.0, HERO_FAR.y)
			cam.snap()
			for i in 120:   # 2 s of fixed 60 Hz steps: settled state
				occ.update(1.0 / 60.0)
			loc.hero.position = at
			cam.snap()
			for i in 3:
				await process_frame
		await RenderingServer.frame_post_draw
		var img := root.get_texture().get_image()
		img.save_png("%s/%s.png" % [args.out, s[4]])
		print("shot ", s[4], " ", loc.describe(), " draw=", Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME),
			" tris=", Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME))
	quit()
