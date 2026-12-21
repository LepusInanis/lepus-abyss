extends VDCreator
# Game adapter. The preview's armour kits must never reach the character save.
var nickname := LineEdit.new()
var locked := ""
var equipped := ["bag.field"]

func _build_tab(id: StringName) -> void:
	kit = &""
	super._build_tab(id)
	nickname.max_length = 24
	nickname.placeholder_text = "Имя героя"
	nickname.custom_minimum_size = Vector2(240,46)
	nickname.add_theme_font_size_override("font_size",19)
	_tab_row.add_child(nickname)
	for race_id in _race_cards:
		_race_cards[race_id].disabled = locked!="" and String(race_id)!=locked
	for area: ScrollContainer in find_children("*","ScrollContainer",true,false):
		area.add_child(preload("res://modules/ui/swipe.gd").new())

func set_race(id: StringName) -> void:
	if not locked or id==StringName(locked):
		super.set_race(id)

func _apply_kit() -> void:
	if hero:
		hero.wear(equipped)

func _fill_options() -> void:
	super._fill_options()
	var demo := false
	for node in _opts.get_children():
		if node.is_queued_for_deletion():
			continue
		if node is Label and node.text.begins_with("Снаряжение"):
			demo = true
		if demo:
			node.hide()
		elif node is Label and node.text.begins_with("Одежда"):
			node.text = "Одежда"
	_opts.add_child(VDUI.label("Раса фиксируется при создании. Бонусов нет.",14,VDUI.TEXT_DIM))

func apply() -> void:
	if nickname.text.strip_edges().is_empty():
		nickname.grab_focus()
		nickname.placeholder_text = "Введите имя"
		return
	look.build = clampf(look.build,VDRaces.RACES[_race()].build[0],VDRaces.RACES[_race()].build[1])
	super.apply()
