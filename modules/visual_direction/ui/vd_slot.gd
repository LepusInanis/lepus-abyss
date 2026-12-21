class_name VDSlot
extends Control
## Item slot (hotbar, inventory, equipment): icon, quality edge, stack count, durability bar right
## on the slot, selected ring. No permanent name labels (names live in the item card).

signal tapped(slot: VDSlot)
signal long_pressed(slot: VDSlot)

var item := {}            ## {id, icon: Texture2D, count, quality, durability, max_durability, name}
var selected := false
var highlight := false
var placeholder: Texture2D
var index := -1
var slot_size := VDUI.SLOT
var _down := -1.0
var _touch := -1


func _init(p_size := VDUI.SLOT) -> void:
	slot_size = p_size
	custom_minimum_size = Vector2(p_size, p_size)
	mouse_filter = Control.MOUSE_FILTER_STOP


func set_item(d: Dictionary) -> void:
	item = d
	queue_redraw()


## A scroller took the finger over (VDTouchScroll): this press is neither a tap nor a hold.
func _notification(what: int) -> void:
	if what == NOTIFICATION_SCROLL_BEGIN or what == NOTIFICATION_APPLICATION_FOCUS_OUT:
		_down = -1.0
		_touch = -1


func _process(delta: float) -> void:
	if _down >= 0.0:
		_down += delta
		if _down > 0.45:
			_down = -1.0
			long_pressed.emit(self)


func _gui_input(e: InputEvent) -> void:
	var pressed := false
	var released := false
	if e is InputEventScreenTouch:
		pressed = e.pressed and _touch < 0
		released = not e.pressed and e.index == _touch
		if pressed:
			_touch = e.index
		if released:
			_touch = -1
	elif e is InputEventMouseButton and e.button_index == MOUSE_BUTTON_LEFT and e.device != InputEvent.DEVICE_ID_EMULATION:
		pressed = e.pressed
		released = not e.pressed
	if pressed:
		_down = 0.0
		accept_event()
	elif released:
		if _down >= 0.0:
			tapped.emit(self)
		_down = -1.0
		accept_event()


func _draw() -> void:
	var r := Rect2(Vector2.ZERO, size)
	var q := int(item.get("quality", 0))
	var bg := VDUI.GLASS_HI if selected else VDUI.GLASS
	draw_style_box(VDUI.box(bg, 10, VDUI.ACCENT_HI if selected else VDUI.RIM, 2 if selected else 1), r)
	if not item.is_empty() and q > 0:
		var qc := VDUI.quality_color(q)
		draw_line(Vector2(9, size.y - 2), Vector2(size.x - 9, size.y - 2), Color(qc, 0.9), 2.0)
		draw_rect(Rect2(3, 3, 5, 5), qc)
	var tex: Texture2D = item.get("icon", null) if not item.is_empty() else placeholder
	if tex:
		var pad := size.x * 0.13
		var col := Color.WHITE if not item.is_empty() else Color(1, 1, 1, 0.22)
		draw_texture_rect(tex, Rect2(Vector2(pad, pad * 0.8), size - Vector2(pad * 2, pad * 2)), false, col)
	if item.is_empty():
		return
	var f := VDUI.font(true)
	var count := int(item.get("count", 1))
	if count > 1:
		var s := str(count)
		var w := f.get_string_size(s, HORIZONTAL_ALIGNMENT_LEFT, -1, 13).x
		draw_string_outline(f, Vector2(size.x - w - 5, size.y - 7), s, HORIZONTAL_ALIGNMENT_LEFT, -1, 13, 4, Color(0, 0, 0, 0.8))
		draw_string(f, Vector2(size.x - w - 5, size.y - 7), s, HORIZONTAL_ALIGNMENT_LEFT, -1, 13, VDUI.TEXT)
	var mx := float(item.get("max_durability", 0))
	if mx > 0.0:
		var k := clampf(float(item.get("durability", mx)) / mx, 0.0, 1.0)
		var c := VDUI.BAD.lerp(VDUI.STAMINA, smoothstep(0.1, 0.45, k)).lerp(VDUI.GOOD, smoothstep(0.45, 0.8, k))
		var bw := size.x - 14.0
		draw_rect(Rect2(7, size.y - 9, bw, 4), Color(0, 0, 0, 0.55))
		draw_rect(Rect2(7, size.y - 9, bw * k, 4), c)
	if highlight:
		draw_style_box(VDUI.box(Color(0, 0, 0, 0), 10, VDUI.GOLD, 2), r.grow(2))
