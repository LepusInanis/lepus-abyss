class_name VDTalentView
extends Control
## Zoomable talent graph (prototype). Pinch with two fingers or the mouse wheel to zoom, drag to
## pan, tap a node to select it. Node shapes: circle = passive, diamond = active ability,
## large hexagon = keystone (specialization). States: learned (filled), available (bright rim),
## locked (dim). Edges between branches cross on purpose: hybrid builds take talents from
## neighbouring specializations. Labels appear only when zoomed in, to keep the screen calm.
##
## Data: VDTalentView.generate(tree_id) -> {nodes: [...], branches: [...]} (demo, deterministic).

signal node_selected(n: Dictionary)

const BRANCHES := {
	&"adventurer": [
		["Клинок", Color("e0605a"), ["Выпад", "Рассечение", "Стойка", "Парирование", "Вихрь", "Острота", "Контрудар", "Ярость"]],
		["Стрелок", Color("7fcf6a"), ["Меткость", "Натяжение", "Залп", "Ловушка", "Ветер", "Охота", "Тетива", "Дальнозоркость"]],
		["Страж", Color("5aa8f0"), ["Щит", "Твердыня", "Броня", "Вызов", "Опора", "Отражение", "Стойкость", "Бастион"]],
		["Следопыт", Color("e2b85a"), ["Тропа", "Скрытность", "Чутьё", "Уклонение", "Рывок", "Карта", "Выживание", "Ночное зрение"]],
		["Мистик Бездны", Color("b07cf6"), ["Руна", "Тень", "Эхо", "Печать", "Разлом", "Мерцание", "Связь", "Затмение"]],
	],
	&"smith": [
		["Плавка", Color("e08a4a"), ["Горн", "Шлак", "Чистый металл", "Сплав", "Жар", "Тигель", "Флюс", "Слиток"]],
		["Оружейник", Color("e0605a"), ["Клинок", "Закалка", "Баланс", "Острие", "Гарда", "Узор", "Рукоять", "Шедевр"]],
		["Бронник", Color("5aa8f0"), ["Пластина", "Кольчуга", "Заклёпка", "Подгонка", "Щит", "Шлем", "Обода", "Латы"]],
		["Инструментальщик", Color("7fcf6a"), ["Топор", "Кирка", "Мотыга", "Прочность", "Ремонт", "Заточка", "Механизм", "Скорость"]],
		["Рунный кузнец", Color("b07cf6"), ["Руна", "Гравировка", "Абиссит", "Резонанс", "Печать", "Свечение", "Сердечник", "Чары"]],
	],
}
const EFFECTS := ["+%d%% к скорости", "+%d%% к урону", "+%d к защите", "−%d%% расхода выносливости", "+%d%% к шансу качества",
	"+%d%% к прочности", "+%d%% к опыту", "−%d%% к времени работы"]

var nodes: Array = []          ## {id, name, branch, tier, kind, pos, parents, state, cost, req, effect, color}
var branches: Array = []
var zoom := 0.55
var offset := Vector2.ZERO     ## canvas position of the graph origin
var selected := -1
var search := ""
var filter: StringName = &""   ## "", active, passive, available, learned, branch:<i>
var _touches := {}
var _pinch := 0.0
var _dragging := false
var _moved := 0.0
var _press_pos := Vector2.ZERO


static func generate(tree_id: StringName) -> Dictionary:
	var rng := RandomNumberGenerator.new()
	rng.seed = hash(String(tree_id))
	var br: Array = BRANCHES[tree_id]
	var out := []
	var by_tier := {}          ## "b|t" -> [indices]
	var tiers := 12
	for b in br.size():
		var base_a := TAU * b / br.size() - PI * 0.5
		for t in tiers:
			var count := 2 + (t % 3) + (1 if t > 5 else 0)
			var key := "%d|%d" % [b, t]
			by_tier[key] = []
			for k in count:
				var spread := 0.55 * (k - (count - 1) * 0.5) / maxf(1.0, count - 1.0) * (1.0 if count > 1 else 0.0)
				var r := 150.0 + t * 92.0
				var a := base_a + spread * (1.25 - t * 0.04) + rng.randf_range(-0.03, 0.03)
				var kind := &"passive"
				if t % 4 == 3 and k == 0:
					kind = &"active"
				if t == tiers - 1 and k == count / 2:
					kind = &"keystone"
				var words: Array = br[b][2]
				var nm: String = words[(t + k * 3) % words.size()]
				if kind == &"passive":
					nm += " " + ["I", "II", "III", "IV"][(t + k) % 4]
				var eff: String = EFFECTS[(b * 7 + t * 3 + k) % EFFECTS.size()] % (2 + (t + k) % 6)
				var n := {"id": out.size(), "name": nm, "branch": b, "tier": t, "kind": kind,
					"pos": Vector2(cos(a), sin(a)) * r, "parents": [], "state": &"locked",
					"cost": 1 if kind == &"passive" else (2 if kind == &"active" else 3),
					"req": 2 + t * 4, "effect": eff, "color": br[b][1]}
				if t > 0:
					var prev: Array = by_tier["%d|%d" % [b, t - 1]]
					n.parents.append(prev[mini(k * prev.size() / count, prev.size() - 1)])
					if count > 2 and k == count - 1 and prev.size() > 1:
						n.parents.append(prev[prev.size() - 1])
				by_tier[key].append(out.size())
				out.append(n)
	# cross links between neighbouring branches (hybrid builds); they cross each other
	for b in br.size():
		var nb := (b + 1) % br.size()
		for t in [3, 6, 9]:
			var a_end: Array = by_tier["%d|%d" % [b, t]]
			var b_prev: Array = by_tier["%d|%d" % [nb, t - 1]]
			(out[a_end[a_end.size() - 1]].parents as Array).append(b_prev[0])
			var b_end: Array = by_tier["%d|%d" % [nb, t]]
			var a_prev: Array = by_tier["%d|%d" % [b, t - 1]]
			(out[b_end[0]].parents as Array).append(a_prev[a_prev.size() - 1])
	# a few learned talents near the centre (demo progress)
	for n in out:
		if n.tier == 0 or (n.tier <= 2 and n.branch in [0, 3] and n.id % 2 == 0):
			n.state = &"learned"
	refresh_states(out)
	return {"nodes": out, "branches": br}


static func refresh_states(list: Array) -> void:
	for n in list:
		if n.state == &"learned":
			continue
		var ok: bool = n.tier == 0
		for p in n.parents:
			if list[p].state == &"learned":
				ok = true
		n.state = &"available" if ok else &"locked"


func load_tree(tree_id: StringName) -> void:
	var d := generate(tree_id)
	nodes = d.nodes
	branches = d.branches
	selected = -1
	zoom = 0.42
	offset = size * 0.5 if size != Vector2.ZERO else Vector2(500, 260)
	queue_redraw()


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_STOP
	clip_contents = true
	resized.connect(func() -> void:
		if offset == Vector2(500, 260) or offset == Vector2.ZERO:
			offset = size * 0.5
		queue_redraw())


func learned_count() -> int:
	var c := 0
	for n in nodes:
		if n.state == &"learned":
			c += 1
	return c


func learn(i: int) -> bool:
	if i < 0 or nodes[i].state != &"available":
		return false
	nodes[i].state = &"learned"
	refresh_states(nodes)
	queue_redraw()
	return true


func _matches(n: Dictionary) -> bool:
	if search != "" and not String(n.name).to_lower().contains(search.to_lower()):
		return false
	match filter:
		&"active":
			return n.kind != &"passive"
		&"passive":
			return n.kind == &"passive"
		&"available":
			return n.state == &"available"
		&"learned":
			return n.state == &"learned"
	if String(filter).begins_with("branch:"):
		return n.branch == int(String(filter).substr(7))
	return true


func _to_screen(p: Vector2) -> Vector2:
	return offset + p * zoom


func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO, size), Color("110e16"))
	# faint rings: tiers
	for t in range(0, 12, 3):
		draw_arc(offset, (150.0 + t * 92.0) * zoom, 0, TAU, 96, Color(1, 1, 1, 0.035), 1.0, true)
	var filtering := search != "" or filter != &""
	# edges
	for n in nodes:
		var b := _to_screen(n.pos)
		for p in n.parents:
			var m: Dictionary = nodes[p]
			var a := _to_screen(m.pos)
			var learned: bool = n.state == &"learned" and m.state == &"learned"
			var cross: bool = m.branch != n.branch
			var col: Color = (n.color as Color) if learned else Color(1, 1, 1, 0.12 if n.state == &"locked" else 0.28)
			if cross:
				col = Color(VDUI.ACCENT_HI, 0.55 if learned else 0.22)
			if filtering and not (_matches(n) or _matches(m)):
				col.a *= 0.3
			draw_line(a, b, col, (3.0 if learned else 1.5) * clampf(zoom * 1.6, 0.6, 1.6), true)
	# nodes
	var r0 := clampf(11.0 * zoom * 1.6, 5.0, 22.0)
	var font := VDUI.font()
	for i in nodes.size():
		var n: Dictionary = nodes[i]
		var c := _to_screen(n.pos)
		if not Rect2(Vector2.ZERO, size).grow(30).has_point(c):
			continue
		var r := r0 * (1.0 if n.kind == &"passive" else (1.35 if n.kind == &"active" else 1.9))
		var dimmed := filtering and not _matches(n)
		var base: Color = n.color
		var fill_c: Color
		var rim: Color
		match n.state:
			&"learned":
				fill_c = base
				rim = base.lightened(0.4)
			&"available":
				fill_c = Color(base.darkened(0.55), 1.0)
				rim = Color(1, 1, 1, 0.95)
			_:
				fill_c = Color(0.16, 0.15, 0.19)
				rim = Color(1, 1, 1, 0.18)
		if dimmed:
			fill_c.a *= 0.25
			rim.a *= 0.25
		var pts := _shape(n.kind, c, r)
		if n.state == &"available" and not dimmed:
			draw_circle(c, r * 1.7, Color(base, 0.14))
		draw_colored_polygon(pts, fill_c)
		pts.append(pts[0])
		draw_polyline(pts, rim, 1.6 if i != selected else 3.0, true)
		if i == selected:
			draw_arc(c, r + 7, 0, TAU, 48, VDUI.GOLD, 2.5, true)
		elif search != "" and _matches(n):
			draw_arc(c, r + 5, 0, TAU, 40, VDUI.GOLD, 1.5, true)
		if zoom > 0.95 and not dimmed:
			draw_string(font, c + Vector2(-70, r + 16), n.name, HORIZONTAL_ALIGNMENT_CENTER, 140, 12, Color(VDUI.TEXT_DIM, 0.95))
	# branch titles at the outer ring
	for b in branches.size():
		var a := TAU * b / branches.size() - PI * 0.5
		var p := _to_screen(Vector2(cos(a), sin(a)) * (150.0 + 12 * 92.0 + 20.0))
		draw_string(VDUI.font(true), p + Vector2(-90, 0), branches[b][0], HORIZONTAL_ALIGNMENT_CENTER, 180, 16, branches[b][1])
	draw_circle(offset, 34 * zoom * 1.6, Color(VDUI.ACCENT, 0.25))
	draw_arc(offset, 34 * zoom * 1.6, 0, TAU, 48, VDUI.ACCENT_HI, 2.0, true)


static func _shape(kind: StringName, c: Vector2, r: float) -> PackedVector2Array:
	var pts := PackedVector2Array()
	var n := 20 if kind == &"passive" else (4 if kind == &"active" else 6)
	var rot := 0.0 if kind != &"keystone" else PI / 6.0
	for i in n:
		var a := TAU * i / n + rot
		pts.append(c + Vector2(cos(a), sin(a)) * r)
	return pts


func zoom_at(factor: float, at: Vector2) -> void:
	var nz := clampf(zoom * factor, 0.22, 2.4)
	offset = at + (offset - at) * (nz / zoom)
	zoom = nz
	queue_redraw()


func _gui_input(e: InputEvent) -> void:
	if e is InputEventScreenTouch:
		if e.pressed:
			_touches[e.index] = e.position
			_press_pos = e.position
			_moved = 0.0
		else:
			_touches.erase(e.index)
			if _touches.is_empty() and _moved < 12.0:
				_pick(e.position)
		_pinch = _span()
		accept_event()
	elif e is InputEventScreenDrag:
		_touches[e.index] = e.position
		if _touches.size() >= 2:
			var s := _span()
			if _pinch > 0.0 and s > 0.0:
				zoom_at(s / _pinch, _center())
			_pinch = s
		else:
			offset += e.relative
			_moved += e.relative.length()
			queue_redraw()
		accept_event()
	elif e is InputEventMouseButton:
		if e.button_index == MOUSE_BUTTON_WHEEL_UP and e.pressed:
			zoom_at(1.12, e.position)
		elif e.button_index == MOUSE_BUTTON_WHEEL_DOWN and e.pressed:
			zoom_at(1.0 / 1.12, e.position)
		elif e.button_index == MOUSE_BUTTON_LEFT:
			if e.device == InputEvent.DEVICE_ID_EMULATION:
				return   # touch already handled
			_dragging = e.pressed
			if e.pressed:
				_moved = 0.0
			elif _moved < 8.0:
				_pick(e.position)
		accept_event()
	elif e is InputEventMouseMotion and _dragging and e.device != InputEvent.DEVICE_ID_EMULATION:
		offset += e.relative
		_moved += e.relative.length()
		queue_redraw()
	elif e is InputEventMagnifyGesture:
		zoom_at(e.factor, e.position)


func _span() -> float:
	if _touches.size() < 2:
		return 0.0
	var v: Array = _touches.values()
	return (v[0] as Vector2).distance_to(v[1])


func _center() -> Vector2:
	var v: Array = _touches.values()
	return ((v[0] as Vector2) + (v[1] as Vector2)) * 0.5


func _pick(at: Vector2) -> void:
	var best := -1
	var best_d := 28.0
	for i in nodes.size():
		var d := _to_screen(nodes[i].pos).distance_to(at)
		if d < best_d:
			best = i
			best_d = d
	select(best)


func select(i: int) -> void:
	selected = i
	queue_redraw()
	if i >= 0:
		node_selected.emit(nodes[i])


## Centres the view on a node (search result).
func focus(i: int) -> void:
	if i < 0:
		return
	zoom = maxf(zoom, 1.0)
	offset = size * 0.5 - nodes[i].pos * zoom
	select(i)
