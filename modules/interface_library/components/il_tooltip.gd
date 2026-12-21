class_name ILTooltip
extends PanelContainer
## Item tooltip: icon, name in the quality colour, category, description and stat lines.
##
##   var tip := ILTooltip.for_item(&"tool_axe_2", "Рубит деревья.", [["Прочность", "30/36"], ["Бонус", "+3"]])
##   add_child(tip); tip.show_near(slot.get_global_rect())
##
## Placement keeps the tooltip on screen: above the target if it fits, otherwise below, and
## shifted sideways near the screen edges. On touch screens open it on ILSlot.long_pressed.

var _icon_rect: TextureRect
var _name: Label
var _sub: Label
var _body: VBoxContainer
var _desc: Label
var _hint: Label


const WIDTH := 260.0


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	custom_minimum_size.x = ILStyle.px(WIDTH)
	add_theme_stylebox_override(&"panel", _box())
	var v := VBoxContainer.new()
	v.add_theme_constant_override(&"separation", ILStyle.ipx(6))
	add_child(v)
	var head := HBoxContainer.new()
	head.add_theme_constant_override(&"separation", ILStyle.ipx(10))
	v.add_child(head)
	_icon_rect = TextureRect.new()
	_icon_rect.custom_minimum_size = Vector2.ONE * ILStyle.px(44)
	_icon_rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_icon_rect.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_icon_rect.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	head.add_child(_icon_rect)
	var names := VBoxContainer.new()
	names.add_theme_constant_override(&"separation", 0)
	names.alignment = BoxContainer.ALIGNMENT_CENTER
	head.add_child(names)
	_name = Label.new()
	_name.custom_minimum_size.x = ILStyle.px(WIDTH - 90.0)
	_name.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_name.label_settings = ILStyle.title_settings(ILStyle.FONT + 1)
	names.add_child(_name)
	_sub = Label.new()
	_sub.add_theme_color_override(&"font_color", ILStyle.TEXT_DIM)
	_sub.add_theme_font_size_override(&"font_size", ILStyle.ipx(ILStyle.FONT_SMALL))
	names.add_child(_sub)
	var sep := Control.new()
	sep.custom_minimum_size = Vector2(0, ILStyle.px(6))
	sep.draw.connect(func() -> void:
		var y := sep.size.y * 0.5
		sep.draw_line(Vector2(0, y), Vector2(sep.size.x, y), ILStyle.LINE, ILStyle.px(1.0))
		ILStyle.draw_ornament(sep, Vector2(sep.size.x * 0.5, y), ILStyle.px(3.0)))
	v.add_child(sep)
	_desc = Label.new()
	_desc.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_desc.custom_minimum_size = Vector2(ILStyle.px(WIDTH - 26.0), 0)
	_desc.add_theme_color_override(&"font_color", ILStyle.TEXT)
	_desc.add_theme_font_size_override(&"font_size", ILStyle.ipx(ILStyle.FONT_SMALL + 1))
	v.add_child(_desc)
	_body = VBoxContainer.new()
	_body.add_theme_constant_override(&"separation", ILStyle.ipx(2))
	v.add_child(_body)
	_hint = Label.new()
	_hint.add_theme_color_override(&"font_color", ILStyle.TEXT_MUTE)
	_hint.add_theme_font_size_override(&"font_size", ILStyle.ipx(ILStyle.FONT_SMALL - 1))
	_hint.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_hint.custom_minimum_size = Vector2(ILStyle.px(WIDTH - 26.0), 0)
	v.add_child(_hint)


static func _box() -> StyleBoxFlat:
	var s := ILStyle.box(Color(ILStyle.BG_DEEP, 0.97), ILStyle.LINE_HI, 1.5, ILStyle.RADIUS, 12.0)
	s.shadow_color = Color(0, 0, 0, 0.5)
	s.shadow_size = ILStyle.ipx(10)
	return s


static func for_item(id: StringName, description := "", stats: Array = [], quality := -1, hint := "") -> ILTooltip:
	var t := ILTooltip.new()
	t.set_item(id, description, stats, quality, hint)
	return t


## stats: [["Label", "value"], ...] or [["Label", "value", Color]] for a coloured value.
func set_item(id: StringName, description := "", stats: Array = [], quality := -1, hint := "") -> void:
	var q := quality if quality >= 0 else ILIcons.quality_of(id)
	_icon_rect.texture = ILIcons.get_icon(id)
	_name.text = ILIcons.name_of(id)
	_name.label_settings = ILStyle.title_settings(ILStyle.FONT + 1, ILStyle.quality_color(q) if q > 0 else ILStyle.TEXT)
	var cat := ILIcons.category_of(id)
	_sub.text = "%s · %s" % [ILIconDB.CATEGORIES.get(cat, ""), ILStyle.QUALITY_RU[q]] if q > 0 else ILIconDB.CATEGORIES.get(cat, "")
	var border := (get_theme_stylebox(&"panel") as StyleBoxFlat)
	if border:
		border.border_color = ILStyle.quality_color(q) if q > 0 else ILStyle.LINE_HI
	_desc.text = description
	_desc.visible = description != ""
	for c in _body.get_children():
		c.queue_free()
	for row in stats:
		var h := HBoxContainer.new()
		var a := Label.new()
		a.text = str(row[0])
		a.add_theme_color_override(&"font_color", ILStyle.TEXT_DIM)
		a.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		a.add_theme_font_size_override(&"font_size", ILStyle.ipx(ILStyle.FONT_SMALL))
		var b := Label.new()
		b.text = str(row[1])
		b.add_theme_color_override(&"font_color", row[2] if row.size() > 2 else ILStyle.TEXT)
		b.add_theme_font_size_override(&"font_size", ILStyle.ipx(ILStyle.FONT_SMALL))
		h.add_child(a)
		h.add_child(b)
		_body.add_child(h)
	_body.visible = not stats.is_empty()
	_hint.text = hint
	_hint.visible = hint != ""
	reset_size()


## Places the tooltip next to `target` (global rect), inside the viewport.
func show_near(target: Rect2, margin := 8.0) -> void:
	show()
	reset_size()
	var vr := get_viewport_rect()
	var m := ILStyle.px(margin)
	var p := Vector2(target.get_center().x - size.x * 0.5, target.position.y - size.y - m)
	if p.y < m:
		p.y = target.end.y + m
	p.x = clampf(p.x, m, vr.size.x - size.x - m)
	p.y = clampf(p.y, m, vr.size.y - size.y - m)
	global_position = p
