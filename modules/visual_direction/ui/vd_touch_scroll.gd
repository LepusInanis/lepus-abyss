class_name VDTouchScroll
extends Node
## Touch scrolling for ANY scrollable control (TASK-ART-011): swipe anywhere over the area, also
## when the finger starts on a button, slot or card; inertia; vertical, horizontal or both; mouse
## drag; the wheel and the scroll bar keep working as an extra.
##
##   VDTouchScroll.attach(scroll)      one ScrollContainer / RichTextLabel / ItemList / Tree
##   VDTouchScroll.watch(menu_root)    every one below a node, now and created later
##
## How a tap is told from a swipe: nothing happens until the pointer has moved DEADZONE px. If the
## movement then follows an axis this control can scroll, the control claims the pointer: whatever
## was pressed under the finger is cancelled (NOTIFICATION_SCROLL_BEGIN: Godot buttons drop the
## press, VDSlot and other custom widgets do the same), so a swipe never selects or presses. If it
## goes across (a horizontal swipe in a vertical list), the pointer is left to someone else, e.g.
## an outer scroller. A touch that stops a running list is not a tap either.
## Multitouch: one finger scrolls; other fingers are ignored by this control and work elsewhere.
## A widget that owns the gesture itself (item being dragged, slider, text field) keeps it:
## members of group NO_SCROLL, Range, LineEdit and TextEdit, or VDTouchScroll.hold = true.

const DEADZONE := 10.0
const NO_SCROLL := &"vd_no_scroll"
const MOUSE_DRAG := &"vd_mouse_drag"   ## the mouse carries this (VDSlot items); fingers still scroll over it
const FRICTION := 3.6            ## 1/s, exponential slow-down of the fling
const STOP_SPEED := 18.0         ## px/s
const MAX_SPEED := 5200.0
const SAMPLE_MS := 90            ## fling speed is measured over the last part of the swipe
const MOUSE := -10               ## pointer id of the mouse

static var hold := false         ## true while an item is dragged: no scroller may claim
static var _owner := {}          ## pointer id -> VDTouchScroll that claimed it

var target: Control
var velocity := Vector2.ZERO
var dragging := false

var _ptr := -1000
var _start := Vector2.ZERO
var _last := Vector2.ZERO
var _rest := Vector2.ZERO        ## fractions the integer scroll bars cannot take
var _samples: Array = []         ## [[ms, position]]
var _was_flinging := false


static func attach(c: Control) -> VDTouchScroll:
	for n in c.get_children(true):
		if n is VDTouchScroll:
			return n
	var s := VDTouchScroll.new()
	s.name = "VDTouchScroll"
	s.target = c
	if c is ScrollContainer:
		(c as ScrollContainer).scroll_deadzone = 1 << 20   # the built-in drag never starts: one owner
	c.add_child(s, false, Node.INTERNAL_MODE_BACK)
	return s


static func supports(n: Node) -> bool:
	return n is ScrollContainer or n is RichTextLabel or n is ItemList or n is Tree


## Attaches to every scrollable control below `root`, now and whenever one is added.
static func watch(root: Node) -> void:
	for n in root.find_children("*", "Control", true, false):
		if supports(n):
			attach(n)
	var tree := root.get_tree()
	var on_add := func(n: Node) -> void:
		if supports(n) and (n == root or root.is_ancestor_of(n)):
			_attach_id.call_deferred(n.get_instance_id())   # it may be freed in the same frame
	tree.node_added.connect(on_add)
	root.tree_exiting.connect(func() -> void:
		if tree.node_added.is_connected(on_add):
			tree.node_added.disconnect(on_add), CONNECT_ONE_SHOT)


func _bars() -> Array:
	return [target.call(&"get_h_scroll_bar") if target.has_method(&"get_h_scroll_bar") else null,
		target.call(&"get_v_scroll_bar") if target.has_method(&"get_v_scroll_bar") else null]


## Pixels this control can scroll on each axis (0 = that axis does not scroll).
func range_px() -> Vector2:
	var b := _bars()
	var r := Vector2.ZERO
	if b[0] and not (target is ScrollContainer and (target as ScrollContainer).horizontal_scroll_mode == ScrollContainer.SCROLL_MODE_DISABLED):
		r.x = maxf(b[0].max_value - b[0].page - b[0].min_value, 0.0)
	if b[1] and not (target is ScrollContainer and (target as ScrollContainer).vertical_scroll_mode == ScrollContainer.SCROLL_MODE_DISABLED):
		r.y = maxf(b[1].max_value - b[1].page - b[1].min_value, 0.0)
	return r


func position_px() -> Vector2:
	var b := _bars()
	return Vector2(b[0].value if b[0] else 0.0, b[1].value if b[1] else 0.0)


## Scrolls by a pointer movement; returns the part that did not fit (an edge was reached).
func scroll_by(d: Vector2) -> Vector2:
	var b := _bars()
	var r := range_px()
	var left := Vector2.ZERO
	_rest += d
	for i in 2:
		if r[i] <= 0.0:
			_rest[i] = 0.0
			continue
		var whole := roundf(_rest[i])
		_rest[i] -= whole
		var want: float = b[i].value - whole
		var top: float = b[i].max_value - b[i].page
		b[i].value = clampf(want, b[i].min_value, top)
		left[i] = want - clampf(want, b[i].min_value, top)
	return left


func _input(e: InputEvent) -> void:
	if target == null or not target.is_visible_in_tree():
		_release()
		return
	if e is InputEventScreenTouch:
		if e.pressed:
			_press(e.index, e.position)
		elif e.index == _ptr:
			_end(e.canceled)
	elif e is InputEventScreenDrag:
		if e.index == _ptr:
			_move(e.position)
	elif e is InputEventMouseButton and e.device != InputEvent.DEVICE_ID_EMULATION:
		if e.button_index == MOUSE_BUTTON_LEFT:
			if e.pressed:
				_press(MOUSE, e.position)
			elif _ptr == MOUSE:
				_end(e.canceled)
		elif e.pressed and _inside(e.position):
			velocity = Vector2.ZERO   # wheel: the control scrolls itself
	elif e is InputEventMouseMotion and e.device != InputEvent.DEVICE_ID_EMULATION and _ptr == MOUSE:
		if (e.button_mask & MOUSE_BUTTON_MASK_LEFT) == 0:
			_end(true)     # released outside the window
		else:
			_move(e.position)


func _inside(p: Vector2) -> bool:
	return Rect2(Vector2.ZERO, target.size).has_point(target.get_global_transform_with_canvas().affine_inverse() * p)


func _press(id: int, p: Vector2) -> void:
	if _ptr != -1000 or not _inside(p):
		return
	var top := topmost(target.get_viewport(), p)
	if top == null or not (top == target or target.is_ancestor_of(top)):
		return    # covered by a popup or another panel
	_was_flinging = velocity.length() > 60.0
	velocity = Vector2.ZERO
	var n: Node = top
	while n and n != target:
		if n is Range or n is LineEdit or n is TextEdit or n.is_in_group(NO_SCROLL) or (id == MOUSE and n.is_in_group(MOUSE_DRAG)):
			return
		n = n.get_parent()
	if range_px() == Vector2.ZERO:
		return
	_ptr = id
	_start = p
	_last = p
	_rest = Vector2.ZERO
	_samples = [[Time.get_ticks_msec(), p]]
	if _was_flinging:
		_claim()      # this touch only stops the list: nothing below may see it as a press
		target.get_viewport().set_input_as_handled()


func _move(p: Vector2) -> void:
	if hold or (_owner.has(_ptr) and _owner[_ptr] != self):
		_release()
		return
	if not dragging:
		var d := p - _start
		if d.length() < DEADZONE:
			return
		var r := range_px()
		var ax := 0 if absf(d.x) > absf(d.y) else 1
		if r[ax] <= 0.0:
			_release()    # across the scroll direction: not ours
			return
		_claim()
		_last = _start + d.normalized() * DEADZONE   # no jump when the drag starts
	var s := _local_scale()
	scroll_by((p - _last) / s)
	_last = p
	_samples.append([Time.get_ticks_msec(), p])
	while _samples.size() > 2 and _samples[-1][0] - _samples[0][0] > SAMPLE_MS:
		_samples.pop_front()
	get_viewport().set_input_as_handled()


func _claim() -> void:
	dragging = true
	_owner[_ptr] = self
	target.propagate_notification(Control.NOTIFICATION_SCROLL_BEGIN)


func _end(canceled: bool) -> void:
	if dragging and not canceled and _samples.size() > 1:
		var now := Time.get_ticks_msec()
		var dt: float = (now - _samples[0][0]) / 1000.0
		# a finger that rested before lifting does not throw the list
		if now - _samples[-1][0] < 60 and dt > 0.0:
			velocity = ((_samples[-1][1] - _samples[0][1]) / maxf(dt, 0.016) / _local_scale()).limit_length(MAX_SPEED)
			var r := range_px()
			velocity = Vector2(velocity.x if r.x > 0.0 else 0.0, velocity.y if r.y > 0.0 else 0.0)
	_release()


func _release() -> void:
	if _ptr == -1000:
		return
	if dragging:
		target.propagate_notification(Control.NOTIFICATION_SCROLL_END)
	if _owner.get(_ptr) == self:
		_owner.erase(_ptr)
	dragging = false
	_ptr = -1000
	_samples.clear()


func _local_scale() -> float:
	return maxf(target.get_global_transform_with_canvas().get_scale().x, 0.01)


func _process(delta: float) -> void:
	if velocity == Vector2.ZERO or dragging:
		return
	var left := scroll_by(velocity * delta)
	velocity *= exp(-FRICTION * delta)
	for i in 2:
		if left[i] != 0.0:
			velocity[i] = 0.0
	if velocity.length() < STOP_SPEED:
		velocity = Vector2.ZERO


func _notification(what: int) -> void:
	if what == NOTIFICATION_EXIT_TREE or what == NOTIFICATION_APPLICATION_FOCUS_OUT or what == NOTIFICATION_WM_WINDOW_FOCUS_OUT:
		velocity = Vector2.ZERO
		if what == NOTIFICATION_EXIT_TREE:
			if _owner.get(_ptr) == self:
				_owner.erase(_ptr)
			_ptr = -1000
			dragging = false
		else:
			_release()


## The topmost visible control under a screen point that takes pointer input (canvas layers, draw
## order, clipping); null if none.
static func topmost(vp: Viewport, p: Vector2) -> Control:
	var best: Array = [null, -1000000]
	_find_top(vp, p, 0, best)
	return best[0]


static func _find_top(n: Node, p: Vector2, layer: int, best: Array) -> void:
	for c in n.get_children(true):
		if c is Viewport or c is Window:
			continue
		if c is CanvasLayer:
			if (c as CanvasLayer).visible:
				_find_top(c, p, (c as CanvasLayer).layer, best)
			continue
		if c is CanvasItem and not (c as CanvasItem).visible:
			continue
		if c is Control:
			var k := c as Control
			var inside := Rect2(Vector2.ZERO, k.size).has_point(k.get_global_transform_with_canvas().affine_inverse() * p)
			if inside and k.mouse_filter != Control.MOUSE_FILTER_IGNORE and layer >= best[1]:
				best[0] = k
				best[1] = layer
			if not inside and (k.clip_contents or k is ScrollContainer):
				continue
		_find_top(c, p, layer, best)


static func _attach_id(id: int) -> void:
	var n := instance_from_id(id) as Node
	if n and n.is_inside_tree():
		attach(n)
