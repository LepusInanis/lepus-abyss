extends SceneTree
## Renders the tree gallery (TASK-ART-009B): every species in all six variants (young, three
## adults, old, special) in one row, the archived style A next to the new trees, and the three LODs.
##   godot --path <sandbox> --rendering-driver opengl3 --resolution 1496x672 \
##     --script res://modules/visual_direction/tests/vd_tree_gallery.gd -- --out=<dir> [--style=B] [--night]
## Uses the location's sky, sun and materials; the location content itself is hidden.

func _initialize() -> void:
	var args := {"out": "user://trees", "style": "B"}
	for a in OS.get_cmdline_user_args():
		var kv := a.trim_prefix("--").split("=")
		args[kv[0]] = kv[1] if kv.size() > 1 else "1"
	DirAccess.make_dir_recursive_absolute(args.out)
	var style := StringName(args.style)
	var loc := VDLocation.new()
	root.add_child(loc)
	loc.configure(style, args.has("night"), VDQuality.HIGH)
	loc.content.visible = false
	loc.hero.visible = false
	var stage := Node3D.new()
	root.add_child(stage)
	var cam := Camera3D.new()
	cam.fov = 38.0
	stage.add_child(cam)
	cam.make_current()
	var shots := [["", _row(&"oak", style, [1], 0)]]   # warm-up, not saved (first frames are stale)
	for kind in VDNature.TREE_KINDS:
		shots.append(["trees_%s_%s" % [kind, style], _row(kind, style, [0, 1, 2, 3, 4, 5], 0)])
	shots.append(["trees_A_vs_%s" % style, _compare(style)])
	shots.append(["trees_lod_%s" % style, _lods(style)])
	for s in shots:
		for c in stage.get_children():
			if c != cam:
				c.queue_free()
		var setup: Array = s[1]
		var ground := MeshInstance3D.new()
		var pm := PlaneMesh.new()
		pm.size = Vector2(120, 120)
		ground.mesh = pm
		var gm := StandardMaterial3D.new()
		gm.albedo_color = VDStyle.c(style, "grass_dark")
		gm.roughness = 1.0
		ground.material_override = gm
		stage.add_child(ground)
		for e: Array in setup[0]:
			var mi := MeshInstance3D.new()
			mi.mesh = VDNature.get_mesh(e[0], e[1], e[2], e[3])
			mi.position = e[4]
			mi.rotation.y = 0.6
			stage.add_child(mi)
		cam.position = setup[1]
		cam.look_at(setup[2])
		for i in 4:
			await process_frame
		await RenderingServer.frame_post_draw
		if s[0] != "":
			root.get_texture().get_image().save_png("%s/%s.png" % [args.out, s[0]])
			print("shot ", s[0])
	quit()


static func _row(kind: StringName, style: StringName, variants: Array, lod: int) -> Array:
	var items := []
	var step := 7.0 if kind != &"pine" else 6.5
	for i in variants.size():
		items.append([kind, style, variants[i], lod, Vector3((i - (variants.size() - 1) * 0.5) * step, 0, 0)])
	var w := variants.size() * step
	return [items, Vector3(0, w * 0.32, w * 0.78), Vector3(0, 3.6, 0)]


static func _compare(style: StringName) -> Array:
	var items := []
	var x := -15.0
	for kind in VDNature.TREE_KINDS:
		items.append([kind, &"A", 1, 0, Vector3(x, 0, 0)])
		items.append([kind, style, 2, 0, Vector3(x + 5.0, 0, 0)])
		x += 13.0
	return [items, Vector3(-2.0, 13.0, 30.0), Vector3(-2.0, 3.6, 0)]


static func _lods(style: StringName) -> Array:
	var items := []
	var x := -18.0
	for kind in VDNature.TREE_KINDS:
		for lod in 3:
			items.append([kind, style, 2, lod, Vector3(x, 0, 0)])
			x += 4.6
		x += 1.8
	return [items, Vector3(-1.0, 14.0, 34.0), Vector3(-1.0, 3.8, 0)]
