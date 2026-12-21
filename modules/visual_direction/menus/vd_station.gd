class_name VDStation
extends VDMenu
## Profession window of a station (TASK-ART-010, simplified in TASK-ART-011): the forge, the
## workbench, the fire and stations that do not exist yet share one frame, but each craft is done
## with its own hands-on view (VDActivity). Left: what can be made; right: the picture, what goes
## in, what is missing, one button.
##
##   app.workshop_view(station) -> {title, icon, professions: [{id, title, level}], recipes: [{id,
##       profession, title, icon, count, ingredients: [{title, icon, have, need}], tools: [{title,
##       icon, have}], level, seconds, reason ("" = can be made)}]}
##   app.craft_start(recipe_id) -> {ok, reason, kind: &"forge" | &"smelt" | &"cook" | ..., }
##   app.activity_view() -> VDActivity view, {} when the work is over; app.activity_act(type, data)
## Without these the DEMO recipes below are used.

const PROFESSIONS := {
	&"hand": ["Ручное изготовление", &"skill_craft"], &"cooking": ["Кулинария", &"stew"], &"wood": ["Деревообработка", &"board"],
	&"smith": ["Кузнечное дело", &"tool_hammer"], &"smelt": ["Плавка", &"ore_iron"], &"leather": ["Обработка кожи", &"leather"],
	&"sewing": ["Шитьё", &"thread"], &"alchemy": ["Алхимия", &"potion_heal"],
}
## Stations -> [title, icon, professions, station names it provides]
const STATIONS := {
	&"smithy": ["Кузница", &"tool_hammer", [&"smith", &"smelt"], ["Горн", "Наковальня"]],
	&"workbench": ["Верстак", &"skill_craft", [&"hand", &"wood", &"leather", &"sewing"], ["Верстак"]],
	&"campfire": ["Костёр", &"stew", [&"cooking"], ["Костёр"]],
}
## Demo practical levels per profession.
const LEVELS := {&"hand": 8, &"cooking": 6, &"wood": 11, &"smith": 9, &"smelt": 7, &"leather": 3, &"sewing": 2, &"alchemy": 0}
## [id, profession, result def, count, ingredients [[def, n]], station, tools [defs], skill level, seconds]
const RECIPES := [
	["ingot_copper", &"smelt", "ingot_copper", 1, [["ore_copper", 2], ["ore_coal", 1]], "Горн", [], 1, 6],
	["ingot_iron", &"smelt", "ingot_iron", 1, [["ore_iron", 3], ["ore_coal", 1]], "Горн", [], 5, 8],
	["nails", &"smith", "nails", 20, [["ingot_iron", 1]], "Наковальня", ["hammer"], 4, 5],
	["axe_iron", &"smith", "axe", 1, [["ingot_iron", 3], ["handle", 1]], "Наковальня", ["hammer"], 12, 14],
	["sword_iron", &"smith", "sword", 1, [["ingot_iron", 4], ["leather", 1]], "Наковальня", ["hammer"], 20, 20],
	["board", &"wood", "board", 4, [["wood", 2]], "Верстак", ["axe"], 1, 4],
	["handle", &"wood", "handle", 2, [["board", 1]], "Верстак", ["knife"], 3, 4],
	["rope", &"hand", "rope", 1, [["fiber", 6]], "", [], 1, 3],
	["bait_fresh", &"hand", "bait_fresh", 10, [["berry", 2]], "", [], 1, 2],
	["leather", &"leather", "leather", 2, [["hide_deer", 1], ["resin", 1]], "Верстак", ["knife"], 2, 10],
	["thread", &"sewing", "thread", 2, [["fiber", 3]], "Верстак", [], 1, 3],
	["cloth", &"sewing", "cloth", 1, [["thread", 4]], "Верстак", [], 5, 8],
	["roast_meat", &"cooking", "roast_meat", 1, [["meat", 1]], "Костёр", [], 1, 5],
	["stew", &"cooking", "stew", 1, [["meat", 1], ["mushroom_brown", 2], ["berry", 1]], "Костёр", [], 4, 9],
	["potion_heal", &"alchemy", "potion_heal", 1, [["mushroom_glow", 1], ["berry", 3]], "Алхимический стол", [], 3, 12],
]

const KINDS := {&"smith": &"forge", &"smelt": &"smelt", &"cooking": &"cook"}   ## craft -> VDActivity, others: a plain ring

var station: StringName = &"smithy"
var panel_id: StringName = &""     ## set by the app: station_smithy / station_workbench / station_campfire
var prof: StringName = &""
var selected := ""
var model: VDInvModel
var data := {}
var activity: VDActivity
var _demo: VDActivityDemo
var _busy := false           ## building the page of a work in progress
var _box: VBoxContainer      ## the right card
var _msg := ""
var _msg_bad := false


func setup(p_app: Node) -> void:
	super.setup(p_app)
	if p_app.has_method("inventory_model"):
		model = p_app.inventory_model()


func _ready() -> void:
	if String(panel_id).begins_with("station_"):
		station = StringName(String(panel_id).trim_prefix("station_"))
	if model == null:
		model = VDInvModel.demo()
	data = _load()
	title = data.title
	icon_id = data.icon
	tabs = (data.professions as Array).map(func(p: Dictionary) -> Array: return [StringName(p.id), p.title])
	super._ready()


func _is_demo() -> bool:
	return app == null or not app.has_method(&"workshop_view")


func _load() -> Dictionary:
	if not _is_demo():
		return app.workshop_view(station)
	var st: Array = STATIONS.get(station, STATIONS[&"smithy"])
	var out := {"title": st[0], "icon": st[1], "professions": [], "recipes": []}
	for p in st[2]:
		out.professions.append({"id": p, "title": PROFESSIONS[p][0], "level": int(LEVELS.get(p, 0))})
	for r: Array in RECIPES:
		if r[1] not in st[2]:
			continue
		var d := model.def(r[2])
		out.recipes.append({"id": r[0], "profession": r[1], "title": d[0], "icon": d[1], "count": int(r[3]), "level": int(r[7]), "seconds": int(r[8]),
			"reason": reason(r),
			"ingredients": r[4].map(func(e: Array) -> Dictionary:
				return {"title": model.def(e[0])[0], "icon": model.def(e[0])[1], "have": model.count_of(e[0]), "need": int(e[1])}),
			"tools": r[6].map(func(t: String) -> Dictionary:
				return {"title": model.def(t)[0], "icon": model.def(t)[1], "have": model.count_of(t) > 0})})
	return out


func _build_tab(id: StringName) -> void:
	data = _load()
	prof = id
	activity = null
	var list: Array = data.recipes.filter(func(r: Dictionary) -> bool: return StringName(r.profession) == id)
	if not list.any(func(r: Dictionary) -> bool: return r.id == selected):
		selected = String(list[0].id) if not list.is_empty() else ""
	var row := hbox(14)
	fill(row)
	body.add_child(row)
	var left := vbox(8)
	row.add_child(expand(left, 1.0))
	for p: Dictionary in data.professions:
		if StringName(p.id) == id:
			left.add_child(VDUI.label("Навык %d" % int(p.level), 16, VDUI.GOLD, true))
	var lst := vbox(6)
	left.add_child(vscroll(lst))
	for r: Dictionary in list:
		lst.add_child(_recipe_row(r))
	var c := card()
	row.add_child(expand(c, 1.3))
	var v := vbox(12)
	c.add_child(v)
	_box = v
	for r: Dictionary in list:
		if r.id == selected:
			_details(v, r)
	if list.is_empty():
		v.add_child(VDUI.label("Здесь пока нечего делать", 16, VDUI.TEXT_DIM))


static func recipe(id: String) -> Array:
	for r in RECIPES:
		if r[0] == id:
			return r
	return []


## "" when the recipe can be made here and now, else the reason (first blocking one).
func reason(r: Array) -> String:
	var provides: Array = STATIONS.get(station, STATIONS[&"smithy"])[3]
	if String(r[5]) != "" and String(r[5]) not in provides:
		return "Нужна станция: %s" % r[5]
	var need_lv := int(r[7])
	var lv := int(LEVELS.get(r[1], 0))
	if lv < need_lv:
		return "Нужен навык «%s» %d (у вас %d)" % [PROFESSIONS[r[1]][0], need_lv, lv]
	for t in r[6]:
		if model.count_of(t) <= 0:
			return "Нужен инструмент: %s" % model.def(t)[0]
	var missing := []
	for ing in r[4]:
		var have := model.count_of(ing[0])
		if have < int(ing[1]):
			missing.append("%s %d/%d" % [model.def(ing[0])[0], have, int(ing[1])])
	if not missing.is_empty():
		return "Не хватает: " + ", ".join(missing)
	return ""


func _recipe_row(r: Dictionary) -> Control:
	var ok: bool = r.reason == ""
	var b := VDUI.button("")
	b.toggle_mode = true
	b.button_pressed = r.id == selected
	b.custom_minimum_size = Vector2(0, 64)
	b.disabled = _busy
	b.add_theme_stylebox_override(&"hover_pressed", b.get_theme_stylebox(&"pressed"))
	b.add_theme_stylebox_override(&"disabled", b.get_theme_stylebox(&"pressed" if r.id == selected else &"normal"))
	var h := hbox(12)
	h.mouse_filter = Control.MOUSE_FILTER_IGNORE
	fill(h)
	h.offset_left = 10
	h.offset_right = -16
	b.add_child(h)
	h.add_child(icon_rect(r.icon, 46))
	h.add_child(expand(VDUI.label(String(r.title) + (" ×%d" % int(r.count) if int(r.count) > 1 else ""), 17, VDUI.TEXT if ok else VDUI.TEXT_MUTE, true)))
	if ok:
		var dot := Control.new()
		dot.custom_minimum_size = Vector2(12, 12)
		dot.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		dot.draw.connect(func() -> void: dot.draw_circle(Vector2(6, 6), 5.0, VDUI.GOOD))
		h.add_child(dot)
	var rid := String(r.id)
	b.pressed.connect(func() -> void:
		selected = rid
		_msg = ""
		show_tab(prof))
	return b


func _details(v: VBoxContainer, r: Dictionary) -> void:
	var head := hbox(16)
	v.add_child(head)
	head.add_child(icon_rect(r.icon, 84))
	var t := vbox(4)
	t.alignment = BoxContainer.ALIGNMENT_CENTER
	t.add_child(VDUI.label(String(r.title) + (" ×%d" % int(r.count) if int(r.count) > 1 else ""), 21, VDUI.TEXT, true))
	t.add_child(VDUI.label("Навык %d · %d с" % [int(r.level), int(r.seconds)], 15, VDUI.TEXT_DIM))
	head.add_child(expand(t))
	if _busy:
		return
	var parts := HFlowContainer.new()
	parts.add_theme_constant_override(&"h_separation", 14)
	parts.add_theme_constant_override(&"v_separation", 8)
	v.add_child(parts)
	for e: Dictionary in r.ingredients:
		var ok: bool = int(e.have) >= int(e.need)
		parts.add_child(_part(e, "%d из %d" % [int(e.have), int(e.need)], ok))
	for e: Dictionary in r.tools:
		parts.add_child(_part(e, "есть" if e.have else "нет", e.have))
	var sp := Control.new()
	sp.size_flags_vertical = Control.SIZE_EXPAND_FILL
	v.add_child(sp)
	var text := String(r.reason) if String(r.reason) != "" else _msg
	if text != "":
		var w := VDUI.label(text, 16, VDUI.BAD if String(r.reason) != "" or _msg_bad else VDUI.GOOD)
		w.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		v.add_child(w)
	var go := VDUI.button("Изготовить", true, 18)
	go.custom_minimum_size.y = 58
	go.disabled = String(r.reason) != ""
	go.pressed.connect(start.bind(r))
	v.add_child(go)


func _part(e: Dictionary, text: String, ok: bool) -> Control:
	var h := hbox(8)
	h.custom_minimum_size.x = 150
	h.add_child(icon_rect(e.icon, 46))
	var t := vbox(0)
	t.alignment = BoxContainer.ALIGNMENT_CENTER
	t.add_child(VDUI.label(e.title, 15))
	t.add_child(VDUI.label(text, 15, VDUI.GOOD if ok else VDUI.BAD, true))
	h.add_child(t)
	return h


## Begins the work: the right side becomes the craft's own view until it is done.
func start(r: Dictionary) -> void:
	var kind: StringName = KINDS.get(prof, &"work")
	if _is_demo():
		_demo = VDActivityDemo.new(kind, r.icon)
	else:
		var a: Dictionary = app.craft_start(String(r.id))
		if not a.get("ok", false):
			_msg = a.get("reason", "")
			_msg_bad = true
			show_tab(prof)
			return
		kind = StringName(a.get("kind", kind))
	_msg = ""
	_busy = true
	show_tab(prof)
	_busy = false
	activity = VDActivity.create(kind)
	activity.acted.connect(func(type: StringName, d: Dictionary) -> void:
		if _demo:
			_demo.act(type, d)
		else:
			app.activity_act(type, d))
	_box.add_child(activity)   # under the head: what is being made
	var stop := VDUI.button("Прервать", false, 15)
	stop.pressed.connect(cancel)
	_box.add_child(stop)


func cancel() -> void:
	_demo = null
	if not _is_demo() and app.has_method(&"craft_cancel"):
		app.craft_cancel()
	show_tab(prof)


## Demo craft: takes the ingredients, gives the result (through the demo inventory).
func craft_now(id: String) -> Dictionary:
	var r := recipe(id)
	var why := reason(r)
	if why != "":
		return {"ok": false, "reason": why}
	for e in r[4]:
		model.consume(e[0], int(e[1]))
	var res := model.give(r[2], int(r[3]), 1, int(model.def(r[2])[7]))
	return {"ok": bool(res.ok), "reason": String(res.reason)}


func _process(delta: float) -> void:
	if activity == null:
		return
	if _demo:
		_demo.step(delta)
		activity.set_view(_demo.v)
		if _demo.done:
			var r := craft_now(selected)
			_msg = "%s: %s" % [_demo.words(), model.def(recipe(selected)[2])[0]] if r.ok else String(r.reason)
			_msg_bad = not r.ok
			_demo = null
			show_tab(prof)
	else:
		var v: Dictionary = app.activity_view()
		if v.is_empty():
			show_tab(prof)
		else:
			activity.set_view(v)
