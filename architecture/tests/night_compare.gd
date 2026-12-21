extends SceneTree


## Run this same probe against each checkout. Fixed camera, C at night, GL Compatibility.
func _initialize():
	run.call_deferred()


func run():
	var app = load("res://preview.tscn").instantiate()
	root.add_child(app)
	app.set_process(false)
	app.abyss = true
	app.clock = 2.
	app.target = 2.
	app.blend = 1.
	var out := FileAccess.open("res://review/night_compare.csv", FileAccess.WRITE)
	out.store_line("quality,calls,primitives,median_ms,p95_ms,static_mib,video_mib")
	for index in [2, 3]:
		app.quality = index
		app.apply_quality()
		app.step_city(.1)
		app.fade_city(.1)
		for i in 7:
			await RenderingServer.frame_post_draw
		var frames: Array[float] = []
		var start := Time.get_ticks_usec()
		for i in 64:
			app.step_city(.016)
			app.fade_city(.016)
			await RenderingServer.frame_post_draw
			var now := Time.get_ticks_usec()
			frames.append((now - start) / 1000.0)
			start = now
		frames.sort()
		var row := (
			"%s,%d,%d,%.2f,%.2f,%.1f,%.1f"
			% [
				app.LEVELS[index],
				Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME),
				Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME),
				(frames[31] + frames[32]) * .5,
				frames[60],
				Performance.get_monitor(Performance.MEMORY_STATIC) / 1048576.,
				Performance.get_monitor(Performance.RENDER_VIDEO_MEM_USED) / 1048576.
			]
		)
		print(row)
		out.store_line(row)
	out.close()
	quit()
