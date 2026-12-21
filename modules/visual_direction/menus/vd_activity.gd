class_name VDActivity
extends Control
## Visual side of the hands-on professions (TASK-ART-011): forging, smelting, cooking, fishing, and
## a plain work ring for the rest. It draws the state it is given and reports the player's touches;
## timing, heat, quality and results belong to the game (or to VDActivityDemo in the preview).
##
##   var a := VDActivity.create(&"forge")
##   a.set_view({...})        every frame or when something changed
##   a.acted.connect(func(type, data): ...)
##       &"hit" {}   &"bellows" {on}   &"heat" {value 0..1}   &"stir" {}   &"take" {}   &"reel" {on}
##
## View keys, all optional (0..1 unless noted): progress, marker, zone [from, to], best [from, to],
## heat, heat_zone [from, to], hits, hits_needed (int), feedback ("best" | "good" | "miss"),
## feedback_id (int, a new one shows the feedback again), icon (Texture2D or id), hint (text).
##
## A new profession: extend VDActivity, override _build() and _paint(), then
## VDActivity.register(&"glass", MyGlassActivity).

signal acted(type: StringName, data: Dictionary)

static var _kinds := {}

var view := {}
var _t := 0.0
var _flash := 0.0
var _flash_col := Color.WHITE
var _last_feedback := 0
var _buttons: HBoxContainer


static func register(kind: StringName, script: Script) -> void:
	_kinds[kind] = script


static func create(kind: StringName) -> VDActivity:
	if _kinds.has(kind):
		return _kinds[kind].new()
	match kind:
		&"forge":
			return Forge.new()
		&"smelt":
			return Smelt.new()
		&"cook":
			return Cook.new()
		&"fish":
			return Fish.new()
	return VDActivity.new()


func _init() -> void:
	custom_minimum_size = Vector2(300, 230)
	size_flags_vertical = Control.SIZE_EXPAND_FILL
	size_flags_horizontal = Control.SIZE_EXPAND_FILL
	mouse_filter = Control.MOUSE_FILTER_PASS


func _ready() -> void:
	_buttons = HBoxContainer.new()
	_buttons.alignment = BoxContainer.ALIGNMENT_CENTER
	_buttons.add_theme_constant_override(&"separation", 18)
	add_child(_buttons)
	_build()
	resized.connect(_place)
	_place.call_deferred()


func _place() -> void:
	_buttons.size = _buttons.get_combined_minimum_size()
	_buttons.position = Vector2((size.x - _buttons.size.x) * 0.5, size.y - _buttons.size.y - 4)


func set_view(v: Dictionary) -> void:
	view = v
	var id := int(v.get("feedback_id", 0))
	if id != _last_feedback:
		_last_feedback = id
		_flash = 1.0
		_flash_col = {"best": VDUI.GOLD, "good": VDUI.GOOD}.get(String(v.get("feedback", "")), VDUI.BAD)
		Input.vibrate_handheld(35 if v.get("feedback") == "best" else 15)
	queue_redraw()


func _process(delta: float) -> void:
	_t += delta
	_flash = maxf(0.0, _flash - delta * 2.6)
	queue_redraw()


## Large round button; `hold` reports {on: true / false} instead of single presses.
func _action(icon: StringName, type: StringName, hold := false) -> VDRoundButton:
	var b := VDRoundButton.new(VDUI.icon(icon), 82.0)
	b.pressed.connect(func() -> void: acted.emit(type, {"on": true} if hold else {}))
	if hold:
		b.released.connect(func() -> void: acted.emit(type, {"on": false}))
	_buttons.add_child(b)
	return b


func _build() -> void:
	pass


func _draw() -> void:
	_paint(Rect2(Vector2.ZERO, size - Vector2(0, _buttons.size.y + 14 if _buttons and _buttons.get_child_count() > 0 else 0)))
	if String(view.get("hint", "")) != "":
		draw_string(VDUI.font(), Vector2(0, 18), view.hint, HORIZONTAL_ALIGNMENT_CENTER, size.x, 16, VDUI.TEXT_DIM)


## Default: the result in a ring that fills up.
func _paint(r: Rect2) -> void:
	var c := r.get_center() + Vector2(0, 8)
	var rad := minf(r.size.x, r.size.y) * 0.34
	draw_arc(c, rad, 0, TAU, 64, Color(1, 1, 1, 0.1), 9, true)
	draw_arc(c, rad, -PI * 0.5, -PI * 0.5 + TAU * _v("progress"), 64, VDUI.ACCENT_HI, 9, true)
	_icon(c, rad * 1.15)


# ------------------------------------------------------------------ shared drawing

func _v(key: String, other := 0.0) -> float:
	return clampf(float(view.get(key, other)), 0.0, 1.0)


func _icon(c: Vector2, s: float, tint := Color.WHITE) -> void:
	var t: Variant = view.get("icon")
	var tex: Texture2D = t if t is Texture2D else (VDUI.icon(t) if t else null)
	if tex:
		draw_texture_rect(tex, Rect2(c - Vector2(s, s) * 0.5, Vector2(s, s)), false, tint)


static func heat_color(h: float) -> Color:
	var g := [Color("4a4550"), Color("7a2a20"), Color("c8441e"), Color("f08a24"), Color("ffd76a"), Color("fff6dc")]
	var k := clampf(h, 0.0, 1.0) * (g.size() - 1)
	return g[int(k)].lerp(g[mini(int(k) + 1, g.size() - 1)], k - int(k))


func _bar(r: Rect2, col: Color) -> void:
	draw_style_box(VDUI.box(col, int(minf(r.size.x, r.size.y) * 0.5), Color.TRANSPARENT, 0), r)


## Horizontal timing bar: the good zone, the best part of it and the running marker.
func _timing(r: Rect2) -> void:
	_bar(r, Color(1, 1, 1, 0.09))
	for e: Array in [["zone", Color(VDUI.GOOD, 0.45)], ["best", Color(VDUI.GOLD, 0.95)]]:
		var z: Array = view.get(e[0], [])
		if z.size() == 2:
			draw_rect(Rect2(r.position.x + r.size.x * float(z[0]), r.position.y, r.size.x * (float(z[1]) - float(z[0])), r.size.y), e[1])
	var x := r.position.x + r.size.x * _v("marker")
	draw_rect(Rect2(x - 3, r.position.y - 8, 6, r.size.y + 16), VDUI.TEXT)
	draw_rect(Rect2(x - 3, r.position.y - 8, 6, r.size.y + 16), Color(0, 0, 0, 0.5), false, 1.0)


## Vertical gauge with a wanted zone.
func _gauge(r: Rect2, value: float, zone: Array, col: Color) -> void:
	_bar(r, Color(1, 1, 1, 0.09))
	if zone.size() == 2:
		draw_rect(Rect2(r.position.x - 5, r.end.y - r.size.y * float(zone[1]), r.size.x + 10, r.size.y * (float(zone[1]) - float(zone[0]))), Color(VDUI.GOOD, 0.35))
	var h := r.size.y * clampf(value, 0.0, 1.0)
	_bar(Rect2(r.position.x, r.end.y - maxf(h, r.size.x), r.size.x, maxf(h, r.size.x)), col)
	draw_rect(Rect2(r.position.x - 9, r.end.y - h - 2, r.size.x + 18, 4), VDUI.TEXT)


func _flame(c: Vector2, s: float, power: float) -> void:
	for i in 3:
		var k := 1.0 - i * 0.28
		var pts := PackedVector2Array()
		for j in 13:
			var a := PI * j / 12.0
			var w := cos(a) * s * 0.42 * k
			var h := sin(a) * s * (0.35 + 0.85 * power) * k
			h *= 1.0 + 0.12 * sin(_t * 9.0 + j * 1.7 + i) if j > 2 and j < 10 else 1.0
			pts.append(c + Vector2(w * (1.0 - 0.55 * sin(a) * power), -h))
		draw_colored_polygon(pts, [Color("d8501e"), Color("f29a2c"), Color("ffe08a")][i])


# ------------------------------------------------------------------ professions

## Glowing blank on the anvil, a timing bar for the blows and a mark for each blow left.
class Forge extends VDActivity:
	func _build() -> void:
		_action(&"tool_hammer", &"hit")
		_action(&"piece_fire", &"bellows", true)

	func _paint(r: Rect2) -> void:
		var c := Vector2(r.get_center().x, r.position.y + r.size.y * 0.5)
		var u := minf(r.size.x / 340.0, r.size.y / 170.0)
		var hc := heat_color(_v("heat"))
		var steel := Color("3b3942")
		draw_colored_polygon(PackedVector2Array([c + Vector2(-92, 8) * u, c + Vector2(104, 8) * u, c + Vector2(66, 30) * u, c + Vector2(28, 34) * u,
			c + Vector2(24, 52) * u, c + Vector2(48, 66) * u, c + Vector2(-48, 66) * u, c + Vector2(-24, 52) * u, c + Vector2(-28, 34) * u, c + Vector2(-60, 26) * u]), steel)
		draw_line(c + Vector2(-92, 8) * u, c + Vector2(104, 8) * u, Color(1, 1, 1, 0.3), 2.0, true)
		# the blank gets longer and thinner with every blow
		var k := _v("progress")
		var bw := lerpf(56, 128, k) * u
		var bh := lerpf(24, 12, k) * u
		if _v("heat") > 0.25:
			for i in 3:
				draw_style_box(VDUI.box(Color(hc, 0.10), 12, Color.TRANSPARENT, 0), Rect2(c - Vector2(bw * 0.5, bh) - Vector2.ONE * (i + 1) * 6.0, Vector2(bw, bh) + Vector2.ONE * (i + 1) * 12.0))
		draw_style_box(VDUI.box(hc, 5, hc.lightened(0.25), 1), Rect2(c + Vector2(-bw * 0.5, 8 * u - bh), Vector2(bw, bh)))
		if _flash > 0.0:
			for i in 14:
				var a := PI * (1.08 + 0.84 * (i / 13.0))
				var d := (1.0 - _flash) * (46.0 + 22.0 * (i % 3)) * u
				draw_line(c + Vector2(cos(a), sin(a)) * d, c + Vector2(cos(a), sin(a)) * (d + 9.0 * _flash), Color(_flash_col, _flash), 2.5, true)
		_timing(Rect2(r.position.x + r.size.x * 0.12, r.end.y - 20, r.size.x * 0.76, 14))
		_gauge(Rect2(r.position.x + 16, r.position.y + 30, 12, r.size.y - 62), _v("heat"), view.get("heat_zone", []), hc)
		var n := int(view.get("hits_needed", 0))
		for i in n:
			var p := Vector2(r.get_center().x + (i - (n - 1) * 0.5) * 20.0, r.position.y + 36)
			draw_circle(p, 6.0, VDUI.GOLD if i < int(view.get("hits", 0)) else Color(1, 1, 1, 0.16))


## Furnace mouth and a tall temperature gauge; the bellows are held.
class Smelt extends VDActivity:
	func _build() -> void:
		_action(&"piece_fire", &"bellows", true)

	func _paint(r: Rect2) -> void:
		var u := minf(r.size.x / 340.0, r.size.y / 180.0)
		var c := r.get_center() + Vector2(0, 10)
		draw_style_box(VDUI.box(Color("3f3a3a"), int(26 * u), Color("5b5452"), 3), Rect2(c - Vector2(92, 74) * u, Vector2(184, 148) * u))
		var mouth := PackedVector2Array()
		for i in 17:
			var a := PI + PI * i / 16.0
			mouth.append(c + Vector2(cos(a) * 56.0, sin(a) * 52.0 + 18.0) * u)
		mouth.append(c + Vector2(56, 58) * u)
		mouth.append(c + Vector2(-56, 58) * u)
		var h := _v("heat")
		draw_colored_polygon(mouth, Color("1a1112").lerp(heat_color(h), 0.35 + 0.1 * sin(_t * 7.0) * h))
		_flame(c + Vector2(-20, 58) * u, 46.0 * u, h)
		_flame(c + Vector2(20, 58) * u, 50.0 * u, h * 0.9)
		_icon(c + Vector2(0, 14) * u, 58.0 * u, Color.WHITE.lerp(heat_color(h), 0.35))
		_gauge(Rect2(r.position.x + 24, r.position.y + 28, 16, r.size.y - 44), h, view.get("heat_zone", []), heat_color(h))
		_bar(Rect2(c.x - 92 * u, r.end.y - 6, 184 * u, 7), Color(1, 1, 1, 0.09))
		_bar(Rect2(c.x - 92 * u, r.end.y - 6, maxf(184 * u * _v("progress"), 7), 7), VDUI.GOLD)


## Pan over a fire; the ring around it shows how done the dish is and where it is best.
class Cook extends VDActivity:
	func _build() -> void:
		_action(&"action_rotate", &"stir")
		_action(&"action_take", &"take")

	func _paint(r: Rect2) -> void:
		var c := r.get_center() + Vector2(0, 2)
		var rad := minf(r.size.x * 0.3, r.size.y * 0.40)
		_flame(c + Vector2(0, rad * 1.34), rad * 1.0, _v("heat", 0.5))
		draw_circle(c, rad * 0.80, Color("26242a"))
		draw_circle(c, rad * 0.70, Color("3a363d"))
		draw_line(c + Vector2(rad * 0.76, 0), c + Vector2(rad * 1.5, -rad * 0.12), Color("26242a"), rad * 0.15, true)
		var burnt := clampf((_v("progress") - 0.85) / 0.15, 0.0, 1.0)
		_icon(c + Vector2(sin(_t * 11.0), cos(_t * 9.0)) * 1.2 * _v("heat", 0.5), rad * 1.0, Color.WHITE.lerp(Color(0.35, 0.28, 0.25), burnt))
		for i in 4:   # steam
			var k := fmod(_t * 0.5 + i * 0.25, 1.0)
			draw_circle(c + Vector2(sin(_t * 1.3 + i * 2.0) * rad * 0.3, -rad * (0.3 + k)), rad * (0.06 + 0.10 * k), Color(1, 1, 1, 0.13 * (1.0 - k) * _v("heat", 0.5)))
		var a0 := -PI * 0.5
		draw_arc(c, rad, 0, TAU, 72, Color(1, 1, 1, 0.1), 9, true)
		for e: Array in [["zone", Color(VDUI.GOOD, 0.6)], ["best", VDUI.GOLD]]:
			var z: Array = view.get(e[0], [])
			if z.size() == 2:
				draw_arc(c, rad, a0 + TAU * float(z[0]), a0 + TAU * float(z[1]), 32, e[1], 9, true)
		var a := a0 + TAU * _v("progress")
		draw_line(c + Vector2(cos(a), sin(a)) * (rad - 10), c + Vector2(cos(a), sin(a)) * (rad + 12), VDUI.TEXT, 5, true)


## Line tension: the arc is the rod's limit, the float dives with the fish. Hold to reel in.
class Fish extends VDActivity:
	func _build() -> void:
		_action(&"action_fish", &"reel", true)

	func _paint(r: Rect2) -> void:
		var c := Vector2(r.get_center().x, r.end.y - 16)
		var rad := minf(r.size.x * 0.4, r.size.y * 0.78)
		draw_arc(c, rad, PI, TAU, 64, Color(1, 1, 1, 0.1), 12, true)
		var z: Array = view.get("zone", [])
		if z.size() == 2:
			draw_arc(c, rad, PI + PI * float(z[0]), PI + PI * float(z[1]), 40, Color(VDUI.GOOD, 0.6), 12, true)
		draw_arc(c, rad, PI + PI * 0.9, TAU, 16, Color(VDUI.BAD, 0.75), 12, true)
		var a := PI + PI * _v("marker")
		draw_line(c + Vector2(cos(a), sin(a)) * (rad - 18), c + Vector2(cos(a), sin(a)) * (rad + 14), VDUI.TEXT, 5, true)
		var water := c.y - rad * 0.22
		for i in 3:
			var y := water + i * 13.0
			var pts := PackedVector2Array()
			for j in 25:
				var x := c.x - rad * 0.72 + rad * 1.44 * j / 24.0
				pts.append(Vector2(x, y + sin(_t * 2.0 + j * 0.7 + i) * 2.5))
			draw_polyline(pts, Color(VDUI.WATER, 0.7 - i * 0.2), 2.0, true)
		var pull := _v("marker")
		var f := Vector2(c.x + sin(_t * 3.0) * 16.0 * pull, water - 6 + pull * 9.0 + sin(_t * 5.0) * 2.0)
		draw_line(Vector2(c.x, c.y - rad + 14), f, Color(1, 1, 1, 0.5), 1.5, true)
		draw_circle(f, 7.0, VDUI.TEXT)
		draw_arc(f, 7.0, 0, PI, 12, VDUI.HEALTH, 7.0, true)
		_bar(Rect2(c.x - rad * 0.6, c.y + 6, rad * 1.2, 7), Color(1, 1, 1, 0.09))
		_bar(Rect2(c.x - rad * 0.6, c.y + 6, maxf(rad * 1.2 * _v("progress"), 7), 7), VDUI.GOLD)
