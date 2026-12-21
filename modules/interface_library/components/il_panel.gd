class_name ILPanel
extends PanelContainer
## Window panel with a title bar: Lepus ornament, title, optional close button.
##
##   var p := ILPanel.create("Сумка", &"action_bag")
##   p.content.add_child(my_grid)
##   p.closed.connect(p.hide)
##
## `content` is a VBoxContainer below the title. Panels use the shared theme (ILStyle.theme())
## when it is set on an ancestor; otherwise they apply it to themselves.

signal closed

var content: VBoxContainer
var title_label: Label
var close_button: Button
var _icon: TextureRect


static func create(title: String, icon_id: StringName = &"", closable := true) -> ILPanel:
	var p := ILPanel.new()
	p.set_title(title, icon_id)
	p.close_button.visible = closable
	return p


func _init() -> void:
	theme = ILStyle.theme()
	add_theme_stylebox_override(&"panel", ILStyle.panel_box(14.0))
	var v := VBoxContainer.new()
	v.add_theme_constant_override(&"separation", ILStyle.ipx(10))
	add_child(v)
	var bar := HBoxContainer.new()
	bar.add_theme_constant_override(&"separation", ILStyle.ipx(8))
	v.add_child(bar)
	_icon = TextureRect.new()
	_icon.custom_minimum_size = Vector2.ONE * ILStyle.px(30)
	_icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_icon.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	_icon.visible = false
	bar.add_child(_icon)
	title_label = Label.new()
	title_label.label_settings = ILStyle.title_settings()
	title_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	title_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	bar.add_child(title_label)
	close_button = Button.new()
	close_button.icon = ILIcons.action(&"close")
	close_button.expand_icon = true
	close_button.custom_minimum_size = Vector2.ONE * ILStyle.px(ILStyle.TOUCH_MIN - 4)
	close_button.add_theme_stylebox_override(&"normal", ILStyle.button_box(&"normal", &"ghost"))
	close_button.add_theme_stylebox_override(&"hover", ILStyle.button_box(&"hover"))
	close_button.add_theme_constant_override(&"icon_max_width", ILStyle.ipx(22))
	close_button.pressed.connect(func() -> void: closed.emit())
	close_button.tooltip_text = "Закрыть"
	bar.add_child(close_button)
	# hairline with the ornament under the title
	var line := Control.new()
	line.custom_minimum_size = Vector2(0, ILStyle.px(8))
	line.draw.connect(func() -> void:
		var y := line.size.y * 0.5
		line.draw_line(Vector2(0, y), Vector2(line.size.x, y), ILStyle.LINE, ILStyle.px(1.0))
		ILStyle.draw_ornament(line, Vector2(line.size.x * 0.5, y), ILStyle.px(4.0)))
	v.add_child(line)
	content = VBoxContainer.new()
	content.add_theme_constant_override(&"separation", ILStyle.ipx(8))
	content.size_flags_vertical = Control.SIZE_EXPAND_FILL
	v.add_child(content)


func set_title(title: String, icon_id: StringName = &"") -> void:
	title_label.text = title
	_icon.visible = icon_id != &""
	if icon_id != &"":
		_icon.texture = ILIcons.get_icon(icon_id)
