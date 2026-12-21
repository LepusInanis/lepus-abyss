class_name ILToast
extends VBoxContainer
## Short notifications stacked at a screen edge: picked-up items, XP gains, hints.
##
##   var toasts := ILToast.new(); hud.add_child(toasts)       # anchors to the top-right corner
##   toasts.item(&"wood", 3)                                  # "+3 Дерево" with the icon
##   toasts.message("Новый рецепт: Брус", &"action_recipes", ILStyle.GOLD)
##
## Identical item toasts that arrive while one is visible are merged (+3, +5 ...), so
## chopping a tree does not flood the screen. At most `max_visible` rows.

@export var max_visible := 4
@export var lifetime := 2.6

var _rows: Array[Dictionary] = []


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	alignment = BoxContainer.ALIGNMENT_BEGIN
	add_theme_constant_override(&"separation", ILStyle.ipx(6))


func _ready() -> void:
	if get_parent() is Control and anchor_left == 0.0 and anchor_right == 0.0:
		set_anchors_preset(Control.PRESET_TOP_RIGHT)
		grow_horizontal = Control.GROW_DIRECTION_BEGIN
		position += Vector2(-ILStyle.px(16), ILStyle.px(16))


func item(id: StringName, amount := 1) -> void:
	for r in _rows:
		if r.id == id and is_instance_valid(r.node):
			r.amount += amount
			(r.label as Label).text = "%+d %s" % [r.amount, ILIcons.name_of(id)]
			r.t = 0.0
			return
	_add(id, "%+d %s" % [amount, ILIcons.name_of(id)], ILIcons.get_icon(id), ILStyle.quality_color(ILIcons.quality_of(id)), amount)


func message(text: String, icon_id: StringName = &"", accent := ILStyle.ACCENT) -> void:
	_add(&"", text, ILIcons.get_icon(icon_id) if icon_id != &"" else null, accent, 0)


func _add(id: StringName, text: String, icon: Texture2D, accent: Color, amount: int) -> void:
	var row := PanelContainer.new()
	var box := ILStyle.box(Color(ILStyle.BG_DEEP, 0.92), Color.TRANSPARENT, 0.0, ILStyle.RADIUS_SMALL, 6.0)
	box.border_width_left = ILStyle.ipx(3)
	box.border_color = accent
	box.content_margin_left = ILStyle.px(10)
	box.content_margin_right = ILStyle.px(12)
	row.add_theme_stylebox_override(&"panel", box)
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var h := HBoxContainer.new()
	h.add_theme_constant_override(&"separation", ILStyle.ipx(8))
	row.add_child(h)
	if icon:
		var tr := TextureRect.new()
		tr.texture = icon
		tr.custom_minimum_size = Vector2.ONE * ILStyle.px(28)
		tr.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		tr.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		tr.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
		h.add_child(tr)
	var l := Label.new()
	l.text = text
	l.add_theme_color_override(&"font_color", ILStyle.TEXT)
	l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	h.add_child(l)
	add_child(row)
	row.modulate.a = 0.0
	_rows.append({"id": id, "node": row, "label": l, "t": 0.0, "amount": amount})
	while _rows.size() > max_visible:
		var old: Dictionary = _rows.pop_front()
		if is_instance_valid(old.node):
			old.node.queue_free()
	set_process(true)


func _process(delta: float) -> void:
	var alive: Array[Dictionary] = []
	for r in _rows:
		if not is_instance_valid(r.node):
			continue
		r.t += delta
		var n: Control = r.node
		n.modulate.a = clampf(r.t * 6.0, 0.0, 1.0) * clampf((lifetime - r.t) * 2.5, 0.0, 1.0)
		if r.t >= lifetime:
			n.queue_free()
		else:
			alive.append(r)
	_rows = alive
	if _rows.is_empty():
		set_process(false)
