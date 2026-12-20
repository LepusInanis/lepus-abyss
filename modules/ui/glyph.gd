extends Control

var kind: String
var ink := Color("fff1cd")
var offset := Vector2.ZERO

func _init(shape: String) -> void:
	kind = shape
	mouse_filter = MOUSE_FILTER_IGNORE

func _draw() -> void:
	var o := size / 2
	var dark := Color("102c39")
	var gold := Color("ffce7b")
	match kind:
		"stick":
			draw_circle(o, 82, Color(0.04, 0.14, 0.18, 0.44), true, -1, true)
			draw_arc(o, 76, 0, TAU, 64, Color(1, 1, 0.92, 0.54), 2, true)
			for n in 4:
				draw_circle(o + Vector2.RIGHT.rotated(n * PI / 2) * 62, 3, ink)
			draw_circle(o + offset * 54, 31, Color("ffefcddd"), true, -1, true)
			draw_circle(o + offset * 54, 25, Color("396067"), true, -1, true)
		"pause":
			for x: int in [-8, 4]:
				draw_rect(Rect2(o + Vector2(x, -10), Vector2(5, 21)), ink)
		"bag":
			draw_arc(o + Vector2.UP * 6, 6, PI, TAU, 18, gold, 3, true)
			draw_rect(Rect2(o - Vector2(11, 6), Vector2(22, 17)), gold)
			draw_line(o + Vector2(-10, 0), o + Vector2(10, 0), dark, 2)
			draw_rect(Rect2(o - Vector2(2, 2), Vector2(4, 5)), dark)
		"camp":
			draw_colored_polygon(PackedVector2Array([o + Vector2(-18, 11), o + Vector2(0,-14), o + Vector2(18,11)]), gold)
			draw_colored_polygon(PackedVector2Array([o + Vector2(-7, 11), o + Vector2(0,-2), o + Vector2(7,11)]), dark)
			for side: int in [-1, 1]:
				draw_line(o, o + Vector2(8 * side, -18), gold, 3, true)
		"collect":
			draw_line(o + Vector2(-12, 15), o + Vector2(10, -16), dark, 5, true)
			draw_colored_polygon(PackedVector2Array([o + Vector2(0,-10), o + Vector2(12,-14), o + Vector2(21,-5), o + Vector2(12,6)]), dark)
		"sun":
			draw_circle(o, 7, gold, true, -1, true)
			for i in 8:
				var v := Vector2.RIGHT.rotated(TAU * i / 8)
				draw_line(o + v * 10, o + v * 14, gold, 2.5, true)
		"moon":
			draw_circle(o, 11, ink, true, -1, true)
			draw_circle(o + Vector2(5, -4), 9, dark, true, -1, true)
		"veil":
			var left := Color("081d29ff")
			var right := Color("081d2900")
			draw_polygon(PackedVector2Array([Vector2.ZERO, Vector2(size.x * 0.68, 0), Vector2(size.x * 0.68, size.y), Vector2(0,size.y)]), PackedColorArray([left,right,right,left]))
