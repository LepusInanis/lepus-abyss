extends RefCounted


## Deterministic rendered regression probe on software GL, without the automatic fallback.
func run(app):
	app.set_process(false)
	await app.get_tree().process_frame
	var nodes: int = app.get_tree().get_node_count()
	var file = FileAccess.open("res://review/night_probe.csv", FileAccess.WRITE)
	file.store_line("profile,mode,time,calls,primitives,static_mib,video_mib")
	for q in [2, 3]:
		app.quality = q
		app.apply_quality()
		for b in [false, true]:
			app.abyss = b
			for t in [0, 1, 2, 1, 2, 0]:
				for i in 5:
					app.clock = lerpf(app.clock, t, 1. / (5 - i))
					app.blend = lerpf(app.blend, float(b), 1. / (5 - i))
					app.illuminate()
					app.step_city(.08)
					app.fade_city(.08)
					await RenderingServer.frame_post_draw
				assert(app.get_tree().get_node_count() == nodes)
				assert(app.lights.is_empty())
				var line := (
					"%s,%s,%s,%d,%d,%.1f,%.1f"
					% [
						app.LEVELS[q],
						"C" if b else "B",
						app.TIMES[t],
						Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME),
						Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME),
						Performance.get_monitor(Performance.MEMORY_STATIC) / 1048576.,
						Performance.get_monitor(Performance.RENDER_VIDEO_MEM_USED) / 1048576.
					]
				)
				print(line)
				file.store_line(line)
				file.flush()
	file.close()
	app.get_tree().quit()
