class_name VDMenu
extends Control
## Base of the full-screen menu prototypes: soft backdrop, one panel inside the safe area, a
## header with an icon, title, tabs (chips) and a round close button. Subclasses fill `body` in
## `_build_tab(id)`. Android back / Esc closes (the app calls close_panel()).
##
## Backdrop: drawn as one oversized rectangle in _draw() (it reaches 64 px past every edge).
## A full-rect ColorRect under `stretch_aspect = expand` can leave an undimmed strip at the left
## edge on wide phones (the defect reported on Android); the oversized draw cannot.

signal closed

var app: Node                ## VDPreview (optional)
var title := ""
var icon_id: StringName = &""
var tabs: Array = []         ## [[id, title]]
var tab: StringName = &""
var nested := false          ## opened from another menu: the button in the corner goes back to it
var body: Control
var panel: PanelContainer
var _tab_row: HBoxContainer
var _tab_buttons := {}
var dim := Color(0.03, 0.02, 0.05, 0.62)


func setup(p_app: Node) -> void:
	app = p_app


func _ready() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	theme = VDUI.menu_theme()
	VDTouchScroll.watch(self)   # every list in every menu, also those built later
	panel = PanelContainer.new()
	panel.add_theme_stylebox_override(&"panel", VDUI.box(VDUI.PANEL, 20, VDUI.RIM))
	add_child(panel)
	var col := VBoxContainer.new()
	col.add_theme_constant_override(&"separation", 10)
	panel.add_child(col)
	var head := HBoxContainer.new()
	head.add_theme_constant_override(&"separation", 10)
	col.add_child(head)
	if icon_id != &"":
		var ic := TextureRect.new()
		ic.texture = VDUI.icon(icon_id)
		ic.custom_minimum_size = Vector2(34, 34)
		ic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		ic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		head.add_child(ic)
	head.add_child(VDUI.label(title, 20, VDUI.TEXT, true))
	_tab_row = HBoxContainer.new()
	_tab_row.add_theme_constant_override(&"separation", 4)
	_tab_row.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_tab_row.alignment = BoxContainer.ALIGNMENT_CENTER
	# tabs scroll sideways when they do not fit (large UI scale, narrow screens)
	var tab_scroll := ScrollContainer.new()
	tab_scroll.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	tab_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_SHOW_NEVER
	tab_scroll.follow_focus = false
	tab_scroll.custom_minimum_size.y = 44
	tab_scroll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	tab_scroll.add_child(_tab_row)
	head.add_child(tab_scroll)
	for t in tabs:
		var b := VDUI.chip(t[1], false, 14)
		var tid: StringName = t[0]
		b.pressed.connect(func() -> void: show_tab(tid))
		_tab_row.add_child(b)
		_tab_buttons[tid] = b
	tab_scroll.visible = not tabs.is_empty()
	if tabs.is_empty():
		var sp := Control.new()
		sp.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		head.add_child(sp)
	var close := VDRoundButton.new(VDUI.icon(&"action_back" if nested else &"action_close"), VDUI.TOUCH)
	close.pressed.connect(func() -> void: closed.emit())
	head.add_child(close)
	body = Control.new()
	body.size_flags_vertical = Control.SIZE_EXPAND_FILL
	body.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	col.add_child(body)
	get_viewport().size_changed.connect(_layout)
	_layout()
	if not tabs.is_empty():
		show_tab(tabs[0][0] if tab == &"" else tab)
	else:
		_build_tab(&"")
	modulate.a = 0.0
	create_tween().tween_property(self, "modulate:a", 1.0, 0.15)


func _layout() -> void:
	var vs := get_viewport_rect().size
	var m := VDUI.safe_margins(get_viewport())
	panel.position = m.position + Vector2(0, 0)
	panel.size = vs - m.position - m.size
	queue_redraw()


func _draw() -> void:
	draw_rect(Rect2(Vector2(-64, -64), get_viewport_rect().size + Vector2(128, 128)), dim)


func show_tab(id: StringName) -> void:
	var keep := _scroll_state() if id == tab else []
	tab = id
	for k in _tab_buttons:
		(_tab_buttons[k] as Button).button_pressed = k == id
	if _tab_buttons.has(id):
		_show_tab_button.call_deferred(id)
	for c in body.get_children():
		body.remove_child(c)
		c.queue_free()
	_build_tab(id)
	_restore_scroll(keep)


## Rebuilding the same tab (an item was selected, a filter changed) keeps every list where it was.
func _scroll_state() -> Array:
	return body.find_children("*", "ScrollContainer", true, false).map(func(s: ScrollContainer) -> Vector2i:
		return Vector2i(s.scroll_horizontal, s.scroll_vertical))


func _restore_scroll(keep: Array) -> void:
	var now := body.find_children("*", "ScrollContainer", true, false)
	if now.size() != keep.size():
		return
	for i in now.size():
		for bar: Array in [[(now[i] as ScrollContainer).get_h_scroll_bar(), keep[i].x], [(now[i] as ScrollContainer).get_v_scroll_bar(), keep[i].y]]:
			if bar[1] > 0:
				# the content has no layout yet: give the bar room now, the container clamps it later
				bar[0].max_value = maxf(bar[0].max_value, bar[1] + bar[0].page + 1.0)
				bar[0].value = bar[1]


func _show_tab_button(id: StringName) -> void:
	if is_inside_tree() and _tab_row.get_parent() is ScrollContainer:
		(_tab_row.get_parent() as ScrollContainer).ensure_control_visible(_tab_buttons[id])


## A vertical scroll area around `inner` (touch scrolling is attached by watch()).
static func vscroll(inner: Control) -> ScrollContainer:
	var s := ScrollContainer.new()
	s.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	s.size_flags_vertical = Control.SIZE_EXPAND_FILL
	s.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	inner.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	s.add_child(inner)
	return s


## Subclasses: add the tab's content to `body` (a full-rect Control).
func _build_tab(_id: StringName) -> void:
	pass


# ------------------------------------------------------------------ small builders

static func fill(c: Control) -> Control:
	c.set_anchors_preset(Control.PRESET_FULL_RECT)
	return c


static func card(bg := VDUI.PANEL_2, radius := 14) -> PanelContainer:
	var p := PanelContainer.new()
	p.add_theme_stylebox_override(&"panel", VDUI.box(bg, radius, VDUI.RIM))
	return p


static func icon_rect(id: Variant, s := 32.0) -> TextureRect:
	var t := TextureRect.new()
	t.texture = VDUI.icon(id) if id is StringName or id is String else id
	t.custom_minimum_size = Vector2(s, s)
	t.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	t.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	t.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return t


static func hbox(sep := 8) -> HBoxContainer:
	var h := HBoxContainer.new()
	h.add_theme_constant_override(&"separation", sep)
	return h


static func vbox(sep := 8) -> VBoxContainer:
	var v := VBoxContainer.new()
	v.add_theme_constant_override(&"separation", sep)
	return v


static func expand(c: Control, ratio := 1.0) -> Control:
	c.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	c.size_flags_stretch_ratio = ratio
	return c


## Thin progress bar drawn in a Control (no theme dependency).
static func meter(value: float, col: Color, w := 120.0, h := 8.0) -> Control:
	var c := Control.new()
	c.custom_minimum_size = Vector2(w, h)
	c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	c.draw.connect(func() -> void:
		var r := Rect2(Vector2.ZERO, c.size)
		c.draw_rect(r, Color(1, 1, 1, 0.08))
		c.draw_rect(Rect2(r.position, Vector2(r.size.x * clampf(value, 0.0, 1.0), r.size.y)), col))
	return c


## Item dictionary -> {id, icon, name, quality, count, durability, max_durability}.
static func item(id: StringName, extra := {}) -> Dictionary:
	var d := {"id": id, "icon": VDUI.icon(id), "name": ILIcons.name_of(id), "quality": ILIcons.quality_of(id)}
	d.merge(extra, true)
	return d
