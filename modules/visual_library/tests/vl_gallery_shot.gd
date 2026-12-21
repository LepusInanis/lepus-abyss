extends SceneTree
## Renders gallery screenshots of every asset category (needs a display / xvfb-run).
##   xvfb-run godot --path <project> --script res://modules/visual_library/tests/vl_gallery_shot.gd -- <out_dir> [biome] [category,...]

const Atmosphere := preload("res://modules/visual_library/nodes/vl_atmosphere.gd")


func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	var out_dir := args[0] if args.size() > 0 else "user://"
	var biome := StringName(args[1]) if args.size() > 1 else &"meadow"
	var only := PackedStringArray(args[2].split(",")) if args.size() > 2 else PackedStringArray()
	VLQuality.set_level(VLQuality.Level.HIGH)
	VisualLibrary.lod_camera_offset = 60.0
	var atmo: Node3D = Atmosphere.new()
	atmo.biome = biome
	atmo.time_of_day = 0.42
	atmo.camera_distance = 60.0
	get_root().add_child(atmo)
	var groups := {
		"trees": ["tree"],
		"plants": ["bush", "plant", "grass", "flower", "mushroom"],
		"rocks": ["rock", "ore"],
		"deadwood": ["deadwood", "decor"],
		"building": ["building"],
		"props": ["prop"],
	}
	for g in groups:
		if not only.is_empty() and not only.has(g):
			continue
		var holder := Node3D.new()
		get_root().add_child(holder)
		var ground := MeshInstance3D.new()
		var pm := PlaneMesh.new()
		pm.size = Vector2(80, 80)
		ground.mesh = pm
		ground.material_override = VLMaterials.surface_material(0, VLPalette.preset(biome))
		holder.add_child(ground)
		var right := Vector3(1, 0, -1).normalized()
		var down := Vector3(1, 0, 1).normalized()
		var x := 0.0
		var z := 0.0
		var max_r := 0.0
		var ids: Array = []
		for cat in groups[g]:
			ids.append_array(VisualLibrary.list_assets(cat))
		# lay out on a screen-aligned grid: width grows with the total footprint
		var total := 0.0
		for sid in ids:
			total += maxf(float(VisualLibrary.get_info(StringName(sid)).radius), 0.45) * 2.0 + 0.8
		var width_limit := maxf(8.0, sqrt(total * 6.5) * 1.6)
		if g == "building":
			width_limit = 18.0
		for sid in ids:
			var info := VisualLibrary.get_info(StringName(sid))
			var r: float = maxf(float(info.radius), 0.45)
			if g == "building":
				r = maxf(r, 1.25)
			if x + r * 2.0 > width_limit and x > 0.0:
				x = 0.0
				z += max_r * 2.0 + 1.2
				max_r = 0.0
			var pos := right * (x + r) + down * (z + r)
			var n := VisualLibrary.create(StringName(sid), 1, biome)
			n.position = pos + (Vector3(0, 1.6, 0) if sid == "lantern_hanging" else Vector3.ZERO)
			holder.add_child(n)
			var label := Label3D.new()
			label.text = sid
			label.font_size = 40
			label.pixel_size = 0.0025 * clampf(width_limit / 12.0, 1.0, 3.0)
			label.no_depth_test = true
			label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
			label.position = pos + down * (r + 0.15)
			label.modulate = Color(0.1, 0.1, 0.12)
			label.outline_size = 8
			label.outline_modulate = Color(1, 1, 1, 0.8)
			holder.add_child(label)
			x += r * 2.0 + 0.8
			max_r = maxf(max_r, r)
		var center := right * width_limit * 0.5 + down * (z + max_r * 2.0) * 0.5 + Vector3(0, 0.6, 0)
		ground.position = Vector3(center.x, 0, center.z)
		var cam := Camera3D.new()
		holder.add_child(cam)
		cam.projection = Camera3D.PROJECTION_ORTHOGONAL
		cam.size = maxf(width_limit * 0.62, (z + max_r * 2.0) * 1.05) + 1.5
		cam.look_at_from_position(center + Vector3(1, 1.25, 1).normalized() * 60.0, center)
		cam.far = 200.0
		cam.make_current()
		for i in 10:
			await process_frame
		var img := get_root().get_viewport().get_texture().get_image()
		img.save_png(out_dir.path_join("gallery_%s_%s.png" % [g, biome]))
		print("saved ", g)
		holder.queue_free()
		await process_frame
	quit()
