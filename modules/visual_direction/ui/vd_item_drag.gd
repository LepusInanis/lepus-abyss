class_name VDItemDrag
extends Control
## The item under the finger while it is carried from slot to slot (TASK-ART-011). One per menu.
## The menu starts it from VDSlot.drag_requested and decides what a drop means:
##
##   slot.draggable = true
##   slot.drag_requested.connect(func(slot, pointer, pos): remember the item; drag.begin(slot, pointer, pos))
##   drag.moved.connect(func(pos): highlight what is under pos)
##   drag.dropped.connect(func(pos): move / assign / take)
##
## A long press lifts the item with a finger, a plain drag does with the mouse. While it is up no
## list scrolls by the finger (VDTouchScroll.hold); lists passed to `edges` scroll by themselves
## when the item is held near their top or bottom. Focus loss or a cancelled touch drops nothing.

signal moved(pos: Vector2)
signal dropped(pos: Vector2)
signal canceled

const LIFT := Vector2(0, -34)      ## the picture stays visible above the finger
const EDGE := 64.0

var edges: Array = []              ## ScrollContainers
var item := {}
var pos := Vector2.ZERO
var start := Vector2.ZERO
var _ptr := -1000


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_preset(Control.PRESET_FULL_RECT)
	z_index = 50


func is_active() -> bool:
	return _ptr != -1000


func begin(from: VDSlot, pointer: int, at: Vector2) -> void:
	if is_active() or from.item.is_empty():
		return
	item = from.item
	_ptr = pointer
	pos = at
	start = at
	VDTouchScroll.hold = true
	Input.vibrate_handheld(18)
	queue_redraw()


func _input(e: InputEvent) -> void:
	if not is_active() or e.device == InputEvent.DEVICE_ID_EMULATION:
		return
	if (e is InputEventScreenDrag and e.index == _ptr) or (e is InputEventMouseMotion and _ptr == -1):
		pos = e.position
		moved.emit(pos)
		queue_redraw()
		get_viewport().set_input_as_handled()
	elif (e is InputEventScreenTouch and e.index == _ptr or e is InputEventMouseButton and _ptr == -1 and e.button_index == MOUSE_BUTTON_LEFT) and not e.pressed:
		get_viewport().set_input_as_handled()
		var ok: bool = not e.canceled
		pos = e.position
		_stop()
		if ok:
			dropped.emit(pos)
		else:
			canceled.emit()


## True when the pointer has not left the place it was lifted at: a hold, not a move.
func stayed() -> bool:
	return pos.distance_to(start) < 14.0


func _stop() -> void:
	_ptr = -1000
	item = {}
	VDTouchScroll.hold = false
	queue_redraw()


func _process(delta: float) -> void:
	if not is_active():
		return
	for s: Variant in edges:
		if is_instance_valid(s) and (s as Control).is_visible_in_tree():
			var r := (s as ScrollContainer).get_global_rect()
			if r.has_point(pos):
				var up := clampf((r.position.y + EDGE - pos.y) / EDGE, 0.0, 1.0)
				var down := clampf((pos.y - r.end.y + EDGE) / EDGE, 0.0, 1.0)
				(s as ScrollContainer).scroll_vertical += int((down - up) * 640.0 * delta)


func _notification(what: int) -> void:
	if what == NOTIFICATION_EXIT_TREE or what == NOTIFICATION_APPLICATION_FOCUS_OUT or what == NOTIFICATION_WM_WINDOW_FOCUS_OUT:
		if is_active():
			_stop()
			canceled.emit()


func _draw() -> void:
	if item.is_empty():
		return
	var s := 76.0
	var at := pos + LIFT - Vector2(s, s) * 0.5
	draw_style_box(VDUI.box(Color(VDUI.PANEL_2, 0.92), 14, VDUI.ACCENT_HI, 2), Rect2(at, Vector2(s, s)))
	var t: Texture2D = item.get("icon")
	if t:
		draw_texture_rect(t, Rect2(at + Vector2(9, 7), Vector2(s - 18, s - 18)), false)
	if int(item.get("count", 1)) > 1:
		draw_string_outline(VDUI.font(true), at + Vector2(0, s - 7), str(int(item.count)), HORIZONTAL_ALIGNMENT_RIGHT, s - 8, 18, 6, Color(0, 0, 0, 0.9))
		draw_string(VDUI.font(true), at + Vector2(0, s - 7), str(int(item.count)), HORIZONTAL_ALIGNMENT_RIGHT, s - 8, 18, VDUI.TEXT)
