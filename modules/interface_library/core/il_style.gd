class_name ILStyle
extends RefCounted
## Lepus: Abyss interface style: palette, quality colours, metrics and a ready Theme.
##
## Dark neutral surfaces with a faint violet cast, white text and Lepus Inanis violet accents.
## Every size is given at scale 1.0 for a phone held in landscape (about 360 dp tall);
## `ui_scale` multiplies all of them (Windows, tablets, accessibility).

# --- palette -------------------------------------------------------------------------------
const INK := Color("0e0b13")          ## outlines, deepest shadow
const BG_DEEP := Color("141119")      ## full-screen backdrops
const BG := Color("1c1824")           ## panel body
const PANEL := Color("241f2e")        ## raised panel, slot body
const PANEL_HI := Color("2f2939")     ## hover / pressed panel
const LINE := Color("3e3550")         ## hairlines, inactive frames
const LINE_HI := Color("5a4d72")      ## active frame
const TEXT := Color("f3f0f7")
const TEXT_DIM := Color("b3abc2")
const TEXT_MUTE := Color("756d86")
const ACCENT := Color("9b6cf0")       ## Lepus Inanis violet
const ACCENT_HI := Color("c6a6ff")
const ACCENT_DARK := Color("4e3482")
const WHITE := Color("ffffff")
const GOLD := Color("f1c56a")         ## rewards, level-ups
const GOOD := Color("7fd18f")
const BAD := Color("ef5f6f")

# --- meters --------------------------------------------------------------------------------
const METER := {
	&"health": Color("e5536b"),
	&"stamina": Color("f0c04a"),
	&"xp": Color("a678ff"),
	&"food": Color("e8955a"),
	&"water": Color("5bb4e8"),
	&"fatigue": Color("8f86d8"),
	&"temperature": Color("f08a4a"),
	&"durability": Color("c9c3d4"),
}
const TEMPERATURE_COLD := Color("6cc8f0")
const TEMPERATURE_HOT := Color("f07a4a")

# --- item quality --------------------------------------------------------------------------
const QUALITY_NAMES := [&"common", &"uncommon", &"rare", &"epic", &"legendary"]
const QUALITY_RU := ["Обычный", "Необычный", "Редкий", "Эпический", "Легендарный"]
const QUALITY := [Color("c8c3d1"), Color("79c98a"), Color("5aa6ee"), Color("b07cff"), Color("f2bf5e")]

## Codex grades (catalog.gd GRADES): 0 wooden, 1 stone, 2 reinforced -> quality 0, 1, 2.
static func quality_for_grade(grade: int) -> int:
	return clampi(grade, 0, 2)


## Codex fish rarity words (angling.gd) -> quality index.
static func quality_for_rarity(word: String) -> int:
	var w := word.to_lower()
	if w.begins_with("легенд"):
		return 4
	if w.begins_with("эпич"):
		return 3
	if w.begins_with("редк"):
		return 2
	if w.begins_with("необыч"):
		return 1
	return 0


static func quality_color(q: int) -> Color:
	return QUALITY[clampi(q, 0, QUALITY.size() - 1)]


# --- metrics -------------------------------------------------------------------------------
static var ui_scale := 1.0
const SLOT := 64.0            ## inventory slot side
const TOUCH_MIN := 48.0       ## smallest touch target
const ACTION_BUTTON := 76.0   ## round action button diameter
const RADIUS := 10.0
const RADIUS_SMALL := 6.0
const BORDER := 2.0
const FONT := 16
const FONT_SMALL := 13
const FONT_TITLE := 21


static func px(v: float) -> float:
	return round(v * ui_scale)


static func ipx(v: float) -> int:
	return int(round(v * ui_scale))


# --- style boxes ---------------------------------------------------------------------------
static func box(bg: Color, border: Color = Color.TRANSPARENT, border_w := 0.0, radius := RADIUS, pad := 8.0) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = bg
	s.border_color = border
	s.set_border_width_all(ipx(border_w))
	s.set_corner_radius_all(ipx(radius))
	s.set_content_margin_all(px(pad))
	s.anti_aliasing = true
	s.corner_detail = 6
	return s


## The standard panel: dark body, thin violet-grey frame, soft drop shadow.
static func panel_box(pad := 12.0) -> StyleBoxFlat:
	var s := box(Color(BG, 0.94), LINE, 1.5, RADIUS + 2.0, pad)
	s.shadow_color = Color(0, 0, 0, 0.45)
	s.shadow_size = ipx(8)
	s.shadow_offset = Vector2(0, px(3))
	return s


static func button_box(state: StringName, variant: StringName = &"normal") -> StyleBoxFlat:
	var base := PANEL
	var frame := LINE_HI
	match variant:
		&"primary":
			base = ACCENT_DARK
			frame = ACCENT
		&"danger":
			base = Color("4a2030")
			frame = BAD.darkened(0.2)
		&"ghost":
			base = Color(PANEL, 0.0)
			frame = Color(LINE_HI, 0.0)
	match state:
		&"hover":
			base = base.lightened(0.08)
			frame = frame.lightened(0.15)
		&"pressed":
			base = base.darkened(0.15)
			frame = ACCENT_HI
		&"disabled":
			base = Color(base.darkened(0.25), 0.7)
			frame = Color(LINE, 0.6)
		&"focus":
			var f := box(Color.TRANSPARENT, ACCENT_HI, 2.0, RADIUS)
			f.draw_center = false
			f.set_expand_margin_all(px(2))
			return f
	var s := box(base, frame, 1.5, RADIUS, 10.0)
	s.content_margin_left = px(16)
	s.content_margin_right = px(16)
	# a lighter lip at the top edge gives buttons a pressable, carved look
	s.border_width_top = ipx(2.0 if state != &"pressed" else 1.0)
	if state == &"pressed":
		s.content_margin_top = px(11)
		s.content_margin_bottom = px(9)
	return s


static var _theme: Theme
static var _theme_scale := -1.0

## Theme for Button, Label, Panel(Container), TabContainer/TabBar, ProgressBar, tooltips,
## LineEdit, CheckBox, scroll bars. Built once per ui_scale.
static func theme() -> Theme:
	if _theme != null and is_equal_approx(_theme_scale, ui_scale):
		return _theme
	var t := Theme.new()
	t.default_font_size = ipx(FONT)
	# Label
	t.set_color(&"font_color", &"Label", TEXT)
	t.set_color(&"font_shadow_color", &"Label", Color(0, 0, 0, 0.35))
	t.set_constant(&"shadow_offset_y", &"Label", ipx(1))
	t.set_constant(&"shadow_offset_x", &"Label", 0)
	# Panels
	t.set_stylebox(&"panel", &"Panel", panel_box())
	t.set_stylebox(&"panel", &"PanelContainer", panel_box())
	# Buttons
	for kind in [&"Button", &"OptionButton", &"MenuButton"]:
		t.set_stylebox(&"normal", kind, button_box(&"normal"))
		t.set_stylebox(&"hover", kind, button_box(&"hover"))
		t.set_stylebox(&"pressed", kind, button_box(&"pressed"))
		t.set_stylebox(&"hover_pressed", kind, button_box(&"pressed"))
		t.set_stylebox(&"disabled", kind, button_box(&"disabled"))
		t.set_stylebox(&"focus", kind, button_box(&"focus"))
		t.set_color(&"font_color", kind, TEXT)
		t.set_color(&"font_hover_color", kind, WHITE)
		t.set_color(&"font_pressed_color", kind, ACCENT_HI)
		t.set_color(&"font_hover_pressed_color", kind, ACCENT_HI)
		t.set_color(&"font_disabled_color", kind, TEXT_MUTE)
		t.set_color(&"icon_normal_color", kind, TEXT)
		t.set_color(&"icon_pressed_color", kind, ACCENT_HI)
		t.set_constant(&"h_separation", kind, ipx(8))
	# Tabs: no boxes around inactive tabs, an accent underline on the active one
	var tab_sel := box(PANEL, ACCENT, 0.0, RADIUS_SMALL, 10.0)
	tab_sel.border_width_bottom = ipx(3)
	tab_sel.content_margin_left = px(16)
	tab_sel.content_margin_right = px(16)
	var tab_un := box(Color(PANEL, 0.0), LINE, 0.0, RADIUS_SMALL, 10.0)
	tab_un.border_width_bottom = ipx(1)
	tab_un.content_margin_left = px(16)
	tab_un.content_margin_right = px(16)
	var tab_hover := tab_un.duplicate() as StyleBoxFlat
	tab_hover.bg_color = Color(PANEL_HI, 0.6)
	for kind in [&"TabContainer", &"TabBar"]:
		t.set_stylebox(&"tab_selected", kind, tab_sel)
		t.set_stylebox(&"tab_unselected", kind, tab_un)
		t.set_stylebox(&"tab_hovered", kind, tab_hover)
		t.set_stylebox(&"tab_disabled", kind, tab_un)
		t.set_stylebox(&"tab_focus", kind, button_box(&"focus"))
		t.set_color(&"font_selected_color", kind, WHITE)
		t.set_color(&"font_unselected_color", kind, TEXT_DIM)
		t.set_color(&"font_hovered_color", kind, TEXT)
		t.set_constant(&"h_separation", kind, ipx(6))
		t.set_constant(&"icon_max_width", kind, ipx(28))
	t.set_stylebox(&"panel", &"TabContainer", box(Color(BG, 0.0), Color.TRANSPARENT, 0.0, 0.0, 10.0))
	t.set_stylebox(&"tabbar_background", &"TabContainer", StyleBoxEmpty.new())
	# ProgressBar (plain bars; ILMeter draws the rich version)
	t.set_stylebox(&"background", &"ProgressBar", box(INK, LINE, 1.0, RADIUS_SMALL, 0.0))
	t.set_stylebox(&"fill", &"ProgressBar", box(ACCENT, Color.TRANSPARENT, 0.0, RADIUS_SMALL, 0.0))
	t.set_color(&"font_color", &"ProgressBar", TEXT)
	# Tooltips
	t.set_stylebox(&"panel", &"TooltipPanel", box(Color(BG_DEEP, 0.96), LINE_HI, 1.5, RADIUS_SMALL, 8.0))
	t.set_color(&"font_color", &"TooltipLabel", TEXT)
	# Line edit
	t.set_stylebox(&"normal", &"LineEdit", box(INK, LINE, 1.5, RADIUS_SMALL, 8.0))
	t.set_stylebox(&"focus", &"LineEdit", button_box(&"focus"))
	t.set_color(&"font_color", &"LineEdit", TEXT)
	t.set_color(&"caret_color", &"LineEdit", ACCENT_HI)
	t.set_color(&"selection_color", &"LineEdit", Color(ACCENT, 0.4))
	# CheckBox / CheckButton text
	for kind in [&"CheckBox", &"CheckButton"]:
		t.set_color(&"font_color", kind, TEXT)
		t.set_color(&"font_hover_color", kind, WHITE)
		t.set_color(&"font_pressed_color", kind, TEXT)
		t.set_stylebox(&"normal", kind, StyleBoxEmpty.new())
		t.set_stylebox(&"pressed", kind, StyleBoxEmpty.new())
		t.set_stylebox(&"hover", kind, StyleBoxEmpty.new())
		t.set_stylebox(&"hover_pressed", kind, StyleBoxEmpty.new())
		t.set_stylebox(&"focus", kind, button_box(&"focus"))
	# Scroll bars: thin, rounded, accent grabber (finger scrolling does the real work)
	for kind in [&"VScrollBar", &"HScrollBar"]:
		t.set_stylebox(&"scroll", kind, box(Color(INK, 0.6), Color.TRANSPARENT, 0.0, 4.0, 2.0))
		t.set_stylebox(&"grabber", kind, box(LINE_HI, Color.TRANSPARENT, 0.0, 4.0, 2.0))
		t.set_stylebox(&"grabber_highlight", kind, box(ACCENT, Color.TRANSPARENT, 0.0, 4.0, 2.0))
		t.set_stylebox(&"grabber_pressed", kind, box(ACCENT_HI, Color.TRANSPARENT, 0.0, 4.0, 2.0))
	_theme = t
	_theme_scale = ui_scale
	return t


## Label settings for headings (larger, white, deeper shadow).
static func title_settings(size := FONT_TITLE, color := TEXT) -> LabelSettings:
	var l := LabelSettings.new()
	l.font_size = ipx(size)
	l.font_color = color
	l.shadow_color = Color(0, 0, 0, 0.5)
	l.shadow_offset = Vector2(0, px(2))
	l.shadow_size = 1
	return l


## Small number text on slots and meters: bold-looking via outline.
static func count_settings(size := FONT_SMALL, color := TEXT) -> LabelSettings:
	var l := LabelSettings.new()
	l.font_size = ipx(size)
	l.font_color = color
	l.outline_size = ipx(4)
	l.outline_color = INK
	return l


## Draw the Lepus ornament (a small diamond with two short wings) centred at `p`.
## Used on panel headers, tutorial callouts and the selected tab.
static func draw_ornament(ci: CanvasItem, p: Vector2, s: float, col: Color = ACCENT) -> void:
	var d := PackedVector2Array([p + Vector2(0, -s), p + Vector2(s * 0.8, 0), p + Vector2(0, s), p + Vector2(-s * 0.8, 0)])
	ci.draw_colored_polygon(d, col)
	ci.draw_line(p + Vector2(s * 1.3, 0), p + Vector2(s * 3.2, 0), Color(col, 0.7), maxf(1.0, s * 0.22), true)
	ci.draw_line(p - Vector2(s * 1.3, 0), p - Vector2(s * 3.2, 0), Color(col, 0.7), maxf(1.0, s * 0.22), true)
