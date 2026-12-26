class_name VDBar
extends Control
## Slim vital bar (health, stamina) with a short damage trail and segment ticks every 25.

@export var color := VDUI.HEALTH
@export var max_value := 100.0
var value := 100.0
var _trail := 100.0


func _init(p_color := VDUI.HEALTH, p_width := 180.0, p_height := 9.0) -> void:
	color = p_color
	custom_minimum_size = Vector2(p_width, p_height)
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func set_value(v: float) -> void:
	value = clampf(v, 0.0, max_value)
	if value > _trail:
		_trail = value
	queue_redraw()


func _process(delta: float) -> void:
	if _trail > value:
		_trail = maxf(value, _trail - max_value * delta * 0.6)
		queue_redraw()


func _draw() -> void:
	var r := Rect2(Vector2.ZERO, size)
	draw_style_box(VDUI.box(Color(0, 0, 0, 0.55), int(size.y * 0.5), Color(1, 1, 1, 0.12)), r)
	var inner := r.grow(-2)
	var k := value / max_value
	var t := _trail / max_value
	if t > k:
		draw_rect(Rect2(inner.position, Vector2(inner.size.x * t, inner.size.y)), Color(1, 1, 1, 0.45))
	if k > 0.0:
		var sb := VDUI.box(color, int(inner.size.y * 0.5), Color(0, 0, 0, 0), 0)
		draw_style_box(sb, Rect2(inner.position, Vector2(maxf(inner.size.x * k, inner.size.y), inner.size.y)))
		draw_rect(Rect2(inner.position + Vector2(2, 1), Vector2(maxf(inner.size.x * k - 4, 0), 1.5)), Color(1, 1, 1, 0.25))
	for i in range(1, 4):
		var x := inner.position.x + inner.size.x * i / 4.0
		draw_line(Vector2(x, inner.position.y), Vector2(x, inner.end.y), Color(0, 0, 0, 0.35), 1.0)
