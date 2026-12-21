extends RefCounted
## An append-only crash trail. Rotation happens on next launch, never on pause.
const CURRENT := "user://architecture.csv"
const LAST := "user://previous.csv"
const HEADER := "utc,elapsed_ms,event,view,mode,target_time,blend,quality,fps,p95_ms,worst_ms,calls,primitives,static_mib,video_mib,scale,shadows,x,z,storey,stair_rise_m,pitch_deg"
var file: FileAccess
var history: Array[String] = []
var samples: Array[float] = []
var fps := 0.0
var worst := 0.0
var p95 := 0.0
var started := 0
var window := 0
var low_seconds := 0.0
var summary := ""
var fault := ""


func begin():
	if FileAccess.file_exists(CURRENT):
		DirAccess.copy_absolute(
			ProjectSettings.globalize_path(CURRENT), ProjectSettings.globalize_path(LAST)
		)
	file = FileAccess.open(CURRENT, FileAccess.WRITE)
	if file == null:
		fault = "Ошибка записи журнала"
	started = Time.get_ticks_msec()
	window = started
	summary = (
		"Architecture Preview %s · Godot %s · %s %s · %s · %s"
		% [
			ProjectSettings.get_setting("application/config/version"),
			Engine.get_version_info().string,
			OS.get_name(),
			OS.get_version(),
			RenderingServer.get_video_adapter_name(),
			DisplayServer.window_get_size()
		]
	)
	store("# " + summary)
	store(HEADER)


func store(row: String):
	history.append(row)
	if history.size() > 64:
		history.remove_at(2)
	if file:
		file.store_line(row)
		file.flush()
		if file.get_error() != OK:
			fault = "Ошибка записи журнала"


func record(app, event: String):
	if started == 0 and not file and history.is_empty():
		return
	var point: Vector3 = app.walk.position
	store(
		(
			"%s,%d,%s,%s,%s,%s,%.2f,%s,%.1f,%.2f,%.2f,%d,%d,%.1f,%.1f,%.2f,%d,%.2f,%.2f,%d,%.2f,%.1f"
			% [
				Time.get_datetime_string_from_system(true),
				Time.get_ticks_msec() - started,
				event,
				app.ids[app.page] if app.page > 0 or app.walk.room.is_empty() else app.walk.room,
				"C" if app.abyss else "B",
				app.TIMES[int(app.target)],
				app.clock,
				app.LEVELS[app.quality],
				fps,
				p95,
				worst,
				Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME),
				Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME),
				Performance.get_monitor(Performance.MEMORY_STATIC) / 1048576.0,
				Performance.get_monitor(Performance.RENDER_VIDEO_MEM_USED) / 1048576.0,
				app.get_viewport().scaling_3d_scale,
				int(app.sun.shadow_enabled),
				point.x,
				point.z,
				(
					(app.walk.level + 1 if app.walk.room != "" else 0)
					if app.page == 0
					else app.gallery_level + 1 if app.open else 0
				),
				app.walk.elevation,
				-app.camera.rotation_degrees.x
			]
		)
	)


func reset():
	samples.clear()
	low_seconds = 0
	window = Time.get_ticks_msec()


func tick(app, frame_ms: float) -> bool:
	samples.append(frame_ms)
	var now := Time.get_ticks_msec()
	var elapsed := now - window
	if elapsed < 1000:
		return false
	fps = samples.size() * 1000.0 / elapsed
	samples.sort()
	worst = samples.back()
	p95 = samples[ceili(samples.size() * .95) - 1]
	samples.clear()
	window = now
	record(app, "sample")
	low_seconds = low_seconds + elapsed * .001 if fps < 12 else 0.0
	return true


func tail(path: String) -> String:
	var stream := FileAccess.open(path, FileAccess.READ)
	if stream == null:
		return "Нет предыдущего сеанса"
	var header := stream.get_line() + "\n" + stream.get_line()
	# Limit the text and clipboard payload even after a multi-hour run.
	if stream.get_length() > 32768:
		stream.seek_end(-32768)
		stream.get_line()
	var rows := (
		stream
		. get_buffer(stream.get_length() - stream.get_position())
		. get_string_from_utf8()
		. strip_edges()
		. split("\n")
	)
	return header + "\n" + "\n".join(rows.slice(maxi(0, rows.size() - 62)))


func report(previous := false) -> String:
	if previous:
		return tail(LAST)
	return "\n".join(history)
