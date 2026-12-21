class_name VDSettings
extends VDMenu
## Settings screen (TASK-ART-011): graphics, interface, diagnostics. It holds no values itself:
## the host describes the rows and applies the changes, so the same screen serves the preview and
## the game's own settings.
##
##   app.settings_view() -> [{id, title, rows: [{id, title, kind, value, ...}]}]
##     kind "choice": options [[value, label]]      kind "toggle"
##     kind "slider": min, max, step, suffix        kind "action": label [, primary]
##     kind "info":   value is the text             any row: note, enabled (default true)
##   app.settings_set(id: StringName, value: Variant)     action rows send null

var view: Array = []


func _init() -> void:
	title = "Настройки"
	icon_id = &"action_settings"


func _ready() -> void:
	_load()
	tabs = view.map(func(s: Dictionary) -> Array: return [StringName(s.id), s.title])
	super._ready()


func _load() -> void:
	view = app.settings_view() if app and app.has_method(&"settings_view") else VDPreviewSettings.view(null)


func _build_tab(id: StringName) -> void:
	var v := vbox(8)
	body.add_child(fill(vscroll(v)))
	for s: Dictionary in view:
		if StringName(s.id) == id:
			for r: Dictionary in s.rows:
				v.add_child(_row(r))


## Applies a value and shows the host's new state (other rows may have changed with it).
func send(id: StringName, value: Variant) -> void:
	if app and app.has_method(&"settings_set"):
		app.settings_set(id, value)
	if is_inside_tree() and not is_queued_for_deletion():
		_load()
		show_tab.call_deferred(tab)


func _row(r: Dictionary) -> Control:
	var c := card(Color(1, 1, 1, 0.035), 12)
	var h := hbox(14)
	c.add_child(h)
	var t := vbox(1)
	t.alignment = BoxContainer.ALIGNMENT_CENTER
	t.custom_minimum_size = Vector2(240, VDUI.TOUCH)
	t.add_child(VDUI.label(r.title, 16))
	if String(r.get("note", "")) != "":
		var n := VDUI.label(r.note, 13, VDUI.TEXT_DIM)
		n.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		t.add_child(n)
	h.add_child(expand(t, 1.0))
	var id := StringName(r.id)
	var on: bool = r.get("enabled", true)
	match String(r.kind):
		"choice":
			var flow := hbox(4)
			for o: Array in r.options:
				var b := VDUI.chip(o[1], o[0] == r.value, 15)
				b.custom_minimum_size = Vector2(56, VDUI.TOUCH)
				b.disabled = not on
				var val: Variant = o[0]
				b.pressed.connect(func() -> void: send(id, val))
				flow.add_child(b)
			h.add_child(flow)
		"toggle":
			var b := VDUI.chip("Вкл" if r.value else "Выкл", bool(r.value), 15)
			b.custom_minimum_size = Vector2(84, VDUI.TOUCH)
			b.disabled = not on
			b.pressed.connect(func() -> void: send(id, not bool(r.value)))
			h.add_child(b)
		"slider":
			var num := VDUI.label("", 15)
			num.custom_minimum_size.x = 64
			num.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
			var s := HSlider.new()
			s.min_value = r.min
			s.max_value = r.max
			s.step = r.step
			s.value = r.value
			s.editable = on
			s.custom_minimum_size = Vector2(300, VDUI.TOUCH)
			var show_num := func(x: float) -> void: num.text = "%d%s" % [roundi(x), r.get("suffix", "")]
			show_num.call(float(r.value))
			s.value_changed.connect(show_num)
			s.drag_ended.connect(func(_changed: bool) -> void: send(id, s.value))
			h.add_child(s)
			h.add_child(num)
		"action":
			var b := VDUI.button(r.label, bool(r.get("primary", false)), 15)
			b.custom_minimum_size.x = 150
			b.disabled = not on
			b.pressed.connect(func() -> void: send(id, null))
			h.add_child(b)
		"info":
			var l := VDUI.label(str(r.value), 15, VDUI.TEXT_DIM)
			l.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
			h.add_child(l)
	return c
