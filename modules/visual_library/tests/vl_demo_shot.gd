extends SceneTree
## Captures showcase screenshots of the demo scene (needs a display / xvfb-run):
##   xvfb-run godot --path <project> --resolution 1600x900 --script res://modules/visual_library/tests/vl_demo_shot.gd -- <out_dir> [quality 0-3] [shot,...]
## Also prints the renderer's own frame statistics for every shot (draw calls, objects,
## primitives). They describe this machine's software renderer only - not a device benchmark.

const DemoScene := preload("res://modules/visual_library/demo/vl_demo.tscn")

const SHOTS := {
	"overview": {"focus": Vector3(-2, 0, 0), "size": 62.0, "time": 0.40, "weather": 0, "yaw": 45.0},
	"camp": {"focus": Vector3(-1, 0.6, 0.5), "size": 20.0, "time": 0.38, "weather": 0, "yaw": 35.0},
	"forest_ores": {"focus": Vector3(-15, 1.5, -15), "size": 24.0, "time": 0.42, "weather": 0, "yaw": 50.0},
	"ores_close": {"focus": Vector3(-14, 1.5, -15), "size": 11.0, "time": 0.42, "weather": 0, "yaw": 50.0},
	"abyss": {"focus": Vector3(27, 0.5, 2), "size": 22.0, "time": 0.80, "weather": 0, "yaw": 30.0},
	"beach": {"focus": Vector3(10, 0, 33), "size": 22.0, "time": 0.45, "weather": 0, "yaw": 20.0},
	"camp_night": {"focus": Vector3(1, 0.6, 1), "size": 18.0, "time": 0.03, "weather": 0, "yaw": 45.0},
	"camp_dusk": {"focus": Vector3(0, 0.6, 0), "size": 26.0, "time": 0.73, "weather": 0, "yaw": 60.0},
	"rain": {"focus": Vector3(-2, 0.6, 1), "size": 24.0, "time": 0.42, "weather": 1, "yaw": 45.0},
	"snow": {"focus": Vector3(-6, 0.6, -2), "size": 28.0, "time": 0.45, "weather": 3, "yaw": 45.0},
	"fog": {"focus": Vector3(-10, 0.6, -8), "size": 34.0, "time": 0.30, "weather": 4, "yaw": 45.0},
	"gallery": {"focus": Vector3(190, 0, 22), "size": 40.0, "time": 0.42, "weather": 0, "yaw": 45.0},
}


func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	var out_dir := args[0] if args.size() > 0 else "user://"
	var quality := int(args[1]) if args.size() > 1 else 2
	var only := PackedStringArray(args[2].split(",")) if args.size() > 2 else PackedStringArray()
	var demo := DemoScene.instantiate()
	demo.set("start_quality", quality)
	demo.set("show_ui", false)
	get_root().add_child(demo)
	for i in 3:
		await process_frame
	var cam: Node3D = demo.get("cam")
	var atmo: Node3D = demo.get("atmo")
	var weather: Node3D = demo.get("weather")
	weather.set("instant", true)
	for shot_name in SHOTS:
		if not only.is_empty() and not only.has(shot_name):
			continue
		var s: Dictionary = SHOTS[shot_name]
		cam.global_position = s.focus
		cam.set("ortho_size", s.size)
		cam.set("yaw_deg", s.yaw)
		cam.call("_update")
		atmo.set("time_of_day", s.time)
		weather.set("kind", s.weather)
		for i in 12:
			await process_frame
		var img := get_root().get_viewport().get_texture().get_image()
		var path := out_dir.path_join("demo_%s_q%d.png" % [shot_name, quality])
		img.save_png(path)
		print("%-12s draw_calls=%d objects=%d primitives=%d" % [shot_name,
			Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME),
			Performance.get_monitor(Performance.RENDER_TOTAL_OBJECTS_IN_FRAME),
			Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME)])
	print("mesh cache: ", VisualLibrary.cache_stats())
	quit()
