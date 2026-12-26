extends VDCreator
# Game adapter. The preview's armour kits must never reach the character save.
var nickname := LineEdit.new()
var locked := ""
const Rig := preload("res://modules/art/studio_rig.gd")
const Identity := preload("res://modules/game/identity.gd")
var equipped := {"back":"bag.field"}
var details := Identity.DEFAULT_STYLE.duplicate()
var portrait := Rig.new()
var show_gear := false
var _gear_button: Button
var _face_button: Button
var _message: Label
var _reshape := false
var _head_height := 0.0
var _zoom := 1.0
var _pitch := .065
var _preview_fingers := {}

func _fit() -> void:
	_zoom = 1.
	_pitch = .065
	_preview_fingers.clear()
	_drag = false

func _on_view_input(e: InputEvent) -> void:
	if (e is InputEventScreenTouch and e.double_tap) or (e is InputEventMouseButton and e.double_click):
		_fit()
		return
	if e is InputEventScreenTouch:
		if e.pressed and not e.canceled:
			_preview_fingers[e.index] = e.position
		else:
			_preview_fingers.erase(e.index)
		return
	if e is InputEventScreenDrag:
		if not _preview_fingers.has(e.index):
			return
		var old := _preview_fingers.values()
		_preview_fingers[e.index] = e.position
		if old.size()>=2:
			var now := _preview_fingers.values()
			var distance: float = now[0].distance_to(now[1])
			if distance>16:
				_zoom = clampf(_zoom*old[0].distance_to(old[1])/distance,.59,1.23)
			return
		_yaw_target += e.relative.x*.55
		_pitch = clampf(_pitch+e.relative.y*.003,-.22,.42)
	elif e is InputEventMouseButton and e.device!=InputEvent.DEVICE_ID_EMULATION:
		if e.button_index==MOUSE_BUTTON_LEFT:
			_drag = e.pressed
		elif e.pressed and e.button_index in [MOUSE_BUTTON_WHEEL_UP,MOUSE_BUTTON_WHEEL_DOWN]:
			_zoom = clampf(_zoom*(.90 if e.button_index==MOUSE_BUTTON_WHEEL_UP else 1.11),.59,1.23)
	elif e is InputEventMouseMotion and _drag:
		_yaw_target += e.relative.x*.55
		_pitch = clampf(_pitch+e.relative.y*.003,-.22,.42)
var _color_labels := {}
var _outfit_label: Label
var _hair_row: Control
var _bust_row: Control
# The C03 asset supplies profile variations of one haircut, not interchangeable
# braids, ponytails or tattoo sets. Keep the saved indices and name the real effect.
const HAIR := {
	&"lepus":["Без причёски","Высокая","Зачёс назад","Короткая"],
	&"human":["Обычная","Объёмная","Зачёс назад","Без причёски"]
}
const MARKS := ["Нет","Обе щеки","Одна щека","Светлые щёки"]
const FACES := {
	&"human":["Овальное","Широкое","Узкое"],
	&"lepus":["Мягкое","Узкое","Широкое"],
	&"draconid":["Обычная морда","Узкая","Широкая"]
}

func _build_tab(id: StringName) -> void:
	kit = &""
	super._build_tab(id)
	for button: Button in _anim_chips[&"idle"].get_parent().get_children():
		if button not in _anim_chips.values():
			_face_button = button
	_face_button.tooltip_text = "Двойное касание модели возвращает исходный масштаб"
	_face_button.pressed.connect(func() -> void:
		_fit()
		if close_up and cos(deg_to_rad(_yaw_target))<0:
			_yaw_target += 180)
	var turn := VDUI.chip("Повернуть",false,13)
	turn.toggle_mode = false
	turn.pressed.connect(func() -> void: _yaw_target += 180)
	_face_button.get_parent().add_child(turn)
	_message = VDUI.label("",13,VDUI.ACCENT_HI)
	_tab_row.add_child(_message)
	_gear_button = VDUI.chip("Снаряжение",show_gear,14)
	_gear_button.pressed.connect(func() -> void:
		show_gear = not show_gear
		_gear_button.button_pressed = show_gear
		_rebuild_hero())
	_gear_button.visible = not equipped.is_empty()
	_tab_row.add_child(_gear_button)
	nickname.max_length = 24
	nickname.placeholder_text = "Имя героя"
	nickname.custom_minimum_size = Vector2(240,46)
	nickname.add_theme_font_size_override("font_size",19)
	_tab_row.add_child(nickname)
	# The base creator routes both Reset and the current race to set_race.
	# Keep a second tap on the selected card from discarding a draft.
	var group := ButtonGroup.new()
	for race_id in _race_cards:
		var card_button: Button = _race_cards[race_id]
		card_button.disabled = locked!="" and String(race_id)!=locked
		card_button.button_group = group
		card_button.gui_input.connect(func(event: InputEvent) -> void:
			if card_button.button_pressed and (event is InputEventMouseButton or event is InputEventScreenTouch) and event.pressed:
				card_button.accept_event())
	for area: ScrollContainer in find_children("*","ScrollContainer",true,false):
		area.add_child(preload("res://modules/ui/swipe.gd").new())
	_show_availability()

func _show_availability() -> void:
	if not _message:
		return
	_message.text = "Модель C03 недоступна" if hero.visible else ""
	_opts.visible = not hero.visible

func set_race(id: StringName) -> void:
	if not locked or id==StringName(locked):
		_fit()
		if id==_race():
			var layered: bool = details.get("layers",false)
			details = Identity.DEFAULT_STYLE.duplicate()
			if layered:details.layers = true
			set_look(VDRaces.default_appearance(id))
		else:
			details.tail = 1.0
			super.set_race(id)
		_opts.get_parent().get_parent().scroll_vertical = 0

func randomize_look() -> void:
	_fit()
	var shape := VDRaces.random_appearance(_race(),int(Time.get_ticks_usec()%2147483647))
	shape.build = maxf(shape.build,VDRaces.RACES[_race()].build[0])
	set_look(shape)

func _apply_kit() -> void:
	if not hero:
		return
	portrait.configure(look,details,equipped if show_gear else {},"creator")
	if portrait.build(hero.get_parent(),0,"fists","idle"):
		var sk := Rig.Studio.skeleton(portrait.model)
		_head_height = sk.get_bone_global_rest(sk.find_bone("head")).origin.y+0.15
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
		hero.wear(equipped.values() if show_gear else [])
	_show_availability()

func _update_height() -> void:
	if _height_label:
		_height_label.text = "Рост · %d%% от базового"%roundi(look.height*100)

func _rebuild_hero() -> void:
	_reshape = false
	_dirty = -1
	_apply_kit()
	_update_height()

func _sync_portrait() -> void:
	if _dirty>=0:
		_rebuild_hero()
	elif _reshape and not hero.visible:
		portrait.reshape(look.build,details.tail,details.get("bust",Identity.DEFAULT_BUST),details)
		_reshape = false

func _process(delta: float) -> void:
	# Coalesce pointer events per frame. A continuously moving slider must
	# never postpone the update until the finger is lifted.
	_sync_portrait()
	if not _cam:
		return
	var actor: Node3D = hero if hero.visible else portrait.model
	var k := clampf(delta*8,0,1)
	_yaw = lerpf(_yaw,_yaw_target,k)
	actor.rotation.y = deg_to_rad(_yaw)
	var h := 2.12 if _race()==&"draconid" else VDRaces.top_height(_race())
	# Constant full-body framing makes stature directly comparable.
	var target := h*0.54
	# Keep ears, horns and the toe roll within the default frame. On
	# narrow windows leave room for the lateral reach of the tail.
	var aspect:=float(_view.size.x)/maxf(1.,_view.size.y)
	var distance := h*maxf(2.41,1.74/maxf(aspect,.55))
	if _race()==&"draconid":distance=maxf(distance,5.22/maxf(aspect,.55))
	if close_up:
		var head := h*0.86 if hero.visible else _head_height
		target = head*float(look.height)
		distance = (1.06 if _race()==&"human" else 1.51)*float(look.height)
	var focus := Vector3.UP*target
	if close_up and not hero.visible:
		var rig := Rig.Studio.skeleton(portrait.model)
		var head_pose := rig.get_bone_global_pose(rig.find_bone("head"))
		focus = rig.to_global(head_pose*Vector3(0,.128 if _race()==&"human" else .163,.035))
	_focus = _focus.lerp(focus,k)
	_dist = lerpf(_dist,distance*_zoom,k)
	_cam.look_at_from_position(_focus+Vector3(0,_pitch,1).normalized()*_dist,_focus,Vector3.UP)
	if not hero.visible and not portrait.player.is_playing() and anim in [&"wave",&"chop",&"build"]:
		play_anim(anim)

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
	row.set_meta("detail",key)
	for i in choices.size():
		var value: String = choices[i]
		var b := VDUI.chip(names[i],details[key]==value,14)
		b.custom_minimum_size.y = VDUI.TOUCH
		b.pressed.connect(func() -> void:
			details[key] = value
			_refresh_options()
			for child: Button in row.get_children():
				child.button_pressed = child==b
			_dirty = 0)
		row.add_child(b)
	return row

func _slider(text: String, value: float, lo: float, hi: float, on_change: Callable) -> Control:
	var row := super._slider(text,value,lo,hi,on_change)
	var slider := row.get_child(1) as HSlider
	slider.custom_minimum_size.y = VDUI.TOUCH
	slider.scrollable = false
	if text in ["Телосложение","Объём груди"]:
		slider.step = 0.05
	var readout := VDUI.label("%.2f"%value,14,VDUI.TEXT)
	readout.custom_minimum_size.x = 38
	row.add_child(readout)
	slider.value_changed.connect(func(v: float) -> void: readout.text = "%.2f"%v)
	return row

func _refresh_options() -> void:
	_bust_row.visible = details.sex=="f"
	for key in _color_labels:
		var caption: String = {"covering":"Окрас","eyes":"Глаза","hair_color":"Волосы и борода" if details.sex=="m" else "Волосы"}[key]
		if key=="hair_color":
			for b: Button in _hair_row.get_children():
				b.disabled = look.hair==3
			if look.hair==3:
				_color_labels[key].text = "Цвет волос · выберите причёску"
				continue
		_color_labels[key].text = caption+" · "+VDRaces.OPTIONS[_race()][key][look[key]][0]
	_outfit_label.text = "Одежда · "+VDRaces.OUTFITS[look.outfit][0]

func _add_proportions()->void:
	var expand:=VDUI.chip("＋   Пропорции тела",false,14)
	expand.custom_minimum_size.y=VDUI.TOUCH
	_opts.add_child(expand)
	var box:=VBoxContainer.new()
	box.name="Proportions"
	box.visible=false
	_opts.add_child(box)
	for key:String in Identity.PROPORTIONS:
		var row:=_slider(Identity.PROPORTIONS[key],details.get(key,.5),0.,1.,func(v:float)->void:
			details[key]=snappedf(v,.01)
			close_up=false
			_face_button.button_pressed=false
			_reshape=true)
		box.add_child(row)
	box.add_child(VDUI.label("Мускулатура меняет плечи, грудь, руки и ноги.",13,VDUI.TEXT_DIM))
	expand.pressed.connect(func()->void:
		box.visible=not box.visible
		expand.text="−   Пропорции тела" if box.visible else "＋   Пропорции тела")

func _fill_options() -> void:
	for ch in _opts.get_children():
		_opts.remove_child(ch)
		ch.queue_free()
	_color_labels.clear()
	var race := _race()
	var d := VDRaces.get_def(race)
	for k in _race_cards:
		_race_cards[k].button_pressed = k==race
	_opts.add_child(detail_buttons("sex",["m","f"],["Мужской","Женский"]))
	if locked:
		_opts.add_child(VDUI.label("Раса выбрана при создании героя",13,VDUI.TEXT_DIM))
	_opts.add_child(_slider("Рост",look.height,d.height[0],d.height[1],func(v: float) -> void:
		look.height = snappedf(v,0.01)
		hero.scale = Vector3.ONE*look.height
		if portrait.model:
			portrait.model.scale = hero.scale
			portrait.look.height = look.height
		_update_height()))
	_height_label = VDUI.label("",13,VDUI.TEXT)
	_opts.add_child(_height_label)
	_update_height()
	_opts.add_child(_slider("Телосложение",look.build,d.build[0],d.build[1],func(v: float) -> void:
		look.build = snappedf(v,0.05)
		_reshape = true))
	if race!=&"human":
		_opts.add_child(_slider("Ширина хвоста",details.tail,0.75,1.26,func(v: float) -> void:
			details.tail = clampf(snappedf(v,0.01),0.75,1.26)
			close_up = false
			_face_button.button_pressed = false
			if cos(deg_to_rad(_yaw_target))>0:
				_yaw_target += 180
			_reshape = true))
	_bust_row = _slider("Объём груди",details.get("bust",Identity.DEFAULT_BUST),0,1,func(v: float) -> void:
		details.bust = snappedf(v,0.05)
		close_up = false
		_face_button.button_pressed = false
		if cos(deg_to_rad(_yaw_target))<0:
			_yaw_target += 180
		_reshape = true)
	_opts.add_child(_bust_row)
	_add_proportions()
	_opts.add_child(VDUI.label("Выражение лица",13,VDUI.TEXT_DIM))
	_opts.add_child(detail_buttons("mood",Identity.MOODS,["Мягкое","Спокойное","Серьёзное","Хмурое","Грозное"]))
	var options: Dictionary = VDRaces.OPTIONS[race].duplicate()
	options.markings = MARKS
	options.face = FACES[race]
	if HAIR.has(race):
		options.hair = HAIR[race]
	else:
		options.crest = ["Боковые шипы","Длинные шипы","Без боковых шипов"]
		options.horns = ["Изогнутые","Вперёд","В стороны","Укороченный рог"]
	for r in ROWS:
		var key: String = r[0]
		if not options.has(key):
			continue
		var label := VDUI.label(r[1],13,VDUI.TEXT_DIM)
		_opts.add_child(label)
		var row := _choice_row(key,options[key],key in COLOR_ROWS)
		row.set_meta("appearance",key)
		_opts.add_child(row)
		if key=="hair_color":
			_hair_row = row
		if key in COLOR_ROWS:
			_color_labels[key] = label
		if key=="hair" or key in COLOR_ROWS:
			for button: Button in row.get_children():
				button.pressed.connect(_refresh_options)
	_outfit_label = VDUI.label("",13,VDUI.TEXT_DIM)
	_opts.add_child(_outfit_label)
	var outfits := _choice_row("outfit",VDRaces.OUTFITS,true)
	outfits.set_meta("appearance","outfit")
	_opts.add_child(outfits)
	for i in VDRaces.OUTFITS.size():
		var button := outfits.get_child(i) as Button
		button.pressed.connect(_refresh_options)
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
	_opts.add_child(VDUI.label("Туника · брюки · обувь · отделка",13,VDUI.TEXT_DIM))
	_refresh_options()

func apply() -> void:
	if nickname.text.strip_edges().is_empty():
		nickname.grab_focus()
		nickname.placeholder_text = "Введите имя"
		return
	_sync_portrait()
	if hero.visible:
		return
	super.apply()
