class_name VDFarm
extends VDMenu
## Farming prototype (opened by the context button near the garden): three beds of plots with
## growth stage, moisture and ripening progress drawn on each plot, a card with exact values,
## seed choice and only the actions that make sense for the selected plot. Demo data only.

const CROPS := {
	&"radish": {"name": "Редис", "seed": &"seed_radish", "hours": 18, "color": Color("d8506a")},
	&"wheat": {"name": "Пшеница", "seed": &"seed_wheat", "hours": 30, "color": Color("e2c060")},
	&"berry": {"name": "Ягоды", "seed": &"seed_berry", "hours": 42, "color": Color("7a4ad0")},
}
const STAGES := ["Семя", "Росток", "Молодое растение", "Цветение", "Созрело"]

var plots: Array = []     ## {tilled, crop, growth 0..1, water 0..1}
var selected := 7
var seed: StringName = &"radish"


func _init() -> void:
	title = "Огород"
	icon_id = &"skill_farm"
	var g := [
		[1, &"wheat", 1.0, 0.6], [1, &"wheat", 1.0, 0.5], [1, &"wheat", 0.92, 0.45], [1, &"wheat", 0.8, 0.4], [1, &"", 0.0, 0.3], [0, &"", 0.0, 0.0],
		[1, &"radish", 0.55, 0.8], [1, &"radish", 0.5, 0.2], [1, &"radish", 0.45, 0.75], [1, &"radish", 0.62, 0.7], [1, &"radish", 0.3, 0.1], [1, &"", 0.0, 0.6],
		[1, &"berry", 0.12, 0.9], [1, &"berry", 0.1, 0.9], [1, &"berry", 0.06, 0.85], [0, &"", 0.0, 0.0], [0, &"", 0.0, 0.0], [0, &"", 0.0, 0.0],
	]
	for e in g:
		plots.append({"tilled": e[0] == 1, "crop": e[1], "growth": e[2], "water": e[3]})


func _build_tab(_id: StringName) -> void:
	var row := hbox(14)
	fill(row)
	body.add_child(row)
	var left := vbox(10)
	row.add_child(expand(left, 1.5))
	var legend := hbox(16)
	for e in [[VDUI.WATER, "Влажность"], [VDUI.GOLD, "Рост"]]:
		var h := hbox(6)
		h.add_child(meter(1.0, e[0], 18, 6))
		h.add_child(VDUI.label(e[1], 12, VDUI.TEXT_MUTE))
		legend.add_child(h)
	left.add_child(legend)
	for bed in 3:
		var bed_box := card(Color("2a2018"), 12)
		var h := hbox(8)
		bed_box.add_child(h)
		for i in 6:
			h.add_child(_plot_cell(bed * 6 + i))
		left.add_child(bed_box)
	var tip := VDUI.label("Сухие грядки темнеют и показывают каплю. Созревшие растения подсвечены.", 12, VDUI.TEXT_MUTE)
	tip.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	tip.custom_minimum_size.x = 380
	left.add_child(tip)
	row.add_child(expand(_card(), 1.0))


func _plot_cell(i: int) -> Control:
	var p: Dictionary = plots[i]
	var c := Control.new()
	c.custom_minimum_size = Vector2(94, 104)
	c.mouse_filter = Control.MOUSE_FILTER_STOP
	c.gui_input.connect(func(e: InputEvent) -> void:
		if (e is InputEventMouseButton and e.pressed) or (e is InputEventScreenTouch and e.pressed):
			selected = i
			show_tab(&""))
	c.draw.connect(func() -> void:
		var r := Rect2(Vector2(2, 2), c.size - Vector2(4, 4))
		var soil := Color("5a4030") if not p.tilled else Color("4a3426").lerp(Color("2c1e16"), p.water)
		var sb := VDUI.box(soil, 10, VDUI.ACCENT_HI if i == selected else Color(0, 0, 0, 0.3), 2 if i == selected else 1)
		c.draw_style_box(sb, r)
		if p.tilled:   # furrows
			for k in 3:
				var y := r.position.y + 22 + k * 22
				c.draw_line(Vector2(r.position.x + 8, y), Vector2(r.end.x - 8, y), Color(0, 0, 0, 0.22), 2.0)
		if p.crop != &"":
			_draw_plant(c, r, p)
		# moisture and growth bars on the plot itself
		var by := r.end.y - 10
		c.draw_rect(Rect2(r.position.x + 6, by, r.size.x - 12, 3), Color(1, 1, 1, 0.08))
		c.draw_rect(Rect2(r.position.x + 6, by, (r.size.x - 12) * p.water, 3), VDUI.WATER)
		if p.crop != &"":
			c.draw_rect(Rect2(r.position.x + 6, by + 4, r.size.x - 12, 3), Color(1, 1, 1, 0.08))
			c.draw_rect(Rect2(r.position.x + 6, by + 4, (r.size.x - 12) * p.growth, 3), VDUI.GOLD)
		if p.tilled and p.water < 0.25:
			var d := Vector2(r.end.x - 14, r.position.y + 14)
			c.draw_circle(d, 6, VDUI.WATER)
			c.draw_colored_polygon(PackedVector2Array([d + Vector2(-5, -2), d + Vector2(0, -12), d + Vector2(5, -2)]), VDUI.WATER))
	return c


func _draw_plant(c: Control, r: Rect2, p: Dictionary) -> void:
	var info: Dictionary = CROPS[p.crop]
	var base := Vector2(r.get_center().x, r.end.y - 20)
	var stage := _stage(p.growth)
	var leaf := Color("6fbf4a")
	if stage == 0:
		for k in 3:
			c.draw_circle(base + Vector2(-10 + k * 10, -2), 2.5, Color("c8a878"))
		return
	if stage >= 4:
		c.draw_circle(r.get_center() + Vector2(0, -8), 36, Color(VDUI.GOLD, 0.16))
		var tex := VDUI.icon(p.crop)
		if tex:
			c.draw_texture_rect(tex, Rect2(r.get_center() + Vector2(-30, -38), Vector2(60, 60)), false)
		return
	var h := 14.0 + stage * 13.0
	c.draw_line(base, base + Vector2(0, -h), leaf.darkened(0.2), 3.0, true)
	for k in stage + 1:
		var y := -h * (0.3 + 0.62 * k / float(stage + 1))
		var s := 1.0 if k % 2 == 0 else -1.0
		var tip := base + Vector2(s * (9 + stage * 4), y - 6)
		c.draw_colored_polygon(PackedVector2Array([base + Vector2(0, y), tip, base + Vector2(s * 4, y - 10)]), leaf)
	if stage == 3:
		c.draw_circle(base + Vector2(0, -h - 4), 6, info.color.lightened(0.3))


static func _stage(g: float) -> int:
	return 4 if g >= 1.0 else clampi(int(g * 4.0), 0, 3)


func _card() -> Control:
	var c := card()
	var v := vbox(8)
	c.add_child(v)
	var p: Dictionary = plots[selected]
	var top := hbox(10)
	if p.crop != &"":
		var info: Dictionary = CROPS[p.crop]
		top.add_child(icon_rect(p.crop, 56))
		var t := vbox(2)
		t.add_child(VDUI.label(info.name, 18, VDUI.TEXT, true))
		var st := _stage(p.growth)
		t.add_child(VDUI.label("%s · стадия %d из 5" % [STAGES[st], st + 1], 13, VDUI.GOLD))
		top.add_child(t)
		v.add_child(top)
		var left_h := int(ceil((1.0 - p.growth) * float(info.hours)))
		v.add_child(_row("Созревание", "готово" if p.growth >= 1.0 else "через %d ч игрового времени" % left_h))
	else:
		top.add_child(icon_rect(&"action_till" if not p.tilled else &"action_sow", 48))
		top.add_child(VDUI.label("Вскопанная грядка" if p.tilled else "Необработанная земля", 17, VDUI.TEXT, true))
		v.add_child(top)
	if p.tilled:
		var w := int(p.water * 100.0)
		v.add_child(_row("Влажность", "%d%%%s" % [w, " — нужно полить" if w < 25 else ""], VDUI.BAD if w < 25 else VDUI.TEXT))
	var sp := Control.new()
	sp.size_flags_vertical = Control.SIZE_EXPAND_FILL
	v.add_child(sp)
	if p.tilled and p.crop == &"":
		v.add_child(VDUI.label("Семена", 12, VDUI.TEXT_MUTE))
		var seeds := hbox(6)
		var counts := {&"radish": 12, &"wheat": 20, &"berry": 5}
		for k in CROPS:
			var s := VDSlot.new(54.0)
			s.set_item({"id": CROPS[k].seed, "icon": VDUI.icon(CROPS[k].seed), "count": counts[k]})
			s.selected = k == seed
			var kid: StringName = k
			s.tapped.connect(func(_s: VDSlot) -> void:
				seed = kid
				show_tab(&""))
			seeds.add_child(s)
		v.add_child(seeds)
	var acts := hbox(6)
	for a in _actions(p):
		var b := VDUI.button(a[1], a[2], 15)
		b.icon = VDUI.icon(a[0])
		b.expand_icon = true
		b.add_theme_constant_override(&"icon_max_width", 26)
		var aid: StringName = a[0]
		b.pressed.connect(func() -> void: _act(aid))
		acts.add_child(expand(b))
	v.add_child(acts)
	return c


func _row(k: String, val: String, col := VDUI.TEXT) -> Control:
	var h := hbox(8)
	h.add_child(expand(VDUI.label(k, 13, VDUI.TEXT_DIM)))
	h.add_child(VDUI.label(val, 13, col))
	return h


## Only the actions that make sense for this plot (context actions).
func _actions(p: Dictionary) -> Array:
	if not p.tilled:
		return [[&"action_till", "Вскопать", true]]
	if p.crop == &"":
		return [[&"action_sow", "Посадить", true]] + ([[&"action_water", "Полить", false]] if p.water < 0.9 else [])
	if p.growth >= 1.0:
		return [[&"action_harvest", "Собрать", true]]
	return [[&"action_water", "Полить", p.water < 0.5]]


func _act(id: StringName) -> void:
	var p: Dictionary = plots[selected]
	var hero: CLCharacter = app.location.hero if app else null
	match id:
		&"action_till":
			p.tilled = true
			p.water = 0.2
			if hero: hero.do_action(&"hoe")
		&"action_sow":
			p.crop = seed
			p.growth = 0.0
			if hero: hero.do_action(&"plant")
		&"action_water":
			p.water = 1.0
			if hero: hero.do_action(&"water")
		&"action_harvest":
			if app and app.hud:
				app.hud.toast("%s ×3" % CROPS[p.crop].name, p.crop)
			p.crop = &""
			p.growth = 0.0
			p.water = 0.3
	show_tab(&"")
