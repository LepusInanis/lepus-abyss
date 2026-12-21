extends SceneTree
## Undergrowth / stones gallery (TASK-ART-010 stage 1): the archived style A next to the new
## shapes of B (or C), all three variants per kind, plus the L1 row and triangle counts.
##   godot --path <sandbox> --rendering-driver opengl3 --resolution 1496x672 \
##     --script res://modules/visual_direction/tests/vd_flora_gallery.gd -- --out=<dir> [--style=B]

const ROWS := [[&"bush", 1.9], [&"stump", 1.6], [&"log", 4.6], [&"rock", 1.3], [&"boulder", 3.6], [&"flowers", 0.7],
	[&"mushrooms", 0.7]]


func _initialize() -> void:
	var args := {"out": "user://flora", "style": "B"}
	for a in OS.get_cmdline_user_args():
		var kv := a.trim_prefix("--").split("=")
		args[kv[0]] = kv[1] if kv.size() > 1 else "1"
	DirAccess.make_dir_recursive_absolute(args.out)
	var style := StringName(args.style)
	var loc := VDLocation.new()
	root.add_child(loc)
	loc.configure(style, false, VDQuality.HIGH)
	loc.content.visible = false
	loc.hero.visible = false
	var stage := Node3D.new()
	root.add_child(stage)
	var cam := Camera3D.new()
	cam.fov = 34.0
	stage.add_child(cam)
	cam.make_current()
	for kind_row: Array in ROWS:
		for v in 3:
			for lod in 2:
				var mesh := VDNature.get_mesh(kind_row[0], style, v, lod)
				var tris := 0
				for s in mesh.get_surface_count():
					tris += (mesh.surface_get_arrays(s)[Mesh.ARRAY_INDEX] as PackedInt32Array).size() / 3
				print("%s v%d L%d: %d triangles" % [kind_row[0], v, lod, tris])
	var shots := [["", [[&"bush", style, 0, 0, Vector3.ZERO]], Vector3(0, 2, 5), Vector3.ZERO]]
	for g: Array in [["bush_stump", [&"bush", &"stump"]], ["log", [&"log"]], ["stones", [&"rock", &"boulder"]],
			["small", [&"flowers", &"mushrooms"]]]:
		var items := _cmp(g[1], style)
		var w := 0.0
		for k: StringName in g[1]:
			for kr: Array in ROWS:
				if kr[0] == k:
					w += float(kr[1]) * 3.0
		shots.append(["flora_%s_%s" % [g[0], style], items, Vector3(0, w * 0.36, w * 0.62), Vector3(0, w * 0.02, -w * 0.08)])
	for s in shots:
		for c in stage.get_children():
			if c != cam:
				c.queue_free()
		var ground := MeshInstance3D.new()
		var pm := PlaneMesh.new()
		pm.size = Vector2(80, 80)
		ground.mesh = pm
		var gm := StandardMaterial3D.new()
		gm.albedo_color = VDStyle.c(style, "grass_dark").lerp(VDStyle.c(style, "dirt"), 0.25)
		gm.roughness = 1.0
		ground.material_override = gm
		stage.add_child(ground)
		for e: Array in s[1]:
			var mi := MeshInstance3D.new()
			mi.mesh = VDNature.get_mesh(e[0], e[1], e[2], e[3])
			mi.position = e[4]
			mi.rotation.y = 0.5
			stage.add_child(mi)
		cam.position = s[2]
		cam.look_at(s[3])
		for i in 4:
			await process_frame
		await RenderingServer.frame_post_draw
		if s[0] != "":
			root.get_texture().get_image().save_png("%s/%s.png" % [args.out, s[0]])
			print("shot ", s[0])
	quit()


## Rows: archived A (back row, variant 0) and the new style (front, variants 0..2).
static func _cmp(kinds: Array, style: StringName) -> Array:
	var items := []
	var widths := {}
	for kr: Array in ROWS:
		widths[kr[0]] = kr[1]
	var total := 0.0
	for k in kinds:
		total += float(widths[k]) * 3.0
	var x := -total * 0.5
	for k in kinds:
		var w: float = widths[k]
		items.append([k, &"A", 0, 0, Vector3(x + w * 1.5, 0, -w * 1.1 - 1.2)])
		for v in 3:
			items.append([k, style, v, 0, Vector3(x + w * (v + 0.5), 0, 0)])
		x += w * 3.0
	return items
