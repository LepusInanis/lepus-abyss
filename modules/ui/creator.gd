extends VDCreator
# Game adapter. The preview's armour kits must never reach the character save.
var nickname := LineEdit.new()
var locked := ""
const Rig := preload("res://modules/art/studio_rig.gd")
const Identity := preload("res://modules/game/identity.gd")
var equipped := {"back":"bag.field"}
var details := Identity.DEFAULT_STYLE.duplicate()
var portrait := Rig.new()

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
	if not hero:
		return
	portrait.configure(look,details,equipped,"creator")
	if portrait.build(hero.get_parent(),0,"fists","idle"):
		hero.hide()
		hero.process_mode = Node.PROCESS_MODE_DISABLED
		hero.scale = Vector3.ONE*float(look.height)
		play_anim(anim)
	else:
		if portrait.model:
			portrait.model.hide()
		hero.show()
		hero.process_mode = Node.PROCESS_MODE_INHERIT
		hero.look = look.duplicate()
		hero.wear(equipped.values())

func _rebuild_hero() -> void:
	_dirty = -1
	_apply_kit()
	_update_height()

func _process(delta: float) -> void:
	super._process(delta)
	if portrait.model and not hero.visible:
		portrait.model.rotation.y = hero.rotation.y
		portrait.model.scale = Vector3.ONE*float(look.height)

func play_anim(id: StringName) -> void:
	if not portrait.model or hero.visible:
		super.play_anim(id)
		return
	anim = id
	for k in _anim_chips:
		_anim_chips[k].button_pressed = k==id
	portrait.select(Rig.TASK_ITEMS.get(String(id),"fists"),String(id))

func detail_buttons(key: String, choices: Array, names: Array) -> Control:
	var row := HFlowContainer.new()
	for i in choices.size():
		var value: String = choices[i]
		var b := VDUI.chip(names[i],details[key]==value,14)
		b.custom_minimum_size.y = VDUI.TOUCH
		b.pressed.connect(func() -> void:
			details[key] = value
			for child: Button in row.get_children():
				child.button_pressed = child==b
			_dirty = 0)
		row.add_child(b)
	return row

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
	var extra := vbox(6)
	_opts.add_child(extra)
	_opts.move_child(extra,0)
	extra.add_child(detail_buttons("sex",["m","f"],["Мужской","Женский"]))
	extra.add_child(VDUI.label("Выражение лица",13,VDUI.TEXT_DIM))
	extra.add_child(detail_buttons("mood",Identity.MOODS,["Мягкое","Спокойное","Серьёзное","Хмурое","Грозное"]))
	if _race()!=&"human":
		extra.add_child(_slider("Хвост",details.tail,0.75,1.26,func(v: float) -> void:
			details.tail = clampf(snappedf(v,0.01),0.75,1.26)
			_dirty = REBUILD_DELAY))
	_opts.add_child(VDUI.label("Раса фиксируется при создании. Бонусов нет.",14,VDUI.TEXT_DIM))

func apply() -> void:
	if nickname.text.strip_edges().is_empty():
		nickname.grab_focus()
		nickname.placeholder_text = "Введите имя"
		return
	look.build = clampf(look.build,VDRaces.RACES[_race()].build[0],VDRaces.RACES[_race()].build[1])
	super.apply()
