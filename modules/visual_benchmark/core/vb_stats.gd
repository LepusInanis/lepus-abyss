class_name VBStats
extends RefCounted
## Frame-time statistics of one measured interval. Pure maths, no engine state: feed it the
## measured time between frames (microseconds) plus the renderer counters of that frame.
##
## Definitions (also written into every report):
##   avg FPS        frames / measured seconds
##   min FPS        1 / longest frame
##   1% low FPS     frames / time of the slowest 1 % of frames (at least one frame)
##   P95 / P99      nearest-rank percentile of the frame time (ms): 95 % / 99 % of frames were faster or equal

var frame_us := PackedInt64Array()
var draw_calls := PackedInt32Array()
var primitives := PackedInt32Array()
var objects := PackedInt32Array()
var peak_static_mem := 0
var peak_video_mem := 0
var peak_nodes := 0


func clear() -> void:
	frame_us.clear()
	draw_calls.clear()
	primitives.clear()
	objects.clear()
	peak_static_mem = 0
	peak_video_mem = 0
	peak_nodes = 0


func add_frame(us: int, draws := 0, prims := 0, objs := 0) -> void:
	frame_us.append(maxi(us, 1))
	draw_calls.append(draws)
	primitives.append(prims)
	objects.append(objs)


func add_memory(static_bytes: int, video_bytes: int, nodes: int) -> void:
	peak_static_mem = maxi(peak_static_mem, static_bytes)
	peak_video_mem = maxi(peak_video_mem, video_bytes)
	peak_nodes = maxi(peak_nodes, nodes)


func count() -> int:
	return frame_us.size()


func total_seconds() -> float:
	var t := 0
	for v in frame_us:
		t += v
	return t / 1e6


func avg_fps() -> float:
	var s := total_seconds()
	return count() / s if s > 0.0 else 0.0


func min_fps() -> float:
	var mx := max_ms()
	return 1000.0 / mx if mx > 0.0 else 0.0


func max_ms() -> float:
	var m := 0
	for v in frame_us:
		m = maxi(m, v)
	return m / 1000.0


func avg_ms() -> float:
	return total_seconds() * 1000.0 / count() if count() > 0 else 0.0


## Nearest-rank percentile of the frame time in ms (p in 0..100).
func percentile_ms(p: float) -> float:
	if count() == 0:
		return 0.0
	var s := frame_us.duplicate()
	s.sort()
	var rank := clampi(int(ceil(p / 100.0 * s.size())), 1, s.size())
	return s[rank - 1] / 1000.0


## Average FPS over the slowest `fraction` of frames (0.01 = "1% low").
func low_fps(fraction := 0.01) -> float:
	if count() == 0:
		return 0.0
	var s := frame_us.duplicate()
	s.sort()
	var n := maxi(1, int(floor(s.size() * fraction)))
	var t := 0
	for i in range(s.size() - n, s.size()):
		t += s[i]
	return n / (t / 1e6)


static func _avg(a: PackedInt32Array) -> float:
	if a.is_empty():
		return 0.0
	var t := 0
	for v in a:
		t += v
	return float(t) / a.size()


static func _max(a: PackedInt32Array) -> int:
	var m := 0
	for v in a:
		m = maxi(m, v)
	return m


func summary() -> Dictionary:
	return {
		"frames": count(),
		"seconds": snappedf(total_seconds(), 0.001),
		"fps_avg": snappedf(avg_fps(), 0.01),
		"fps_min": snappedf(min_fps(), 0.01),
		"fps_1pct_low": snappedf(low_fps(0.01), 0.01),
		"frame_ms_avg": snappedf(avg_ms(), 0.001),
		"frame_ms_p50": snappedf(percentile_ms(50.0), 0.001),
		"frame_ms_p95": snappedf(percentile_ms(95.0), 0.001),
		"frame_ms_p99": snappedf(percentile_ms(99.0), 0.001),
		"frame_ms_max": snappedf(max_ms(), 0.001),
		"draw_calls_avg": snappedf(_avg(draw_calls), 0.1),
		"draw_calls_max": _max(draw_calls),
		"triangles_avg": int(_avg(primitives)),
		"triangles_max": _max(primitives),
		"rendered_objects_avg": snappedf(_avg(objects), 0.1),
		"nodes_peak": peak_nodes,
		"memory_static_mb_peak": snappedf(peak_static_mem / 1048576.0, 0.1) if peak_static_mem > 0 else null,
		"video_memory_mb_peak": snappedf(peak_video_mem / 1048576.0, 0.1) if peak_video_mem > 0 else null,
	}
