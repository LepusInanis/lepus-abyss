class_name VDMap
extends VDMenu
## Map screen (TASK-ART-011). Shows only what the host sends, so unexplored places and secret
## coordinates never reach the interface.
##
##   app.map_view() -> {title, bounds: Rect2 (metres, XZ), texture: Texture2D | null,
##     hero: {pos: Vector2, yaw: float} | {}, places: [{id, title, icon, pos, kind}],
##     regions: [{id, title, rect: Rect2, known: bool}], mark: Vector2 | null, demo: bool}
##   app.map_mark(pos: Variant)     Vector2 or null; optional
##
## One finger pans, two fingers or the wheel zoom, a tap selects a place, a long press sets the mark.

var focus_region := ""     ## region title to centre on (bestiary: "Показать на карте")
var data := {}
var zoom := 1.0
var center := Vector2.ZERO
var selected := ""
var _map: Control
var _side: VBoxContainer
var _ptrs := {}
var _moved := 0.0
var _down_ms := 0


func _init() -> void:
	title = "Карта"
	icon_id = &"action_map"


func _build_tab(_id: StringName) -> void:
	data = app.map_view() if app and app.has_method(&"map_view") else {"title": "Нет данных карты", "bounds": Rect2(-20, -20, 40, 40)}
	center = (data.bounds as Rect2).get_center()
	if data.get("hero", {}):
		center = data.hero.pos
	var row := hbox(12)
	fill(row)
	body.add_child(row)
	_map = Control.new()
	_map.clip_contents = true
	_map.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_map.add_to_group(VDTouchScroll.NO_SCROLL)
	_map.draw.connect(_draw_map)
	_map.gui_input.connect(_on_input)
	_map.resized.connect(func() -> void: _look(center, zoom))
	row.add_child(expand(_map, 2.6))
	var tools := vbox(8)
	tools.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
	tools.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	tools.grow_vertical = Control.GROW_DIRECTION_BEGIN
	tools.position -= Vector2(10, 10)
	_map.add_child(tools)
	for e: Array in [["+", func() -> void: _look(center, zoom * 1.4)], ["−", func() -> void: _look(center, zoom / 1.4)]]:
		var b := VDUI.button(e[0], false, 20)
		b.custom_minimum_size = Vector2(52, 52)
		b.pressed.connect(e[1])
		tools.add_child(b)
	if data.get("hero", {}):
		var b := VDUI.button("Герой", false, 14)
		b.custom_minimum_size = Vector2(52, 52)
		b.pressed.connect(func() -> void: _look(data.hero.pos, maxf(zoom, 1.6)))
		tools.add_child(b)
	_side = vbox(6)
	row.add_child(expand(vscroll(_side), 1.0))
	_side.add_child(VDUI.label(data.get("title", ""), 17, VDUI.TEXT, true))
	for p: Dictionary in data.get("places", []):
		_side.add_child(_place_row(p))
	if data.get("demo", false):
		_side.add_child(VDUI.label("Области показаны для примера", 13, VDUI.TEXT_DIM))
	if focus_region != "" and not _focus_on(focus_region):
		_side.add_child(VDUI.label("«%s» ещё нет на карте" % focus_region, 14, VDUI.GOLD))


func _focus_on(region: String) -> bool:
	for r: Dictionary in data.get("regions", []):
		if r.title == region and r.known:
			selected = String(r.id)
			_look((r.rect as Rect2).get_center(), 1.8)
			return true
	return false


func _place_row(p: Dictionary) -> Control:
	var b := VDUI.button("  " + String(p.title), false, 15)
	b.icon = VDUI.icon(p.icon)
	b.expand_icon = true
	b.alignment = HORIZONTAL_ALIGNMENT_LEFT
	b.add_theme_constant_override(&"icon_max_width", 28)
	b.pressed.connect(func() -> void:
		selected = String(p.id)
		_look(p.pos, maxf(zoom, 1.8)))
	return b


## Pixels per metre at the current zoom; zoom 1 fits the whole map.
func _k() -> float:
	var b: Rect2 = data.bounds
	return minf(_map.size.x / b.size.x, _map.size.y / b.size.y) * zoom


func to_screen(p: Vector2) -> Vector2:
	return (p - center) * _k() + _map.size * 0.5


func to_world(p: Vector2) -> Vector2:
	return (p - _map.size * 0.5) / _k() + center


func _look(c: Vector2, z: float) -> void:
	zoom = clampf(z, 1.0, 6.0)
	var b: Rect2 = data.bounds
	var half := _map.size * 0.5 / _k()
	for i in 2:   # the map cannot be lost: the view stays over it, or centred when it is smaller
		var lo := b.position[i] + half[i]
		var hi := b.end[i] - half[i]
		c[i] = b.get_center()[i] if lo > hi else clampf(c[i], lo, hi)
	center = c
	_map.queue_redraw()


func _on_input(e: InputEvent) -> void:
	if e.device == InputEvent.DEVICE_ID_EMULATION:
		return
	if e is InputEventMouseButton and e.pressed and e.button_index in [MOUSE_BUTTON_WHEEL_UP, MOUSE_BUTTON_WHEEL_DOWN]:
		_zoom_at(e.position, 1.15 if e.button_index == MOUSE_BUTTON_WHEEL_UP else 1.0 / 1.15)
	elif e is InputEventScreenTouch or (e is InputEventMouseButton and e.button_index == MOUSE_BUTTON_LEFT):
		var id: int = e.index if e is InputEventScreenTouch else -1
		if e.pressed:
			if _ptrs.is_empty():
				_moved = 0.0
				_down_ms = Time.get_ticks_msec()
			_ptrs[id] = e.position
		else:
			if _ptrs.size() == 1 and _moved < 12.0:
				_tap(e.position, Time.get_ticks_msec() - _down_ms > 450)
			_ptrs.erase(id)
	elif e is InputEventScreenDrag or (e is InputEventMouseMotion and _ptrs.has(-1)):
		var id: int = e.index if e is InputEventScreenDrag else -1
		if not _ptrs.has(id):
			return
		var was: Vector2 = _ptrs[id]
		_moved += was.distance_to(e.position)
		if _ptrs.size() >= 2:
			var ids: Array = _ptrs.keys()
			var other: Vector2 = _ptrs[ids[1] if ids[0] == id else ids[0]]
			if was.distance_to(other) > 8.0:
				_zoom_at(other, e.position.distance_to(other) / was.distance_to(other))
		else:
			_look(center - (e.position - was) / _k(), zoom)
		_ptrs[id] = e.position
	else:
		return
	_map.accept_event()


func _zoom_at(p: Vector2, f: float) -> void:
	var w := to_world(p)
	zoom = clampf(zoom * f, 1.0, 6.0)
	_look(w - (p - _map.size * 0.5) / _k(), zoom)


func _tap(p: Vector2, long: bool) -> void:
	if long:
		set_mark(to_world(p))
		return
	selected = ""
	var best := 30.0
	for pl: Dictionary in data.get("places", []):
		var d := to_screen(pl.pos).distance_to(p)
		if d < best:
			best = d
			selected = String(pl.id)
	_map.queue_redraw()


func set_mark(w: Variant) -> void:
	data.mark = w
	if app and app.has_method(&"map_mark"):
		app.map_mark(w)
	_map.queue_redraw()


func _draw_map() -> void:
	var b: Rect2 = data.bounds
	var r := Rect2(to_screen(b.position), b.size * _k())
	_map.draw_rect(Rect2(Vector2.ZERO, _map.size), Color("15131a"))
	if data.get("texture"):
		_map.draw_texture_rect(data.texture, r, false)
	else:
		_map.draw_rect(r, Color("2b2f28"))
	var f := VDUI.font(true)
	for g: Dictionary in data.get("regions", []):
		var gr := Rect2(to_screen(g.rect.position), g.rect.size * _k())
		if g.known:
			_map.draw_rect(gr, Color(VDUI.GOLD, 0.9) if String(g.id) == selected else Color(1, 1, 1, 0.14), false, 2.0 if String(g.id) == selected else 1.0)
			_label(f, gr.position + Vector2(gr.size.x * 0.5, 20), g.title, 14, Color(VDUI.TEXT, 0.85))
		else:
			_map.draw_rect(gr, Color("17151d"))
			_label(f, gr.get_center(), "Не исследовано", 13, VDUI.TEXT_MUTE)
	for p: Dictionary in data.get("places", []):
		var at := to_screen(p.pos)
		var on := String(p.id) == selected
		_map.draw_circle(at, 19.0, Color(VDUI.INK, 0.86))
		_map.draw_arc(at, 19.0, 0, TAU, 32, VDUI.ACCENT_HI if on else VDUI.RIM_HI, 2.0 if on else 1.2, true)
		var t := VDUI.icon(p.icon)
		if t:
			_map.draw_texture_rect(t, Rect2(at - Vector2(13, 13), Vector2(26, 26)), false)
		if on or zoom > 1.7:
			_label(f, at + Vector2(0, 38), p.title, 14, VDUI.TEXT)
	if data.get("mark") is Vector2:
		var m := to_screen(data.mark)
		_map.draw_colored_polygon(PackedVector2Array([m, m + Vector2(-9, -22), m + Vector2(9, -22)]), VDUI.GOLD)
		_map.draw_circle(m + Vector2(0, -24), 9.0, VDUI.GOLD)
	if data.get("hero", {}):
		var h := to_screen(data.hero.pos)
		var a: float = data.hero.yaw   # 0 looks to +Z, down on the map
		var d := Vector2(sin(a), cos(a))
		var n := d.orthogonal()
		_map.draw_colored_polygon(PackedVector2Array([h + d * 17, h - d * 10 + n * 10, h - d * 5, h - d * 10 - n * 10]), Color.WHITE)
		_map.draw_arc(h, 20.0, 0, TAU, 32, Color(VDUI.ACCENT_HI, 0.8), 2.0, true)


func _label(f: Font, at: Vector2, text: String, size: int, col: Color) -> void:
	var w := f.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, size).x
	var p := at - Vector2(w * 0.5, 0)
	_map.draw_string_outline(f, p, text, HORIZONTAL_ALIGNMENT_LEFT, -1, size, 5, Color(0, 0, 0, 0.75))
	_map.draw_string(f, p, text, HORIZONTAL_ALIGNMENT_LEFT, -1, size, col)
