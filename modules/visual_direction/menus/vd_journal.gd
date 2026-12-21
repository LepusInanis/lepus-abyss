class_name VDJournal
extends VDMenu
## Compact professions journal (TASK-ART-011): every craft in one list, details of the chosen
## one. Work itself happens at a station; this screen only tells what the hero knows and where.
##
##   app.professions_view() -> [{id, title, icon, level, progress 0..1, where,
##       recipes: [{title, icon, count, level}], track (talent direction id, optional)}]

var selected: StringName = &""
var list: Array = []


func _init() -> void:
	title = "Профессии"
	icon_id = &"skill_craft"


## Demo data of the preview, taken from the station prototype.
static func demo_view() -> Array:
	var m := VDInvModel.demo()
	var where := {}
	for st in VDStation.STATIONS:
		for p in VDStation.STATIONS[st][2]:
			where[p] = VDStation.STATIONS[st][0]
	where[&"hand"] = "Где угодно"
	var out := []
	for p in VDStation.PROFESSIONS:
		var rec := []
		for r in VDStation.RECIPES:
			if r[1] == p:
				rec.append({"title": m.def(r[2])[0], "icon": m.def(r[2])[1], "count": int(r[3]), "level": int(r[7])})
		var lv := int(VDStation.LEVELS.get(p, 0))
		out.append({"id": p, "title": VDStation.PROFESSIONS[p][0], "icon": VDStation.PROFESSIONS[p][1], "level": lv,
			"progress": fmod(lv * 0.37 + 0.2, 1.0) if lv > 0 else 0.0, "where": where.get(p, "Алхимический стол"), "recipes": rec})
	return out


func _build_tab(_id: StringName) -> void:
	list = app.professions_view() if app and app.has_method(&"professions_view") else demo_view()
	if selected == &"" and not list.is_empty():
		selected = StringName(list[0].id)
	var row := hbox(14)
	fill(row)
	body.add_child(row)
	var left := vbox(6)
	row.add_child(expand(vscroll(left), 1.0))
	var cur := {}
	for p: Dictionary in list:
		left.add_child(_item(p))
		if StringName(p.id) == selected:
			cur = p
	var c := card()
	row.add_child(expand(c, 1.3))
	if not cur.is_empty():
		c.add_child(_details(cur))


func _item(p: Dictionary) -> Control:
	var b := VDUI.button("", false, 15)
	b.toggle_mode = true
	b.button_pressed = StringName(p.id) == selected
	b.custom_minimum_size.y = 58
	b.add_theme_stylebox_override(&"hover_pressed", b.get_theme_stylebox(&"pressed"))
	var h := hbox(10)
	h.mouse_filter = Control.MOUSE_FILTER_IGNORE
	fill(h)
	h.offset_left = 10
	h.offset_right = -14
	b.add_child(h)
	h.add_child(icon_rect(p.icon, 38))
	var known: bool = int(p.level) > 0
	h.add_child(expand(VDUI.label(p.title, 16, VDUI.TEXT if known else VDUI.TEXT_MUTE, true)))
	h.add_child(VDUI.label(str(int(p.level)) if known else "не изучено", 16 if known else 13, VDUI.GOLD if known else VDUI.TEXT_MUTE, known))
	var id := StringName(p.id)
	b.pressed.connect(func() -> void:
		selected = id
		show_tab(&""))
	return b


func _details(p: Dictionary) -> Control:
	var v := vbox(10)
	var head := hbox(12)
	head.add_child(icon_rect(p.icon, 60))
	var t := vbox(4)
	t.add_child(VDUI.label(p.title, 20, VDUI.TEXT, true))
	t.add_child(VDUI.label("Уровень %d" % int(p.level), 15, VDUI.GOLD))
	var m := meter(p.progress, VDUI.ACCENT_HI, 200, 8)
	t.add_child(m)
	head.add_child(expand(t))
	v.add_child(head)
	v.add_child(VDUI.label("Где работать: " + String(p.where), 15, VDUI.TEXT_DIM))
	var recipes := vbox(6)
	for r: Dictionary in p.recipes:
		var h := hbox(10)
		h.add_child(icon_rect(r.icon, 40))
		h.add_child(expand(VDUI.label(String(r.title) + (" ×%d" % int(r.count) if int(r.count) > 1 else ""), 16)))
		var ok: bool = int(p.level) >= int(r.level)
		h.add_child(VDUI.label("известен" if ok else "нужен уровень %d" % int(r.level), 14, VDUI.GOOD if ok else VDUI.TEXT_MUTE))
		recipes.add_child(h)
	if (p.recipes as Array).is_empty():
		recipes.add_child(VDUI.label("Рецептов пока нет", 15, VDUI.TEXT_MUTE))
	v.add_child(vscroll(recipes))
	var b := VDUI.button("Таланты", false, 15)
	b.pressed.connect(func() -> void:
		if app:
			app.open_panel(&"talents", &"journal"))
	v.add_child(b)
	return v
