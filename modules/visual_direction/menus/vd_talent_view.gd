class_name VDTalentView
extends Control
## Talent graph view (TASK-ART-009D, reworked in TASK-ART-011), for trees of hundreds of talents
## and catalogues of thousands. Data: a track in the TASK-013 shape (talents + separate layout),
## optionally with "progress": {talent id: learned ranks}.
##
## Reading a talent (each state has its own channel, so they never hide each other):
##   icon   = what it is (icon_id of the talent)
##   shape  = type      circle passive, cut square with a double rim active, big hexagon keystone
##   fill   = learning  learned: filled with the topic colour, bright icon; available: dark fill,
##                      white rim, soft glow; locked: grey, dim icon
##   ring   = ranks     one arc per rank around multi-rank talents, filled when learned
##   gold   = selection: double ring, links and dots of the missing steps to it
##   violet = links to talents that the selected one opens
##   aqua   = matches the search / filters (any state); the rest fades to 18 %
##   links  : solid = required, dashed = one of several alternatives
##
## Why it can no longer end up empty (v3 lost all nodes while zooming / panning):
##   1. Godot culls a Control's drawing by the Control's RECT. The cached canvas had size 0, so as
##      soon as it was moved left or up by one pixel its rect left the screen and everything drawn
##      in it disappeared until the next redraw. The canvas now covers exactly what it draws.
##   2. Panning had no limits: the graph could be thrown away. The screen centre now stays inside
##      the graph's bounds, and when a gesture ends over an empty spot the nearest talent slides
##      into view (recover()). Broken numbers (NaN / INF) fall back to the overview.
##   3. A finger whose release never arrived (focus lost, menu hidden) stayed "down" and turned
##      later pans into zooms: fingers are dropped on focus loss and hiding.
## Input: one touch selects on release, moving past 12 px pans with inertia; two fingers zoom and
## pan around their midpoint. Mouse: drag, wheel. Keys: arrows / WASD, + / -, F overview,
## C selected, Backspace back.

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
const NODE_R := 19.0       ## radius of a passive talent in layout units
const MIN_ZOOM := 0.05
const MAX_ZOOM := 2.2
const FOCUS_ZOOM := 1.36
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
var rpg: RefCounted
var indices := {}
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
var smooth := true                     ## animate focus / overview / recovery
var icons: Array[Texture2D] = []
var icon_of := PackedInt32Array()      ## index into icons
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
var _bounds := Rect2()                 ## of all talents, layout units
var _overview := true                  ## showing the overview, the player has not moved the view
var _vel := Vector2.ZERO               ## pan inertia, px/s
var _samples: Array = []
var _goal := []                        ## [offset, zoom] of a running camera move
var _kids: Array[PackedInt32Array] = []   ## talents that require talent i
var _pending := false


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_STOP
	focus_mode = Control.FOCUS_ALL
	clip_contents = true
	_canvas = Control.new()
	_canvas.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_canvas.draw.connect(_draw_graph)
	add_child(_canvas)
	resized.connect(_on_resized)


func _on_resized() -> void:
	_goal = []
	if _needs_fit or _overview:   # not moved by the player yet: keep the whole graph in view
		var sm := smooth
		smooth = false
		fit_all()
		smooth = sm
	_clamp_view()
	redraw()


func _notification(what: int) -> void:
	if what == NOTIFICATION_VISIBILITY_CHANGED or what == NOTIFICATION_APPLICATION_FOCUS_OUT \
			or what == NOTIFICATION_WM_WINDOW_FOCUS_OUT or what == NOTIFICATION_EXIT_TREE:
		_touches.clear()
		_drag = false
		_vel = Vector2.ZERO
		if what == NOTIFICATION_VISIBILITY_CHANGED and is_visible_in_tree():
			redraw()


# ------------------------------------------------------------------ data

func load_track(t: Dictionary) -> void:
	track = t
	var tl: Array = t.talents
	count = tl.size()
	var index := {}
	indices = index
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
	icon_of.resize(count)
	icons.clear()
	var icon_index := {}
	_kids.clear()
	for i in count:
		_kids.append(PackedInt32Array())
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
		var iid := String(d.get("icon_id", ""))
		if not icon_index.has(iid):
			icon_index[iid] = icons.size()
			icons.append(VDUI.icon(iid) if iid != "" else null)
		icon_of[i] = icon_index[iid]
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
			_kids[j].append(i)
		for j in y:
			_edges.append_array([j, i])
			_edge_any.append(1)
			_kids[j].append(i)
		if topic[i] >= 0:
			topics[topic[i]].center += pos[i]
			topics[topic[i]].n += 1
	for tp: Dictionary in topics:
		tp.center /= maxf(float(tp.n), 1.0)
	if t.has("progress"):
		for i in count:
			rank[i] = clampi(int((t.progress as Dictionary).get(ids[i], rank[i])), 0, ranks[i])
	_bounds = Rect2(pos[0], Vector2.ZERO) if count > 0 else Rect2()
	for q in pos:
		_bounds = _bounds.expand(q)
	_build_grid()
	selected = -1
	history.clear()
	path = PackedInt32Array()
	reset_filters(false)
	refresh_states()
	var sm := smooth
	smooth = false
	fit_all()
	smooth = sm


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
		state[i] = ST_AVAILABLE if can_learn(i) else ST_LOCKED
	_refresh_matches()


func can_learn(i: int) -> bool:
	if not rpg or i<0 or i>=count:
		return false
	var node: Dictionary = rpg.TREE[ids[i]]
	return rank[i]<ranks[i] and rpg.routes_met(node) and rpg.available(node.track)>=cost[i]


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
	var best := {}
	var best_c := 1 << 30
	for route: Array in rpg.TREE[ids[i]].routes:
		var path_nodes := {}
		# A hybrid can also be unlocked in another profession. Only draw a
		# complete local path or an already satisfied external alternative.
		var local := true
		for id in route:
			if indices.has(id):
				path_nodes.merge(_missing(indices[id],memo))
			elif not rpg.rank(id):
				local = false
		if not local:
			continue
		var c := path_cost_of(path_nodes.keys())
		if c<best_c:
			best = path_nodes
			best_c = c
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
func next_match(dir := 1) -> int:
	if match_count == 0:
		return -1
	for k in count:
		var i := posmod((selected if selected >= 0 else (-1 if dir > 0 else 0)) + dir * (k + 1), count)
		if hit[i] == 1:
			focus(i)
			return i
	return -1


# ------------------------------------------------------------------ view

## The whole graph on the screen.
func fit_all() -> void:
	if count == 0 or size.x < 10.0:
		_needs_fit = true
		return
	_needs_fit = false
	var r := _bounds.grow(70.0)
	var z := clampf(minf(size.x / r.size.x, size.y / r.size.y), MIN_ZOOM, MAX_ZOOM)
	_go(size * 0.5 - r.get_center() * z, z)
	_overview = true


## Centres the view on the selected talent (or shows everything when nothing is selected).
func resume_camera(state:Array)->void:
	if not is_inside_tree() or not count:return
	_goal=[]
	_overview=false
	_needs_fit=false
	zoom=clampf(state[0],MIN_ZOOM,MAX_ZOOM)
	offset=state[1]
	_clamp_view()
	_view_changed()

func center_selected() -> void:
	if selected < 0:
		fit_all()
		return
	var z := maxf(zoom, FOCUS_ZOOM)
	_go(size * 0.5 - pos[selected] * z, z)


func zoom_at(factor: float, at: Vector2) -> void:
	_goal = []
	_overview = false
	_vel = Vector2.ZERO
	var nz := clampf(zoom * factor, MIN_ZOOM, MAX_ZOOM)
	offset = at + (offset - at) * (nz / zoom)
	zoom = nz
	_clamp_view()
	_view_changed()


func _go(o: Vector2, z: float) -> void:
	_overview = false
	_vel = Vector2.ZERO
	if smooth and is_visible_in_tree():
		_goal = [o, z]
		return
	_goal = []
	offset = o
	zoom = z
	_clamp_view()
	_view_changed()


## Keeps the screen centre inside the graph and the numbers finite.
func _clamp_view() -> void:
	if count == 0 or size.x < 1.0:
		return
	if not (is_finite(zoom) and is_finite(offset.x) and is_finite(offset.y)) or zoom <= 0.0:
		push_warning("VDTalentView: broken view state, back to the overview")
		var r := _bounds.grow(70.0)
		zoom = clampf(minf(size.x / r.size.x, size.y / r.size.y), MIN_ZOOM, MAX_ZOOM)
		offset = size * 0.5 - r.get_center() * zoom
		return
	var c := (size * 0.5 - offset) / zoom
	var k := c.clamp(_bounds.position, _bounds.end)
	if k != c:
		offset = size * 0.5 - k * zoom
		_vel = Vector2.ZERO


## Index of a talent on the screen, -1 if there is none.
func any_visible(inset := 0.0) -> int:
	var r := Rect2(Vector2.ZERO, size).grow(-inset)
	for c: Vector2i in _visible_cells():
		if _grid.has(c):
			for i in (_grid[c] as PackedInt32Array):
				if r.has_point(to_screen(pos[i])):
					return i
	return -1


## Never leave an empty screen: brings the nearest talent in when the view rests on a gap.
func recover() -> bool:
	if count == 0 or size.x < 10.0 or any_visible(12.0) >= 0:
		return false
	var c := (size * 0.5 - offset) / zoom
	var best := 0
	var bd := INF
	for i in count:
		var d := pos[i].distance_squared_to(c)
		if d < bd:
			bd = d
			best = i
	_go(size * 0.5 - pos[best] * zoom, zoom)
	return true


## Full redraw of the graph (data, filters, selection or level of detail changed).
func redraw() -> void:
	if _canvas == null:
		return
	_settle = 0.0
	_pending = true   # content will be drawn with the offset and zoom of the draw moment
	_d_rect = Rect2(Vector2.ZERO, size).grow_individual(size.x * MARGIN, size.y * MARGIN, size.x * MARGIN, size.y * MARGIN)
	# the canvas covers what it draws: Godot culls a Control's drawing by the Control's rect
	_canvas.scale = Vector2.ONE
	_canvas.position = _d_rect.position
	_canvas.size = _d_rect.size
	_canvas.queue_redraw()


func _lod() -> int:
	return 0 if zoom < OVERVIEW_ZOOM else (1 if zoom < LABEL_ZOOM else 2)


## Pan / zoom: move and scale the drawn canvas; redraw only when the level of detail changes,
## the scale drifts too far or the screen leaves the drawn margin.
func _view_changed() -> void:
	if _canvas == null or _pending:
		return
	var k := zoom / _d_zoom
	var base := offset - _d_off * k
	_canvas.scale = Vector2(k, k)
	_canvas.position = base + _d_rect.position * k
	var seen := Rect2(-base / k, size / k)
	if _lod() != _d_lod or k < 0.8 or k > 1.25 or not _d_rect.encloses(seen):
		redraw()
	else:
		_settle = 0.25   # crisp text once the gesture rests


func _process(delta: float) -> void:
	if not _goal.is_empty():
		var t := 1.0 - exp(-14.0 * delta)
		var z0 := zoom
		zoom = lerpf(zoom, _goal[1], t)
		# move the layout point under the screen centre, not the raw offset: no swinging while zooming
		var c0 := (size * 0.5 - offset) / z0
		var c1: Vector2 = (size * 0.5 - _goal[0]) / float(_goal[1])
		offset = size * 0.5 - c0.lerp(c1, t) * zoom
		if absf(zoom - _goal[1]) < 0.002 * zoom and offset.distance_to(_goal[0]) < 1.0:
			offset = _goal[0]
			zoom = _goal[1]
			_goal = []
		_clamp_view()
		_view_changed()
	elif _vel != Vector2.ZERO:
		offset += _vel * delta
		_vel *= exp(-4.5 * delta)
		if _vel.length() < 20.0:
			_vel = Vector2.ZERO
		_clamp_view()
		_view_changed()
		if _vel == Vector2.ZERO:
			recover()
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
	select(i, remember)
	center_selected()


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
	stats.nodes_drawn = 0
	if count == 0:
		return
	var ci := _canvas
	ci.draw_set_transform(-_d_rect.position)   # below: screen coordinates of this moment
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
	var b_kids := PackedVector2Array()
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
			elif a == selected and selected >= 0:
				b_kids.append_array([pa, pb])
			elif filt and hit[a] == 0 and hit[b] == 0:
				b_faded.append_array([pa, pb])
			elif _edge_any[e] == 1:
				if overview:
					b_any.append_array([pa, pb])
				else:
					_dash(b_any, pa, pb)
			elif topic[a] != topic[b] and kind[a] != KIND.root:
				b_cross.append_array([pa, pb])
			elif state[a] == ST_LEARNED and state[b] == ST_LEARNED:
				b_learn.append_array([pa, pb])
			elif state[b] == ST_AVAILABLE:
				b_open.append_array([pa, pb])
			else:
				b_lock.append_array([pa, pb])
	var w := clampf(zoom * 3.0, 1.0, 4.0)
	for pair in [[b_faded, Color(1, 1, 1, 0.05), 1.0], [b_lock, Color(1, 1, 1, 0.3), w * 0.72], [b_open, Color(1, 1, 1, 0.5), w * 0.8],
			[b_cross, Color(1, 1, 1, 0.2), w * 0.6], [b_any, Color(1, 1, 1, 0.34), w * 0.7],
			[b_learn, Color(VDUI.ACCENT_HI, 0.9), w], [b_kids, VDUI.ACCENT_HI, w * 1.1], [b_path, VDUI.GOLD, w * 1.3]]:
		if not (pair[0] as PackedVector2Array).is_empty():
			ci.draw_multiline(pair[0], pair[1], pair[2])
	# --- nodes
	var font := VDUI.font()
	var r0 := clampf(30.0 * zoom, 2.5, 41.0) if rpg else clampf(NODE_R * zoom, 2.5, 42.0)
	var icon_draws := {}   ## icon index -> [[rect, colour]], drawn together: one texture, one batch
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
			if icons[icon_of[i]] != null and r0 >= 8.0:
				var s := _radius(i, r0) * 1.42
				var a: float = [0.76, 0.96, 1.0][state[i]] * fade
				if not icon_draws.has(icon_of[i]):
					icon_draws[icon_of[i]] = []
				icon_draws[icon_of[i]].append([Rect2(p - Vector2(s, s) * 0.5, Vector2(s, s)), Color(1, 1, 1, a)])
			if zoom >= (1.29 if rpg else LABEL_ZOOM) and fade > 0.5 and labels < 260:
				labels += 1
				ci.draw_string(font, p + Vector2(-80, _radius(i, r0) + 20), titles[i], HORIZONTAL_ALIGNMENT_CENTER, 160, 13,
					Color(VDUI.TEXT if i == selected else VDUI.TEXT_DIM, 0.95 * fade))
	for k: int in icon_draws:
		for e: Array in icon_draws[k]:
			ci.draw_texture_rect(icons[k], e[0], false, e[1])
	# --- topic titles (overview and mid zoom)
	if zoom < LABEL_ZOOM and not rpg:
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


## Dashes of ~7 px for links that are alternatives.
static func _dash(out: PackedVector2Array, a: Vector2, b: Vector2) -> void:
	var n := clampi(int(a.distance_to(b) / 14.0), 1, 60)
	for k in n:
		out.append(a.lerp(b, (k + 0.2) / n))
		out.append(a.lerp(b, (k + 0.75) / n))


func _radius(i: int, r0: float) -> float:
	return r0 * ([1.0, 1.08, 1.20, 1.15] if rpg else [1.0, 1.12, 1.5, 1.4])[kind[i]]


func _draw_node(ci: Control, i: int, p: Vector2, r0: float, col: Color, m: bool, fade: float, on_path: bool) -> void:
	var r := _radius(i, r0)
	var fill_c: Color
	var rim: Color
	match state[i]:
		ST_LEARNED:
			fill_c = col.darkened(0.28)
			rim = col.lightened(0.5)
		ST_AVAILABLE:
			fill_c = col.darkened(0.74)
			rim = Color(1, 1, 1, 0.95)
		_:
			fill_c = Color(0.13, 0.12, 0.155)
			rim = Color(1, 1, 1, 0.2)
	rim.a *= fade
	if m:
		ci.draw_circle(p, r + 10.0, Color(MATCH, 0.18))
		ci.draw_arc(p, r + 7.0, 0, TAU, 32, MATCH, 2.6, true)
	elif state[i] == ST_AVAILABLE and fade > 0.5:
		ci.draw_circle(p, r * 1.4, Color(col, 0.16))
	var pts := shape(kind[i], p, r)
	# opaque under the fill: links never show through a faded or locked talent
	ci.draw_colored_polygon(pts, Color("110e16").lerp(fill_c, fade))
	pts.append(pts[0])
	ci.draw_polyline(pts, rim, clampf(r0 * 0.1, 1.4, 3.0), true)
	if kind[i] == KIND.active or kind[i] == KIND.keystone:   # abilities carry a second rim
		var inner := shape(kind[i], p, r * 0.86)
		inner.append(inner[0])
		ci.draw_polyline(inner, Color(rim, rim.a * 0.55), 1.2, true)
	if ranks[i] > 1 and r0 > 9.0:
		var step := TAU / ranks[i]
		for k in ranks[i]:
			var a0 := -PI * 0.5 + step * k + 0.12
			ci.draw_arc(p, r + 4.0, a0, a0 + step - 0.24, 12, Color(col.lightened(0.35), fade) if k < rank[i] else Color(1, 1, 1, 0.2 * fade), 3.0, true)
	if on_path and i != selected:
		ci.draw_circle(p + Vector2(r * 0.78, -r * 0.78), 5.0, VDUI.GOLD)
	if i == selected:
		ci.draw_arc(p, r + 9.0 + (4.0 if m else 0.0), 0, TAU, 40, VDUI.GOLD, 3.0, true)
		ci.draw_arc(p, r + 14.0 + (4.0 if m else 0.0), 0, TAU, 40, Color(VDUI.GOLD, 0.45), 1.5, true)


static func shape(k: int, c: Vector2, r: float) -> PackedVector2Array:
	var pts := PackedVector2Array()
	if k == 1:   # cut square
		var s := r * 0.96
		var q := r * 0.34
		for v in [Vector2(-s + q, -s), Vector2(s - q, -s), Vector2(s, -s + q), Vector2(s, s - q), Vector2(s - q, s), Vector2(-s + q, s), Vector2(-s, s - q), Vector2(-s, -s + q)]:
			pts.append(c + v)
		return pts
	var n: int = [24, 4, 6, 28][k]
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
			_goal = []
			_vel = Vector2.ZERO
			if _touches.size() == 1:
				_moved = 0.0
				_cancel_select = false
				_samples = [[Time.get_ticks_msec(), e.position]]
			else:
				_cancel_select = true   # a second finger: zoom, never a select
		else:
			_touches.erase(e.index)
			_samples = [] if _cancel_select else _samples
			if _touches.is_empty():
				if e.canceled:
					recover()
				elif _moved < 12.0 and not _cancel_select:
					pick(e.position)
				else:
					_fling()
		_pinch = _span()
		accept_event()
	elif e is InputEventScreenDrag:
		if not _touches.has(e.index):
			return   # its press went elsewhere, or it was dropped with the focus
		var before := _center() if _touches.size() >= 2 else Vector2.ZERO
		_touches[e.index] = e.position
		if _touches.size() >= 2:
			var s := _span()
			offset += _center() - before
			if _pinch > 8.0 and s > 8.0:
				zoom_at(s / _pinch, _center())
			_pinch = s
		else:
			_moved += e.relative.length()
			if _moved >= 12.0:
				_pan(e.relative, e.position)
		accept_event()
	elif e is InputEventMouseButton:
		if e.device == InputEvent.DEVICE_ID_EMULATION:
			return   # touch already handled
		_goal = []
		if e.button_index == MOUSE_BUTTON_WHEEL_UP and e.pressed:
			zoom_at(1.12, e.position)
		elif e.button_index == MOUSE_BUTTON_WHEEL_DOWN and e.pressed:
			zoom_at(1.0 / 1.12, e.position)
		elif e.button_index == MOUSE_BUTTON_LEFT:
			_drag = e.pressed
			if e.pressed:
				_moved = 0.0
				_vel = Vector2.ZERO
				_samples = [[Time.get_ticks_msec(), e.position]]
				grab_focus()
			elif _moved < 8.0:
				pick(e.position)
			else:
				_fling()
		accept_event()
	elif e is InputEventMouseMotion and _drag and e.device != InputEvent.DEVICE_ID_EMULATION:
		if (e.button_mask & MOUSE_BUTTON_MASK_LEFT) == 0:
			_drag = false   # released outside
			recover()
			return
		_moved += e.relative.length()
		_pan(e.relative, e.position)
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
			KEY_C:
				center_selected()
			KEY_BACKSPACE:
				back()
			_:
				return
		_clamp_view()
		_view_changed()
		accept_event()


func _pan(d: Vector2, at: Vector2) -> void:
	_overview = false
	offset += d
	_clamp_view()
	_view_changed()
	_samples.append([Time.get_ticks_msec(), at])
	while _samples.size() > 2 and _samples[-1][0] - _samples[0][0] > 90:
		_samples.pop_front()


## End of a pan: inertia after a quick swipe, otherwise make sure something is on the screen.
func _fling() -> void:
	var now := Time.get_ticks_msec()
	if _samples.size() > 1 and now - _samples[-1][0] < 60 and _samples[-1][0] > _samples[0][0]:
		_vel = ((_samples[-1][1] - _samples[0][1]) / ((now - _samples[0][0]) / 1000.0)).limit_length(4000.0)
	if _vel.length() < 60.0:
		_vel = Vector2.ZERO
		recover()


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
	var reach := (maxf(30.0,minf(36.0*zoom,50.0)) if rpg else 30.0) / zoom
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
	if rpg and best>=0 and selected==best:
		center_selected()
	else:
		select(best)
