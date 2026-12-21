class_name VBRunner
extends Node
## Automatic benchmark: loads every (scene, preset) segment in turn, warms up, then measures
## while the camera follows the scene's route. Results come out as a report Dictionary.
##
##   var r := VBRunner.new(); add_child(r)
##   r.finished.connect(func(report): VBReport.save(report))
##   r.start(VBRunner.plan(VBScenes.ids(), [0, 1, 2, 3]), "quick")
##
## The stage (where demos are added) defaults to the runner's parent.

signal segment_started(index: int, total: int, scene: StringName, preset: int)
signal segment_finished(index: int, result: Dictionary)
signal finished(report: Dictionary)

## Seconds per segment. 4 scenes x 4 presets = 16 segments:
## quick 16 x 7.5 s = 2 min, extended 16 x 37.5 s = 10 min (scene loading comes on top).
const MODES := {
	"quick": {"warmup_s": 1.0, "measure_s": 6.5, "quick_route": true},
	"extended": {"warmup_s": 3.0, "measure_s": 34.5, "quick_route": false},
}

var stage: Node
var time_scale := 1.0              ## < 1 shortens every phase (automated tests)
var demo: Node
var running := false
var mode := ""
var stats := VBStats.new()
var results: Array = []

var _plan: Array = []
var _index := -1
var _phase := ""                   ## "load", "warmup", "measure"
var _t := 0.0
var _last_us := 0
var _stops: Array = []
var _stop := -1
var _load_ms := 0.0
var _settle := 0
var _skip := 0
var _switch_max_us := 0
var _switches := 0

## Frames right after the route jumps to another stop (zone change, depth-map bake, dive toggle)
## are not part of the frame statistics; their worst time is reported as stop_switch_ms_max.
const SWITCH_SKIP_FRAMES := 3
## Clear the libraries' mesh caches between segments, so every segment loads cold and its
## memory peak belongs to that scene only.
var clear_caches := true


static func plan(scenes: Array, presets: Array) -> Array:
	var p := []
	for s in scenes:
		for q in presets:
			p.append({"scene": StringName(s), "preset": int(q)})
	return p


static func expected_seconds(m: String, segments: int) -> float:
	var d: Dictionary = MODES[m]
	return segments * (float(d.warmup_s) + float(d.measure_s))


func start(segments: Array, m := "quick") -> void:
	assert(MODES.has(m))
	mode = m
	_plan = segments
	results.clear()
	_index = -1
	running = true
	_next()


func abort() -> void:
	running = false
	_free_demo()
	_phase = ""


func progress() -> float:
	if _plan.is_empty():
		return 0.0
	var d: Dictionary = MODES[mode]
	var seg := float(d.warmup_s) + float(d.measure_s)
	var inside := 0.0
	if _phase == "warmup":
		inside = _t
	elif _phase == "measure":
		inside = float(d.warmup_s) + _t
	return clampf((maxi(_index, 0) * seg + inside / time_scale) / (_plan.size() * seg), 0.0, 1.0)


func current() -> Dictionary:
	return _plan[_index] if _index >= 0 and _index < _plan.size() else {}


func stop_label() -> String:
	return str(_stops[_stop].get("label", "")) if _stop >= 0 and _stop < _stops.size() else ""


func _free_demo() -> void:
	if is_instance_valid(demo):
		demo.queue_free()
	demo = null


static func clear_library_caches() -> void:
	VisualLibrary.clear_cache()
	CharacterLibrary.clear_cache()
	UndergroundLibrary.clear_cache()
	OceanLibrary.clear_cache()


func _next() -> void:
	_free_demo()
	_index += 1
	if _index >= _plan.size():
		running = false
		_phase = ""
		var d: Dictionary = MODES[mode]
		finished.emit(VBReport.build(mode, {"warmup_s": d.warmup_s * time_scale, "measure_s": d.measure_s * time_scale}, results, get_viewport()))
		return
	_phase = "load"
	_settle = 2       # let the previous demo leave the tree first
	var seg: Dictionary = _plan[_index]
	segment_started.emit(_index, _plan.size(), seg.scene, seg.preset)


func _load_demo() -> void:
	var seg: Dictionary = _plan[_index]
	if clear_caches:
		clear_library_caches()
	var t0 := Time.get_ticks_usec()
	demo = VBScenes.instantiate(seg.scene, seg.preset)
	if demo == null:
		results.append({"scene": String(seg.scene), "preset": VBPresets.name_of(seg.preset), "error": "scene missing"})
		_next()
		return
	(stage if stage else get_parent()).add_child(demo)
	VBScenes.after_ready(demo, seg.preset)
	VBScenes.set_demo_ui_visible(demo, false)
	_load_ms = (Time.get_ticks_usec() - t0) / 1000.0
	_stops = VBScenes.stops(seg.scene, bool(MODES[mode].quick_route))
	_stop = 0
	VBScenes.enter_stop(demo, _stops[0])
	_phase = "warmup"
	_t = 0.0
	_skip = 0
	_switch_max_us = 0
	_switches = 0
	stats.clear()


func _process(delta: float) -> void:
	if not running:
		return
	var now := Time.get_ticks_usec()
	var frame_us := now - _last_us
	_last_us = now
	match _phase:
		"load":
			_settle -= 1
			if _settle <= 0:
				_load_demo()
		"warmup":
			_t += delta
			if _t >= float(MODES[mode].warmup_s) * time_scale:
				_phase = "measure"
				_t = 0.0
				stats.clear()
		"measure":
			if _skip > 0:
				_skip -= 1
				_switch_max_us = maxi(_switch_max_us, frame_us)
			else:
				stats.add_frame(frame_us,
					RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME),
					RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME),
					RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_OBJECTS_IN_FRAME))
			stats.add_memory(int(Performance.get_monitor(Performance.MEMORY_STATIC)),
				int(Performance.get_monitor(Performance.RENDER_VIDEO_MEM_USED)),
				int(Performance.get_monitor(Performance.OBJECT_NODE_COUNT)))
			_t += delta
			var dur := float(MODES[mode].measure_s) * time_scale
			var f := clampf(_t / dur, 0.0, 0.9999) * _stops.size()
			var s := int(f)
			if s != _stop:
				_stop = s
				VBScenes.enter_stop(demo, _stops[s])
				_skip = SWITCH_SKIP_FRAMES
				_switches += 1
			VBScenes.drive(demo, _stops[s], f - s)
			if _t >= dur:
				_finish_segment()


func _finish_segment() -> void:
	var seg: Dictionary = _plan[_index]
	var r := stats.summary()
	r.scene = String(seg.scene)
	r.title = VBScenes.get_scene(seg.scene).title
	r.preset = VBPresets.name_of(seg.preset)
	r.load_ms = snappedf(_load_ms, 0.1)
	r.stop_switches = _switches
	r.stop_switch_ms_max = snappedf(_switch_max_us / 1000.0, 0.1)
	r.route = _stops.map(func(s): return s.label)
	results.append(r)
	segment_finished.emit(_index, r)
	_next()
