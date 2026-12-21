class_name VDUI
extends RefCounted
## Compact RPG interface style of the visual-direction prototypes: dark translucent "glass",
## thin light rims, white icons, restrained violet (Lepus Inanis) for the active / selected state,
## warm gold for quality and rewards. Sizes are logical pixels of a 720 px high canvas
## (canvas_items stretch), so 48 px ~ 9 mm on a Pixel 10 Pro XL in landscape.

const INK := Color("0d0b12")
const GLASS := Color(0.07, 0.06, 0.09, 0.72)
const GLASS_HI := Color(0.13, 0.11, 0.17, 0.86)
const PANEL := Color(0.09, 0.08, 0.11, 0.94)
const PANEL_2 := Color(0.13, 0.12, 0.16, 1.0)
const RIM := Color(1, 1, 1, 0.16)
const RIM_HI := Color(1, 1, 1, 0.42)
const TEXT := Color("f2eff6")
const TEXT_DIM := Color("b6b0c2")
const TEXT_MUTE := Color("7d7689")
const ACCENT := Color("9b6cf0")
const ACCENT_HI := Color("c6a6ff")
const GOLD := Color("e2b85a")
const HEALTH := Color("e2505c")
const STAMINA := Color("e8c24a")
const GOOD := Color("7fcf6a")
const BAD := Color("e0605a")
const WATER := Color("5aaee0")
## Item quality: common, fine, rare, epic, legendary
const QUALITY := [Color("a9a3b3"), Color("7fcf6a"), Color("5aa8f0"), Color("b07cf6"), Color("f0b44a")]
const QUALITY_RU := ["Обычное", "Хорошее", "Редкое", "Эпическое", "Легендарное"]

const TOUCH := 48.0
const SLOT := 58.0
const MAIN_BUTTON := 96.0
const SMALL_BUTTON := 54.0

static var _font: Font
static var _bold: Font


static func font(bold := false) -> Font:
	if _font == null:
		_font = ThemeDB.fallback_font
		var f := FontVariation.new()
		f.base_font = _font
		f.variation_embolden = 0.6
		_bold = f
	return _bold if bold else _font


static func box(bg: Color, radius := 12, rim := RIM, rim_w := 1) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = bg
	s.set_corner_radius_all(radius)
	s.border_color = rim
	s.set_border_width_all(rim_w)
	s.anti_aliasing = true
	s.content_margin_left = 10
	s.content_margin_right = 10
	s.content_margin_top = 6
	s.content_margin_bottom = 6
	return s


static func label(text: String, size := 16, col := TEXT, bold := false) -> Label:
	var l := Label.new()
	l.text = text
	l.add_theme_font_size_override(&"font_size", size)
	l.add_theme_color_override(&"font_color", col)
	if bold:
		l.add_theme_font_override(&"font", font(true))
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return l


static func button(text: String, primary := false, size := 16) -> Button:
	var b := Button.new()
	b.text = text
	b.focus_mode = Control.FOCUS_NONE
	b.custom_minimum_size = Vector2(0, TOUCH)
	b.add_theme_font_size_override(&"font_size", size)
	var n := box(ACCENT.darkened(0.25) if primary else GLASS_HI, 10, ACCENT_HI if primary else RIM)
	var h := box(ACCENT.darkened(0.1) if primary else Color(0.2, 0.18, 0.26, 0.95), 10, ACCENT_HI if primary else RIM_HI)
	var p := box(ACCENT.darkened(0.4) if primary else Color(0.1, 0.09, 0.13, 0.95), 10, ACCENT_HI)
	b.add_theme_stylebox_override(&"normal", n)
	b.add_theme_stylebox_override(&"hover", h)
	b.add_theme_stylebox_override(&"pressed", p)
	b.add_theme_stylebox_override(&"focus", StyleBoxEmpty.new())
	b.add_theme_color_override(&"font_color", TEXT)
	b.add_theme_color_override(&"font_hover_color", TEXT)
	b.add_theme_color_override(&"font_pressed_color", ACCENT_HI)
	return b


## Chip / tab button with a toggled look.
static func chip(text: String, on := false, size := 15) -> Button:
	var b := Button.new()
	b.text = text
	b.toggle_mode = true
	b.button_pressed = on
	b.focus_mode = Control.FOCUS_NONE
	b.custom_minimum_size = Vector2(0, 40)
	b.add_theme_font_size_override(&"font_size", size)
	b.add_theme_stylebox_override(&"normal", box(Color(1, 1, 1, 0.04), 20, Color(1, 1, 1, 0.1)))
	b.add_theme_stylebox_override(&"hover", box(Color(1, 1, 1, 0.08), 20, RIM_HI))
	b.add_theme_stylebox_override(&"pressed", box(Color(ACCENT, 0.28), 20, ACCENT_HI))
	b.add_theme_stylebox_override(&"hover_pressed", box(Color(ACCENT, 0.36), 20, ACCENT_HI))
	b.add_theme_stylebox_override(&"focus", StyleBoxEmpty.new())
	b.add_theme_color_override(&"font_color", TEXT_DIM)
	b.add_theme_color_override(&"font_pressed_color", TEXT)
	b.add_theme_color_override(&"font_hover_pressed_color", TEXT)
	return b


static var _menu_theme: Theme


## Theme of the menus: thin, quiet scroll bars (lists are scrolled by touch, VDTouchScroll).
static func menu_theme() -> Theme:
	if _menu_theme == null:
		_menu_theme = Theme.new()
		for t: StringName in [&"VScrollBar", &"HScrollBar"]:
			var side: bool = t == &"VScrollBar"
			var mk := func(c: Color) -> StyleBoxFlat:
				var b := StyleBoxFlat.new()
				b.bg_color = c
				b.set_corner_radius_all(3)
				b.content_margin_left = 3.0 if side else 0.0
				b.content_margin_right = 3.0 if side else 0.0
				b.content_margin_top = 0.0 if side else 3.0
				b.content_margin_bottom = 0.0 if side else 3.0
				return b
			_menu_theme.set_stylebox(&"scroll", t, mk.call(Color(1, 1, 1, 0.03)))
			_menu_theme.set_stylebox(&"scroll_focus", t, StyleBoxEmpty.new())
			_menu_theme.set_stylebox(&"grabber", t, mk.call(Color(1, 1, 1, 0.22)))
			_menu_theme.set_stylebox(&"grabber_highlight", t, mk.call(Color(ACCENT_HI, 0.6)))
			_menu_theme.set_stylebox(&"grabber_pressed", t, mk.call(ACCENT_HI))
	return _menu_theme


const OWN_ICONS := "res://modules/visual_direction/ui/icons/"
static var _own := {}


## Icon by id: this module's own icons first (TASK-ART-010: bags, armour, carried weapons,
## butchering materials — "bag.field" -> ui/icons/bag_field.png), then the interface library.
static func icon(id: Variant) -> Texture2D:
	if id is String or id is StringName:
		var key := String(id)
		if _own.has(key):
			return _own[key]
		var p := OWN_ICONS + key.replace(".", "_") + ".png"
		if ResourceLoader.exists(p):
			_own[key] = load(p)
			return _own[key]
	return ILIcons.get_icon(id)


## Anchors a control to the parent rect: anchors (l, t, r, b) and offsets.
static func pin(c: Control, anchors: Rect2, offsets := Rect2()) -> Control:
	c.anchor_left = anchors.position.x
	c.anchor_top = anchors.position.y
	c.anchor_right = anchors.size.x
	c.anchor_bottom = anchors.size.y
	c.offset_left = offsets.position.x
	c.offset_top = offsets.position.y
	c.offset_right = offsets.size.x
	c.offset_bottom = offsets.size.y
	c.grow_horizontal = Control.GROW_DIRECTION_BOTH
	c.grow_vertical = Control.GROW_DIRECTION_BOTH
	return c


## Safe area of the screen in canvas coordinates (notch, rounded corners, gesture bar).
static func safe_margins(view: Viewport) -> Rect2:
	var vis := view.get_visible_rect()
	var win := DisplayServer.window_get_size()
	var safe := DisplayServer.get_display_safe_area()
	# desktop: the "safe area" is the monitor's usable rect, unrelated to the window
	if win.x <= 0 or safe.size.x <= 0 or not OS.has_feature("mobile"):
		return Rect2(16, 10, 16, 10)
	var k := vis.size.x / float(win.x)
	var l := maxf(safe.position.x * k, 0.0)
	var t := maxf(safe.position.y * k, 0.0)
	var r := maxf((win.x - safe.end.x) * k, 0.0)
	var b := maxf((win.y - safe.end.y) * k, 0.0)
	return Rect2(l + 16, t + 10, r + 16, b + 10)


## Heart outline (unit 0..1) as polygon points, for the character button.
static func heart_points(center: Vector2, size: float, n := 48) -> PackedVector2Array:
	var pts := PackedVector2Array()
	for i in n:
		var t := TAU * i / n
		var x := 16.0 * pow(sin(t), 3.0)
		var y := 13.0 * cos(t) - 5.0 * cos(2.0 * t) - 2.0 * cos(3.0 * t) - cos(4.0 * t)
		pts.append(center + Vector2(x, -y - 1.5) * size / 34.0)
	return pts


static func quality_color(q: int) -> Color:
	return QUALITY[clampi(q, 0, QUALITY.size() - 1)]
