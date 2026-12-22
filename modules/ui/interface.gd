extends Control

const Swipe := preload("res://modules/ui/swipe.gd")
const Glyph := preload("res://modules/ui/glyph.gd")
const Settings := preload("res://modules/core/settings.gd")
const Journey := preload("res://modules/game/journey.gd")
const DARK := Color("102c39")
const CREAM := Color("fff3d6")
const GOLD := Color("ffcb78")
const GLASS := Color("102c39ee")

signal command(action: String)
const Meter := preload("res://modules/ui/meter.gd")
var contrast := false
var diagnostics := false
var meter: Meter
var field: LineEdit
var stick: Glyph
var clock: Label
var condition: Label
var heart: VDHeart
var health_track: VDBar
var energy_track: VDBar
var guard: Button
var attack: Button
var dodge: Button
var danger: Label
var enemy: Label
var pickup_label: Label
var source_id := ""
var phase: Glyph
var nearest_action := "pack"
var nearby: Button
var stock: Button
var progress: ProgressBar
var hint: Label
var message: Label
var needs := 0
var hunting := 0
var lessons := true
var rule_buttons: Dictionary = {}
var first: Button
var frame: Control

func _ready() -> void:
	theme = VDUI.menu_theme()
	mouse_filter = MOUSE_FILTER_IGNORE
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	get_viewport().size_changed.connect(safe_area)

func safe_area() -> void:
	if not is_instance_valid(frame) or not OS.has_feature("android"):
		return
	var rect := DisplayServer.get_display_safe_area()
	var pixels := Vector2(DisplayServer.screen_get_size())
	if rect.has_area() and pixels.x > 0 and pixels.y > 0:
		var ratio := size / pixels
		frame.offset_left = rect.position.x * ratio.x
		frame.offset_top = rect.position.y * ratio.y
		frame.offset_right = (rect.end.x - pixels.x) * ratio.x
		frame.offset_bottom = (rect.end.y - pixels.y) * ratio.y

func clear() -> void:
	for child in get_children():
		remove_child(child)
		child.queue_free()
	frame = Control.new()
	add_child(frame)
	frame.mouse_filter = MOUSE_FILTER_IGNORE
	frame.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	safe_area()
	first = null

func place(parent: Control, node: Control, anchor: Vector2, box: Rect2) -> void:
	parent.add_child(node)
	node.anchor_left = anchor.x
	node.anchor_right = anchor.x
	node.anchor_top = anchor.y
	node.anchor_bottom = anchor.y
	node.position = parent.size * anchor + box.position
	node.size = box.size

func style(color: Color, radius: int = 14) -> StyleBoxFlat:
	var box := StyleBoxFlat.new()
	box.bg_color = DARK if contrast and color==GLASS else color
	box.set_corner_radius_all(radius)
	box.shadow_color = Color(0, 0.05, 0.08, 0.22)
	box.shadow_size = 4
	box.shadow_offset = Vector2(0, 3)
	return box

func text(parent: Control, content: String, box: Rect2, font_size: int = 21, color: Color = CREAM, anchor: Vector2 = Vector2.ZERO) -> Label:
	var label := Label.new()
	label.text = content
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	label.add_theme_font_size_override("font_size", font_size)
	label.add_theme_color_override("font_color", color)
	if contrast:
		label.add_theme_color_override("font_outline_color",Color.BLACK)
		label.add_theme_constant_override("outline_size",4)
	place(parent, label, anchor, box)
	return label

func button(parent: Control, title: String, action: String, box: Rect2, primary: bool = false, anchor: Vector2 = Vector2.ZERO, icon: String = "") -> Button:
	var b := Button.new()
	b.text = title
	b.set_meta("action",action)
	var color := GOLD if primary else GLASS
	var radius := 16 if not title.is_empty() else int(box.size.x / 2)
	for state: String in ["normal", "hover", "pressed", "focus"]:
		var panel := style(color, radius)
		if state == "hover":
			panel.bg_color = color.lightened(0.13)
		if state == "pressed":
			panel.bg_color = color.darkened(0.15)
		if state == "focus":
			panel.bg_color = Color.TRANSPARENT
			panel.set_border_width_all(2)
			panel.border_color = CREAM
			panel.shadow_size = 0
		b.add_theme_stylebox_override(state, panel)
	b.add_theme_stylebox_override("disabled",style(Color("27404c"),radius))
	b.add_theme_color_override("font_disabled_color",Color("ced9dc"))
	for key: String in ["font_color", "font_hover_color", "font_pressed_color", "font_focus_color"]:
		b.add_theme_color_override(key, DARK if primary else CREAM)
	b.add_theme_font_size_override("font_size", 21)
	b.clip_text = true
	b.pressed.connect(func() -> void: command.emit(action))
	place(parent, b, anchor, box)
	if not icon.is_empty():
		place(b, Glyph.new(icon), Vector2(0.5, 0.5), Rect2(-22, -22, 44, 44))
	if parent == frame:
		b.focus_mode = FOCUS_NONE
	elif not first:
		first = b
		b.grab_focus()
	return b

func home(has_save: bool, note: String = "") -> void:
	clear()
	var shade := Glyph.new("veil")
	add_child(shade)
	move_child(shade, 0)
	shade.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	var group := Control.new()
	place(frame, group, Vector2(0.08, 0.5), Rect2(0, -268, 330, 536))
	var mark := text(group, "L E P U S", Rect2(0, 0, 330, 96), 66)
	mark.add_theme_color_override("font_shadow_color", DARK)
	mark.add_theme_constant_override("shadow_offset_y", 4)
	text(group, "—   A  B  Y  S  S   —", Rect2(0, 95, 330, 50), 28, GOLD)
	var y := 159
	if has_save:
		button(group, "Продолжить", "load", Rect2(0, y, 330, 64), true)
		y += 72
	button(group, "Новый мир", "new", Rect2(0, y, 330, 64), not has_save)
	button(group, "Мои миры", "world/list", Rect2(0, y + 72, 330, 64))
	button(group, "Настройки", "settings", Rect2(0, y + 144, 330, 64))
	button(group, "Как играть", "lesson/start", Rect2(0, y + 216, 330, 64))
	text(group, note, Rect2(-32, 514, 394, 40), 17, GOLD)

func dialog(heading: String, height: int) -> Panel:
	clear()
	var shade := ColorRect.new()
	shade.color = Color("08192685")
	add_child(shade)
	move_child(shade, 0)
	shade.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	var panel := Panel.new()
	panel.add_theme_stylebox_override("panel", style(DARK, 24))
	place(frame, panel, Vector2(0.5, 0.5), Rect2(-232, -height / 2.0, 464, height))
	text(panel, heading, Rect2(0, 20, 464, 50), 30, GOLD)
	return panel

func new_world(_has_save: bool) -> void:
	var card := dialog("Новый мир",566)
	card.position.x -= 162
	card.size.x = 788
	card.get_child(0).position.x += 162
	needs = 0
	hunting = 0
	lessons = true
	field = LineEdit.new()
	field.max_length = 48
	field.placeholder_text = "Ключ мира   ·   случайный"
	field.alignment = HORIZONTAL_ALIGNMENT_CENTER
	field.add_theme_font_size_override("font_size", 22)
	field.add_theme_stylebox_override("normal", style(Color("234754")))
	place(card, field, Vector2.ZERO, Rect2(32,82,724,56))
	button(card,"Создать героя", "start", Rect2(405,477,350,64),true)
	button(card,"Назад", "home", Rect2(32,477,350,64))
	rule_buttons.clear()
	for i in 6:
		var key: String = ["calm","normal","needs","lesson","hunt","aggression"][i]
		var b := button(card,"…","rule/"+key,Rect2(32+373*(i%2),158+76*(i/2),350,62))
		b.add_theme_font_size_override("font_size",18)
		rule_buttons[key] = b
	text(card,"Правила закрепятся за новым миром. Другие миры сохранятся.",Rect2(16,394,756,56),19,GOLD)
	change_rule("")

func change_rule(key: String) -> void:
	match key:
		"calm","normal":
			needs = int(key=="normal")
			hunting = needs
		"needs": needs = (needs+1)%3
		"lesson": lessons = not lessons
		"hunt": hunting = 1 if not hunting else 0
		"aggression":
			if hunting:
				hunting = 3-hunting
	rule_buttons.calm.text = ("✓   " if not needs and not hunting else "")+"Спокойный"
	rule_buttons.normal.text = ("✓   " if needs==1 and hunting==1 else "")+"Обычный"
	rule_buttons.needs.text = "Потребности   ·   "+["нет","обычные","усиленные"][needs]
	rule_buttons.lesson.text = "Обучение   ·   "+("да" if lessons else "нет")
	rule_buttons.hunt.text = "Охота   ·   "+("да" if hunting else "нет")
	rule_buttons.aggression.disabled = not hunting
	rule_buttons.aggression.text = ["Мирные звери","Звери защищаются","Охраняют территорию"][hunting]

func death_screen(note: String) -> void:
	var panel := dialog("Вы погибли",330)
	text(panel,note,Rect2(12,94,440,52),22)
	text(panel,"Возврат к безопасному месту без потери вещей",Rect2(12,148,440,48),17,GOLD)
	button(panel,"Возродиться","respawn",Rect2(32,224,400,72),true)

func paused(note: String = "") -> void:
	var panel := dialog("Пауза", 586)
	button(panel, "Вернуться", "resume", Rect2(32, 86, 400, 60), true)
	button(panel, "Сохранить", "save", Rect2(32, 160, 400, 60))
	button(panel, "Настройки", "settings", Rect2(32, 234, 400, 60))
	button(panel, "Сохранить и выйти в меню", "leave", Rect2(32, 308, 400, 60))
	button(panel, "Диагностика   ·   " + ("вкл" if diagnostics else "выкл"), "meter", Rect2(32, 382, 400, 60))
	button(panel,"Обучение","lesson/start",Rect2(32,454,304,58))
	button(panel,"?","help",Rect2(346,454,86,58))
	text(panel, note, Rect2(12, 522, 440, 44), 18, GOLD)

var in_world := false
var quick: Control
var slots: Array[String] = []
var drag_finger := -2
var drag_index := -1
var drag_start := Vector2.ZERO
var dragging := false
var quick_key := ""
var use: Button
var seeds: Button
var seed_id := "radish"

func options(settings: Settings, note: String="") -> void:
	var panel := dialog("Настройки",584)
	panel.position.x -= 186
	panel.size.x = 836
	panel.get_child(0).position.x += 186
	var weather := preload("res://modules/art/climate.gd").NAMES
	var labels := [
		"Графика   ·   "+settings.quality_label(),
		"Кадры/с   ·   "+str(settings.cap),
		"Модели   ·   "+("Детальные" if settings.detailed else "Простые"),
		"Погода   ·   "+(weather[settings.weather] if settings.detailed else "выкл"),
		"Громкость   ·   %d%%"%(settings.volume*25),
		"Джойстик   ·   "+["плавный","обычный","чуткий"][settings.sensitivity],
		"Контраст   ·   "+("выше" if settings.contrast else "обычный"),
		"Лицензии Godot"]
	for i in labels.size():
		var op: String = ["quality","fps","models","weather","volume","stick","contrast","licenses"][i]
		var b := button(panel,labels[i],op,Rect2(26+400*(i%2),86+76*(i/2),384,64))
		b.disabled = op=="weather" and not settings.detailed
	button(panel,"Диагностика","diagnose",Rect2(26,395,183,61)).add_theme_font_size_override("font_size",17)
	button(panel,"Стиль · "+["B","C","C ночью"][settings.style_mode],"style_mode",Rect2(218,395,192,61)).add_theme_font_size_override("font_size",17)
	button(panel,"Применить","back",Rect2(426,395,384,61),true)
	button(panel,"HUD · "+["90%","100%","112%"][settings.hud_size],"hud_size",Rect2(26,466,216,56))
	button(panel,"Стик "+("справа" if settings.lefty else "слева"),"layout",Rect2(252,466,250,56))
	button(panel,"Внешность","look/open",Rect2(512,466,298,56)).disabled = not in_world
	var notice := text(panel,"",Rect2(26,526,784,52),17,GOLD)
	notice.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	notice.text = note if note else ("Для применения качества закройте игру и запустите снова." if settings.restart_quality>=0 else
		"Ultra на Android ограничен. При сбое следующий запуск вернёт Low." if settings.quality==3 else "После смены графики игра проверит стабильность запуска.")

func wear_bar(cell: Button, tool: Dictionary, box: Rect2) -> void:
	var bar := ProgressBar.new()
	bar.mouse_filter = MOUSE_FILTER_IGNORE
	bar.max_value = tool.limit if tool.has("limit") else Journey.Data.GRADES[tool.grade].uses
	bar.value = tool.left
	bar.show_percentage = false
	bar.add_theme_stylebox_override("background",style(Color("612f36"),3))
	bar.add_theme_stylebox_override("fill",style(Color("fd664d") if bar.ratio<=Journey.Balance.CRITICAL else Color("66e4a5"),3))
	place(cell,bar,Vector2.ZERO,box)

func show_wear(game: Journey, cell: Button, key: String, box: Rect2) -> void:
	if key in game.workshop.tools:
		wear_bar(cell,game.workshop.tools[key],box)
	elif key in Journey.Data.Arsenal.LIFE:
		wear_bar(cell,{"left":game.encounter.remaining(key),"limit":Journey.Data.Arsenal.LIFE[key]},box)

func quick_refresh(game: Journey) -> void:
	var signature := str([game.hand,game.hotbar,game.workshop.tools,game.encounter.durability])
	if quick_key==signature:
		return
	quick_key = signature
	drag_finger = -2
	for old in quick.get_children():
		quick.remove_child(old)
		old.queue_free()
	slots.assign(game.hotbar)
	for i in slots.size():
		var key := slots[i]
		var cell := button(quick,"" if key else str(i+1),"hand/"+key,Rect2(-186+i*76,0,68,68))
		cell.focus_mode = FOCUS_NONE
		var edge := cell.get_theme_stylebox("normal") as StyleBoxFlat
		edge.set_corner_radius_all(16)
		if key==game.hand:
			edge.set_border_width_all(3)
			edge.border_color = GOLD
		if key:
			var slot := VDSlot.new(64)
			slot.mouse_filter = MOUSE_FILTER_IGNORE
			slot.selected = key==game.hand
			var data := {"id":key}
			if ILIcons.resolve(key)!=ILIcons.UNKNOWN or ResourceLoader.exists(VDUI.OWN_ICONS+key.replace(".","_")+".png"):
				data.icon = VDUI.icon(key)
			if game.workshop.tools.has(key):
				data.durability = game.workshop.tools[key].left
				data.max_durability = Journey.Data.GRADES[game.workshop.tools[key].grade].uses
			elif key in Journey.Data.Arsenal.LIFE:
				data.durability = game.encounter.remaining(key)
				data.max_durability = Journey.Data.Arsenal.LIFE[key]
			slot.set_item(data)
			place(cell,slot,Vector2.ZERO,Rect2(2,2,64,64))
			if not data.has("icon"):
				place(cell,preload("res://modules/ui/emblem.gd").new(key),Vector2.ZERO,Rect2(12,7,44,44))

func slot_at(point: Vector2) -> int:
	for cell: Button in quick.get_children():
		if cell.get_global_rect().has_point(point):
			return cell.get_index()
	return -1

func quick_input(event: InputEvent) -> bool:
	var mouse := event is InputEventMouseButton or event is InputEventMouseMotion
	if not mouse and not (event is InputEventScreenTouch or event is InputEventScreenDrag):
		return false
	if event is InputEventMouseButton and event.button_index!=MOUSE_BUTTON_LEFT:
		return false
	var finger_id: int = -1 if mouse else event.index
	var motion := event is InputEventScreenDrag or event is InputEventMouseMotion
	var point: Vector2 = event.position
	if drag_finger==-2:
		if motion or not event.pressed:
			return false
		drag_index = slot_at(point)
		if drag_index<0:
			return false
		drag_finger = finger_id
		drag_start = point
		dragging = false
		return true
	if finger_id!=drag_finger:
		return false if event is InputEventScreenTouch and not event.pressed else slot_at(point)>=0
	var origin := quick.get_child(drag_index) as Button
	if motion:
		dragging = dragging or drag_start.distance_to(point)>14
		if dragging:
			origin.modulate = GOLD
			for i in slots.size():
				quick.get_child(i).self_modulate = GOLD if i==slot_at(point) else Color.WHITE
		return true
	drag_finger = -2
	var dest := slot_at(point)
	quick_key = ""
	if dest>=0 and not event.canceled:
		if dragging and dest!=drag_index:
			command.emit("swap/%d/%d"%[drag_index,dest])
		elif not dragging and dest==drag_index:
			command.emit("hand/"+slots[dest] if slots[dest] else "pack")
	return true

func choose_slot(game: Journey, item: String) -> void:
	var panel_slot := dialog("Быстрая панель",408)
	text(panel_slot,"Назначить · "+str(Journey.Data.TOOLS.get(item,Journey.ITEMS.get(item,""))),Rect2(8,82,448,42),20,GOLD)
	for i in game.SLOT_COUNT:
		var cell := button(panel_slot,str(i+1) if not game.hotbar[i] else "","assign/"+str(i),Rect2(18+87*i,145,78,78),game.hotbar[i]==item)
		if game.hotbar[i]:
			place(cell,preload("res://modules/ui/emblem.gd").new(game.hotbar[i]),Vector2.ZERO,Rect2(12,8,54,54))
			show_wear(game,cell,game.hotbar[i],Rect2(9,64,60,6))
	button(panel_slot,"Убрать с панели","unpin",Rect2(18,240,426,62)).disabled = item not in game.hotbar
	button(panel_slot,"Назад","back",Rect2(18,318,426,60))

func play(settings: Settings=Settings.new()) -> void:
	clear()
	var factor: float = [0.9,1.0,1.12][settings.hud_size]
	var left := settings.lefty
	button(frame,"?","help",Rect2(-308,18,64,64),false,Vector2.RIGHT)
	button(frame,"","build",Rect2(-232,18,64,64),false,Vector2.RIGHT,"camp")
	var profile := button(frame,"","break/open",Rect2(166,18,64,64))
	heart = VDHeart.new(56)
	heart.mouse_filter = MOUSE_FILTER_IGNORE
	place(profile,heart,Vector2.ZERO,Rect2(4,0,56,56))
	button(frame,"↻","view",Rect2(-232,94,64,60),false,Vector2.RIGHT)
	condition = text(frame,"",Rect2(238,24,290,52),17,CREAM)
	condition.add_theme_stylebox_override("normal",style(GLASS,18))
	condition.vertical_alignment = VERTICAL_ALIGNMENT_TOP
	health_track = VDBar.new(VDUI.HEALTH,262,10)
	energy_track = VDBar.new(VDUI.STAMINA,262,10)
	place(condition,health_track,Vector2.ZERO,Rect2(14,24,262,10))
	place(condition,energy_track,Vector2.ZERO,Rect2(14,36,262,10))
	clock = text(frame,"",Rect2(18,22,136,56),21)
	clock.add_theme_stylebox_override("normal",style(GLASS,28))
	phase = Glyph.new("sun")
	place(clock,phase,Vector2.ZERO,Rect2(10,8,40,40))
	stock = button(frame,"","pack",Rect2(-156,18,64,64),false,Vector2.RIGHT,"bag")
	button(frame,"","pause",Rect2(-80,18,64,64),false,Vector2.RIGHT,"pause")
	button(frame,"−","zoom_out",Rect2(-156,94,64,60),false,Vector2.RIGHT)
	button(frame,"+","zoom_in",Rect2(-80,94,64,60),false,Vector2.RIGHT)
	var pad := Control.new()
	pad.mouse_filter = MOUSE_FILTER_IGNORE
	place(frame,pad,Vector2.DOWN if left else Vector2.ONE,Rect2(14 if left else -248,-261,234,246))
	pad.pivot_offset = Vector2(0 if left else 234,246)
	pad.scale = Vector2.ONE*factor
	attack = button(pad,"Удар","strike",Rect2(0,12,108,64))
	guard = button(pad,"Блок","block",Rect2(118,12,116,64))
	dodge = button(pad,"Уклон","evade",Rect2(0,88,108,68))
	nearby = button(pad,"Рядом","nearby",Rect2(118,88,116,68))
	use = button(pad,"Поднять","collect",Rect2(0,168,234,78),true)
	for child: Button in pad.get_children():
		child.focus_mode = FOCUS_NONE
	pickup_label = text(frame,"",Rect2(0,0,290,38),17,GOLD)
	pickup_label.add_theme_stylebox_override("normal",style(GLASS,12))
	pickup_label.hide()
	enemy = text(frame,"",Rect2(-182,96,364,49),19,CREAM,Vector2(0.5,0))
	enemy.add_theme_stylebox_override("normal",style(GLASS,17))
	danger = text(frame,"Угроза · блок или уклон",Rect2(-177,96,354,49),20,CREAM,Vector2(0.5,0))
	danger.add_theme_stylebox_override("normal",style(Color("932f2a"),20))
	stick = Glyph.new("stick")
	place(frame,stick,Vector2.ONE if left else Vector2.DOWN,Rect2(-222 if left else 36,-222,186,186))
	stick.pivot_offset = Vector2.ONE*93
	stick.scale = Vector2.ONE*factor
	quick_key = ""
	quick = Control.new()
	quick.mouse_filter = MOUSE_FILTER_IGNORE
	place(frame,quick,Vector2(0.5,1),Rect2(0,-94,1,1))
	quick.scale = Vector2.ONE*factor
	seeds = button(frame,"","seed",Rect2(-152,-240,304,60),false,Vector2(0.5,1))
	hint = text(frame,"",Rect2(-255,-160,510,48),17,CREAM,Vector2(0.5,1))
	hint.add_theme_stylebox_override("normal",style(GLASS,23))
	progress = ProgressBar.new()
	progress.show_percentage = false
	progress.add_theme_stylebox_override("fill",style(GOLD,5))
	progress.add_theme_stylebox_override("background",style(DARK,5))
	place(frame,progress,Vector2(0.5,1),Rect2(-192,-108,384,9))
	message = text(frame, "", Rect2(-238, 166, 476, 52), 20, GOLD, Vector2(0.5, 0))
	message.add_theme_stylebox_override("normal", style(DARK, 24))
	message.hide()
	if diagnostics:
		meter = Meter.new()
		place(frame, meter, Vector2.ZERO, Rect2(24, 153, 300, 86))

func refresh(game: Journey) -> void:
	var v := game.vitals
	var fight := game.encounter
	quick_refresh(game)
	heart.level = game.skills.rpg.level()
	heart.health = v.health/100
	heart.queue_redraw()
	health_track.set_value(v.health)
	energy_track.set_value(v.stamina)
	condition.visible = v.mode!=0 or fight.mode!=0
	var fighting := fight.mode!=0 and (not game.guide.active or game.guide.section()=="combat")
	attack.visible = fighting and game.hand=="fists"
	dodge.visible = fighting
	guard.visible = fighting and game.hand not in Journey.Data.TOOLS
	guard.disabled = fight.guard_wait>0 or fight.evade>0
	guard.text = "Защита" if fight.guard>0 else "Блок"
	attack.text = "Ответ" if fight.opening>0 else ("Выстрел" if fight.weapon=="bow" else "Удар")
	attack.disabled = fight.recovery>0 or fight.evade>0 or fight.guard>0
	dodge.disabled = fight.cooldown>0
	danger.visible = fight.warning>=0
	enemy.hide()
	if fighting and game.hand not in Journey.Data.TOOLS:
		var selected_id := fight.target
		if selected_id<0:
			selected_id = fight.select(game.ecology,game.site,game.position,game.direction,Journey.Data.Arsenal.WEAPONS[fight.weapon].reach)
		if fight.warning>=0:
			selected_id = fight.warning
		if selected_id>=0:
			var animal := game.ecology.animals[selected_id]
			enemy.text = "%s · Ур. %d · ♥ %d/3"%[preload("res://modules/game/encyclopedia.gd").NAMES[animal.kind],fight.LEVEL[animal.kind],animal.health]
			enemy.visible = not danger.visible
			danger.text = enemy.text+" · Блок!"
	condition.text = "ОЗ %d   ·   Силы %d" % [roundi(v.health),roundi(v.stamina)]
	if v.water<15 or v.food<15 or v.fatigue>90:
		condition.text += "   ·   "+("Вода" if v.water<15 else ("Еда" if v.food<15 else "Сон"))
	var i := game.site.closest(game.position,["door","chest","bench","fire","forge","furnace"])
	nearest_action = game.site.parts[i].kind if i >= 0 else "pack"
	if i<0 and game.garden.index(game.position) >= 0:
		nearest_action = "farm"
	source_id = game.drop_near()
	if source_id and (not game.guide.active or game.guide.step in ["take_wood","take_stone"] or nearest_action=="pack"):
		nearest_action = "loot"
	match nearest_action:
		"loot": nearby.text = "Подобрать"
		"farm": nearby.text = "Огород"
		"pack": nearby.text = "Рюкзак"
		_: nearby.text = Journey.Settlement.PIECES[nearest_action][0]
	nearby.visible = nearest_action!="pack"
	var minutes := int(game.clock * 1440)
	clock.text = "      %02d:%02d" % [minutes / 60, minutes % 60]
	var symbol := "sun" if minutes >= 360 and minutes < 1080 else "moon"
	if phase.kind != symbol:
		phase.kind = symbol
		phase.queue_redraw()
	var id := game.nearest()
	progress.hide()
	use.text = {"axe":"Рубить","pick":"Дробить","fists":"Подобрать","rod":"Рыбалка","spade":"Убрать грядку"}.get(game.hand,attack.text)
	var plot_id := game.garden.index(game.position)
	var farming := game.hand in ["hoe","spade"] or (game.hand=="fists" and plot_id>=0)
	seeds.visible = farming and game.plot_action()=="sow"
	if farming:
		hint.show()
		use.show()
		var op := game.plot_action()
		use.text = {"till":"Вскопать","sow":"Посадить","water":"Полить","harvest":"Собрать","dig":"Убрать грядку"}[op]
		hint.text = "Мотыга · встаньте на ровную землю" if game.hand=="hoe" else "Лопата · встаньте на пустую грядку"
		if game.hand=="spade" and plot_id<0:
			use.text = "Убрать грядку"
		if plot_id>=0:
			var plot := game.garden.plots[plot_id]
			if plot.crop:
				hint.text = game.garden.detail(plot,game.clock,game.skills.effect("farm"))
			else:
				hint.text = "Грядка · влага %d%%"%[plot.water*100]
				seeds.text = "‹   "+Journey.ITEMS[seed_id]+"  × %d   ›"%game.garden.seeds[seed_id]
		return
	if game.guide.active and game.guide.step in ["move","zoom"]:
		hint.hide()
		use.hide()
		return
	hint.show()
	use.show()
	if not id or game.hand not in ["axe","pick","fists"]:
		hint.hide()
		return
	var tree: bool = game.island.objects[id].kind=="tree"
	var size_id := game.size_of(id)
	if not size_id:
		use.text = "Подобрать"
		hint.text = "Подобрать ветки" if tree else "Подобрать гальку"
	else:
		var grade := game.workshop.grade("axe" if tree else "pick")
		if game.hand!=game.required(id):
			hint.text = game.needs_tool(game.required(id))
			return
		var label := "Руками" if grade<0 else ("Топор" if tree else "Кирка")+" "+str(grade+1)
		var left := int(Journey.Balance.WORK[size_id])-int(game.work.get(id,0))
		hint.text = "%s  ·  %s  ·  ещё %d уд." % ["Дерево" if tree else "Валун", label, ceili(float(left)/game.power(id))]
		progress.max_value = Journey.Balance.WORK[size_id]
		progress.value = game.work.get(id,0)
		progress.show()

func short_count(value: int) -> String:
	return str(value) if value < 1000 else "%.1fк" % (value / 1000.0)

func licenses() -> void:
	var panel := dialog("Godot Engine", 540)
	var body := RichTextLabel.new()
	body.add_theme_font_size_override("normal_font_size", 16)
	body.add_theme_color_override("default_color", CREAM)
	place(panel, body, Vector2.ZERO, Rect2(28, 82, 408, 346))
	var lines := PackedStringArray([Engine.get_license_text()])
	for component: Dictionary in Engine.get_copyright_info():
		lines.append(component.name)
		for part: Dictionary in component.parts:
			lines.append("\n".join(part.copyright))
			lines.append(part.license)
	var licenses_by_name := Engine.get_license_info()
	for name_id: String in licenses_by_name:
		lines.append(name_id)
		lines.append(licenses_by_name[name_id])
	body.text = "\n\n".join(lines)
	body.add_child(Swipe.new())
	button(panel, "Назад", "back", Rect2(32, 452, 400, 60), true)

func view_controls(inside: bool, p: Vector3) -> void:
	var card := dialog("Камера · "+("внутри" if inside else "снаружи"),396)
	card.position.x -= 285
	for i in 2:
		var y := 88+i*82
		button(card,"−","lower" if i else "turn_left",Rect2(22,y,82,65))
		button(card,"+","higher" if i else "turn_right",Rect2(360,y,82,65))
		text(card,("Наклон" if i else "Поворот")+"  %d°"%roundi(p[i]),Rect2(106,y,252,65),20)
	text(card,"Масштаб меняется на основном экране",Rect2(10,254,444,44),17,GOLD)
	button(card,"Сбросить","reset_view",Rect2(22,305,202,64))
	button(card,"Готово","resume",Rect2(240,305,202,64),true)
