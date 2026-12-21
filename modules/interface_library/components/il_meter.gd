class_name ILMeter
extends Control
## Health, stamina, experience and need bars.
##
##   var hp := ILMeter.create(&"health", 100)       # icon + bar + "72/100"
##   hp.set_value(72)                               # animates; a pale trail shows the loss
##   var xp := ILMeter.create(&"xp", 250); xp.level = 4
##   var t := ILMeter.create(&"temperature", 1.0); t.style = ILMeter.Style.RANGE  # cold..hot marker
##
## Kinds: health, stamina, xp, food, water, fatigue, temperature, durability (any other name
## uses the accent colour). Low values (below `warn_below`) pulse, so a glance is enough.

enum Style { BAR, RANGE, XP }

signal emptied
signal filled

@export var kind: StringName = &"health"
@export var max_value := 100.0
@export var value := 100.0
@export var style := Style.BAR
@export var show_icon := true
@export var show_text := true
@export var segments := 0          ## tick marks: 0 = none, n = every max/n
@export var warn_below := 0.25     ## share of max that starts the pulse (0 disables)
@export var level := 0             ## XP style: level number in the badge
@export var bar_height := 14.0

var _shown := 100.0
var _trail := 100.0
var _trail_hold := 0.0
var _gain := 0.0
var _icon: Texture2D


static func create(p_kind: StringName, p_max := 100.0, p_value := -1.0) -> ILMeter:
	var m := ILMeter.new()
	m.kind = p_kind
	m.max_value = p_max
	m.value = p_max if p_value < 0.0 else p_value
	if p_kind == &"xp":
		m.style = Style.XP
		m.warn_below = 0.0
	elif p_kind == &"temperature":
		m.style = Style.RANGE
		m.warn_below = 0.0
	return m


func _ready() -> void:
	_shown = value
	_trail = value
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	if show_icon and style != Style.XP:
		_icon = ILIcons.need(kind) if ILIcons.has_icon(StringName("need_" + kind)) else null
	var want := Vector2(ILStyle.px(140), ILStyle.px(maxf(bar_height + 12.0, 26.0 if style != Style.XP else 30.0)))
	if custom_minimum_size.x > 0.0:
		want.x = custom_minimum_size.x
	if custom_minimum_size.y > 0.0:
		want.y = custom_minimum_size.y
	custom_minimum_size = want


func set_value(v: float, instant := false) -> void:
	var old := value
	value = clampf(v, 0.0, max_value)
	if instant:
		_shown = value
		_trail = value
	elif value < old:
		_trail = maxf(_trail, _shown)
		_trail_hold = 0.45
	elif value > old:
		_gain = 1.0
	if value <= 0.0 and old > 0.0:
		emptied.emit()
	if value >= max_value and old < max_value:
		filled.emit()
	set_process(true)


func set_max(m: float) -> void:
	max_value = maxf(m, 0.001)
	value = minf(value, max_value)
	queue_redraw()


func ratio() -> float:
	return clampf(value / max_value, 0.0, 1.0) if max_value > 0.0 else 0.0


func color() -> Color:
	return ILStyle.METER.get(kind, ILStyle.ACCENT)


func _process(delta: float) -> void:
	_shown = move_toward(_shown, value, max_value * delta * 2.2)
	if _trail_hold > 0.0:
		_trail_hold -= delta
	else:
		_trail = move_toward(_trail, _shown, max_value * delta * 0.9)
	_gain = maxf(0.0, _gain - delta * 2.0)
	queue_redraw()
	var warn := warn_below > 0.0 and ratio() < warn_below
	if is_equal_approx(_shown, value) and is_equal_approx(_trail, _shown) and _gain <= 0.0 and not warn:
		set_process(false)


func _draw() -> void:
	var h := ILStyle.px(bar_height)
	var x0 := 0.0
	var font := get_theme_default_font()
	var fs := ILStyle.ipx(ILStyle.FONT_SMALL)
	var col := color()
	var mid := size.y * 0.5
	if style == Style.XP:
		# level badge: a violet diamond with the number
		var c := Vector2(size.y * 0.5, mid)
		var s := size.y * 0.5
		var d := PackedVector2Array([c + Vector2(0, -s), c + Vector2(s, 0), c + Vector2(0, s), c + Vector2(-s, 0)])
		draw_colored_polygon(d, ILStyle.INK)
		var s2 := s - ILStyle.px(2.5)
		draw_colored_polygon(PackedVector2Array([c + Vector2(0, -s2), c + Vector2(s2, 0), c + Vector2(0, s2), c + Vector2(-s2, 0)]), ILStyle.ACCENT_DARK)
		draw_polyline(PackedVector2Array([c + Vector2(0, -s2), c + Vector2(s2, 0), c + Vector2(0, s2), c + Vector2(-s2, 0), c + Vector2(0, -s2)]), ILStyle.ACCENT_HI, ILStyle.px(1.5), true)
		var lt := str(level)
		var lw := font.get_string_size(lt, HORIZONTAL_ALIGNMENT_LEFT, -1, fs + 2).x
		draw_string(font, c + Vector2(-lw * 0.5, fs * 0.38), lt, HORIZONTAL_ALIGNMENT_LEFT, -1, fs + 2, ILStyle.WHITE)
		x0 = size.y + ILStyle.px(4)
		h = ILStyle.px(9)
	elif _icon != null:
		var isz := size.y
		draw_texture_rect(_icon, Rect2(0, 0, isz, isz), false)
		x0 = isz + ILStyle.px(4)
	var r := Rect2(x0, mid - h * 0.5, size.x - x0, h)
	var rad := minf(h * 0.5, ILStyle.px(ILStyle.RADIUS_SMALL))
	# frame
	_rrect(r.grow(ILStyle.px(2)), ILStyle.INK, rad + ILStyle.px(2))
	_rrect(r, Color(col.darkened(0.75), 0.95), rad)
	var k := clampf(_shown / max_value, 0.0, 1.0) if max_value > 0.0 else 0.0
	if style == Style.RANGE:
		# cold..hot gradient with a marker for the current value
		var steps := 16
		for i in steps:
			var a := float(i) / steps
			var c := ILStyle.TEMPERATURE_COLD.lerp(Color("e6e1ee"), clampf(a * 2.0, 0.0, 1.0)).lerp(ILStyle.TEMPERATURE_HOT, clampf(a * 2.0 - 1.0, 0.0, 1.0))
			var seg := Rect2(r.position.x + r.size.x * a, r.position.y + ILStyle.px(2), r.size.x / steps + 0.5, r.size.y - ILStyle.px(4))
			draw_rect(seg, Color(c, 0.75))
		var mx := r.position.x + r.size.x * k
		var tri := PackedVector2Array([Vector2(mx - ILStyle.px(6), r.position.y - ILStyle.px(5)), Vector2(mx + ILStyle.px(6), r.position.y - ILStyle.px(5)), Vector2(mx, r.position.y + ILStyle.px(3))])
		draw_colored_polygon(tri, ILStyle.WHITE)
		draw_polyline(PackedVector2Array([tri[0], tri[1], tri[2], tri[0]]), ILStyle.INK, ILStyle.px(1.5), true)
		draw_line(Vector2(mx, r.position.y), Vector2(mx, r.end.y), ILStyle.WHITE, ILStyle.px(2))
		return
	# trail of the recent loss
	var kt := clampf(_trail / max_value, 0.0, 1.0)
	if kt > k:
		_rrect(Rect2(r.position, Vector2(r.size.x * kt, r.size.y)), Color(1.0, 0.92, 0.88, 0.75), rad)
	# fill with a lighter top half (gives volume)
	var pulse := 0.0
	if warn_below > 0.0 and k < warn_below:
		pulse = 0.5 + 0.5 * sin(Time.get_ticks_msec() * 0.009)
	var fc := col.lerp(ILStyle.WHITE, pulse * 0.35 + _gain * 0.3)
	if k > 0.0:
		var fr := Rect2(r.position, Vector2(maxf(r.size.x * k, rad * 2.0), r.size.y))
		_rrect(fr, fc, rad)
		draw_rect(Rect2(fr.position + Vector2(rad * 0.5, ILStyle.px(1.5)), Vector2(maxf(fr.size.x - rad, 0.0), fr.size.y * 0.33)), Color(1, 1, 1, 0.22))
	if segments > 1:
		for i in range(1, segments):
			var sx := r.position.x + r.size.x * float(i) / segments
			draw_line(Vector2(sx, r.position.y + 1), Vector2(sx, r.end.y - 1), Color(ILStyle.INK, 0.55), ILStyle.px(1.5))
	if show_text and style != Style.XP and h >= ILStyle.px(12):
		var txt := "%d/%d" % [roundi(value), roundi(max_value)]
		var tw := font.get_string_size(txt, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x
		var p := Vector2(r.get_center().x - tw * 0.5, r.get_center().y + fs * 0.36)
		draw_string_outline(font, p, txt, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, ILStyle.ipx(4), ILStyle.INK)
		draw_string(font, p, txt, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, ILStyle.TEXT)


var _sb := StyleBoxFlat.new()

func _rrect(r: Rect2, c: Color, rad: float) -> void:
	var sb := _sb
	sb.anti_aliasing = true
	sb.bg_color = c
	sb.set_corner_radius_all(int(rad))
	draw_style_box(sb, r)
