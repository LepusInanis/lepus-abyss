class_name VDHudEditor
extends Control
## Moves and resizes the HUD elements over the running game (TASK-ART-011). Panel contract of the
## app: `closed`, setup(app) with app.hud (VDHud) and app.save_hud_layout(Dictionary).
## Drag an element; the bar changes the size of the selected one or, with nothing selected, of the
## whole HUD. "Отмена" and Android back restore the layout the editor was opened with.

signal closed

var allows_movement := true   ## keeps the world and the HUD on screen
var full_hud := true
var app: Node
var hud: VDHud
var selected: StringName = &""
var _before := {}
var _saved := false
var _drag := -1000
var _grab := Vector2.ZERO
var _bar: PanelContainer
var _name: Label
var _size: Label
var _lefty: Button


func setup(p_app: Node) -> void:
	app = p_app
	hud = p_app.get("hud")


func _ready() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	if hud:
		_before = hud.custom()
		hud.interact_button.visible = true
	_bar = PanelContainer.new()
	_bar.add_theme_stylebox_override(&"panel", VDUI.box(VDUI.PANEL, 16, VDUI.RIM))
	add_child(_bar)
	var col := VDMenu.vbox(8)
	_bar.add_child(col)
	_name = VDUI.label("", 16, VDUI.TEXT, true)
	_name.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	col.add_child(_name)
	var r1 := VDMenu.hbox(8)
	r1.alignment = BoxContainer.ALIGNMENT_CENTER
	col.add_child(r1)
	_button(r1, "−", func() -> void: resize(-0.1))
	_size = VDUI.label("100%", 16)
	_size.custom_minimum_size.x = 58
	_size.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	r1.add_child(_size)
	_button(r1, "+", func() -> void: resize(0.1))
	_button(r1, "Сбросить", reset)
	_lefty = VDUI.chip("Для левой руки", false, 15)
	_lefty.custom_minimum_size.y = VDUI.TOUCH
	_lefty.toggled.connect(func(on: bool) -> void: _change(func(d: Dictionary) -> void: d.lefty = on))
	r1.add_child(_lefty)
	var r2 := VDMenu.hbox(8)
	r2.alignment = BoxContainer.ALIGNMENT_CENTER
	col.add_child(r2)
	_button(r2, "Отмена", cancel)
	_button(r2, "Сохранить", save, true)
	get_viewport().size_changed.connect(_refresh)
	_refresh()


func _button(row: Control, text: String, act: Callable, primary := false) -> void:
	var b := VDUI.button(text, primary, 15)
	b.custom_minimum_size.x = VDUI.TOUCH
	b.pressed.connect(act)
	row.add_child(b)


func _refresh() -> void:
	if hud == null:
		return
	var d := hud.custom()
	_name.text = String(VDHudLayout.ELEMENTS[selected]) if selected != &"" else "Весь интерфейс · коснитесь элемента и перетащите"
	_size.text = "%d%%" % roundi(100.0 * float(d.scale if selected == &"" else VDHudLayout.item(d, selected).s))
	_lefty.set_pressed_no_signal(d.lefty)
	_bar.size = _bar.get_combined_minimum_size()
	_bar.position = ((get_viewport_rect().size - _bar.size) * Vector2(0.5, 0.4)).round()
	queue_redraw()


func _change(f: Callable) -> void:
	var d := hud.custom()
	f.call(d)
	hud.set_custom(d)
	_refresh()


func _edit(id: StringName, f: Callable) -> void:
	_change(func(d: Dictionary) -> void:
		var it: Dictionary = VDHudLayout.item(d, id).duplicate()
		f.call(it)
		d["items"][String(id)] = it)


func resize(step: float) -> void:
	if selected == &"":
		_change(func(d: Dictionary) -> void: d.scale = snappedf(d.scale + step, 0.05))
	else:
		_edit(selected, func(it: Dictionary) -> void: it.s = snappedf(it.s + step, 0.05))


## The selected element, or everything when nothing is selected.
func reset() -> void:
	if selected == &"":
		hud.set_custom({})
		_refresh()
	else:
		_change(func(d: Dictionary) -> void: (d["items"] as Dictionary).erase(String(selected)))


func save() -> void:
	_saved = true
	if app and app.has_method(&"save_hud_layout"):
		app.save_hud_layout(hud.custom())
	closed.emit()


func cancel() -> void:
	closed.emit()


## Closed in any other way than "Сохранить" (also Android back): the old layout returns.
func _notification(what: int) -> void:
	if what == NOTIFICATION_VISIBILITY_CHANGED and not is_visible_in_tree() or what == NOTIFICATION_EXIT_TREE:
		if not _saved and not _before.is_empty() and hud and is_instance_valid(hud):
			_saved = true
			hud.set_custom(_before)


func hit(p: Vector2) -> StringName:
	var best: StringName = &""
	for id: StringName in VDHudLayout.ELEMENTS:   # the smallest one under the finger wins
		var r := hud.element_rect(id).grow(6.0)
		if r.has_point(p) and (best == &"" or r.get_area() < hud.element_rect(best).get_area()):
			best = id
	return best


func _gui_input(e: InputEvent) -> void:
	if e.device == InputEvent.DEVICE_ID_EMULATION or hud == null:
		return
	if e is InputEventScreenTouch or (e is InputEventMouseButton and e.button_index == MOUSE_BUTTON_LEFT):
		var id: int = e.index if e is InputEventScreenTouch else -1
		if e.pressed and _drag == -1000:
			_drag = id
			selected = hit(e.position)
			_grab = e.position - hud.element_rect(selected).position
			_refresh()
		elif not e.pressed and id == _drag:
			_drag = -1000
		accept_event()
	elif (e is InputEventScreenDrag and e.index == _drag) or (e is InputEventMouseMotion and _drag == -1):
		if selected != &"":
			move_to(selected, e.position - _grab)
		accept_event()


## Puts an element's top-left corner at `p`. The stored offset is what the clamped position
## needs, so an element pushed against an edge comes back without a dead stretch.
func move_to(id: StringName, p: Vector2) -> void:
	var vs := get_viewport_rect().size
	for pass_n in 2:
		var d := (p - hud.element_rect(id).position) / vs
		_edit(id, func(it: Dictionary) -> void:
			it.dx += d.x
			it.dy += d.y)
		p = hud.element_rect(id).position


func _draw() -> void:
	if hud == null:
		return
	for id: StringName in VDHudLayout.ELEMENTS:
		var r := hud.element_rect(id).grow(5.0)
		draw_style_box(VDUI.box(Color(VDUI.ACCENT, 0.22 if id == selected else 0.08), 12, VDUI.ACCENT_HI if id == selected else Color(VDUI.ACCENT_HI, 0.45),
			2 if id == selected else 1), r)
