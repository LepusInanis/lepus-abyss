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

func post(note: String, urgent: bool = false, important: bool = false) -> void:
	note = note.strip_edges()
	if note.is_empty():
		return
	if _active == note and (urgent or _waiting.is_empty()):
		_copies += 1
		return # Repeated input must never restart the reading timer.
	if not _waiting.is_empty() and _waiting.back().note == note:
		_waiting.back().copies += 1
		return
	if _waiting.size() >= MAX_PENDING:
		# Drop repeated ambient input first. Keep distinct dialogue and quest steps
		# in their original order, with a higher tier for save errors and danger.
		var discard := _waiting.find_custom(func(row: Dictionary) -> bool: return not row.important)
		if discard<0 and (urgent or important):
			discard = _waiting.find_custom(func(row: Dictionary) -> bool: return not row.urgent)
		if discard < 0:
			if not urgent:
				_skipped+=1
				return
			_skipped+=int(_waiting[0].copies)
			_waiting.pop_front()
		else:
			_skipped += int(_waiting[discard].copies)
			_waiting.remove_at(discard)
	var row := {"note":note, "copies":1, "urgent":urgent, "important":important or urgent}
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

static func available(box:Rect2,holes:Array[Rect2])->bool:
	for other in holes:
		if other.intersects(box):return false
	return true

# Slide along the nearest obstacle edge instead of jumping to an arbitrary
# screen centre when the user has dragged the bar. All areas are frame-local.
static func position_near(bar:Rect2,extent:Vector2,bounds:Vector2,holes:Array[Rect2])->Vector2:
	var bottom:=bounds-extent-Vector2(7,6)
	var origin:=Vector2(bar.get_center().x-extent.x*.5,bar.position.y-extent.y-9.)
	origin.x=clampf(origin.x,7.,bottom.x)
	holes.append(bar.grow(5.))
	var above:=Rect2(origin,extent)
	if origin.y>=6 and available(above,holes):return origin
	var next:=Vector2(origin.x,bar.end.y+9.)
	if origin.y<6. and next.y<=bottom.y and available(Rect2(next,extent),holes):return next
	var start:=origin if origin.y>=6. else next
	var best:=start.clamp(Vector2(7,6),bottom)
	var score:=INF
	var rows:=PackedFloat32Array([best.y,next.y,bottom.y,6.])
	for rect in holes:
		rows.append(rect.position.y-extent.y-2.)
		rows.append(rect.end.y+2.)
	for y in rows:
		if y<6. or y>bottom.y:continue
		var distance:=absf(start.y-y)
		if distance>=score:continue
		var spans:=PackedFloat32Array([best.x,origin.x])
		for rect in holes:
			if rect.end.y<=y or rect.position.y>=y+extent.y:continue
			spans.append(rect.position.x-extent.x-2.)
			spans.append(rect.end.x+2.)
		for x in spans:
			if x<7. or x>bottom.x:continue
			var cost:=distance+absf(origin.x-x)*.72
			if cost<score and available(Rect2(Vector2(x,y),extent),holes):
				best=Vector2(x,y)
				score=cost
	return best

func render(label: Label, panel: Control, bounds: Vector2, hint: Control, seed_button: Control, holes:Array[Rect2]=[]) -> void:
	if _active.is_empty():
		if label.visible:label.hide()
		return
	var note := current()
	if label.text != note:
		label.text = note
	label.show()
	var rect := Rect2(panel.position,panel.size*panel.scale)
	var measured:=label.get_theme_font("font").get_string_size(note,HORIZONTAL_ALIGNMENT_LEFT,-1,label.get_theme_font_size("font_size"))
	var width := minf(clampf(ceilf(measured.x)+40.,222.,492.),bounds.x-16.)
	label.size.x = width
	var lines := maxi(1,label.get_line_count())
	var spacing := label.get_theme_constant("line_spacing")
	var padding := label.get_theme_stylebox("normal").get_minimum_size().y
	var height := maxf(52.0,lines*label.get_line_height()+(lines-1)*spacing+padding+12.0)
	for anchor:Control in [hint,seed_button]:
		if anchor.visible:holes.append(anchor.get_rect().grow(4.))
	label.size = Vector2(width,height)
	label.position = position_near(rect,label.size,bounds,holes)
	label.modulate.a = clampf(_remaining/.24,0.0,1.0)
