class_name ILSlot
extends Control
## Inventory / hotbar / equipment slot.
##
##   var s := ILSlot.new()
##   s.set_item(&"wood", 12)                      # quality from the icon registry
##   s.set_item(&"tool_axe_2", 1, 2, 0.7)         # quality 2 (rare), durability 70 %
##   s.pressed.connect(func(slot): ...)           # tap / click
##   s.long_pressed.connect(...)                  # touch hold 0.45 s: show the tooltip
##
## Drag & drop between slots is built in (drag_enabled): `dropped(from, to)` is emitted on
## the target slot; moving the data is up to the game.

signal pressed(slot: ILSlot)
signal long_pressed(slot: ILSlot)
signal dropped(from_slot: ILSlot, to_slot: ILSlot)

const HOLD_TIME := 0.45

@export var item_id: StringName = &""
@export var count := 0
@export var quality := -1          ## -1 = default quality of the item; 0..4 see ILStyle.QUALITY
@export_range(-1.0, 1.0) var durability := -1.0  ## -1 hides the bar
@export var selected := false: set = set_selected
@export var locked := false
@export var hotkey := ""           ## small label in the top-left corner ("1".."8")
@export var placeholder: StringName = &""  ## ghost icon for an empty equipment slot
@export var drag_enabled := true
@export var side := ILStyle.SLOT

var is_new := false                ## pulsing highlight until the slot is touched
var _icon: Texture2D
var _ghost: Texture2D
var _press := 0.0
var _hold := -1.0
var _flash := 0.0
var _hover := false


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_STOP
	focus_mode = Control.FOCUS_ALL
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS


func _ready() -> void:
	custom_minimum_size = Vector2.ONE * ILStyle.px(side)
	mouse_entered.connect(func() -> void: _hover = true; queue_redraw())
	mouse_exited.connect(func() -> void: _hover = false; queue_redraw())
	if item_id != &"":
		set_item(item_id, count, quality, durability)
	if placeholder != &"":
		_ghost = ILIcons.get_icon(placeholder)


func set_item(id: StringName, p_count := 1, p_quality := -1, p_durability := -1.0) -> void:
	var changed := id != item_id
	item_id = id
	count = p_count
	quality = p_quality
	durability = p_durability
	_icon = ILIcons.get_icon(id) if id != &"" else null
	if changed and id != &"":
		_flash = 1.0
		set_process(true)
	tooltip_text = ILIcons.name_of(id) if id != &"" else ""
	queue_redraw()


func clear() -> void:
	set_item(&"", 0)


func is_empty() -> bool:
	return item_id == &""


func get_quality() -> int:
	if item_id == &"":
		return 0
	return quality if quality >= 0 else ILIcons.quality_of(item_id)


func set_selected(v: bool) -> void:
	selected = v
	queue_redraw()


func set_placeholder(id: StringName) -> void:
	placeholder = id
	_ghost = ILIcons.get_icon(id) if id != &"" else null
	queue_redraw()


func _gui_input(e: InputEvent) -> void:
	if locked:
		return
	var down := false
	var up := false
	if e is InputEventMouseButton and (e as InputEventMouseButton).button_index == MOUSE_BUTTON_LEFT:
		down = e.pressed
		up = not e.pressed
	elif e is InputEventScreenTouch:
		down = e.pressed
		up = not e.pressed
	if down:
		_press = 1.0
		_hold = 0.0
		set_process(true)
		is_new = false
	elif up and _hold >= 0.0:
		var was_hold := _hold >= HOLD_TIME
		_hold = -1.0
		if not was_hold and get_global_rect().has_point(get_global_mouse_position()):
			pressed.emit(self)
	if e is InputEventKey and e.pressed and (e as InputEventKey).keycode in [KEY_ENTER, KEY_SPACE]:
		pressed.emit(self)
		accept_event()


func _process(delta: float) -> void:
	var busy := false
	if _hold >= 0.0:
		_hold += delta
		if _hold >= HOLD_TIME and _hold - delta < HOLD_TIME:
			long_pressed.emit(self)
			_press = 0.0
		busy = true
	if _press > 0.0 and _hold < 0.0:
		_press = maxf(0.0, _press - delta * 6.0)
		busy = true
	if _flash > 0.0:
		_flash = maxf(0.0, _flash - delta * 1.8)
		busy = true
	if is_new:
		busy = true
	queue_redraw()
	if not busy:
		set_process(false)


func _draw() -> void:
	var r := Rect2(Vector2.ZERO, size)
	var q := get_quality()
	var qc := ILStyle.quality_color(q)
	var rad := ILStyle.px(ILStyle.RADIUS)
	# body
	var body := StyleBoxFlat.new()
	body.bg_color = ILStyle.PANEL_HI if _hover else ILStyle.PANEL
	body.set_corner_radius_all(int(rad))
	body.anti_aliasing = true
	var frame_col := ILStyle.LINE
	var frame_w := 1.5
	if not is_empty() and q > 0:
		frame_col = qc
		frame_w = 2.0
	if selected:
		frame_col = ILStyle.ACCENT_HI
		frame_w = 3.0
	body.border_color = frame_col
	body.set_border_width_all(int(ILStyle.px(frame_w)))
	if selected:
		body.shadow_color = Color(ILStyle.ACCENT, 0.55)
		body.shadow_size = int(ILStyle.px(8))
	draw_style_box(body, r)
	# inner vignette: darker bottom gives depth without textures
	var inner := r.grow(-ILStyle.px(frame_w + 1.0))
	draw_rect(Rect2(inner.position + Vector2(0, inner.size.y * 0.55), Vector2(inner.size.x, inner.size.y * 0.45)), Color(0, 0, 0, 0.12))
	# quality glow in the corners (uncommon and better)
	if not is_empty() and q > 0:
		var g := ILStyle.px(10)
		for c in [inner.position, inner.position + Vector2(inner.size.x, 0), inner.end, inner.position + Vector2(0, inner.size.y)]:
			draw_circle(c, g, Color(qc, 0.10 + 0.05 * q))
		if q >= 3:
			ILStyle.draw_ornament(self, Vector2(r.size.x * 0.5, ILStyle.px(3)), ILStyle.px(3), qc)
	# icon
	var pad := ILStyle.px(5) + _press * r.size.x * 0.04
	var ir := r.grow(-pad)
	if _icon != null:
		var a := 0.45 if locked else 1.0
		draw_texture_rect(_icon, ir, false, Color(1, 1, 1, a))
	elif _ghost != null:
		draw_texture_rect(_ghost, ir.grow(-ILStyle.px(4)), false, Color(1, 1, 1, 0.16))
	# count
	if count > 1:
		var font := get_theme_default_font()
		var fs := ILStyle.ipx(ILStyle.FONT_SMALL + 1)
		var txt := str(count) if count < 10000 else "%dk" % (count / 1000)
		var tw := font.get_string_size(txt, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x
		var p := Vector2(r.size.x - tw - ILStyle.px(6), r.size.y - ILStyle.px(9.0 if durability >= 0.0 else 6.0))
		draw_string_outline(font, p, txt, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, ILStyle.ipx(4), ILStyle.INK)
		draw_string(font, p, txt, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, ILStyle.TEXT)
	# durability
	if durability >= 0.0 and not is_empty():
		var bw := r.size.x - ILStyle.px(14)
		var br := Rect2(Vector2(ILStyle.px(7), r.size.y - ILStyle.px(7)), Vector2(bw, ILStyle.px(3.5)))
		draw_rect(br, ILStyle.INK)
		var dc := ILStyle.GOOD if durability > 0.5 else (ILStyle.GOLD if durability > 0.2 else ILStyle.BAD)
		draw_rect(Rect2(br.position, Vector2(bw * clampf(durability, 0.0, 1.0), br.size.y)), dc)
	# hotkey
	if hotkey != "":
		var font := get_theme_default_font()
		var fs := ILStyle.ipx(11)
		var p := Vector2(ILStyle.px(5), ILStyle.px(14))
		draw_string_outline(font, p, hotkey, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, ILStyle.ipx(3), ILStyle.INK)
		draw_string(font, p, hotkey, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, ILStyle.TEXT_DIM)
	# lock
	if locked:
		var lk := ILIcons.action(&"lock")
		var s := r.size.x * 0.42
		draw_texture_rect(lk, Rect2(r.get_center() - Vector2(s, s) * 0.5, Vector2(s, s)), false, Color(1, 1, 1, 0.85))
	# hold progress (touch): a ring that fills while the finger rests on the slot
	if _hold > 0.08 and _hold < HOLD_TIME:
		var k := (_hold - 0.08) / (HOLD_TIME - 0.08)
		draw_arc(r.get_center(), r.size.x * 0.42, -PI * 0.5, -PI * 0.5 + TAU * k, 32, Color(ILStyle.ACCENT_HI, 0.9), ILStyle.px(3), true)
	# new item / just changed flash
	var glow := _flash
	if is_new:
		glow = maxf(glow, 0.35 + 0.25 * sin(Time.get_ticks_msec() * 0.006))
	if glow > 0.0:
		var hl := StyleBoxFlat.new()
		hl.draw_center = false
		hl.border_color = Color(ILStyle.WHITE, glow * 0.8)
		hl.set_border_width_all(int(ILStyle.px(2)))
		hl.set_corner_radius_all(int(rad))
		hl.anti_aliasing = true
		draw_style_box(hl, r)


# --- drag & drop ---------------------------------------------------------------------------

func _get_drag_data(_at: Vector2) -> Variant:
	if not drag_enabled or locked or is_empty():
		return null
	_hold = -1.0
	var prev := TextureRect.new()
	prev.texture = _icon
	prev.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	prev.size = size * 0.9
	prev.position = -prev.size * 0.5
	prev.modulate = Color(1, 1, 1, 0.85)
	var holder := Control.new()
	holder.add_child(prev)
	set_drag_preview(holder)
	return {"il_slot": self, "item": item_id, "count": count}


func _can_drop_data(_at: Vector2, data: Variant) -> bool:
	return drag_enabled and not locked and data is Dictionary and (data as Dictionary).has("il_slot") and data.il_slot != self


func _drop_data(_at: Vector2, data: Variant) -> void:
	dropped.emit(data.il_slot, self)
