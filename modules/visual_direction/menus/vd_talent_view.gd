class_name VDTalentView
extends Control
## Talent graph view (TASK-ART-009D), for trees of hundreds of talents and catalogues of thousands.
## Data: a track from VDTalentCatalog (TASK-013 shape: talents + separate layout + state).
##
## Visual channels (each state has its own channel, so they never hide each other):
##   shape  = type      circle passive, diamond active, hexagon keystone, ring root
##   fill   = learning  learned: filled with the topic colour; available: dark fill + white rim
##                      + soft glow; locked: grey fill, dim rim
##   ranks  = small pips under multi-rank talents (filled = learned ranks)
##   gold double ring   = selected; gold edges and dots = path of missing steps to the selection
##   aqua halo          = matches the active search / filters (every match, any state);
##                        non-matching talents fade to 18 % while a search or filter is active
## Drawing: only talents and edges in grid cells (200 units) that touch the visible rectangle; edges are
## batched by class into a few draw_multiline calls; overview (zoomed out) draws dots and topic
## titles, names and costs appear when zoomed in, only for visible talents.
## Input (TASK-013): one touch selects on release; moving past 12 px pans; two fingers zoom
## around their midpoint, and a second touch cancels the pending select. Mouse: drag, wheel,
## keys: arrows / WASD pan, + / - zoom, F fit, Backspace back.

signal node_selected(i: int)
signal matches_changed(count: int)

const CELL := 200.0
const KIND := {"passive": 0, "active": 1, "keystone": 2, "root": 3}
const ST_LOCKED := 0
const ST_AVAILABLE := 1
const ST_LEARNED := 2
const MATCH := Color("5fe0d0")
const OVERVIEW_ZOOM := 0.42
const LABEL_ZOOM := 0.85
const MARGIN := 0.5        ## drawn area around the screen, as a share of the view size

var track: Dictionary = {}
var count := 0
var ids := PackedStringArray()
var titles := PackedStringArray()
var titles_lc := PackedStringArray()
var pos := PackedVector2Array()
var kind := PackedByteArray()
var topic := PackedInt32Array()
var ranks := PackedInt32Array()        ## rank count
var rank := PackedInt32Array()         ## learned ranks
var cost := PackedInt32Array()         ## cost per rank
var req_all: Array[PackedInt32Array] = []
var req_any: Array[PackedInt32Array] = []
var state := PackedByteArray()
var hit := PackedByteArray()          ## 1 = matches the search / filters
var topics: Array = []                 ## [{id, title, color: Color, center: Vector2}]
var colors: Array[Color] = []
var free_points := 12
var zoom := 0.5
var offset := Vector2.ZERO             ## screen position of layout origin
var selected := -1
var history: Array[int] = []
var path := PackedInt32Array()         ## missing steps to the selected talent
var search := ""
var f_type := ""                       ## "", passive, active, keystone
var f_state := -1                      ## -1 all, ST_*
var f_topic := -1
var f_cost := 0                        ## 0 all, 1, 2, 3 (= 3+)
var match_count := 0
var stats := {"nodes_drawn": 0, "edges_drawn": 0, "draw_ms": 0.0}

var _edges := PackedInt32Array()       ## pairs (from, to)
var _edge_any := PackedByteArray()     ## 1 = alternative (any) link
var _grid := {}                        ## Vector2i -> PackedInt32Array node ids
var _egrid := {}                       ## Vector2i -> PackedInt32Array edge ids
var _stamp := PackedInt32Array()
var _stamp_id := 0
var _touches := {}
var _pinch := 0.0
var _moved := 0.0
var _cancel_select := false
var _drag := false
var _needs_fit := true
var _canvas: Control
var _d_off := Vector2.ZERO
var _d_zoom := 1.0
var _d_lod := -1
var _d_rect := Rect2()
var _settle := 0.0
var _pending := false


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_STOP
	focus_mode = Control.FOCUS_ALL
	clip_contents = true
	_canvas = Control.new()
	_canvas.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_canvas.draw.connect(_draw_graph)
	add_child(_canvas)
	resized.connect(func() -> void:
		if _needs_fit:
			fit_all()
		_view_changed())


# ------------------------------------------------------------------ data

func load_track(t: Dictionary) -> void:
	track = t
	var tl: Array = t.talents
	count = tl.size()
	var index := {}
	for i in count:
		index[tl[i].id] = i
	ids.resize(count)
	titles.resize(count)
	titles_lc.resize(count)
	pos.resize(count)
	kind.resize(count)
	topic.resize(count)
	ranks.resize(count)
	rank.resize(count)
	cost.resize(count)
	state.resize(count)
	hit.resize(count)
	req_all.clear()
	req_any.clear()
	topics.clear()
	colors.clear()
	var tindex := {}
	for tp: Dictionary in t.layout.topics:
		tindex[tp.id] = topics.size()
		topics.append({"id": tp.id, "title": tp.title, "color": Color(tp.color), "center": Vector2.ZERO, "n": 0})
		colors.append(Color(tp.color))
	_edges.clear()
	_edge_any.clear()
	for i in count:
		var d: Dictionary = tl[i]
		ids[i] = d.id
		titles[i] = d.title
		titles_lc[i] = String(d.title).to_lower()
		var p: Array = t.layout.positions[d.id]
		pos[i] = Vector2(p[0], p[1])
		var tags: Array = d.tags
		kind[i] = KIND.get(tags[0], 0)
		topic[i] = tindex.get(d.topic, -1)
		ranks[i] = (d.ranks as Array).size()
		cost[i] = d.ranks[0].cost
		rank[i] = 1 if kind[i] == KIND.root else 0
		var a := PackedInt32Array()
		var y := PackedInt32Array()
		var rq: Dictionary = d.ranks[0].requires
		for e: Dictionary in rq.get("all", []):
			a.append(index[e.talent])
		for e: Dictionary in rq.get("any", []):
			y.append(index[e.talent])
		req_all.append(a)
		req_any.append(y)
		for j in a:
			_edges.append_array([j, i])
			_edge_any.append(0)
		for j in y:
			_edges.append_array([j, i])
			_edge_any.append(1)
		if topic[i] >= 0:
			topics[topic[i]].center += pos[i]
			topics[topic[i]].n += 1
	for tp: Dictionary in topics:
		tp.center /= maxf(float(tp.n), 1.0)
	_demo_progress()
	_build_grid()
	selected = -1
	history.clear()
	path = PackedInt32Array()
	reset_filters(false)
	refresh_states()
	fit_all()


## A few learned talents near the root so every state is visible in the demo.
func _demo_progress() -> void:
	if track.get("synthetic", false):
		return
	for i in count:
		if req_all[i].size() == 1 and kind[req_all[i][0]] == KIND.root and i % 3 != 2:
			rank[i] = 1
	refresh_states()
	for i in count:
		if state[i] == ST_AVAILABLE and i % 4 == 0 and kind[i] == KIND.passive:
			rank[i] = 1


func _build_grid() -> void:
	_grid.clear()
	_egrid.clear()
	for i in count:
		var c := Vector2i(floori(pos[i].x / CELL), floori(pos[i].y / CELL))
		var cell: PackedInt32Array = _grid.get(c, PackedInt32Array())
		cell.append(i)   # packed arrays are copy-on-write: store the result back
		_grid[c] = cell
	for e in _edges.size() / 2:
		var a := pos[_edges[e * 2]]
		var b := pos[_edges[e * 2 + 1]]
		var c0 := Vector2i(floori(minf(a.x, b.x) / CELL), floori(minf(a.y, b.y) / CELL))
		var c1 := Vector2i(floori(maxf(a.x, b.x) / CELL), floori(maxf(a.y, b.y) / CELL))
		for cx in range(c0.x, c1.x + 1):
			for cy in range(c0.y, c1.y + 1):
				var c := Vector2i(cx, cy)
				var cell: PackedInt32Array = _egrid.get(c, PackedInt32Array())
				cell.append(e)
				_egrid[c] = cell
	_stamp.resize(maxi(count, _edges.size() / 2))
	_stamp.fill(0)


# ------------------------------------------------------------------ state

func refresh_states() -> void:
	for i in count:
		if rank[i] > 0:
			state[i] = ST_LEARNED
			continue
		state[i] = ST_AVAILABLE if requirements_met(i) else ST_LOCKED
	_refresh_matches()


func requirements_met(i: int) -> bool:
	for j in req_all[i]:
		if rank[j] <= 0:
			return false
	if req_any[i].size() > 0:
		for j in req_any[i]:
			if rank[j] > 0:
				return true
		return false
	return true


func can_learn(i: int) -> bool:
	return i >= 0 and rank[i] < ranks[i] and requirements_met(i) and free_points >= cost[i]


func learn(i: int) -> bool:
	if not can_learn(i):
		return false
	rank[i] += 1
	free_points -= cost[i]
	refresh_states()
	_update_path()
	redraw()
	return true


func learned_count() -> int:
	var c := 0
	for i in count:
		if rank[i] > 0 and kind[i] != KIND.root:
			c += 1
	return c


## Missing steps (unlearned talents) on the cheapest way to talent i, i itself included.
func missing_steps(i: int) -> PackedInt32Array:
	var memo := {}
	var out: Dictionary = _missing(i, memo)
	var arr := PackedInt32Array(out.keys())
	arr.sort()
	return arr


func _missing(i: int, memo: Dictionary) -> Dictionary:
	if memo.has(i):
		return memo[i]
	var res := {}
	if rank[i] > 0:
		memo[i] = res
		return res
	res[i] = true
	for j in req_all[i]:
		res.merge(_missing(j, memo))
	if req_any[i].size() > 0:
		var best := {}
		var best_c := 1 << 30
		for j in req_any[i]:
			var m := _missing(j, memo)
			var c := path_cost_of(m.keys())
			if c < best_c:
				best_c = c
				best = m
		res.merge(best)
	memo[i] = res
	return res


func path_cost_of(list: Array) -> int:
	var c := 0
	for j: int in list:
		c += cost[j]
	return c


# ------------------------------------------------------------------ search and filters

func set_search(t: String) -> void:
	search = t.strip_edges().to_lower()
	_refresh_matches()


func set_filter(group: String, value: Variant) -> void:
	match group:
		"type":
			f_type = value
		"state":
			f_state = value
		"topic":
			f_topic = value
		"cost":
			f_cost = value
	_refresh_matches()


func reset_filters(redraw := true) -> void:
	search = ""
	f_type = ""
	f_state = -1
	f_topic = -1
	f_cost = 0
	_refresh_matches(redraw)


func filtering() -> bool:
	return search != "" or f_type != "" or f_state >= 0 or f_topic >= 0 or f_cost > 0


## The one predicate used for highlighting, counting and tests.
func matches(i: int) -> bool:
	if kind[i] == KIND.root:
		return false
	if search != "" and not titles_lc[i].contains(search):
		return false
	if f_type != "" and kind[i] != int(KIND[f_type]):
		return false
	if f_state >= 0 and state[i] != f_state:
		return false
	if f_topic >= 0 and topic[i] != f_topic:
		return false
	if f_cost > 0 and (cost[i] if f_cost < 3 else mini(cost[i], 3)) != f_cost:
		return false
	return true


func _refresh_matches(redraw := true) -> void:
	var on := filtering()
	match_count = 0
	for i in count:
		var m := on and matches(i)
		hit[i] = 1 if m else 0
		if m:
			match_count += 1
	matches_changed.emit(match_count)
	if redraw:
		redraw()


## Next match after the current selection (search results are walked with this).
func next_match() -> int:
	if match_count == 0:
		return -1
	for k in count:
		var i := (maxi(selected, -1) + 1 + k) % count
		if hit[i] == 1:
			focus(i)
			return i
	return -1


# ------------------------------------------------------------------ view

func fit_all() -> void:
	if count == 0 or size.x < 10.0:
		_needs_fit = true
		return
	_needs_fit = false
	var r := Rect2(pos[0], Vector2.ZERO)
	for p in pos:
		r = r.expand(p)
	r = r.grow(120.0)
	zoom = clampf(minf(size.x / r.size.x, size.y / r.size.y), 0.05, 2.6)
	offset = size * 0.5 - r.get_center() * zoom
	_view_changed()


func zoom_at(factor: float, at: Vector2) -> void:
	var nz := clampf(zoom * factor, 0.05, 2.6)
	offset = at + (offset - at) * (nz / zoom)
	zoom = nz
	_view_changed()


## Full redraw of the graph (data, filters, selection or level of detail changed).
func redraw() -> void:
	if _canvas:
		_settle = 0.0
		_pending = true   # content will be drawn with the offset and zoom of the draw moment
		_canvas.position = Vector2.ZERO
		_canvas.scale = Vector2.ONE
		_canvas.queue_redraw()


func _lod() -> int:
	return 0 if zoom < OVERVIEW_ZOOM else (1 if zoom < LABEL_ZOOM else 2)


## Pan / zoom: move and scale the drawn canvas; redraw only when the level of detail changes,
## the scale drifts too far or the screen leaves the drawn margin.
func _view_changed() -> void:
	if _canvas == null or _pending:
		return
	var k := zoom / _d_zoom
	_canvas.scale = Vector2(k, k)
	_canvas.position = offset - _d_off * k
	var seen := Rect2(-_canvas.position / k, size / k)
	if _lod() != _d_lod or k < 0.8 or k > 1.25 or not _d_rect.encloses(seen):
		redraw()
	else:
		_settle = 0.25   # crisp text once the gesture rests


func _process(delta: float) -> void:
	if _settle > 0.0:
		_settle -= delta
		if _settle <= 0.0 and _canvas.scale != Vector2.ONE:
			redraw()


func to_screen(p: Vector2) -> Vector2:
	return offset + p * zoom


func select(i: int, remember := true) -> void:
	if remember and selected >= 0 and i != selected:
		history.append(selected)
		if history.size() > 32:
			history.pop_front()
	selected = i
	_update_path()
	redraw()
	node_selected.emit(i)


func back() -> void:
	if history.is_empty():
		select(-1, false)
		return
	focus(history.pop_back(), false)


func _update_path() -> void:
	path = missing_steps(selected) if selected >= 0 else PackedInt32Array()


## Centres the view on a talent (search results, back).
func focus(i: int, remember := true) -> void:
	if i < 0:
		return
	zoom = maxf(zoom, 1.0)
	offset = size * 0.5 - pos[i] * zoom
	select(i, remember)


# ------------------------------------------------------------------ drawing

func _visible_cells(screen_rect := Rect2()) -> Array:
	if screen_rect.size == Vector2.ZERO:
		screen_rect = Rect2(Vector2.ZERO, size)
	var pad := 40.0 / zoom + 30.0   # node radius, halo and label below the node
	var tl := (screen_rect.position - offset) / zoom - Vector2(pad, pad)
	var br := (screen_rect.end - offset) / zoom + Vector2(pad, pad)
	var c0 := Vector2i(floori(tl.x / CELL), floori(tl.y / CELL))
	var c1 := Vector2i(floori(br.x / CELL), floori(br.y / CELL))
	var out := []
	for cx in range(c0.x, c1.x + 1):
		for cy in range(c0.y, c1.y + 1):
			out.append(Vector2i(cx, cy))
	return out


func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO, size), Color("110e16"))


## Graph pass: drawn into _canvas in screen space of the moment, with a margin around the screen;
## panning and small zoom steps only move / scale _canvas until a redraw is due (_view_changed).
func _draw_graph() -> void:
	var t0 := Time.get_ticks_usec()
	_pending = false
	_d_off = offset
	_d_zoom = zoom
	_d_lod = _lod()
	_d_rect = Rect2(Vector2.ZERO, size).grow_individual(size.x * MARGIN, size.y * MARGIN, size.x * MARGIN, size.y * MARGIN)
	if count == 0:
		return
	var ci := _canvas
	var overview := zoom < OVERVIEW_ZOOM
	var filt := filtering()
	var cells := _visible_cells(_d_rect)
	_stamp_id += 1
	# --- edges, batched by class
	var b_learn := PackedVector2Array()
	var b_open := PackedVector2Array()
	var b_lock := PackedVector2Array()
	var b_cross := PackedVector2Array()
	var b_any := PackedVector2Array()
	var b_path := PackedVector2Array()
	var b_faded := PackedVector2Array()
	var in_path := {}
	for j in path:
		in_path[j] = true
	var ne := 0
	for c in cells:
		if not _egrid.has(c):
			continue
		for e in (_egrid[c] as PackedInt32Array):
			if _stamp[e] == _stamp_id:
				continue
			_stamp[e] = _stamp_id
			ne += 1
			var a := _edges[e * 2]
			var b := _edges[e * 2 + 1]
			var pa := to_screen(pos[a])
			var pb := to_screen(pos[b])
			if (in_path.has(b) or b == selected) and (in_path.has(a) or rank[a] > 0) and selected >= 0:
				b_path.append_array([pa, pb])
			elif filt and hit[a] == 0 and hit[b] == 0:
				b_faded.append_array([pa, pb])
			elif _edge_any[e] == 1:
				b_any.append_array([pa, pb])
			elif topic[a] != topic[b] and kind[a] != KIND.root:
				b_cross.append_array([pa, pb])
			elif state[a] == ST_LEARNED and state[b] == ST_LEARNED:
				b_learn.append_array([pa, pb])
			elif state[b] == ST_AVAILABLE:
				b_open.append_array([pa, pb])
			else:
				b_lock.append_array([pa, pb])
	var w := clampf(zoom * 2.4, 1.0, 3.2)
	for pair in [[b_faded, Color(1, 1, 1, 0.04), 1.0], [b_lock, Color(1, 1, 1, 0.13), w * 0.6], [b_open, Color(1, 1, 1, 0.34), w * 0.7],
			[b_cross, Color(VDUI.ACCENT_HI, 0.38), w * 0.7], [b_any, Color(MATCH.lerp(VDUI.ACCENT_HI, 0.5), 0.32), w * 0.6],
			[b_learn, Color(VDUI.ACCENT_HI, 0.9), w], [b_path, VDUI.GOLD, w * 1.3]]:
		if not (pair[0] as PackedVector2Array).is_empty():
			ci.draw_multiline(pair[0], pair[1], pair[2])
	# --- nodes
	var font := VDUI.font()
	var r0 := clampf(13.0 * zoom, 2.5, 24.0)
	var screen := _d_rect.grow(30)
	var nn := 0
	var labels := 0
	for c in cells:
		if not _grid.has(c):
			continue
		for i in (_grid[c] as PackedInt32Array):
			var p := to_screen(pos[i])
			if not screen.has_point(p):
				continue
			nn += 1
			var col: Color = colors[topic[i]] if topic[i] >= 0 else VDUI.ACCENT_HI
			var m := hit[i] == 1
			var fade := 0.18 if (filt and not m and i != selected) else 1.0
			if overview:
				var rr := r0 * (1.0 if kind[i] == KIND.passive else 1.5) + (2.0 if m else 0.0)
				var cc := col if state[i] == ST_LEARNED else (Color(1, 1, 1, 0.9) if state[i] == ST_AVAILABLE else Color(0.42, 0.4, 0.46))
				if m:
					ci.draw_circle(p, rr + 3.0, Color(MATCH, 0.85))
				ci.draw_circle(p, rr, Color(cc, fade))
				if i == selected or in_path.has(i):
					ci.draw_arc(p, rr + 4.0, 0, TAU, 16, VDUI.GOLD, 2.0)
				continue
			_draw_node(ci, i, p, r0, col, m, fade, in_path.has(i))
			if zoom >= LABEL_ZOOM and fade > 0.5 and labels < 260:
				labels += 1
				var tx := titles[i] + ("" if kind[i] == KIND.root else "  ·  %d" % cost[i])
				ci.draw_string(font, p + Vector2(-80, _radius(i, r0) + 16), tx, HORIZONTAL_ALIGNMENT_CENTER, 160, 12,
					Color(VDUI.TEXT_DIM, 0.95 * fade))
	# --- topic titles (overview and mid zoom)
	if zoom < LABEL_ZOOM:
		var bold := VDUI.font(true)
		var fs := 18 if overview else 14
		var taken: Array[Rect2] = []
		for tp: Dictionary in topics:
			var p := to_screen(tp.center)
			if not screen.has_point(p):
				continue
			var tw := bold.get_string_size(tp.title, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x
			var r := Rect2(p.x - tw * 0.5 - 6, p.y - 34, tw + 12, 24)
			for k in 6:   # titles of close topics (columns, lanes) stagger instead of overlapping
				var hit_r := false
				for o in taken:
					hit_r = hit_r or o.intersects(r)
				if not hit_r:
					break
				r.position.y += 24 if k % 2 == 0 else -48 - 24 * k
			taken.append(r)
			ci.draw_rect(r, Color(0.07, 0.06, 0.09, 0.55))
			ci.draw_string(bold, Vector2(r.position.x + 6, r.position.y + 18), tp.title, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, Color(tp.color, 0.95))
	stats.nodes_drawn = nn
	stats.edges_drawn = ne
	stats.draw_ms = (Time.get_ticks_usec() - t0) / 1000.0


func _radius(i: int, r0: float) -> float:
	return r0 * [1.0, 1.3, 1.75, 1.6][kind[i]]


func _draw_node(ci: Control, i: int, p: Vector2, r0: float, col: Color, m: bool, fade: float, on_path: bool) -> void:
	var r := _radius(i, r0)
	var fill_c: Color
	var rim: Color
	match state[i]:
		ST_LEARNED:
			fill_c = col
			rim = col.lightened(0.45)
		ST_AVAILABLE:
			fill_c = col.darkened(0.62)
			rim = Color(1, 1, 1, 0.95)
		_:
			fill_c = Color(0.17, 0.16, 0.2)
			rim = Color(1, 1, 1, 0.22)
	fill_c.a *= fade
	rim.a *= fade
	if m:
		ci.draw_circle(p, r + 9.0, Color(MATCH, 0.16))
		ci.draw_arc(p, r + 6.0, 0, TAU, 32, MATCH, 2.4, true)
	elif state[i] == ST_AVAILABLE and fade > 0.5:
		ci.draw_circle(p, r * 1.55, Color(col, 0.13))
	var pts := shape(kind[i], p, r)
	ci.draw_colored_polygon(pts, fill_c)
	pts.append(pts[0])
	ci.draw_polyline(pts, rim, 1.8, true)
	if kind[i] == KIND.root:
		ci.draw_arc(p, r * 0.6, 0, TAU, 24, Color(VDUI.ACCENT_HI, fade), 2.0, true)
	if ranks[i] > 1 and zoom > 0.6:
		for k in ranks[i]:
			var q := p + Vector2((k - (ranks[i] - 1) * 0.5) * 7.0, r + 5.0)
			ci.draw_circle(q, 2.4, Color(col.lightened(0.3) if k < rank[i] else Color(1, 1, 1, 0.25), fade))
	if on_path and i != selected:
		ci.draw_circle(p + Vector2(r * 0.75, -r * 0.75), 4.0, VDUI.GOLD)
	if i == selected:
		ci.draw_arc(p, r + 6.0 + (4.0 if m else 0.0), 0, TAU, 40, VDUI.GOLD, 3.0, true)
		ci.draw_arc(p, r + 11.0 + (4.0 if m else 0.0), 0, TAU, 40, Color(VDUI.GOLD, 0.45), 1.5, true)


static func shape(k: int, c: Vector2, r: float) -> PackedVector2Array:
	var pts := PackedVector2Array()
	var n: int = [18, 4, 6, 24][k]
	var rot := PI / 6.0 if k == 2 else 0.0
	for i in n:
		var a := TAU * i / n + rot
		pts.append(c + Vector2(cos(a), sin(a)) * r)
	return pts


# ------------------------------------------------------------------ input

func _gui_input(e: InputEvent) -> void:
	if e is InputEventScreenTouch:
		if e.pressed:
			_touches[e.index] = e.position
			if _touches.size() == 1:
				_moved = 0.0
				_cancel_select = false
			else:
				_cancel_select = true   # a second finger: zoom, never a select
		else:
			_touches.erase(e.index)
			if _touches.is_empty() and _moved < 12.0 and not _cancel_select:
				pick(e.position)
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
			_moved += e.relative.length()
			if _moved >= 12.0:
				offset += e.relative
				_view_changed()
		accept_event()
	elif e is InputEventMouseButton:
		if e.device == InputEvent.DEVICE_ID_EMULATION:
			return   # touch already handled
		if e.button_index == MOUSE_BUTTON_WHEEL_UP and e.pressed:
			zoom_at(1.12, e.position)
		elif e.button_index == MOUSE_BUTTON_WHEEL_DOWN and e.pressed:
			zoom_at(1.0 / 1.12, e.position)
		elif e.button_index == MOUSE_BUTTON_LEFT:
			_drag = e.pressed
			if e.pressed:
				_moved = 0.0
				grab_focus()
			elif _moved < 8.0:
				pick(e.position)
		accept_event()
	elif e is InputEventMouseMotion and _drag and e.device != InputEvent.DEVICE_ID_EMULATION:
		offset += e.relative
		_moved += e.relative.length()
		_view_changed()
	elif e is InputEventMagnifyGesture:
		zoom_at(e.factor, e.position)
	elif e is InputEventKey and e.pressed:
		var step := 60.0
		match e.physical_keycode:
			KEY_LEFT, KEY_A:
				offset.x += step
			KEY_RIGHT, KEY_D:
				offset.x -= step
			KEY_UP, KEY_W:
				offset.y += step
			KEY_DOWN, KEY_S:
				offset.y -= step
			KEY_EQUAL, KEY_KP_ADD:
				zoom_at(1.2, size * 0.5)
			KEY_MINUS, KEY_KP_SUBTRACT:
				zoom_at(1.0 / 1.2, size * 0.5)
			KEY_F:
				fit_all()
			KEY_BACKSPACE:
				back()
			_:
				return
		_view_changed()
		accept_event()


func _span() -> float:
	if _touches.size() < 2:
		return 0.0
	var v: Array = _touches.values()
	return (v[0] as Vector2).distance_to(v[1])


func _center() -> Vector2:
	var v: Array = _touches.values()
	return ((v[0] as Vector2) + (v[1] as Vector2)) * 0.5


## Selects the talent under a screen point (touch radius grows when zoomed out).
func pick(at: Vector2) -> void:
	var lp := (at - offset) / zoom
	var reach := 30.0 / zoom
	var best := -1
	var best_d := reach
	var c := Vector2i(floori(lp.x / CELL), floori(lp.y / CELL))
	for dx in range(-1, 2):
		for dy in range(-1, 2):
			for i in (_grid.get(c + Vector2i(dx, dy), PackedInt32Array()) as PackedInt32Array):
				var d := pos[i].distance_to(lp)
				if d < best_d:
					best = i
					best_d = d
	select(best)
