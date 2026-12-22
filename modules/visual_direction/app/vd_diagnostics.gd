class_name VDDiagnostics
extends Node
## Frame statistics and an exportable report for the Visual Preview app. Only values the engine
## really provides are reported (no temperature, battery or GPU load: Godot has no API for them).
## Software-renderer runs (llvmpipe, SwiftShader) are flagged so they are never mistaken for
## device measurements.

const WINDOW := 600   ## frames kept for the statistics (~10 s at 60 FPS)
const PENDING := "user://preset.pending"
const CRASHED := "user://preset.crashed"

var _times := PackedFloat32Array()
var _head := 0
var _count := 0
var extra := {}       ## filled by the app: style, preset, night, location stats
var crashed_before := {}


func _ready() -> void:
	_times.resize(WINDOW)
	if FileAccess.file_exists(PENDING):
		var d: Variant = JSON.parse_string(FileAccess.get_file_as_string(PENDING))
		crashed_before = d if d is Dictionary else {"preset": "?"}
		_write(CRASHED, crashed_before)
		DirAccess.remove_absolute(ProjectSettings.globalize_path(PENDING))
	elif FileAccess.file_exists(CRASHED):
		var d2: Variant = JSON.parse_string(FileAccess.get_file_as_string(CRASHED))
		if d2 is Dictionary:
			crashed_before = d2
			crashed_before.old = true


func _process(delta: float) -> void:
	_times[_head] = delta * 1000.0
	_head = (_head + 1) % WINDOW
	_count = mini(_count + 1, WINDOW)


func reset() -> void:
	_count = 0
	_head = 0


## Crash sentinel: called before a preset is applied; cleared after `stable_seconds` of rendering.
## If the app dies in between, the next start reports the preset and falls back to MEDIUM.
func mark_pending(info: Dictionary) -> void:
	_write(PENDING, info)


func clear_pending() -> void:
	if FileAccess.file_exists(PENDING):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(PENDING))


func stats() -> Dictionary:
	var arr := PackedFloat32Array()
	for i in _count:
		arr.append(_times[(_head - 1 - i + WINDOW) % WINDOW])
	var s := {}
	if arr.is_empty():
		return {"frames": 0}
	var sum := 0.0
	for v in arr:
		sum += v
	var sorted := arr.duplicate()
	sorted.sort()
	var n := sorted.size()
	var avg_ms := sum / n
	s.frames = n
	s.fps_now = Engine.get_frames_per_second()
	s.fps_avg = 1000.0 / avg_ms
	s.fps_min = 1000.0 / sorted[n - 1]
	var worst := sorted.slice(int(n * 0.99), n)
	var wsum := 0.0
	for v in worst:
		wsum += v
	s.fps_1_low = 1000.0 / (wsum / maxf(worst.size(), 1))
	s.frame_ms_avg = avg_ms
	s.frame_ms_p95 = sorted[mini(int(n * 0.95), n - 1)]
	s.frame_ms_p99 = sorted[mini(int(n * 0.99), n - 1)]
	return s


func report() -> Dictionary:
	var vp := get_viewport()
	var d := {
		"app": "Lepus: Abyss - Visual Preview",
		"version": ProjectSettings.get_setting("application/config/version", "dev"),
		"time": Time.get_datetime_string_from_system(true),
		"os": OS.get_name(), "model": OS.get_model_name(), "processor": OS.get_processor_name(),
		"cores": OS.get_processor_count(),
		"renderer": RenderingServer.get_current_rendering_method(),
		"driver": RenderingServer.get_current_rendering_driver_name(),
		"gpu": RenderingServer.get_video_adapter_name(), "gpu_vendor": RenderingServer.get_video_adapter_vendor(),
		"api": RenderingServer.get_video_adapter_api_version(),
		"screen": str(DisplayServer.screen_get_size()), "window": str(DisplayServer.window_get_size()),
		"canvas": str(vp.get_visible_rect().size), "scale_3d": vp.scaling_3d_scale, "msaa": vp.msaa_3d,
		"vsync": DisplayServer.window_get_vsync_mode(), "max_fps": Engine.max_fps,
		"memory_static_mb": OS.get_static_memory_usage() / 1048576.0,
		"memory_peak_mb": OS.get_static_memory_peak_usage() / 1048576.0,
		"video_mem_mb": Performance.get_monitor(Performance.RENDER_VIDEO_MEM_USED) / 1048576.0,
		"texture_mem_mb": Performance.get_monitor(Performance.RENDER_TEXTURE_MEM_USED) / 1048576.0,
		"buffer_mem_mb": Performance.get_monitor(Performance.RENDER_BUFFER_MEM_USED) / 1048576.0,
		"draw_calls": Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME),
		"primitives": Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME),
		"objects_in_frame": Performance.get_monitor(Performance.RENDER_TOTAL_OBJECTS_IN_FRAME),
		"nodes": Performance.get_monitor(Performance.OBJECT_NODE_COUNT),
		"software_renderer": is_software(),
		"not_available": ["temperature", "battery", "power", "gpu_load"],
	}
	d.merge(stats())
	d.merge(extra)
	if not crashed_before.is_empty():
		d.previous_unfinished_preset = crashed_before
	return d


static func is_software() -> bool:
	var g := RenderingServer.get_video_adapter_name().to_lower()
	return g.contains("llvmpipe") or g.contains("swiftshader") or g.contains("softpipe")


func text_report() -> String:
	var d := report()
	var lines := PackedStringArray()
	lines.append("Lepus: Abyss - Visual Preview diagnostics")
	if d.software_renderer:
		lines.append("! SOFTWARE RENDERER: numbers are not device measurements")
	for k in ["time", "model", "os", "renderer", "driver", "gpu", "screen", "canvas", "scale_3d", "msaa", "style", "time_of_day", "preset"]:
		if d.has(k):
			lines.append("%s: %s" % [k, d[k]])
	if d.has("fps_avg"):
		lines.append("FPS now / avg / min / 1%% low: %.0f / %.1f / %.1f / %.1f" % [d.fps_now, d.fps_avg, d.fps_min, d.fps_1_low])
		lines.append("Frame ms avg / p95 / p99: %.2f / %.2f / %.2f" % [d.frame_ms_avg, d.frame_ms_p95, d.frame_ms_p99])
	lines.append("Draw calls: %d, primitives: %d, objects: %d" % [d.draw_calls, d.primitives, d.objects_in_frame])
	lines.append("Memory static %.1f MB (peak %.1f), video %.1f MB" % [d.memory_static_mb, d.memory_peak_mb, d.video_mem_mb])
	if d.has("previous_unfinished_preset"):
		lines.append("Previous run did not finish with: %s" % JSON.stringify(d.previous_unfinished_preset))
	if d.has("previous_session"):
		var sm := VDSessionLog.summary(d.previous_session)
		if sm != "":
			lines.append(sm)
	if d.has("last_crash_session"):
		var c: Dictionary = d.last_crash_session
		lines.append("Last abnormal session: %s, version %s" % [c.get("started", "?"), c.get("version", "?")])
		for e: Dictionary in (c.get("events", []) as Array).slice(-14):
			lines.append("  %s ms %s %s" % [e.get("ticks_ms", "?"), e.get("kind", "?"), JSON.stringify(e.get("info", {}))])
	for r: Dictionary in d.get("night_test", []):
		lines.append("Night test «%s»: FPS %.1f, switch %.0f ms, frame %.1f ms, p95 %.1f ms, draw %d, video %.0f MB" % [r.step,
			r.get("fps_avg", 0.0), r.get("switch_ms", 0.0), r.get("ms_avg", 0.0), r.get("ms_p95", 0.0), r.get("draw_max", 0), r.get("video_mb", 0.0)])
	if d.has("light_budget"):
		lines.append("Light budget: %s" % JSON.stringify(d.light_budget))
	lines.append("Not available through the engine API: temperature, battery, power, GPU load")
	return "\n".join(lines)


## Saves JSON + text to user://diagnostics/ and, where the OS allows it, to Documents.
## Returns the list of written paths. Also copies the text report to the clipboard.
func export() -> PackedStringArray:
	var stamp := Time.get_datetime_string_from_system().replace(":", "-")
	var json := JSON.stringify(report(), "  ")
	var txt := text_report()
	var out := PackedStringArray()
	for dir in ["user://diagnostics", OS.get_system_dir(OS.SYSTEM_DIR_DOCUMENTS)]:
		if dir == "":
			continue
		var base: String = dir if dir.begins_with("user://") else dir.path_join("LepusAbyssPreview")
		if DirAccess.make_dir_recursive_absolute(base) != OK and not DirAccess.dir_exists_absolute(base):
			continue
		var p := base.path_join("preview-%s" % stamp)
		if _save(p + ".json", json) and _save(p + ".txt", txt):
			out.append(ProjectSettings.globalize_path(p + ".json"))
	# Android scoped storage can block Documents. Carry the complete previous
	# session in the clipboard too, including when the last launch was clean.
	var clip := txt
	if extra.has("current_session"):
		clip += "\ncurrent_session=" + JSON.stringify(extra.current_session)
	if extra.has("previous_session"):
		clip += "\nprevious_session=" + JSON.stringify(extra.previous_session)
	if extra.has("last_crash_session") and not extra.get("previous_session", {}).get("abnormal", false):
		clip += "\nlast_crash_session=" + JSON.stringify(extra.last_crash_session)
	DisplayServer.clipboard_set(clip)
	return out


static func _save(path: String, s: String) -> bool:
	var f := FileAccess.open(path, FileAccess.WRITE)
	if f == null:
		return false
	f.store_string(s)
	f.close()
	return true


static func _write(path: String, d: Dictionary) -> void:
	_save(path, JSON.stringify(d))
