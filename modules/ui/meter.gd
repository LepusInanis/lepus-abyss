extends Label

var last := 0
var samples: Array[float] = []
var active := 0
var chunks := 0

func _ready() -> void:
	mouse_filter = MOUSE_FILTER_IGNORE
	add_theme_font_size_override("font_size", 16)
	add_theme_color_override("font_color", Color("ffedbe"))
	var panel := StyleBoxFlat.new()
	panel.bg_color = Color("0d2839ec")
	panel.set_corner_radius_all(10)
	panel.set_content_margin_all(9)
	add_theme_stylebox_override("normal", panel)
	text = "Замер…"

func _process(_delta: float) -> void:
	var now := Time.get_ticks_usec()
	if last > 0:
		samples.append(float(now - last) / 1000)
	last = now
	if samples.size() < 30:
		return
	samples.sort()
	var average := 0.0
	for ms in samples:
		average += ms / samples.size()
	var ram := OS.get_static_memory_usage()
	var memory := "%.1f МиБ" % (ram / 1048576.0) if ram > 0 else "н/д"
	text = "%d FPS   ·   %.1f мс   ·   p95 %.1f мс\nRAM Godot %s   ·   Объекты %d\nЧанки %d   ·   Draw calls %d" % [
		Engine.get_frames_per_second(), average, samples[28], memory, active, chunks, Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME)]
	samples.clear()
