extends Node
# Track a single pointer for a whole gesture, even when it leaves a button.
const DEAD_ZONE := 10.0
var area: Control
var bar: VScrollBar
var finger := -2
var origin := Vector2.ZERO
var last := Vector2.ZERO
var start := 0.0
var velocity := 0.0
var dragging := false
var last_ms := 0
var pressed: Button
var slider: HSlider

func _ready() -> void:
	area = get_parent()
	bar = area.get_v_scroll_bar()
	set_process(false)

func _process(dt: float) -> void:
	var previous := bar.value
	bar.value += velocity * minf(dt,0.05)
	velocity *= exp(-6.5*dt)
	if absf(velocity)<12 or bar.value==previous:
		set_process(false)

func hit(p: Vector2) -> Button:
	for node: Button in area.find_children("*","Button",true,false):
		if node.is_visible_in_tree() and not node.disabled and node.get_global_rect().has_point(p):
			return node
	return null

func hit_slider(p: Vector2) -> HSlider:
	for node: HSlider in area.find_children("*","HSlider",true,false):
		if node.editable and node.is_visible_in_tree() and node.get_global_rect().has_point(p):
			return node
	return null

func _input(e: InputEvent) -> void:
	if not area.is_visible_in_tree():
		finger = -2
		return
	var mouse := e is InputEventMouseButton or e is InputEventMouseMotion
	if not mouse and not (e is InputEventScreenTouch or e is InputEventScreenDrag):
		return
	if e is InputEventMouseButton and e.button_index!=MOUSE_BUTTON_LEFT:
		if area.get_global_rect().has_point(e.position):
			set_process(false)
		return
	var id: int = -1 if mouse else e.index
	var p: Vector2 = e.position
	var motion := e is InputEventScreenDrag or e is InputEventMouseMotion
	var now := Time.get_ticks_msec()
	if finger==-2:
		if motion or not e.pressed or not area.get_global_rect().has_point(p):
			return
		if bar.is_visible_in_tree() and bar.get_global_rect().has_point(p):
			return
		set_process(false)
		finger = id
		origin = p
		start = bar.value
		last = p
		last_ms = now
		velocity = 0
		dragging = false
		slider = hit_slider(p)
		pressed = hit(p) if not slider else null
	get_viewport().set_input_as_handled()
	if finger!=id:
		return
	# Capture a slider for the entire gesture, including the release outside
	# the scroll area. Do not forward a second emulated mouse event.
	if is_instance_valid(slider):
		if not (e is InputEventScreenTouch and e.canceled):
			var rect := slider.get_global_rect()
			var ratio := clampf((p.x-rect.position.x)/rect.size.x,0,1)
			slider.ratio = 1.0-ratio if slider.is_layout_rtl() else ratio
		if not motion and not e.pressed:
			finger = -2
			slider = null
		return
	dragging = dragging or origin.distance_to(p)>DEAD_ZONE
	if dragging:
		bar.value = start + origin.y - p.y
		if motion:
			var speed := (last.y-p.y)*1000.0/maxi(8,now-last_ms)
			velocity = lerpf(velocity,clampf(speed,-2600,2600),0.55)
			last = p
			last_ms = now
	if not motion and not e.pressed:
		finger = -2
		if e is InputEventScreenTouch and e.canceled:
			return
		if dragging:
			set_process(now-last_ms < 100)
		elif is_instance_valid(pressed) and hit(p)==pressed and area.get_global_rect().has_point(p):
			pressed.pressed.emit()
