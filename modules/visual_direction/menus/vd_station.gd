class_name VDStation
extends VDMenu
## Profession station prototype (TASK-ART-010, stage 5). Professions are separate — Ручное
## изготовление, Кулинария, Деревообработка, Кузнечное дело, Плавка, Обработка кожи, Шитьё,
## Алхимия — and a station opens only the ones that belong to it (the smithy: smithing and
## smelting; the workbench: hand crafting, woodworking, leather, sewing; the campfire: cooking).
## Every recipe shows the result, ingredients (have / need), station, tools, skill, time and,
## when it cannot be made, the reason. "Изготовить" runs a demo craft against the shared demo
## inventory (VDInvModel): ingredients go, the result comes. DEMO recipes and levels; Codex
## supplies the real catalog and the craft command.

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

var station: StringName = &"smithy"
var panel_id: StringName = &""     ## set by the app: station_smithy / station_workbench / station_campfire
var prof: StringName = &""
var selected := ""
var model: VDInvModel
var _craft_t := -1.0
var _craft_total := 1.0
var _bar: Control
var _msg := ""


func setup(p_app: Node) -> void:
	super.setup(p_app)
	if p_app.has_method("inventory_model"):
		model = p_app.inventory_model()


func _ready() -> void:
	if String(panel_id).begins_with("station_"):
		station = StringName(String(panel_id).trim_prefix("station_"))
	var st: Array = STATIONS.get(station, STATIONS[&"smithy"])
	title = st[0]
	icon_id = st[1]
	tabs = []
	for p in st[2]:
		tabs.append([p, PROFESSIONS[p][0]])
	super._ready()


func _build_tab(id: StringName) -> void:
	if model == null:
		model = VDInvModel.demo()
	prof = id
	var list := _recipes(prof)
	if selected == "" or not _has(list, selected):
		selected = list[0][0] if not list.is_empty() else ""
	var row := hbox(12)
	fill(row)
	body.add_child(row)
	var left := vbox(6)
	row.add_child(expand(left, 1.0))
	var lv := int(LEVELS.get(prof, 0))
	left.add_child(VDUI.label("%s · навык %d" % [PROFESSIONS[prof][0], lv], 14, VDUI.GOLD))
	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	left.add_child(scroll)
	var lst := vbox(6)
	lst.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.add_child(lst)
	for r in list:
		lst.add_child(_recipe_row(r))
	var other := VDUI.label("Другие профессии открываются у своих станций: " + _others(), 11, VDUI.TEXT_MUTE)
	other.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	other.custom_minimum_size.x = 260
	left.add_child(other)
	row.add_child(expand(_details(), 1.25))


func _has(list: Array, id: String) -> bool:
	for r in list:
		if r[0] == id:
			return true
	return false


func _others() -> String:
	var mine: Array = STATIONS.get(station, STATIONS[&"smithy"])[2]
	var out := []
	for p in PROFESSIONS:
		if p not in mine:
			out.append(String(PROFESSIONS[p][0]))
	return ", ".join(out)


func _recipes(p: StringName) -> Array:
	var out := []
	for r in RECIPES:
		if r[1] == p:
			out.append(r)
	return out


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


func _recipe_row(r: Array) -> Control:
	var why := reason(r)
	var b := Button.new()
	b.toggle_mode = true
	b.button_pressed = r[0] == selected
	b.focus_mode = Control.FOCUS_NONE
	b.custom_minimum_size = Vector2(0, 56)
	b.add_theme_stylebox_override(&"normal", VDUI.box(VDUI.PANEL_2, 12, VDUI.RIM))
	b.add_theme_stylebox_override(&"hover", VDUI.box(VDUI.GLASS_HI, 12, VDUI.RIM_HI))
	b.add_theme_stylebox_override(&"pressed", VDUI.box(VDUI.GLASS_HI, 12, VDUI.ACCENT_HI, 2))
	b.add_theme_stylebox_override(&"hover_pressed", VDUI.box(VDUI.GLASS_HI, 12, VDUI.ACCENT_HI, 2))
	b.add_theme_stylebox_override(&"focus", StyleBoxEmpty.new())
	var h := hbox(8)
	h.mouse_filter = Control.MOUSE_FILTER_IGNORE
	h.set_anchors_preset(Control.PRESET_FULL_RECT)
	h.offset_left = 8
	h.offset_right = -8
	b.add_child(h)
	h.add_child(icon_rect(model.def(r[2])[1], 40))
	var t := vbox(0)
	t.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var nm := VDUI.label("%s ×%d" % [model.def(r[2])[0], int(r[3])] if int(r[3]) > 1 else String(model.def(r[2])[0]), 14, VDUI.TEXT if why == "" else VDUI.TEXT_DIM, true)
	nm.mouse_filter = Control.MOUSE_FILTER_IGNORE
	t.add_child(nm)
	var st := VDUI.label("Можно изготовить" if why == "" else why, 11, VDUI.GOOD if why == "" else VDUI.BAD)
	st.mouse_filter = Control.MOUSE_FILTER_IGNORE
	st.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	st.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	t.add_child(st)
	t.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	h.add_child(t)
	var rid: String = r[0]
	b.pressed.connect(func() -> void:
		selected = rid
		_msg = ""
		show_tab(prof))
	return b


func _details() -> Control:
	var c := card()
	var v := vbox(8)
	c.add_child(v)
	var r := recipe(selected)
	if r.is_empty():
		v.add_child(VDUI.label("Нет рецептов", 15, VDUI.TEXT_DIM))
		return c
	var d := model.def(r[2])
	var head := hbox(10)
	head.add_child(icon_rect(d[1], 72))
	var hv := vbox(2)
	hv.add_child(VDUI.label(String(d[0]) + (" ×%d" % int(r[3]) if int(r[3]) > 1 else ""), 20, VDUI.TEXT, true))
	hv.add_child(VDUI.label(String(PROFESSIONS[r[1]][0]), 13, VDUI.ACCENT_HI))
	head.add_child(hv)
	v.add_child(head)
	v.add_child(VDUI.label("Ингредиенты", 13, VDUI.TEXT_DIM))
	var ing := HFlowContainer.new()
	ing.add_theme_constant_override(&"h_separation", 10)
	for e in r[4]:
		var have := model.count_of(e[0])
		var cell := hbox(4)
		var s := VDSlot.new(48.0)
		s.set_item({"id": e[0], "icon": VDUI.icon(String(model.def(e[0])[1])), "quality": int(model.def(e[0])[5])})
		cell.add_child(s)
		var cv := vbox(0)
		cv.add_child(VDUI.label(String(model.def(e[0])[0]), 12))
		cv.add_child(VDUI.label("%d / %d" % [have, int(e[1])], 14, VDUI.GOOD if have >= int(e[1]) else VDUI.BAD, true))
		cell.add_child(cv)
		ing.add_child(cell)
	v.add_child(ing)
	var tools := []
	for t in r[6]:
		tools.append(String(model.def(t)[0]) + (" — есть" if model.count_of(t) > 0 else " — нет"))
	v.add_child(_kv("Станция", String(r[5]) if String(r[5]) != "" else "не нужна (в руках)"))
	v.add_child(_kv("Инструменты", ", ".join(tools) if not tools.is_empty() else "—"))
	var lv := int(LEVELS.get(r[1], 0))
	v.add_child(_kv("Навык", "%s %d (у вас %d)" % [PROFESSIONS[r[1]][0], int(r[7]), lv], VDUI.GOOD if lv >= int(r[7]) else VDUI.BAD))
	v.add_child(_kv("Время", "%d с" % int(r[8])))
	var why := reason(r)
	var sp := Control.new()
	sp.size_flags_vertical = Control.SIZE_EXPAND_FILL
	v.add_child(sp)
	if why != "":
		var w := VDUI.label("Недоступно: " + why, 13, VDUI.BAD)
		w.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		w.custom_minimum_size.x = 240
		v.add_child(w)
	if _msg != "":
		v.add_child(VDUI.label(_msg, 13, VDUI.GOOD))
	_bar = meter(0.0 if _craft_t < 0.0 else _craft_t / _craft_total, VDUI.GOLD, 300, 8)
	v.add_child(_bar)
	var go := VDUI.button("Изготовить" if _craft_t < 0.0 else "Изготовление…", true, 16)
	go.disabled = why != "" or _craft_t >= 0.0
	go.pressed.connect(func() -> void:
		_craft_total = maxf(0.5, float(r[8]) / 4.0)   # demo: 4x faster than the listed time
		_craft_t = 0.0
		show_tab(prof))
	v.add_child(go)
	v.add_child(VDUI.label("Рецепты, уровни и время — демо.", 11, VDUI.TEXT_MUTE))
	return c


func _kv(k: String, val: String, col := VDUI.TEXT) -> Control:
	var h := hbox(8)
	h.add_child(expand(VDUI.label(k, 13, VDUI.TEXT_DIM)))
	h.add_child(VDUI.label(val, 13, col))
	return h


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
	if _craft_t < 0.0:
		return
	_craft_t += delta
	if _bar and is_instance_valid(_bar):
		var parent := _bar.get_parent()
		var idx := _bar.get_index()
		_bar.queue_free()
		_bar = meter(clampf(_craft_t / _craft_total, 0.0, 1.0), VDUI.GOLD, 300, 8)
		parent.add_child(_bar)
		parent.move_child(_bar, idx)
	if _craft_t >= _craft_total:
		_craft_t = -1.0
		var r := craft_now(selected)
		_msg = "Готово: %s" % model.def(recipe(selected)[2])[0] if r.ok else String(r.reason)
		if app and app.get("location") and r.ok:
			(app.location.hero as CLCharacter).do_action(&"build")
		show_tab(prof)
