extends SceneTree
## Renders the demo scene after it has run for a few seconds (needs a display or xvfb-run).
##   godot --path <project> --script res://modules/character_library/tests/cl_demo_shot.gd -- <out.png> [seconds] [yaw] [ortho_size]
## Prints draw calls, primitives, average frame time of the last second and static memory.

func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var args := OS.get_cmdline_user_args()
	var out := args[0] if args.size() > 0 else "user://cl_demo.png"
	var secs := float(args[1]) if args.size() > 1 else 4.0
	DisplayServer.window_set_size(Vector2i(1600, 900))
	var demo: Node3D = load("res://modules/character_library/demo/cl_demo.tscn").instantiate()
	root.add_child(demo)
	if args.size() > 2:
		demo.cam_yaw = float(args[2])
	if args.size() > 3:
		demo.cam_size = float(args[3])
	var t0 := Time.get_ticks_msec()
	var frames := 0
	var t_last := 0
	while Time.get_ticks_msec() - t0 < secs * 1000.0:
		await process_frame
		frames += 1
		if Time.get_ticks_msec() - t0 > (secs - 1.0) * 1000.0:
			if t_last == 0:
				t_last = Time.get_ticks_msec()
				frames = 0
	var ms := float(Time.get_ticks_msec() - t_last) / maxf(frames, 1)
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(out)
	print("demo draw_calls=%d primitives=%d objects=%d frame_ms=%.1f static_mem_mib=%.1f" % [
		RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME),
		RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME),
		RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_OBJECTS_IN_FRAME),
		ms, OS.get_static_memory_usage() / 1048576.0])
	print("cache: ", CharacterLibrary.cache_stats())
	quit()
