extends Control

var kind: String
var ink := Color("f8f4ff")
var offset := Vector2.ZERO

func _init(shape: String) -> void:
	kind = shape
	mouse_filter = MOUSE_FILTER_IGNORE

func _draw() -> void:
	var o := size / 2
	var dark := Color("17151e")
	var gold := Color("cbafff")
	match kind:
		"strike":
			for sign_x in [-1,1]:
				var d := Vector2(sign_x,-1)
				draw_line(o-d*14,o+d*14,ink,4,true)
				draw_line(o-d*7+Vector2(sign_x,1)*5,o-d*7-Vector2(sign_x,1)*5,ink,3,true)
		"block":
			var rim := PackedVector2Array()
			for p in [Vector2(0,-16),Vector2(14,-11),Vector2(12,6),Vector2(0,17),Vector2(-12,6),Vector2(-14,-11),Vector2(0,-16)]:
				rim.append(o+p)
			draw_polyline(rim,ink,3,true)
			draw_line(o+Vector2.UP*11,o+Vector2.DOWN*9,gold,3,true)
		"evade":
			for i in [-7,6]:
				var at := o+Vector2(i,0)
				draw_polyline(PackedVector2Array([at+Vector2(-5,-12),at+Vector2(6,0),at+Vector2(-5,12)]),ink,4,true)
		"orders":
			draw_rect(Rect2(o-Vector2(14,11),Vector2(28,22)),ink,false,2.5,true)
			draw_polyline(PackedVector2Array([o+Vector2(-14,-10),o+Vector2(0,2),o+Vector2(14,-10)]),gold,2.5,true)
			draw_circle(o+Vector2(0,3),4.5,ink)
		"journal":
			for i in [-1,1]:
				draw_rect(Rect2(o+Vector2(mini(i*16,0),-12),Vector2(16,25)),ink,false,2.5,true)
				for j in 3:
					draw_line(o+Vector2(i*4,j*5-6),o+Vector2(i*12,j*5-6),gold,1.6,true)
		"stick":
			draw_circle(o, 82, Color(0.08, 0.07, 0.11, 0.44), true, -1, true)
			draw_arc(o, 76, 0, TAU, 64, Color(1, 1, 0.92, 0.54), 2, true)
			for n in 4:
				draw_circle(o + Vector2.RIGHT.rotated(n * PI / 2) * 62, 3, ink)
			draw_circle(o + offset * 54, 31, Color("f5f2ffdd"), true, -1, true)
			draw_circle(o + offset * 54, 25, Color("54416c"), true, -1, true)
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
			var left := Color("110f18ff")
			var right := Color("110f1800")
			draw_polygon(PackedVector2Array([Vector2.ZERO, Vector2(size.x * 0.68, 0), Vector2(size.x * 0.68, size.y), Vector2(0,size.y)]), PackedColorArray([left,right,right,left]))
