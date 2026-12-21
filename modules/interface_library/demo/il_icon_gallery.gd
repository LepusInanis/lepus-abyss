extends Control
## Gallery of every icon: category tabs, icon size 32..128 to check readability on a phone,
## three backgrounds (interface, light, game-like), id and name under each icon.
## Tap an icon to copy its id to the clipboard.

const SIZES := [32, 40, 48, 64, 96, 128]
const BACKS := [Color("1c1824"), Color("d9d4e0"), Color("4f6a3a")]

var icon_size := 64
var back := 0
var category: StringName = &""
var grid: HFlowContainer
var info: Label
var bg: ColorRect
var tabs: TabBar


func _ready() -> void:
	theme = ILStyle.theme()
	set_anchors_preset(Control.PRESET_FULL_RECT)
	bg = ColorRect.new()
	bg.color = BACKS[0]
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(bg)
	var v := VBoxContainer.new()
	v.set_anchors_preset(Control.PRESET_FULL_RECT)
	v.offset_left = ILStyle.px(12)
	v.offset_right = -ILStyle.px(12)
	v.offset_top = ILStyle.px(8)
	v.offset_bottom = -ILStyle.px(8)
	add_child(v)
	var top := HBoxContainer.new()
	top.add_theme_constant_override(&"separation", ILStyle.ipx(8))
	v.add_child(top)
	var title := Label.new()
	title.text = "Иконки Lepus: Abyss"
	title.label_settings = ILStyle.title_settings()
	top.add_child(title)
	info = Label.new()
	info.add_theme_color_override(&"font_color", ILStyle.TEXT_DIM)
	info.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	top.add_child(info)
	for s in SIZES:
		var b := Button.new()
		b.text = str(s)
		b.custom_minimum_size = Vector2(ILStyle.px(48), ILStyle.px(40))
		b.pressed.connect(set_icon_size.bind(s))
		top.add_child(b)
	var bb := Button.new()
	bb.text = "Фон"
	bb.custom_minimum_size.y = ILStyle.px(40)
	bb.pressed.connect(func() -> void: back = (back + 1) % BACKS.size(); bg.color = BACKS[back]; _fill())
	top.add_child(bb)
	tabs = TabBar.new()
	tabs.add_tab("Все")
	for c: StringName in ILIconDB.CATEGORIES:
		tabs.add_tab(ILIconDB.CATEGORIES[c])
	tabs.tab_changed.connect(func(i: int) -> void:
		category = &"" if i == 0 else ILIcons.categories()[i - 1]
		_fill())
	tabs.clip_tabs = false
	var tscroll := ScrollContainer.new()
	tscroll.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	tscroll.custom_minimum_size.y = ILStyle.px(46)
	tscroll.add_child(tabs)
	v.add_child(tscroll)
	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	v.add_child(scroll)
	grid = HFlowContainer.new()
	grid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	grid.add_theme_constant_override(&"h_separation", ILStyle.ipx(6))
	grid.add_theme_constant_override(&"v_separation", ILStyle.ipx(6))
	scroll.add_child(grid)
	_fill()


func set_icon_size(s: int) -> void:
	icon_size = s
	_fill()


func _fill() -> void:
	for c in grid.get_children():
		c.queue_free()
	var ids := ILIcons.list(category)
	var shown := 0
	var light := back == 1
	for id in ids:
		var tex := ILIcons.get_icon(id)
		var cell := VBoxContainer.new()
		cell.add_theme_constant_override(&"separation", 0)
		cell.custom_minimum_size.x = maxf(icon_size, ILStyle.px(84))
		var tr := TextureRect.new()
		tr.texture = tex
		tr.custom_minimum_size = Vector2.ONE * icon_size
		tr.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		tr.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		tr.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
		tr.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		tr.tooltip_text = "%s\n%s" % [ILIcons.name_of(id), id]
		tr.mouse_filter = Control.MOUSE_FILTER_STOP
		tr.gui_input.connect(func(e: InputEvent) -> void:
			if (e is InputEventMouseButton or e is InputEventScreenTouch) and e.pressed:
				DisplayServer.clipboard_set(String(id))
				info.text = "Скопировано: %s" % id)
		cell.add_child(tr)
		if ILIcons.resolve(id) != ILIcons.UNKNOWN and tex != ILIcons.get_icon(ILIcons.UNKNOWN):
			shown += 1
		var l := Label.new()
		l.text = ILIcons.name_of(id)
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		l.add_theme_font_size_override(&"font_size", ILStyle.ipx(11))
		l.add_theme_color_override(&"font_color", ILStyle.INK if light else ILStyle.TEXT_DIM)
		l.add_theme_constant_override(&"shadow_offset_y", 0)
		l.custom_minimum_size.x = cell.custom_minimum_size.x
		l.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
		cell.add_child(l)
		grid.add_child(cell)
	info.text = "  %d иконок, %d px" % [shown, icon_size]
