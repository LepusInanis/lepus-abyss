extends Control

const Swipe := preload("res://modules/ui/swipe.gd")
const Glyph := preload("res://modules/ui/glyph.gd")
const Settings := preload("res://modules/core/settings.gd")
const Journey := preload("res://modules/game/journey.gd")
const DARK := Color("17151e")
const CREAM := Color("f4f0fb")
const GOLD := Color("c7abff")
const GLASS := Color("17151eee")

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
var lanes: Variant
var enemy: Label
const ACTIONS := {"lab":"Исследовать","forge":"Ковать","furnace":"Переплавить","bench":"Изготовить","fire":"Готовить","chest":"Открыть","door":"Дверь","farm":"Огород"}
var focus_key := ""
var harvest_key := ""
var target_at := Vector3.ZERO
var harvest_at := Vector3.ZERO
var hud_parts := {}
var hud_origins := {}
var portrait_texture: Texture2D
var orders_badge: Label
const Chart:=preload("res://modules/ui/chart.gd")
var mini: Chart
var moving := ""
var moving_pointer := -2
var drag_pivot := Vector2.ZERO
var chosen := "stick"
var tools_box: Panel
var arrange_info: Label
var layout_copy := {}
var icon_key := ""
var portrait_view: SubViewport

# One thumbnail per appearance, no live auxiliary 3D scene between edits.
func portrait_for(g: Journey) -> void:
	if DisplayServer.get_name()=="headless":
		return
	var key := str(g.identity.encode())+str(g.look)
	if is_instance_valid(portrait_view) and icon_key==key:
		return
	if is_instance_valid(portrait_view):
		portrait_view.queue_free()
		portrait_view = null
	icon_key = key
	var rig := preload("res://modules/art/studio_rig.gd").new()
	var appearance := g.identity.appearance if g.identity.appearance else rig.Studio.legacy(g.look)
	rig.configure(appearance,g.identity.style,{},"portrait")
	var holder := Node3D.new()
	if not rig.build(holder,1,"fists","idle"):
		holder.free()
		return
	portrait_view = SubViewport.new()
	portrait_view.size = Vector2i(112,112)
	portrait_view.own_world_3d = true
	portrait_view.render_target_update_mode = SubViewport.UPDATE_ONCE
	portrait_view.transparent_bg = true
	add_child(portrait_view)
	portrait_view.add_child(holder)
	var light := DirectionalLight3D.new()
	holder.add_child(light)
	light.rotation_degrees = Vector3(-32,32,0)
	light.light_energy = 1.5
	var cam := Camera3D.new()
	holder.add_child(cam)
	var sk := rig.Studio.skeleton(rig.model)
	var face := sk.to_global(sk.get_bone_global_rest(sk.find_bone("head"))*Vector3(0,0.12,0.04))
	cam.fov = 31
	cam.look_at_from_position(face+Vector3(-0.38,0.08,1.15),face,Vector3.UP)
	portrait_texture = portrait_view.get_texture()
	RenderingServer.frame_post_draw.connect(holder.queue_free,CONNECT_ONE_SHOT)

func arrange(g: Journey, cfg: Settings) -> void:
	layout_copy = cfg.layout.duplicate(true)
	play(cfg)
	refresh(g)
	nearby.hide()
	use.hide()
	seeds.hide()
	hint.hide()
	moving = ""
	moving_pointer = -2
	for part: Control in hud_parts.values():
		part.show()
	strip_input(frame)
	tools_box = Panel.new()
	tools_box.add_theme_stylebox_override("panel",style(DARK))
	place(frame,tools_box,Vector2(0.5,0.5),Rect2(-294,-74,588,148))
	arrange_info = text(tools_box,"",Rect2(12,6,564,54),17)
	for i in 5:
		button(tools_box,["−","+","Сброс","Отмена","Готово"][i],"hud/"+["minus","plus","reset","cancel","save"][i],Rect2(15+112*i,70,106,58),i==4).add_theme_font_size_override("font_size",17)
	update_layout(cfg)

func strip_input(parent: Control) -> void:
	parent.mouse_filter = MOUSE_FILTER_IGNORE
	parent.focus_mode = FOCUS_NONE
	for node in parent.get_children():
		if node is Control:
			strip_input(node)

func update_layout(cfg: Settings) -> void:
	layout_hud(cfg)
	for key: String in hud_parts:
		hud_parts[key].modulate = Color.WHITE if key==chosen else Color(0.78,0.75,0.9,0.74)
	arrange_info.text = "Перетащите элемент   ·   %s   %d%%"%[VDHudLayout.ELEMENTS[chosen],roundi(VDHudLayout.item(cfg.layout,chosen).s*100)]

func resize_layout(cfg: Settings, op: String) -> void:
	if op=="reset":
		cfg.layout = VDHudLayout.defaults()
	else:
		var item := VDHudLayout.item(cfg.layout,chosen)
		item.s += 0.1 if op=="plus" else -0.1
		cfg.layout.items[chosen] = item
		cfg.layout = VDHudLayout.normalize(cfg.layout)
	update_layout(cfg)

func drag_layout(cfg: Settings, e: InputEvent) -> bool:
	if not (e is InputEventMouse or e is InputEventScreenTouch or e is InputEventScreenDrag):
		return false
	var touch := e is InputEventScreenTouch or e is InputEventScreenDrag
	var who: int = e.index if touch else -1
	if moving_pointer!=-2 and moving_pointer!=who:
		return true
	if e is InputEventMouseButton or e is InputEventScreenTouch:
		if not e.pressed:
			if moving:
				moving_pointer = -2
				moving = ""
				tools_box.show()
				return true
			return false
		if tools_box.get_global_rect().has_point(e.position):
			return false
		for key: String in hud_parts:
			var box: Rect2 = hud_parts[key].get_global_rect()
			if box.has_point(e.position):
				moving = key
				chosen = key
				moving_pointer = who
				drag_pivot = box.position-e.position
				tools_box.hide()
				update_layout(cfg)
				return true
	elif moving:
		var item := VDHudLayout.item(cfg.layout,moving)
		var box: Rect2 = hud_parts[moving].get_global_rect()
		var delta: Vector2 = (e.position+drag_pivot-box.position)/frame.size
		item.dx += delta.x
		item.dy += delta.y
		cfg.layout.items[moving] = item
		cfg.layout = VDHudLayout.normalize(cfg.layout)
		update_layout(cfg)
		return true
	return false
var source_id := ""
var phase: Glyph
var nearest_action := "pack"
const DropIcon := preload("res://modules/ui/emblem.gd")
var prompt_item: DropIcon
var nearby: Button
var stock: Button
var progress: ProgressBar
var hint: Label
const FieldNumbers := preload("res://modules/ui/field_numbers.gd")
var field_numbers: FieldNumbers
var message: Label
# Presets live only on the creation form. Readers of legacy slots keep their own defaults.
const NORMAL_NEEDS := 1
const TERRITORIAL := 2
var needs := NORMAL_NEEDS
var hunting := TERRITORIAL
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
		if is_instance_valid(portrait_view) and child==portrait_view:
			continue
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
	label.clip_text = true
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
	var color := VDUI.ACCENT if primary else GLASS
	var radius := 11 if not title.is_empty() else int(box.size.x / 2)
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
	b.add_theme_stylebox_override("disabled",style(Color("312d3b"),radius))
	b.add_theme_color_override("font_disabled_color",Color("ced9dc"))
	for key: String in ["font_color", "font_hover_color", "font_pressed_color", "font_focus_color"]:
		b.add_theme_color_override(key, Color.WHITE if primary else CREAM)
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
	var notice := text(group, note.replace(" · ","\n"), Rect2(-32, 514, 394, 56), 17, GOLD)
	notice.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART

func dialog(heading: String, height: int) -> Panel:
	clear()
	var shade := ColorRect.new()
	shade.color = Color("0e0c1385")
	add_child(shade)
	move_child(shade, 0)
	shade.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	var panel := Panel.new()
	panel.add_theme_stylebox_override("panel", style(DARK, 24))
	place(frame, panel, Vector2(0.5, 0.5), Rect2(-232, -height / 2.0, 464, height))
	text(panel, heading, Rect2(0, 20, 464, 50), 30, GOLD)
	return panel

const Origin := preload("res://modules/game/origin.gd")
var story := "wayfarer"
var story_name: Label
var story_hint: Label

func cycle_story(delta: int) -> void:
	var options := Origin.CARDS.keys()
	story = options[posmod(options.find(story)+delta,options.size())]
	var row: Array = Origin.CARDS[story]
	story_name.text = row[0]+"    ·    "+row[1]
	story_hint.text = row[2]

func new_world(_has_save: bool) -> void:
	var card := dialog("Новый мир",566)
	card.position.x -= 162
	card.size.x = 788
	card.get_child(0).position.x += 162
	needs = NORMAL_NEEDS
	hunting = TERRITORIAL
	lessons = true
	field = LineEdit.new()
	field.max_length = 48
	field.placeholder_text = "Ключ мира   ·   случайный"
	field.alignment = HORIZONTAL_ALIGNMENT_CENTER
	field.add_theme_font_size_override("font_size", 22)
	field.add_theme_stylebox_override("normal", style(Color("332e42")))
	place(card, field, Vector2.ZERO, Rect2(32,66,724,50))
	button(card,"Создать героя", "start", Rect2(405,477,350,64),true)
	button(card,"Назад", "home", Rect2(32,477,350,64))
	rule_buttons.clear()
	for i in 6:
		var key: String = ["calm","normal","needs","lesson","hunt","aggression"][i]
		var b := button(card,"…","rule/"+key,Rect2(32+373*(i%2),126+61*(i/2),350,54))
		b.add_theme_font_size_override("font_size",18)
		rule_buttons[key] = b
	story = "wayfarer"
	button(card,"‹","origin/prev",Rect2(32,324,65,61))
	button(card,"›","origin/next",Rect2(691,324,65,61))
	story_name = text(card,"",Rect2(100,320,587,60),20,GOLD)
	story_hint = text(card,"",Rect2(46,381,696,79),18)
	story_hint.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	cycle_story(0)
	change_rule("")

func change_rule(key: String) -> void:
	match key:
		"calm","normal":
			needs = int(key=="normal")
			hunting = TERRITORIAL if key=="normal" else 0
		"needs": needs = (needs+1)%3
		"lesson": lessons = not lessons
		"hunt": hunting = 1 if not hunting else 0
		"aggression":
			if hunting:
				hunting = 3-hunting
	rule_buttons.calm.text = ("✓   " if not needs and not hunting else "")+"Спокойный"
	rule_buttons.normal.text = ("✓   " if needs==NORMAL_NEEDS and hunting==TERRITORIAL else "")+"Обычный"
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
	button(panel, "Вернуться", "resume", Rect2(32, 86, 232, 60), true)
	button(panel,"Камера","view",Rect2(276,86,156,60))
	button(panel, "Сохранить", "save", Rect2(32,160,400,60))
	button(panel, "Настройки", "settings", Rect2(32, 234, 400, 60))
	button(panel, "Сохранить и выйти в меню", "leave", Rect2(32, 308, 400, 60))
	button(panel, "Диагностика   ·   " + ("вкл" if diagnostics else "выкл"), "meter", Rect2(32, 382, 400, 60))
	button(panel,"Журнал уроков","lesson/start",Rect2(32,454,304,58))
	button(panel,"?","help",Rect2(346,454,86,58))
	text(panel, note, Rect2(12, 522, 440, 44), 18, GOLD)

var in_world := false
const FieldBar:=preload("res://modules/ui/field_bar.gd")
var belt:FieldBar
var badges:FieldBar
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
	var retry := settings.safe_target and settings.staged_quality<0
	var model_label := "Модели   ·   "+("Детальные" if settings.preview_models() else "Простые")
	if retry:
		model_label = "Вернуть профиль   ·   "+settings.LEVELS[settings.selected_quality()]
	var labels := [
		"Графика   ·   "+settings.quality_label(),
		"Кадры/с   ·   "+str(settings.cap),
		model_label,
		"Погода   ·   "+(weather[settings.preview_weather()] if settings.preview_models() else "выкл"),
		"Звук и музыка   ·   %d%%"%(settings.volume*25),
		"Джойстик   ·   "+["плавный","обычный","чуткий"][settings.sensitivity],
		"Контраст   ·   "+("выше" if settings.contrast else "обычный"),
		"Лицензии Godot"]
	for i in labels.size():
		var op: String = ["quality","fps","models","weather","volume","stick","contrast","licenses"][i]
		if op=="models" and retry:
			op = "restore_profile"
		var b := button(panel,labels[i],op,Rect2(26+400*(i%2),86+76*(i/2),384,64))
		b.disabled = op=="weather" and not settings.preview_models()
	button(panel,"Диагностика","diagnose",Rect2(26,395,183,61)).add_theme_font_size_override("font_size",17)
	var style_button := button(panel,"Стиль · "+["B","C","C ночью"][0 if settings.safe_target else settings.style_mode],"style_mode",Rect2(218,395,192,61))
	style_button.disabled = settings.safe_target
	style_button.add_theme_font_size_override("font_size",17)
	button(panel,"Применить","back",Rect2(426,395,384,61),true)
	button(panel,"HUD · "+["90%","100%","112%"][settings.hud_size],"hud_size",Rect2(26,466,154,56))
	button(panel,"Стик "+("справа" if settings.lefty else "слева"),"layout",Rect2(188,466,203,56))
	button(panel,"Внешность","look/open",Rect2(596,466,214,56)).disabled = not in_world
	button(panel,"Сдвинуть HUD","arrange",Rect2(400,466,188,56)).disabled = not in_world
	var notice := text(panel,"",Rect2(26,526,784,52),17,GOLD)
	notice.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	notice.text = note if note else settings.graphics_note()

var isolation := 0
var probe := "normal"
const CHECKS := {"normal":"Обычная игра","no_beds":"Без звуковых петель","delay":"Петли через 6 с","silent":"Без всего звука",
	"no_music":"Без музыки","lod":"Фиксировать LOD зверей","crown":"Непрозрачные кроны","stream":"Чанки · пауза 10 с",
	"minimal":"Без замеров ресурсов","labels":"Без кнопок над целью"}

func probes_menu() -> void:
	var panel := dialog("Проверка вылета",586)
	panel.position.x-=160
	panel.size.x+=320
	panel.get_child(0).position.x+=160
	text(panel,"Выберите одну пробу до входа в мир. Сброс при перезапуске.",Rect2(10,72,764,46),18)
	var i := 0
	for key: String in CHECKS:
		var selected: bool = probe==key
		var b := button(panel,("✓   " if selected else "")+CHECKS[key],"probe/"+key,Rect2(24+374*(i%2),126+72*(i/2),362,60),selected)
		b.add_theme_font_size_override("font_size",19)
		i+=1
	button(panel,"К диагностике","log/menu",Rect2(210,502,364,60))

const PROBES := ["Обычная","Без надписей","Без моделей","Без эффектов и звука"]
func diagnostic_menu(pending: int, failed: bool) -> void:
	var card := dialog("Диагностика",582)
	var note := "Незавершённых сеансов · %d"%pending
	if failed:
		note = "Ошибка записи журнала"
	text(card,note,Rect2(12,80,440,46),20,GOLD)
	text(card,"ZIP может содержать память приложения.\nПередавайте отчёт только приватно.",Rect2(8,130,448,78),18)
	button(card,"ZIP · журнал + стек Android" if OS.has_feature("android") else "ZIP · журнал","log/android",Rect2(30,222,402,62),true)
	button(card,"Последние лаги","log/lags",Rect2(30,298,233,58)).add_theme_font_size_override("font_size",19)
	button(card,"Журнал JSON","log/export",Rect2(271,298,161,58)).add_theme_font_size_override("font_size",18)
	button(card,"Проба добычи · "+PROBES[isolation],"log/isolate",Rect2(30,366,402,53))
	button(card,"Проба · "+CHECKS[probe],"log/probes",Rect2(30,427,402,56)).add_theme_font_size_override("font_size",18)
	button(card,"Назад","back",Rect2(30,496,402,60))

func mixer(settings: Settings, notice: String="") -> void:
	var card := dialog("Звук и музыка",548)
	var names := ["Общая","Музыка","Окружение","Действия","Интерфейс"]
	var keys := ["volume","music","world","fx","ui"]
	for i in keys.size():
		var key: String = keys[i]
		var level: int = settings.volume if i==0 else settings.mix[key]
		var y := 85+66*i
		text(card,names[i],Rect2(8,y,153,58),17)
		button(card,"−","mix/"+key+"/down",Rect2(164,y,61,58)).disabled = not level
		var slider := VDBar.new(Color("c0a9ef"),122,10)
		place(card,slider,Vector2.ZERO,Rect2(244,y+13,122,10))
		slider.set_value(level*25)
		text(card,str(level*25)+"%",Rect2(231,y+24,146,30),17)
		button(card,"+","mix/"+key+"/up",Rect2(381,y,61,58)).disabled = level==4
	text(card,notice,Rect2(14,418,434,38),16,GOLD)
	button(card,"К настройкам","back",Rect2(30,460,402,62),true)

func wear_bar(cell: Button, tool: Dictionary, box: Rect2) -> void:
	var bar := ProgressBar.new()
	bar.mouse_filter = MOUSE_FILTER_IGNORE
	bar.max_value = tool.limit if tool.has("limit") else Journey.Crafting.capacity(tool)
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
		var cell := button(quick,"" if key else str(i+1),"hand/"+key,Rect2(i*76,0,68,68))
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
			if game.workshop.tools.has(key):
				data.durability = game.workshop.tools[key].left
				data.max_durability = Journey.Crafting.capacity(game.workshop.tools[key])
			elif key in Journey.Data.Arsenal.LIFE:
				data.durability = game.encounter.remaining(key)
				data.max_durability = Journey.Data.Arsenal.LIFE[key]
			slot.set_item(data)
			place(cell,slot,Vector2.ZERO,Rect2(2,2,64,64))
			var image := preload("res://modules/ui/emblem.gd").new(key)
			if key in game.workshop.tools:
				image.grade = game.workshop.tools[key].grade
			place(cell,image,Vector2.ZERO,Rect2(8,4,52,52))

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

func group_at(key: String, node: Control, origin: Vector2, offset: Vector2) -> void:
	hud_parts[key] = node
	hud_origins[key] = [origin,offset]

func layout_hud(settings: Settings) -> void:
	for key: String in hud_parts:
		var part: Control = hud_parts[key]
		var default_pos: Array = hud_origins[key]
		var pack := VDHudLayout.item(settings.layout,key)
		var factor: float = [0.9,1.0,1.12][settings.hud_size]*pack.s
		var scaled := part.size*factor
		var origin: Vector2 = default_pos[0]
		part.scale = Vector2.ONE*factor
		var pos: Vector2 = (frame.size-scaled)*origin+default_pos[1]+frame.size*Vector2(pack.dx,pack.dy)
		part.position = pos.clamp(Vector2.ONE*4,frame.size-scaled-Vector2.ONE*4)

func world_button(action: String) -> Button:
	var b := button(frame,"",action,Rect2(0,0,180,54))
	b.hide()
	b.add_theme_font_size_override("font_size",18)
	for style_id in ["normal","hover","pressed"]:
		var bg := b.get_theme_stylebox(style_id) as StyleBoxFlat
		bg.set_corner_radius_all(20)
		bg.set_border_width_all(1)
		bg.border_color = Color("b999ff94")
	b.button_down.connect(func() -> void: b.set_meta("held",b.get_meta("target","")))
	return b

func play(settings: Settings=Settings.new()) -> void:
	clear()
	hud_parts.clear()
	var left := settings.lefty
	var menu := Control.new()
	place(frame,menu,Vector2.ZERO,Rect2(0,0,264,60))
	button(menu,"","journal",Rect2(0,0,60,60),false,Vector2.ZERO,"journal").tooltip_text = "Занятия и справочник"
	button(menu,"","build",Rect2(68,0,60,60),false,Vector2.ZERO,"camp").tooltip_text = "Строительство"
	stock = button(menu,"","pack",Rect2(136,0,60,60),false,Vector2.ZERO,"bag")
	stock.tooltip_text = "Сумки"
	button(menu,"","pause",Rect2(204,0,60,60),false,Vector2.ZERO,"pause")
	group_at("menu",menu,Vector2.RIGHT,Vector2(-18,16))
	var atlas:=button(frame,"","chart",Rect2(0,0,146,120))
	atlas.tooltip_text="Карта и животные"
	for state:String in ["normal","hover","pressed","focus"]:
		(atlas.get_theme_stylebox(state) as StyleBoxFlat).set_corner_radius_all(7)
	mini=Chart.new()
	place(atlas,mini,Vector2.ZERO,Rect2(4,4,138,112))
	group_at("chart",atlas,Vector2.RIGHT,Vector2(-96,92))
	var status := Control.new()
	place(frame,status,Vector2.ZERO,Rect2(0,0,287,68))
	var profile := button(status,"","break/open",Rect2(0,0,68,68))
	heart = VDHeart.new(62)
	heart.portrait = portrait_texture
	heart.mouse_filter = MOUSE_FILTER_IGNORE
	place(profile,heart,Vector2.ZERO,Rect2(3,1,62,62))
	condition = text(status,"",Rect2(74,6,213,56),14,CREAM)
	condition.add_theme_stylebox_override("normal",style(GLASS,13))
	condition.vertical_alignment = VERTICAL_ALIGNMENT_TOP
	health_track = VDBar.new(VDUI.HEALTH,191,9)
	energy_track = VDBar.new(VDUI.STAMINA,191,9)
	place(condition,health_track,Vector2.ZERO,Rect2(11,25,191,9))
	place(condition,energy_track,Vector2.ZERO,Rect2(11,38,191,9))
	group_at("status",status,Vector2.ZERO,Vector2(16,14))
	badges=FieldBar.new(true)
	place(status,badges,Vector2.ZERO,Rect2(58,64,261,50))
	clock = text(frame,"",Rect2(-62,16,124,46),18,CREAM,Vector2(0.5,0))
	clock.add_theme_stylebox_override("normal",style(GLASS,24))
	phase = Glyph.new("sun")
	place(clock,phase,Vector2.ZERO,Rect2(7,3,40,40))
	var orders:=button(frame,"","orders",Rect2(0,0,60,60),false,Vector2.ZERO,"orders")
	orders.tooltip_text="Принятые заказы"
	orders_badge=text(orders,"",Rect2(36,35,26,25),16,CREAM)
	orders_badge.add_theme_stylebox_override("normal",style(Color("7048b4"),12))
	orders_badge.mouse_filter=MOUSE_FILTER_IGNORE
	group_at("orders",orders,Vector2.RIGHT,Vector2(-20,94))
	var edge := Vector2.DOWN if left else Vector2.ONE
	var dir := 1 if left else -1
	attack = button(frame,"","strike",Rect2(0,0,84,84),false,Vector2.ZERO,"strike")
	attack.draw.connect(draw_strike)
	guard = button(frame,"","block",Rect2(0,0,68,68),false,Vector2.ZERO,"block")
	dodge = button(frame,"","evade",Rect2(0,0,68,68),false,Vector2.ZERO,"evade")
	group_at("use",attack,edge,Vector2(dir*38,-40))
	guard.draw.connect(draw_defence.bind(guard))
	dodge.draw.connect(draw_defence.bind(dodge))
	group_at("block",guard,edge,Vector2(dir*38,-154))
	group_at("dodge",dodge,edge,Vector2(dir*152,-45))
	for b: Button in menu.get_children()+status.find_children("*","Button",false,false)+[orders]:
		b.focus_mode = FOCUS_NONE
	nearby = world_button("nearby")
	prompt_item = DropIcon.new("wood")
	place(nearby,prompt_item,Vector2.ZERO,Rect2(5,7,40,40))
	prompt_item.hide()
	use = world_button("collect")
	enemy = text(frame,"",Rect2(-209,94,418,58),18,CREAM,Vector2(0.5,0))
	enemy.add_theme_stylebox_override("normal",style(GLASS,17))
	lanes = preload("res://modules/ui/telegraph.gd").new()
	frame.add_child(lanes)
	frame.move_child(lanes,0)
	danger = text(frame,"Угроза · блок или уклон",Rect2(-209,94,418,58),18,CREAM,Vector2(0.5,0))
	for warning:Label in [danger,enemy]:warning.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
	danger.add_theme_stylebox_override("normal",style(Color("932f2a"),20))
	stick = Glyph.new("stick")
	place(frame,stick,Vector2.ZERO,Rect2(0,0,186,186))
	group_at("stick",stick,Vector2.ONE if left else Vector2.DOWN,Vector2(-dir*34,-34))
	quick_key = ""
	quick = Control.new()
	quick.mouse_filter = MOUSE_FILTER_IGNORE
	place(frame,quick,Vector2.ZERO,Rect2(0,0,372,68))
	group_at("hotbar",quick,Vector2(0.5,1),Vector2(0,-22))
	belt=FieldBar.new()
	place(frame,belt,Vector2.ZERO,Rect2(0,0,192,60))
	group_at("belt",belt,edge,Vector2(dir*139,-133))
	layout_hud(settings)
	frame.resized.connect(layout_hud.bind(settings))
	seeds = button(frame,"","seed",Rect2(-152,-240,304,60),false,Vector2(0.5,1))
	hint = text(frame,"",Rect2(-255,-160,510,48),17,CREAM,Vector2(0.5,1))
	hint.add_theme_stylebox_override("normal",style(GLASS,23))
	progress = ProgressBar.new()
	progress.show_percentage = false
	progress.add_theme_stylebox_override("fill",style(GOLD,5))
	progress.add_theme_stylebox_override("background",style(DARK,5))
	place(use,progress,Vector2.ZERO,Rect2(15,44,150,5))
	progress.mouse_filter = MOUSE_FILTER_IGNORE
	field_numbers=FieldNumbers.new()
	frame.add_child(field_numbers)
	message = text(frame, "", Rect2(0,0,492,52), 18, GOLD)
	message.mouse_filter = MOUSE_FILTER_IGNORE
	message.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
	var balloon:=style(DARK,18)
	balloon.content_margin_left=15
	balloon.content_margin_right=15
	balloon.content_margin_top=3
	balloon.content_margin_bottom=3
	message.add_theme_stylebox_override("normal",balloon)
	message.hide()
	if diagnostics:
		meter = Meter.new()
		place(frame, meter, Vector2.ZERO, Rect2(24, 153, 300, 86))

func draw_defence(control:Button)->void:
	if not is_instance_valid(lanes) or not lanes.state or not control.visible:return
	var g:Journey=lanes.state
	var fight:=g.encounter
	if control==guard and fight.held:return
	var left:=maxf(fight.lockout,fight.guard_wait if control==guard else fight.cooldown)
	var center:=control.size*.5
	var fee:float=fight.brace_cost(g.vitals) if control==guard else fight.sidestep_cost(g.vitals)
	var label:=""
	var tint:=Color("d4b8ff")
	if left>.04:
		label="%.1f"%left
		control.draw_arc(center,center.x-3,-PI*.5,TAU*minf(1.,left/1.45)-PI*.5,32,tint,3.2,true)
	elif fight.pending or fight.pressure>0:
		label="−%d"%ceili(fee)
		tint=Color("f7da8d") if g.vitals.stamina>=fee else Color("ff8188")
	if label:
		var offset:=Vector2(center.x-20,control.size.y-5)
		control.draw_string_outline(ThemeDB.fallback_font,offset,label,HORIZONTAL_ALIGNMENT_CENTER,40,15,4,Color("221930"))
		control.draw_string(ThemeDB.fallback_font,offset,label,HORIZONTAL_ALIGNMENT_CENTER,40,15,tint)

func draw_strike()->void:
	if not is_instance_valid(lanes) or not lanes.state or not attack.visible:return
	var g:Journey=lanes.state
	var fight:=g.encounter
	var charging:=fight.draw_time>0
	var fraction:=fight.draw_time/fight.HOLD if charging else minf(1.,fight.recovery/1.5)
	var tint:=Color("d4b8ff") if not charging else Color("fdb463")
	var center:=attack.size*.5
	if fight.opening>0 and not charging:
		fraction=minf(1.,fight.opening/1.8)
		tint=Color("78ffd4")
	if fraction>0:attack.draw_arc(center,center.x-3,-PI*.5,TAU*fraction-PI*.5,40,tint,3.8,true)
	if charging:
		var radius:float=fight.Arsenal.WEAPONS[fight.weapon].reach
		if fight.Arsenal.family(fight.weapon)=="bow" and fight.perks.has("archery"):radius+=2.
		var aim:=fight.select(g.ecology,g.site,g.position,g.direction,radius)
		var fee:=fight.energy(g.vitals,fight.draw_time>=fight.HOLD,g.ecology.animals[aim] if aim>=0 else null)
		var label:="−%d"%ceili(fee)
		var offset:=Vector2(center.x-20,attack.size.y-6)
		attack.draw_string_outline(ThemeDB.fallback_font,offset,label,HORIZONTAL_ALIGNMENT_CENTER,40,16,5,Color("221930"))
		attack.draw_string(ThemeDB.fallback_font,offset,label,HORIZONTAL_ALIGNMENT_CENTER,40,16,Color("ff8188") if g.vitals.stamina<fee else tint)

func refresh(game: Journey) -> void:
	lanes.state=game
	mini.bind(game,true)
	var count:=0
	for key:String in game.contracts.rows:
		if game.contracts.state(key)==game.contracts.ACCEPTED:count+=1
	orders_badge.visible=count>0
	orders_badge.text=str(count)
	var v := game.vitals
	var fight := game.encounter
	quick_refresh(game)
	belt.rebuild(game)
	badges.rebuild(game)
	heart.level = game.skills.rpg.level()
	heart.health = v.health/v.max_health
	heart.queue_redraw()
	health_track.set_value(v.health*100/v.max_health)
	energy_track.set_value(v.stamina*100/v.max_stamina)
	condition.visible = true
	heart.portrait = portrait_texture
	var fighting := fight.mode!=0 and not game.guide.protected_intro()
	attack.visible = fighting and game.hand not in Journey.Data.TOOLS
	dodge.visible = fighting
	guard.visible = attack.visible
	guard.modulate=Color("ffd982") if fight.parry_time>0 else (Color("89ffc9") if fight.held else Color.WHITE)
	guard.disabled = not fight.held and (fight.guard_wait>0 or fight.evade>0 or fight.lockout>0 or v.stamina<fight.brace_cost(v))
	guard.tooltip_text = "Защита" if fight.guard>0 else "Блок"
	attack.tooltip_text = "Ответ" if fight.opening>0 else "Отпустите для удара · удержите для тяжёлого"
	attack.queue_redraw()
	attack.disabled = fight.recovery>0 or fight.evade>0 or (fight.guard>0 and not fight.held)
	dodge.disabled = fight.cooldown>0 or fight.lockout>0 or v.stamina<fight.sidestep_cost(v)
	guard.queue_redraw()
	dodge.queue_redraw()
	danger.visible = fight.warning>=0 or not v.warning().is_empty()
	if fight.warning>=0:
		# Keep the countdown visible with a tool in hand as well.
		danger.text = "%s · %.1f с  ×%d"%[fight.pending.get(fight.warning,{}).get("name","Удар"),fight.countdown,maxi(1,fight.pending.size())]
	elif danger.visible:
		danger.text = v.warning()
		danger.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	enemy.hide()
	if fighting and game.hand not in Journey.Data.TOOLS:
		var selected_id := fight.target
		if selected_id<0:
			var reach: float = Journey.Data.Arsenal.WEAPONS[fight.weapon].reach
			if fight.weapon=="bow":
				reach += 2.0*game.skills.rpg.rank("archery")
			selected_id = fight.select(game.ecology,game.site,game.position,game.direction,reach)
		if fight.warning>=0:
			selected_id = fight.warning
		if selected_id>=0:
			var animal := game.ecology.animals[selected_id]
			enemy.text = "%s%s · Ур. %d · ♥ %d/%d"%["◆ " if animal.boss else animal.qualifier(),preload("res://modules/game/encyclopedia.gd").NAMES[animal.kind],fight.LEVEL[animal.kind],animal.health,animal.max_health()]
			enemy.visible = not danger.visible
	condition.text = "ОЗ %d · Энергия %d/%d" % [roundi(v.health),roundi(v.stamina),roundi(v.max_stamina)]
	resolve_actions(game)
	var minutes := int(game.clock * 1440)
	clock.text = "      %02d:%02d" % [minutes / 60, minutes % 60]
	var symbol := "sun" if minutes >= 360 and minutes < 1080 else "moon"
	if phase.kind != symbol:
		phase.kind = symbol
		phase.queue_redraw()

func resolve_actions(game: Journey) -> void:
	if probe=="labels":
		focus_key=""
		harvest_key=""
		for control in [nearby,use,hint,progress,seeds]:
			control.hide()
		for b in [nearby,use]:
			b.remove_meta("target")
		return
	var spec := context(game)
	nearest_action = spec.kind
	source_id = spec.id
	focus_key = spec.key
	target_at = spec.at
	var active_prompt: String = "" if isolation==1 and spec.kind=="loot" else spec.key
	if nearby.get_meta("target","")!=active_prompt:
		var obj: Dictionary = game.encounter.loot.sources.get(spec.id,{}) if spec.kind=="loot" else {}
		var icon: String = obj.items.keys()[0] if obj.get("kind","")=="ground" and obj.items.size()==1 else ""
		prompt_item.visible = not icon.is_empty()
		if icon:
			prompt_item.key = icon
			prompt_item.grade = obj.get("parcel",{}).get("grade",-1)
			prompt_item.queue_redraw()
		for state in ["normal","hover","pressed"]:
			nearby.get_theme_stylebox(state).content_margin_left = 45 if icon else 1
		nearby.size.x = clampf(nearby.get_theme_font("font").get_string_size(spec.title,HORIZONTAL_ALIGNMENT_LEFT,-1,18).x+55,180,325) if icon else 180
	paint_prompt(nearby,active_prompt,spec.title)
	hint.hide()
	seeds.hide()
	progress.hide()
	var use_action := harvest(game)
	harvest_key = use_action.key
	harvest_at = use_action.at
	paint_prompt(use,use_action.key,use_action.title)

func paint_prompt(b: Button, key: String, title: String) -> void:
	if b.has_meta("target") and b.get_meta("target")==key and (not key or b.text==title):
		return
	b.set_meta("target",key)
	if b.has_meta("fade"):
		(b.get_meta("fade") as Tween).kill()
	var fade := b.create_tween()
	b.set_meta("fade",fade)
	b.disabled = not key
	if key:
		b.text = title
		if not b.visible:
			b.modulate.a = 0.45
		b.show()
		fade.tween_property(b,"modulate:a",1.0,0.12)
	else:
		fade.tween_property(b,"modulate:a",0.0,0.13)
		fade.tween_callback(b.hide)

func context(g: Journey) -> Dictionary:
	var objective:=g.contracts.field_near(g)
	if objective:
		var goal:=g.contracts.site(g,objective)
		return {"id":objective,"kind":"inspect","key":"inspect/"+objective,"title":g.contracts.field_title(objective),
			"at":g.island.point(goal.at)+Vector3.UP*3.2}
	var person:=g.contracts.neighbor(g)
	if person:
		var board:=person=="notice"
		var title:String="Доска контрактов" if board else g.contracts.PEOPLE[person][0]+" · Диалог"
		var height:=1.48 if board else 2.44
		return {"id":person,"kind":"speak","key":"speak/"+person,"title":title,
			"at":g.island.point(g.contracts.address(person))+Vector3.UP*height}
	var station:=g.town.nearest_station()
	if station:
		var point:Vector2 = station.at+g.island.land.CITY
		return {"id":"","kind":"public","key":"public/"+station.kind,"title":"Услуги мастера" if station.kind!="fire" else "Чужая печь",
			"at":Vector3(point.x,g.island.Land.QUAY+g.town.walk.elevation+1.5,point.y)}
	if g.at_market():
		var at:=g.island.land.CITY+g.town.stall()
		return {"id":"","kind":"market","key":"market","title":"Торговать","at":g.island.point(at)+Vector3.UP*2.4}
	var i := g.site.closest(g.position,["door","chest","bench","fire","forge","furnace","lab"])
	var id := g.drop_near()
	var loot := g.encounter.loot
	if id and (i<0 or not g.guide.protected_intro() or g.guide.step in ["take_wood","take_stone"]):
		var obj: Dictionary = loot.sources[id]
		var title := "Обыскать" if obj.kind=="humanoid" else ("Разделать" if loot.can_cut(id) else ("Открыть" if obj.items.size()!=1 else loot.label(id)))
		return {"id":id,"kind":"loot","key":"loot/"+id,"title":title,"at":g.island.point(obj.at)+Vector3.UP*0.62}
	var news:=g.town.street_prompt(g)
	if news:return news
	var gate:=g.depths.prompt(g)
	if gate:return gate
	if i>=0:
		var part := g.site.parts[i]
		var title: String = ACTIONS[part.kind]
		if part.kind=="door":
			title = "Закрыть" if part.open else "Открыть"
		elif part.kind=="fire" and not part.lit:
			title = "Разжечь" if part.fuel>0 else "Добавить дрова"
		return {"id":"","kind":part.kind,"key":part.kind+"/"+str(i),"title":title,"at":g.island.point(part.at)+Vector3.UP*1.55}
	return {"id":"","kind":"pack","key":"","title":"","at":Vector3.ZERO}

func harvest(g: Journey) -> Dictionary:
	var none := {"key":"","title":"","at":Vector3.ZERO}
	if g.guide.active and g.guide.step in ["move","zoom","take_wood","take_stone","fuel","light"]:
		return none
	if g.hand=="rod":
		if g.line.near_water(g.island,g.position) and g.site.reachable(g.position,g.line.spot):
			return {"key":"fish","title":"Рыбалка","at":g.island.point(g.line.spot)+Vector3.UP*0.6}
		return none
	var plot_id := g.garden.index(g.position)
	if g.hand in ["hoe","spade"] or (g.hand=="fists" and plot_id>=0):
		if plot_id<0 and g.hand=="spade":
			return none
		var op := g.plot_action()
		var title: String = {"till":"Вскопать","sow":"Посадить","water":"Полить","harvest":"Собрать","dig":"Убрать грядку"}[op]
		seeds.visible = op=="sow"
		if plot_id>=0:
			var plot := g.garden.plots[plot_id]
			hint.visible = not plot.crop.is_empty()
			if plot.crop:
				hint.text = g.garden.detail(plot,g.clock,g.skills.effect("farm"))
			else:
				seeds.text = "‹   "+Journey.ITEMS[seed_id]+"  × %d   ›"%g.garden.seeds[seed_id]
				var donor:=g.garden.seed_source(seed_id)
				if donor and donor!=seed_id:seeds.text="‹ "+Journey.ITEMS[seed_id]+" за 4 × "+Journey.ITEMS[donor]+" ›"
		return {"key":op+str(g.position.round()),"title":title,"at":g.island.point(g.position.round())+Vector3.UP*2.5}
	if g.hand not in ["axe","pick","fists"]:
		return none
	var id := g.nearest()
	if not id:
		return none
	var size_id := g.size_of(id)
	var tree: bool = g.island.objects[id].kind=="tree"
	var title := "Подобрать" if not size_id else ("Рубить" if tree else "Дробить")
	if size_id:
		if g.required(id)!=g.hand:
			title = "Дерево" if tree else "Валун"
		elif g.work.get(id,0)>0:
			progress.max_value = Journey.Balance.WORK[size_id]
			progress.value = g.work[id]
			progress.show()
	if g.island.objects[id].has("resource"):
		var material:String=g.island.objects[id].resource
		if material not in ["stone","wood"]:
			title=Journey.ITEMS[material]
	var pos: Vector3 = g.island.point(g.island.objects[id].at)
	return {"key":id,"title":title,"at":pos+Vector3.UP*(1.8 if size_id else 0.55)}

func anchor_prompt(b: Button, camera: Camera3D, at: Vector3, avoid: Rect2=Rect2()) -> void:
	if b.disabled:
		return
	if not at.is_finite() or not camera.is_inside_tree() or camera.is_position_behind(at):
		b.hide()
		return
	var pixel := camera.unproject_position(at)-frame.global_position
	if not pixel.is_finite():
		b.hide()
		return
	if not b.get_meta("target",""):
		return
	b.show()
	var location := pixel-Vector2(b.size.x/2,b.size.y)
	var limit := frame.size-b.size-Vector2(6,96)
	location = location.clamp(Vector2(6,84),limit)
	if avoid.has_area() and avoid.grow(6).intersects(Rect2(location,b.size)):
		location.y = avoid.end.y+8 if avoid.position.y<146 else avoid.position.y-b.size.y-8
	# Alerts, attack feedback and the other prompt can share a projected
	# position. Pick the closest legal vertical slot before falling back.
	var top:=Vector2(6,84)
	location=location.clamp(top,limit.max(top))
	var occupied:Array[Rect2]=[]
	if avoid.has_area():occupied.append(avoid)
	for banner:Label in [danger,enemy,message]:
		if banner.visible:occupied.append(banner.get_rect())
	b.position=prompt_position(location,b.size,limit.y,occupied)

static func prompt_position(origin:Vector2,extent:Vector2,bottom:float,occupied:Array[Rect2])->Vector2:
	# Use the actual edges, not fixed 60 px jumps. At 16:9 the jump
	# missed the gap above a cache toast by one pixel, hiding Open.
	var slots:=PackedFloat32Array([origin.y])
	for rect in occupied:
		slots.append(rect.position.y-extent.y-6)
		slots.append(rect.end.y+6)
	var nearest:=origin
	var distance:=INF
	for y in slots:
		if y<84. or y>bottom or absf(y-origin.y)>=distance:continue
		var candidate:=Rect2(Vector2(origin.x,y),extent)
		var free:=true
		for rect in occupied:
			if candidate.intersects(rect.grow(3)):
				free=false
				break
		if free:
			nearest=candidate.position
			distance=absf(y-origin.y)
	return nearest


# A moving courier may pass between the player and the camera. Reserve
# the *projected* actor, accounting for height, camera lag and stair level.
func dialogue_bounds(camera:Camera3D, game:Journey)->Rect2:
	if not camera.is_inside_tree():return Rect2()
	var at:=game.position
	var base:=Vector3(at.x,game.island.land.QUAY+game.town.walk.elevation,at.y)
	if camera.is_position_behind(base):return Rect2()
	var stature:=float(game.identity.appearance.get("height",1.0))
	var high:=stature*(1.93 if game.identity.race=="human" else 2.43)
	var heel:=camera.unproject_position(base)-frame.global_position
	var crown:=camera.unproject_position(base+Vector3.UP*high)-frame.global_position
	var margin:=clampf(heel.distance_to(camera.unproject_position(base+camera.global_basis.x*.45)-frame.global_position),18.,80.)
	return Rect2(heel,Vector2.ZERO).expand(crown).grow_individual(margin,margin*.42,margin,6.)

func notice_holes(camera:Camera3D,foot:Vector3)->Array[Rect2]:
	var holes:Array[Rect2]=[]
	for control:Control in hud_parts.values()+[use,nearby,danger,enemy,badges,clock]:
		if control==quick or not control.visible:continue
		var box:=control.get_global_rect()
		box.position-=frame.global_position
		holes.append(box.grow(5.))
	var base:=camera.unproject_position(foot)-frame.global_position
	var ears:=camera.unproject_position(foot+Vector3.UP*2.7)-frame.global_position
	holes.append(Rect2(base,Vector2.ZERO).expand(ears).grow_individual(54.,11.,54.,5.))
	return holes

func project_actions(camera: Camera3D) -> void:
	if is_instance_valid(lanes) and lanes.state:
		lanes.lens=camera
		lanes.covered=lanes.behind_house()
		lanes.visible=lanes.covered or lanes.has_cues()
		if lanes.visible:lanes.queue_redraw()
	if probe=="labels":
		return
	# The player stands directly on a survey point. Keep both the head
	# and the engraved marks free even with a steep close camera.
	var clear_zone:=Rect2()
	if focus_key.begins_with("depth/") or (focus_key.begins_with("loot/") and is_instance_valid(lanes) and lanes.state and lanes.state.depths.active):
		# Keep the real telegraph and the hero's upper body visible even
		# when a warning and combat feedback occupy both rows overhead.
		clear_zone=Rect2(frame.size*.5-Vector2(76,92),Vector2(152,140))
	elif focus_key.begins_with("inspect/"):
		clear_zone=Rect2(frame.size*.5-Vector2(96,116),Vector2(192,190))
	if nearest_action in ["news","speak","public","market"] and is_instance_valid(lanes) and lanes.state:
		clear_zone=dialogue_bounds(camera,lanes.state)
	anchor_prompt(nearby,camera,target_at,clear_zone)
	anchor_prompt(use,camera,harvest_at,nearby.get_rect() if nearby.visible else Rect2())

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
