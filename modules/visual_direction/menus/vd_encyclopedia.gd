class_name VDEncyclopedia
extends VDMenu
## Encyclopedia: one quiet page of sections instead of a HUD button per profession (TASK-ART-011).
## The host may replace the list: app.encyclopedia_view() -> [{panel, title, icon, text}]; `panel`
## goes to app.open_panel(panel, &"encyclopedia").

const SECTIONS := [
	{"panel": &"bestiary", "title": "Бестиарий", "icon": &"action_info", "text": "Встреченные существа: повадки, добыча, места обитания"},
	{"panel": &"journal", "title": "Профессии", "icon": &"skill_craft", "text": "Уровни ремёсел, известные рецепты, где работать"},
	{"panel": &"talents", "title": "Таланты", "icon": &"action_quest", "text": "Направления развития и свободные очки"},
	{"panel": &"tutorial", "title": "Обучение", "icon": &"action_talk", "text": "Пройти подсказки ещё раз"},
]


func _init() -> void:
	title = "Энциклопедия"
	icon_id = &"action_recipes"


func _build_tab(_id: StringName) -> void:
	var g := GridContainer.new()
	g.columns = 2
	g.add_theme_constant_override(&"h_separation", 12)
	g.add_theme_constant_override(&"v_separation", 12)
	body.add_child(fill(vscroll(g)))
	var list: Array = app.encyclopedia_view() if app and app.has_method(&"encyclopedia_view") else SECTIONS
	for s: Dictionary in list:
		g.add_child(_section(s))


func _section(s: Dictionary) -> Control:
	var b := VDUI.button("")
	b.custom_minimum_size = Vector2(0, 132)
	b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var h := hbox(18)
	h.mouse_filter = Control.MOUSE_FILTER_IGNORE
	fill(h)
	h.offset_left = 22
	h.offset_right = -22
	b.add_child(h)
	h.add_child(icon_rect(s.icon, 64))
	var t := vbox(4)
	t.alignment = BoxContainer.ALIGNMENT_CENTER
	t.mouse_filter = Control.MOUSE_FILTER_IGNORE
	t.add_child(VDUI.label(s.title, 20, VDUI.TEXT, true))
	var d := VDUI.label(s.text, 15, VDUI.TEXT_DIM)
	d.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	t.add_child(d)
	h.add_child(expand(t))
	b.pressed.connect(func() -> void:
		if app:
			app.open_panel(s.panel, &"encyclopedia"))
	return b
