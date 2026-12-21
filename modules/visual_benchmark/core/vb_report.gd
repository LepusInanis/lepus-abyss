class_name VBReport
extends RefCounted
## Benchmark reports: system information, JSON and plain-text formats, saving and export.
## Only values the engine can actually read are reported. Temperature, power draw and battery
## are not exposed by Godot's API, so they are listed under "not_available" instead of guessed.

const FORMAT := "lepus-abyss-visual-benchmark/1"
const NOT_AVAILABLE := ["device temperature", "power draw", "battery level", "CPU / GPU clock speed", "GPU utilisation"]
const DIR := "user://results"


static func system_info(viewport: Viewport = null) -> Dictionary:
	var v := Engine.get_version_info()
	var vsync := DisplayServer.window_get_vsync_mode() if DisplayServer.get_name() != "headless" else -1
	var info := {
		"godot": "%s.%s.%s-%s" % [v.major, v.minor, v.patch, v.status],
		"os": OS.get_name(),
		"os_version": OS.get_version(),
		"model": OS.get_model_name(),
		"cpu": OS.get_processor_name(),
		"cpu_threads": OS.get_processor_count(),
		"debug_build": OS.is_debug_build(),
		"renderer": RenderingServer.get_current_rendering_method(),
		"driver": RenderingServer.get_current_rendering_driver_name(),
		"gpu": RenderingServer.get_video_adapter_name(),
		"gpu_vendor": RenderingServer.get_video_adapter_vendor(),
		"graphics_api": RenderingServer.get_video_adapter_api_version(),
		"vsync": ["disabled", "enabled", "adaptive", "mailbox"][vsync] if vsync >= 0 and vsync < 4 else "n/a",
		"max_fps": Engine.max_fps,
		"screen": "n/a",
		"window": "n/a",
		"refresh_hz": "n/a",
		"render_resolution": "n/a",
	}
	if DisplayServer.get_name() != "headless":
		info.screen = _xy(DisplayServer.screen_get_size())
		info.window = _xy(DisplayServer.window_get_size())
		var hz := DisplayServer.screen_get_refresh_rate()
		info.refresh_hz = snappedf(hz, 0.1) if hz > 0.0 else "n/a"
	if viewport:
		var tex := viewport.get_texture()
		if tex and tex.get_size() != Vector2.ZERO:
			info.render_resolution = _xy(Vector2i(tex.get_size()))
		info.scaling_3d = viewport.scaling_3d_scale
	return info


static func _xy(v: Vector2i) -> String:
	return "%dx%d" % [v.x, v.y]


static func build(mode: String, timing: Dictionary, segments: Array, viewport: Viewport = null) -> Dictionary:
	return {
		"format": FORMAT,
		"app": "Lepus: Abyss Visual Benchmark",
		"created": Time.get_datetime_string_from_system(false, true),
		"mode": mode,
		"timing": timing,
		"system": system_info(viewport),
		"definitions": {
			"fps_avg": "frames / measured seconds",
			"fps_min": "1 / longest frame",
			"fps_1pct_low": "frames / time of the slowest 1% of frames",
			"frame_ms_p95_p99": "nearest-rank percentile of frame time",
			"triangles": "primitives rendered in the frame (RenderingServer)",
			"memory_static_mb_peak": "Godot static memory; only available in debug builds",
			"stop_switch_ms_max": "worst frame while the route jumps to the next stop; those 3 frames are excluded from the FPS / frame-time statistics",
			"load_ms": "instantiating the demo scene incl. procedural mesh generation (library caches cleared before each segment)",
		},
		"not_available": NOT_AVAILABLE,
		"segments": segments,
	}


static func _cell(v: Variant, w: int, whole := false) -> String:
	var s := "n/a"
	if v is float:
		s = str(int(round(v))) if whole else "%.1f" % v
	elif v != null:
		s = str(v)
	return s.lpad(w)


## JSON turns integers into floats; print whole numbers without ".0".
static func _n(v: Variant) -> String:
	return str(int(v)) if v is float and v == floorf(v) else str(v)


static func to_text(r: Dictionary) -> String:
	var s := PackedStringArray()
	s.append("LEPUS: ABYSS VISUAL BENCHMARK  (%s)" % r.get("format", ""))
	s.append("Created: %s   Mode: %s" % [r.get("created", ""), r.get("mode", "")])
	var t: Dictionary = r.get("timing", {})
	if not t.is_empty():
		s.append("Per segment: %.1f s warm-up + %.1f s measured" % [float(t.get("warmup_s", 0)), float(t.get("measure_s", 0))])
	var sy: Dictionary = r.get("system", {})
	s.append("")
	s.append("Device:   %s %s, %s, %s threads" % [sy.get("os", ""), sy.get("os_version", ""), sy.get("model", ""), _n(sy.get("cpu_threads", ""))])
	s.append("CPU:      %s" % sy.get("cpu", ""))
	s.append("GPU:      %s (%s), %s" % [sy.get("gpu", ""), sy.get("gpu_vendor", ""), sy.get("graphics_api", "")])
	s.append("Renderer: %s / %s   Godot %s%s" % [sy.get("renderer", ""), sy.get("driver", ""), sy.get("godot", ""), "  (debug build)" if sy.get("debug_build", false) else ""])
	s.append("Display:  screen %s, window %s, rendering %s, %s Hz, vsync %s, max_fps %s" % [sy.get("screen", ""), sy.get("window", ""), sy.get("render_resolution", ""), _n(sy.get("refresh_hz", "")), sy.get("vsync", ""), _n(sy.get("max_fps", ""))])
	s.append("")
	var head := "%-24s %-7s %7s %7s %7s %7s %8s %8s %8s %7s %9s %7s %8s %8s %7s" % ["Scene", "Preset", "FPS", "min", "1%low", "ms", "P95 ms", "P99 ms", "max ms", "draws", "tris", "objects", "mem MB", "load ms", "switch"]
	s.append(head)
	s.append("-".repeat(head.length()))
	for seg in r.get("segments", []):
		s.append("%-24s %-7s %s %s %s %s %s %s %s %s %s %s %s %s %s" % [
			str(seg.get("title", seg.get("scene", ""))).left(24), seg.get("preset", ""),
			_cell(seg.get("fps_avg"), 7), _cell(seg.get("fps_min"), 7), _cell(seg.get("fps_1pct_low"), 7), _cell(seg.get("frame_ms_avg"), 7),
			_cell(seg.get("frame_ms_p95"), 8), _cell(seg.get("frame_ms_p99"), 8), _cell(seg.get("frame_ms_max"), 8),
			_cell(seg.get("draw_calls_avg"), 7), _cell(seg.get("triangles_avg"), 9, true), _cell(seg.get("rendered_objects_avg"), 7),
			_cell(seg.get("memory_static_mb_peak"), 8), _cell(seg.get("load_ms"), 8), _cell(seg.get("stop_switch_ms_max"), 7)])
	s.append("")
	s.append("FPS = average, min = slowest frame, 1%low = average of the slowest 1% of frames, ms = average frame time.")
	s.append("switch = worst frame (ms) when the camera route jumps to another place; excluded from the other columns.")
	s.append("Not available through the engine API (not measured): %s." % ", ".join(PackedStringArray(r.get("not_available", []))))
	return "\n".join(s) + "\n"


static func file_stem(r: Dictionary) -> String:
	return "benchmark_%s_%s" % [str(r.get("mode", "run")), str(r.get("created", "")).replace(":", "-").replace(" ", "_")]


## Saves <stem>.json and <stem>.txt into `dir` (created if needed). Returns the two paths or {}.
static func save(r: Dictionary, dir := DIR) -> Dictionary:
	if DirAccess.make_dir_recursive_absolute(dir) != OK and not DirAccess.dir_exists_absolute(dir):
		return {}
	var stem := dir.path_join(file_stem(r))
	var out := {}
	for ext in ["json", "txt"]:
		var f := FileAccess.open("%s.%s" % [stem, ext], FileAccess.WRITE)
		if f == null:
			return {}
		f.store_string(JSON.stringify(r, "  ") if ext == "json" else to_text(r))
		f.close()
		out[ext] = ProjectSettings.globalize_path("%s.%s" % [stem, ext])
	return out


## Copies a report to a folder the user can reach outside the app (Documents/LepusAbyssBenchmark).
## Returns the saved paths, or {} when the platform does not allow it.
static func export_shared(r: Dictionary) -> Dictionary:
	var docs := OS.get_system_dir(OS.SYSTEM_DIR_DOCUMENTS)
	if docs.is_empty():
		return {}
	return save(r, docs.path_join("LepusAbyssBenchmark"))


static func list_saved(dir := DIR) -> PackedStringArray:
	var files := PackedStringArray()
	for f in DirAccess.get_files_at(dir):
		if f.ends_with(".json"):
			files.append(dir.path_join(f))
	files.sort()
	return files


static func load_json(path: String) -> Dictionary:
	var txt := FileAccess.get_file_as_string(path)
	var d: Variant = JSON.parse_string(txt)
	return d if d is Dictionary else {}
