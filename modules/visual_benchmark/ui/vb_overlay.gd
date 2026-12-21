class_name VBOverlay
extends CanvasLayer
## Live diagnostics panel. Measures every frame itself; the text refreshes 4 times a second.
## "avg / min / 1% low" are since the last reset() (scene or preset change); "now" is the last
## 0.25 s; P95 / P99 use the last WINDOW frames. Tap the panel to switch compact / full.

const WINDOW := 600
const REFRESH := 0.25

var compact := false
var preset_name := ""
var scene_name := ""
var extra := ""
var panel: PanelContainer
var label: Label
var since_reset := VBStats.new()
var _recent := PackedInt64Array()
var _last_us := 0
var _acc := 0.0
var _acc_frames := 0
var _acc_us := 0
var _now_fps := 0.0


func _ready() -> void:
	layer = 50
	panel = PanelContainer.new()
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.03, 0.02, 0.06, 0.72)
	sb.border_color = Color(0.55, 0.36, 0.95, 0.9)
	sb.set_border_width_all(2)
	sb.set_corner_radius_all(10)
	sb.set_content_margin_all(10)
	panel.add_theme_stylebox_override("panel", sb)
	panel.position = Vector2(8, 8)
	panel.mouse_filter = Control.MOUSE_FILTER_STOP
	panel.gui_input.connect(_on_input)
	add_child(panel)
	label = Label.new()
	label.add_theme_font_size_override("font_size", 17)
	label.add_theme_color_override("font_color", Color(0.95, 0.94, 1.0))
	panel.add_child(label)
	reset()


func _on_input(e: InputEvent) -> void:
	if (e is InputEventMouseButton or e is InputEventScreenTouch) and e.pressed:
		compact = not compact
		panel.size = Vector2.ZERO
		_refresh()


func reset() -> void:
	since_reset.clear()
	_recent.clear()
	_last_us = 0


func _process(delta: float) -> void:
	var now := Time.get_ticks_usec()
	if _last_us > 0:
		var us := now - _last_us
		since_reset.add_frame(us)
		_recent.append(us)
		if _recent.size() > WINDOW:
			_recent = _recent.slice(_recent.size() - WINDOW)
		_acc_frames += 1
		_acc_us += us
	_last_us = now
	_acc += delta
	if _acc >= REFRESH:
		_now_fps = _acc_frames / (_acc_us / 1e6) if _acc_us > 0 else 0.0
		_acc = 0.0
		_acc_frames = 0
		_acc_us = 0
		_refresh()


func _refresh() -> void:
	if not is_instance_valid(label):
		return
	var w := VBStats.new()
	w.frame_us = _recent
	var draws := RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME)
	var tris := RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME)
	var objs := RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_OBJECTS_IN_FRAME)
	var head := "%s  %s" % [scene_name, preset_name]
	if compact:
		label.text = "%s\n%.0f FPS  %.1f ms  %d draws" % [head, _now_fps, w.avg_ms(), draws]
		return
	var mem := Performance.get_monitor(Performance.MEMORY_STATIC)
	var vid := Performance.get_monitor(Performance.RENDER_VIDEO_MEM_USED)
	var vp := get_viewport()
	var res := "%dx%d" % [vp.get_texture().get_size().x, vp.get_texture().get_size().y] if vp and vp.get_texture() else "n/a"
	var t := PackedStringArray()
	t.append(head)
	t.append("FPS now %.1f   avg %.1f   min %.1f   1%% low %.1f" % [_now_fps, since_reset.avg_fps(), since_reset.min_fps(), since_reset.low_fps(0.01)])
	t.append("Frame %.2f ms   P95 %.2f   P99 %.2f   max %.2f" % [w.avg_ms(), w.percentile_ms(95.0), w.percentile_ms(99.0), w.max_ms()])
	t.append("Draw calls %d   Triangles %s   Objects drawn %d" % [draws, _k(tris), objs])
	t.append("Nodes %d   Objects %d" % [Performance.get_monitor(Performance.OBJECT_NODE_COUNT), Performance.get_monitor(Performance.OBJECT_COUNT)])
	t.append("Memory %s   Video %s" % ["%.1f MB" % (mem / 1048576.0) if mem > 0 else "n/a (release build)", "%.1f MB" % (vid / 1048576.0)])
	t.append("%s / %s   %s" % [RenderingServer.get_current_rendering_method(), RenderingServer.get_current_rendering_driver_name(), RenderingServer.get_video_adapter_name()])
	t.append("Render %s   Window %s" % [res, "%dx%d" % [DisplayServer.window_get_size().x, DisplayServer.window_get_size().y] if DisplayServer.get_name() != "headless" else "n/a"])
	if extra != "":
		t.append(extra)
	label.text = "\n".join(t)


static func _k(n: int) -> String:
	return "%.1fk" % (n / 1000.0) if n >= 10000 else str(n)
