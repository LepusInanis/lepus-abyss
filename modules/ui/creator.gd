extends VDCreator
# Game adapter. The preview's armour kits must never reach the character save.
var nickname := LineEdit.new()
var locked := ""
const Rig := preload("res://modules/art/studio_rig.gd")
const Identity := preload("res://modules/game/identity.gd")
var equipped := {"back":"bag.field"}
var details := Identity.DEFAULT_STYLE.duplicate()
var portrait := Rig.new()
var hair_row: Control
var hair_label: Label
var face_height := 0.0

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
		var sk := Rig.Studio.skeleton(portrait.model)
		face_height = sk.get_bone_global_rest(sk.find_bone("head")).origin.y + .15
		_frame_preview()
		_update_hair_controls()
		play_anim(anim)
	else:
		if portrait.model:
			portrait.model.hide()
		hero.show()
		hero.process_mode = Node.PROCESS_MODE_INHERIT
		hero.look = look.duplicate()
		hero.wear(equipped.values())

func _rebuild_hero() -> void:
	var limits: Array = VDRaces.RACES[_race()].build
	look.build = clampf(look.build,limits[0],limits[1])
	_dirty = -1
	_apply_kit()
	_update_height()

func _frame_preview() -> void:
	# The base camera reads the fallback hero's scale every frame. Keep
	# full-body framing fixed so changing height moves the crown on screen.
	hero.scale = Vector3.ONE * (1.1 if _race()==&"draconid" else 1.0)
	if close_up:
		hero.scale = Vector3.ONE * face_height * float(look.height) / (.86*VDRaces.top_height(_race()))

func _process(delta: float) -> void:
	if _dirty > 0:
		_dirty = 0
	if portrait.model and not hero.visible:
		_frame_preview()
	super._process(delta)
	if portrait.model and not hero.visible:
		portrait.model.rotation.y = hero.rotation.y
		portrait.model.scale = Vector3.ONE*float(look.height)
		portrait.look.height = look.height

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

func _update_height() -> void:
	if _height_label:
		_height_label.text = "Рост относительно базового — %d %%" % roundi(float(look.height)*100)

func _slider(text: String, value: float, lo: float, hi: float, on_change: Callable) -> Control:
	var row := super._slider(text,value,lo,hi,on_change)
	var slider := row.get_child(1) as HSlider
	slider.step = 0.05 if text=="Телосложение" else 0.01
	slider.custom_minimum_size.y = VDUI.TOUCH
	return row

func _choice_row(key: String, entries: Array, swatch: bool) -> Control:
	# Retain the stored option indices. Name the actual C03 mesh variants.
	match key:
		"hair":
			if _race()==&"lepus":
				entries = ["Без чёлки","Высокая чёлка","Чёлка назад","Короткая чёлка"]
			else:
				entries = ["Обычные","Объёмные","Зачёс назад","Без волос на голове"]
		"markings":
			entries = ["Нет","Тёмные щёки","Одна щека","Светлые щёки"]
		"crest":
			entries = ["Боковые шипы","Длинные шипы","Без боковых шипов"]
		"horns":
			entries = ["Изогнутые","Вперёд","В стороны","Укороченный рог"]
	var row := super._choice_row(key,entries,swatch)
	row.set_meta("appearance",key)
	if key=="hair_color":
		hair_row = row
	if key=="outfit":
		for i in VDRaces.OUTFITS.size():
			var button := row.get_child(i) as Button
			button.custom_minimum_size.x = 72
			var strip := HBoxContainer.new()
			strip.mouse_filter = Control.MOUSE_FILTER_IGNORE
			button.add_child(strip)
			strip.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
			strip.grow_horizontal = Control.GROW_DIRECTION_BOTH
			strip.grow_vertical = Control.GROW_DIRECTION_BOTH
			strip.add_theme_constant_override("separation",0)
			for hex in VDRaces.OUTFITS[i].slice(1):
				var sample := ColorRect.new()
				sample.color = Color(hex)
				sample.custom_minimum_size = Vector2(12,20)
				sample.mouse_filter = Control.MOUSE_FILTER_IGNORE
				strip.add_child(sample)
	return row

func _update_hair_controls() -> void:
	if _race()!=&"human" or not is_instance_valid(hair_row) or not is_instance_valid(hair_label):
		return
	var bald: bool = look.hair==3
	var hidden: bool = bald and details.sex=="f"
	for button: Button in hair_row.get_children():
		button.disabled = hidden
	hair_label.text = "Цвет волос · выберите причёску" if hidden else ("Цвет бороды" if bald else "Цвет волос")

func _fill_options() -> void:
	super._fill_options()
	var demo := false
	for node in _opts.get_children():
		if node.is_queued_for_deletion():
			continue
		if node is Label and node.text=="Цвет волос":
			hair_label = node
		if node is Label and node.text.begins_with("Снаряжение"):
			demo = true
		if demo:
			node.hide()
		elif node is Label and node.text.begins_with("Одежда"):
			node.text = "Одежда · туника / брюки / обувь / отделка"
	_update_hair_controls()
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
	if _race()==&"human":
		extra.add_child(VDUI.label("Волосы и борода окрашиваются вместе.",13,VDUI.TEXT_DIM))
	_opts.add_child(VDUI.label("Раса фиксируется при создании. Бонусов нет.",14,VDUI.TEXT_DIM))

func apply() -> void:
	if nickname.text.strip_edges().is_empty():
		nickname.grab_focus()
		nickname.placeholder_text = "Введите имя"
		return
	if _dirty >= 0:
		_rebuild_hero()
	super.apply()
