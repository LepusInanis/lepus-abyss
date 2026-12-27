extends RefCounted
## Owned by the current world, independent of temporary HUD nodes.
const MAX_PENDING := 24

var _waiting: Array[Dictionary] = []
var _active := ""
var _copies := 0
var _remaining := 0.0
var _skipped := 0

func reset() -> void:
	_waiting.clear()
	_active = ""
	_remaining = 0.0
	_copies = 0
	_skipped = 0

func post(note: String, urgent: bool = false) -> void:
	note = note.strip_edges()
	if note.is_empty():
		return
	if _active == note and _waiting.is_empty():
		_copies += 1
		return # Repeated input must never restart the reading timer.
	if not _waiting.is_empty() and _waiting.back().note == note:
		_waiting.back().copies += 1
		return
	if _waiting.size() >= MAX_PENDING:
		var discard := _waiting.find_custom(func(row: Dictionary) -> bool: return not row.urgent)
		if discard < 0:
			_skipped += 1
			if not urgent:
				return
			_waiting.pop_front()
		else:
			_skipped += int(_waiting[discard].copies)
			_waiting.remove_at(discard)
	var row := {"note":note, "copies":1, "urgent":urgent}
	if urgent:
		var first := _waiting.find_custom(func(item: Dictionary) -> bool: return not item.urgent)
		_waiting.insert(first if first>=0 else _waiting.size(),row)
	else:
		_waiting.append(row)

func tick(delta: float) -> void:
	_remaining -= maxf(delta,0.0)
	if _remaining > 0.0:
		return
	if not _waiting.is_empty():
		var row: Dictionary = _waiting.pop_front()
		_active = row.note
		_copies = row.copies
	elif _skipped:
		_active = "Ещё сообщений · %d"%_skipped
		_copies = 1
		_skipped = 0
	else:
		_active = ""
		_remaining = 0.0
		return
	_remaining = clampf(1.7 + _active.length()/22.0,2.4,6.0)

func current() -> String:
	return _active if _copies<=1 else _active+" ×%d"%_copies

func render(label: Label, panel: Control, bounds: Vector2, hint: Control, seed_button: Control) -> void:
	if _active.is_empty():
		if label.visible:label.hide()
		return
	var note := current()
	if label.text != note:
		label.text = note
	label.show()
	var rect := Rect2(panel.position,panel.size*panel.scale)
	var width := minf(492.0,bounds.x-16.0)
	var left := clampf(rect.get_center().x-width*.5,8.0,bounds.x-width-8.0)
	label.size.x = width
	var lines := maxi(1,label.get_line_count())
	var spacing := label.get_theme_constant("line_spacing")
	var padding := label.get_theme_stylebox("normal").get_minimum_size().y
	var height := maxf(52.0,lines*label.get_line_height()+(lines-1)*spacing+padding+12.0)
	var y := rect.position.y-height-9.0
	# Keep information about plants visible while gardening.
	for anchor: Control in [hint,seed_button]:
		if anchor.visible and Rect2(left,y,width,height).intersects(anchor.get_rect().grow(4.0)):
			y=anchor.position.y-height-6.0
	if y<6.0:
		y=rect.end.y+9.0
	label.size = Vector2(width,height)
	label.position = Vector2(left,clampf(y,6.0,maxf(6.0,bounds.y-height-6.0)))
	label.modulate.a = clampf(_remaining/.24,0.0,1.0)
