extends SceneTree
## Screenshot of the creature variants side by side (studio light, 3/4 view).
##   xvfb-run -a godot --path . --rendering-driver opengl3 --resolution 1600x640 \
##     --script res://modules/visual_direction/tests/vd_variant_shot.gd -- [--out=DIR] [--state=idle]

func _initialize() -> void:
	var args := {"out": "user://shots", "state": "idle"}
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--") and a.contains("="):
			args[a.substr(2, a.find("=") - 2)] = a.substr(a.find("=") + 1)
	var root3 := Node3D.new()
	root.add_child(root3)
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color("2a2f2a")
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color("b4b8aa")
	env.ambient_light_energy = 0.38
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	var we := WorldEnvironment.new()
	we.environment = env
	root3.add_child(we)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-42, 35, 0)
	sun.shadow_enabled = true
	sun.light_energy = 0.9
	root3.add_child(sun)
	var ground := MeshInstance3D.new()
	var pm := PlaneMesh.new()
	pm.size = Vector2(30, 12)
	ground.mesh = pm
	var gm := StandardMaterial3D.new()
	gm.albedo_color = Color("56603e")
	ground.material_override = gm
	root3.add_child(ground)
	var ids := VDCreatureVariants.of_species(&"deer")
	var x := -float(ids.size() - 1) * 0.75
	for id in ids:
		var c := VDCreatureVariants.create(id)
		c.position = Vector3(x, 0, 0)
		c.rotation.y = deg_to_rad(-62)
		root3.add_child(c)
		c.play_state(StringName(args.state), 0.0)
		x += 1.5
	var cam := Camera3D.new()
	cam.fov = 28
	root3.add_child(cam)
	cam.look_at_from_position(Vector3(0.0, 1.9, 8.6), Vector3(0, 0.7, 0), Vector3.UP)
	for i in 40:
		await process_frame
	await RenderingServer.frame_post_draw
	DirAccess.make_dir_recursive_absolute(args.out)
	root.get_texture().get_image().save_png("%s/deer_variants_%s.png" % [args.out, args.state])
	print("shot deer_variants ", VDCreatureVariants.cache_size(), " meshes")
	quit(0)
