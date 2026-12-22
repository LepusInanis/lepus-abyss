class_name VDSessionLog
extends Node
## Session log that survives a crash (TASK-ART-010: the owner's phone closed the app at night).
##
## Every EVERY seconds a sample (FPS, frame time, look, preset, lights, memory, object counts) is
## added to a ring and the whole log is written to user://diagnostics/session_current.json
## (temp file + rename, so a crash mid-write keeps the previous copy). Risky changes are written
## as events at once, before they take effect. The log ends with state "exited" on a normal quit
## and "paused" when Android sends the app to the background. On the next start a log still in
## state "running" is moved to session_previous.json and reported as an abnormal end, with the
## last samples and the last event: the state the app was in when it died.
## Values are only what the engine reports; no temperature, battery or GPU load.

const DIR := "user://diagnostics"
const CURRENT := "user://diagnostics/session_current.json"
const PREVIOUS := "user://diagnostics/session_previous.json"
## The last run that ended abnormally; kept until the next abnormal end, so a normal start in
## between does not lose it before the owner exports it.
const CRASH := "user://diagnostics/session_crash.json"
const EVERY := 2.0
const STALL_MS := 700.0   ## a single frame longer than this is logged as an event
const KEEP := 90      ## samples (3 minutes)
const EVENTS := 60

var diag: VDDiagnostics
var probe: Callable          ## () -> Dictionary: app state merged into each sample
var previous := {}           ## the last run's log; "abnormal" true when it did not end cleanly
var enabled := true

var _samples: Array = []
var _events: Array = []
var _t := 0.0
var _uptime := 0.0
var _state := "running"
var _started := ""
var _dir_ok := false
var _tick := 0
var _last_change := ""   ## last non-stall event: what the stall followed
var stalls := 0


func _ready() -> void:
	DirAccess.make_dir_recursive_absolute(DIR)
	previous = read_previous()
	_started = Time.get_datetime_string_from_system()
	event("start", {"version": ProjectSettings.get_setting("application/config/version", "dev")})


## Moves an unfinished log of the last run to PREVIOUS and returns it (abnormal / background flags).
static func read_previous() -> Dictionary:
	if FileAccess.file_exists(CURRENT):
		var d: Variant = JSON.parse_string(FileAccess.get_file_as_string(CURRENT))
		if d is Dictionary:
			var prev: Dictionary = d
			prev.abnormal = prev.get("state", "") == "running"
			prev.background = prev.get("state", "") == "paused"
			_write(PREVIOUS, JSON.stringify(prev))
			if prev.abnormal:
				_write(CRASH, JSON.stringify(prev))
			DirAccess.remove_absolute(ProjectSettings.globalize_path(CURRENT))
			return prev
	if FileAccess.file_exists(PREVIOUS):
		var d2: Variant = JSON.parse_string(FileAccess.get_file_as_string(PREVIOUS))
		if d2 is Dictionary:
			var old: Dictionary = d2
			old.old = true
			return old
	return {}


## The last abnormal session on disk (any earlier start), or {}.
static func last_crash() -> Dictionary:
	if not FileAccess.file_exists(CRASH):
		return {}
	var d: Variant = JSON.parse_string(FileAccess.get_file_as_string(CRASH))
	return d if d is Dictionary else {}


func _process(delta: float) -> void:
	_uptime += delta
	var now := Time.get_ticks_usec()
	var ms := (now - _tick) / 1000.0 if _tick > 0 else 0.0
	_tick = now
	if ms > STALL_MS and _state == "running":
		stalls += 1
		event("stall", {"ms": int(ms), "after": _last_change})
	_t -= delta
	if _t <= 0.0:
		_t = EVERY
		sample()


func sample() -> void:
	var s := {"t": snappedf(_uptime, 0.1), "fps": Engine.get_frames_per_second()}
	if diag:
		var st := diag.stats()
		if st.get("frames", 0) > 0:
			s.fps_avg = snappedf(st.fps_avg, 0.1)
			s.ms_p95 = snappedf(st.frame_ms_p95, 0.1)
	s.static_mb = snappedf(OS.get_static_memory_usage() / 1048576.0, 0.1)
	s.video_mb = snappedf(Performance.get_monitor(Performance.RENDER_VIDEO_MEM_USED) / 1048576.0, 0.1)
	s.buffer_mb = snappedf(Performance.get_monitor(Performance.RENDER_BUFFER_MEM_USED) / 1048576.0, 0.1)
	s.texture_mb = snappedf(Performance.get_monitor(Performance.RENDER_TEXTURE_MEM_USED) / 1048576.0, 0.1)
	s.draw = int(Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME))
	s.prims = int(Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME))
	s.nodes = int(Performance.get_monitor(Performance.OBJECT_NODE_COUNT))
	s.orphans = int(Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT))
	s.objects = int(Performance.get_monitor(Performance.OBJECT_COUNT))
	s.resources = int(Performance.get_monitor(Performance.OBJECT_RESOURCE_COUNT))
	if probe.is_valid():
		s.merge(probe.call(), true)
	_samples.append(s)
	if _samples.size() > KEEP:
		_samples.pop_front()
	flush()


## Written at once: if the change crashes the app, the next start still sees it.
func event(kind: String, info: Dictionary = {}) -> void:
	if kind != "stall":
		_last_change = kind + (" " + String(info.get("why", "")) if info.has("why") else "")
	_events.append({"t": snappedf(_uptime, 0.1), "kind": kind, "info": info.duplicate(true),
		"ticks_ms": Time.get_ticks_msec(), "frame": Engine.get_frames_drawn(),
		"clock": Time.get_time_string_from_system()})
	if _events.size() > EVENTS:
		_events.pop_front()
	flush()


func log_data() -> Dictionary:
	return {"app": "Lepus: Abyss - Visual Preview", "started": _started,
		"version": ProjectSettings.get_setting("application/config/version", "dev"),
		"state": _state, "uptime_s": snappedf(_uptime, 0.1), "model": OS.get_model_name(),
		"gpu": RenderingServer.get_video_adapter_name(), "api": RenderingServer.get_video_adapter_api_version(),
		"driver": RenderingServer.get_current_rendering_driver_name(), "os_version": OS.get_version(),
		"renderer": RenderingServer.get_current_rendering_method(),
		"software_renderer": VDDiagnostics.is_software(), "samples": _samples, "events": _events}


func flush() -> void:
	if not enabled:
		return
	if not _dir_ok:
		_dir_ok = DirAccess.make_dir_recursive_absolute(DIR) == OK or DirAccess.dir_exists_absolute(DIR)
	var tmp := CURRENT + ".tmp"
	if _write(tmp, JSON.stringify(log_data())):
		DirAccess.rename_absolute(ProjectSettings.globalize_path(tmp), ProjectSettings.globalize_path(CURRENT))


func close() -> void:
	if _state == "exited":
		return
	_state = "exited"
	event("exit")


func _notification(what: int) -> void:
	match what:
		NOTIFICATION_APPLICATION_PAUSED:
			_state = "paused"
			event("paused")
		NOTIFICATION_APPLICATION_RESUMED:
			_state = "running"
			_tick = 0
			event("resumed")
		NOTIFICATION_WM_CLOSE_REQUEST:
			close()


func _exit_tree() -> void:
	close()


## Russian summary of an abnormal previous run for the app (empty when it ended normally).
static func summary(prev: Dictionary) -> String:
	if prev.is_empty() or not prev.get("abnormal", false):
		return ""
	var lines := PackedStringArray()
	lines.append("Прошлый запуск (%s) прервался через %d с." % [prev.get("started", "?"), int(prev.get("uptime_s", 0))])
	var samples: Array = prev.get("samples", [])
	if not samples.is_empty():
		var last: Dictionary = samples[-1]
		lines.append("Последний замер: %s, %s, %s, FPS %s, видео %s МБ, огни %s." % [last.get("time", "?"),
			last.get("style", "?"), last.get("preset", "?"), last.get("fps_avg", last.get("fps", "?")),
			last.get("video_mb", "?"), int(last.get("lights", 0))])
		var first: Dictionary = samples[0]
		if last.has("video_mb") and first.has("video_mb"):
			lines.append("Видеопамять за последние %d с: %s → %s МБ." % [int(float(last.t) - float(first.t)), first.video_mb, last.video_mb])
	var events: Array = prev.get("events", [])
	if not events.is_empty():
		var e: Dictionary = events[-1]
		lines.append("Последнее событие: %s %s" % [e.get("kind", "?"), JSON.stringify(e.get("info", {}))])
	return "\n".join(lines)


static func _write(path: String, s: String) -> bool:
	var f := FileAccess.open(path, FileAccess.WRITE)
	if f == null:
		return false
	f.store_string(s)
	f.close()
	return true
