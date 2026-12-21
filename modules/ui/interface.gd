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
var guard: Button
var attack: Button
var dodge: Button
var danger: Label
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
	button(card,"Начать", "start", Rect2(405,477,350,64),true)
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

func options(settings: Settings, note: String="") -> void:
	var panel := dialog("Настройки",584)
	panel.position.x -= 186
	panel.size.x = 836
	panel.get_child(0).position.x += 186
	var weather := preload("res://modules/art/climate.gd").NAMES
	var labels := [
		"Графика   ·   "+settings.LEVELS[settings.quality],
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
	button(panel,"Экспорт диагностики","diagnose",Rect2(26,395,384,61))
	button(panel,"Применить","back",Rect2(426,395,384,61),true)
	var notice := text(panel,"",Rect2(26,464,784,58),17,GOLD)
	notice.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	notice.text = note if note else ("Ultra на Android ограничен. При сбое следующий запуск вернёт Low." if settings.quality==3 else "После смены графики игра проверит стабильность запуска.")

func wear_bar(cell: Button, tool: Dictionary, box: Rect2) -> void:
	var bar := ProgressBar.new()
	bar.mouse_filter = MOUSE_FILTER_IGNORE
	bar.max_value = Journey.Data.GRADES[tool.grade].uses
	bar.value = tool.left
	bar.show_percentage = false
	bar.add_theme_stylebox_override("background",style(Color("612f36"),3))
	bar.add_theme_stylebox_override("fill",style(Color("fd664d") if bar.ratio<=Journey.Balance.CRITICAL else Color("66e4a5"),3))
	place(cell,bar,Vector2.ZERO,box)

func play() -> void:
	clear()
	button(frame,"?","help",Rect2(461,22,62,60))
	button(frame, "Стройка", "build", Rect2(-184,100,160,64), false, Vector2.RIGHT)
	nearby = button(frame, "Рюкзак", "nearby", Rect2(-184,176,160,64), false, Vector2.RIGHT)
	button(frame, "Герой", "look/open", Rect2(174,22,128,60))
	button(frame, "Привал", "break/open", Rect2(316,22,132,60))
	condition = text(frame,"",Rect2(25,95,308,48),17,CREAM)
	condition.add_theme_stylebox_override("normal",style(GLASS,18))
	clock = text(frame, "", Rect2(24, 22, 136, 56), 21)
	clock.add_theme_stylebox_override("normal", style(GLASS, 28))
	phase = Glyph.new("sun")
	place(clock, phase, Vector2.ZERO, Rect2(10, 8, 40, 40))
	stock = button(frame, "", "pack", Rect2(-415, 22, 314, 64), false, Vector2.RIGHT)
	stock.add_theme_font_size_override("font_size", 19)
	place(stock, Glyph.new("bag"), Vector2.ZERO, Rect2(10, 10, 44, 44))
	button(frame, "", "pause", Rect2(-88, 22, 64, 64), false, Vector2.RIGHT, "pause")
	button(frame, "−", "zoom_out", Rect2(-184,252,74,62),false,Vector2.RIGHT)
	button(frame, "+", "zoom_in", Rect2(-98,252,74,62),false,Vector2.RIGHT)
	attack = button(frame,"Удар","strike",Rect2(-430,-228,156,65),true,Vector2.ONE)
	dodge = button(frame,"Уклон","evade",Rect2(-430,-153,156,65),false,Vector2.ONE)
	guard = button(frame,"Блок","block",Rect2(-430,-303,156,65),false,Vector2.ONE)
	danger = text(frame,"Атака!   ·   Блок или уклон",Rect2(-177,161,354,49),20,CREAM,Vector2(0.5,0))
	danger.add_theme_stylebox_override("normal",style(Color("932f2a"),20))
	stick = Glyph.new("stick")
	place(frame, stick, Vector2.DOWN, Rect2(38, -220, 186, 186))
	button(frame, "", "camp", Rect2(-254, -127, 88, 88), false, Vector2.ONE, "camp")
	button(frame, "", "collect", Rect2(-154, -196, 118, 118), true, Vector2.ONE, "collect")
	hint = text(frame, "", Rect2(-224, -72, 448, 46), 18, CREAM, Vector2(0.5, 1))
	hint.add_theme_stylebox_override("normal", style(GLASS, 23))
	progress = ProgressBar.new()
	progress.show_percentage = false
	progress.add_theme_stylebox_override("fill",style(GOLD,5))
	progress.add_theme_stylebox_override("background",style(DARK,5))
	place(frame,progress,Vector2(0.5,1),Rect2(-192,-88,384,10))
	message = text(frame, "", Rect2(-238, 100, 476, 52), 20, GOLD, Vector2(0.5, 0))
	message.add_theme_stylebox_override("normal", style(DARK, 24))
	message.hide()
	if diagnostics:
		meter = Meter.new()
		place(frame, meter, Vector2.ZERO, Rect2(24, 153, 300, 86))

func refresh(game: Journey) -> void:
	var v := game.vitals
	var fight := game.encounter
	condition.visible = v.mode!=0 or fight.mode!=0
	attack.visible = fight.mode!=0
	dodge.visible = attack.visible
	guard.visible = attack.visible
	guard.disabled = fight.guard_wait>0 or fight.evade>0
	guard.text = "Защита" if fight.guard>0 else "Блок"
	attack.text = "Ответ" if fight.opening>0 else ("Выстрел" if fight.weapon=="bow" else "Удар")
	attack.disabled = fight.recovery>0 or fight.evade>0 or fight.guard>0
	dodge.disabled = fight.cooldown>0
	danger.visible = fight.warning>=0
	condition.text = "Здоровье %d   ·   Силы %d" % [roundi(v.health),roundi(v.stamina)]
	if v.water<15 or v.food<15 or v.fatigue>90:
		condition.text += "   ·   "+("Вода" if v.water<15 else ("Еда" if v.food<15 else "Сон"))
	var i := game.site.closest(game.position,["door","chest","bench","fire"])
	nearest_action = game.site.parts[i].kind if i >= 0 else "pack"
	if game.garden.index(game.position) >= 0:
		nearest_action = "farm"
	match nearest_action:
		"farm": nearby.text = "Огород"
		"pack": nearby.text = "Рюкзак"
		_: nearby.text = Journey.Settlement.PIECES[nearest_action][0]
	var minutes := int(game.clock * 1440)
	clock.text = "      %02d:%02d" % [minutes / 60, minutes % 60]
	var symbol := "sun" if minutes >= 360 and minutes < 1080 else "moon"
	if phase.kind != symbol:
		phase.kind = symbol
		phase.queue_redraw()
	stock.text = "       Дерево %s  ·  Камень %s" % [short_count(game.inventory.wood),short_count(game.inventory.stone)]
	var id := game.nearest()
	progress.hide()
	if id.is_empty():
		hint.text = "Лагерь   ·   2 дерева + 1 камень"
		return
	var tree: bool = game.island.objects[id].kind=="tree"
	var size_id := game.size_of(id)
	if not size_id:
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
