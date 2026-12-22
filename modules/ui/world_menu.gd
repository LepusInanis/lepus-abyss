extends "res://modules/ui/handbook.gd"

const Worlds := preload("res://modules/core/worlds.gd")
const ROWS := 4
var task: Button
var marker: Label
var marked: Control
var last_step := "?"

const Guide := preload("res://modules/game/guide.gd")
func chapter_icon(id: String, fallback: String) -> Control:
	var symbols := {"hud":"journal","layout":"pause","bags":"bag","combat":"block","building":"camp"}
	if id in symbols:
		var icon := Glyph.new(symbols[id])
		icon.mouse_filter = MOUSE_FILTER_IGNORE
		return icon
	return Emblem.new(fallback)

var chapter_id := ""
var lesson_index := 0
var preview_step: Label
var preview_count: Label
var prev_tip: Button
var next_tip: Button

func lesson(game: Journey, chapter: String="") -> void:
	var g := game.guide if game else Guide.new()
	chapter_id = chapter if chapter in Guide.CHAPTERS else g.section()
	if not chapter_id:
		chapter_id = "hud" if "intro" in g.seen else "intro"
	var current := chapter_id==g.section()
	var progress: String = g.step if current else g.bookmarks.get(chapter_id,"")
	var info: Array = Guide.CHAPTERS[chapter_id]
	var card := dialog("",568)
	card.position.x -= 266
	card.size.x = 996
	text(card,"Журнал уроков",Rect2(15,10,324,56),25,GOLD)
	text(card,"Один урок за раз   ·   Ваше место сохраняется" if g.enabled else "Памятки   ·   без заданий",Rect2(355,12,522,54),17)
	button(card,"×","back",Rect2(914,10,64,55))
	var scroll := ScrollContainer.new()
	scroll.name = "Lessons"
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	place(card,scroll,Vector2.ZERO,Rect2(17,80,332,468))
	var rows := VBoxContainer.new()
	rows.add_theme_constant_override("separation",5)
	scroll.add_child(rows)
	scroll.add_child(Swipe.new())
	for id: String in Guide.CHAPTERS:
		var entry: Array = Guide.CHAPTERS[id]
		var b := button(rows,"","lesson/select/"+id,Rect2(),id==chapter_id)
		b.custom_minimum_size = Vector2(308,60)
		place(b,chapter_icon(id,entry[1]),Vector2.ZERO,Rect2(10,10,40,40))
		var label := text(b,entry[0],Rect2(53,0,217,60),17)
		label.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
		label.mouse_filter = MOUSE_FILTER_IGNORE
		var badge := ""
		if id==g.section() or id in g.bookmarks:
			badge = "›" if id==g.section() and g.active else "Ⅱ"
		elif id in g.seen:
			badge = "·" if id in g.skipped else "✓"
		text(b,badge,Rect2(265,0,34,60),22,Color("b7fada")).mouse_filter = MOUSE_FILTER_IGNORE
		if id==chapter_id:
			scroll.call_deferred("ensure_control_visible",b)
	var sheet := Panel.new()
	sheet.add_theme_stylebox_override("panel",style(Color("24212e")))
	place(card,sheet,Vector2.ZERO,Rect2(357,80,620,468))
	place(sheet,chapter_icon(chapter_id,info[1]),Vector2.ZERO,Rect2(22,13,54,54))
	var title := text(sheet,info[0],Rect2(94,12,490,54),24)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	var about := text(sheet,info[2],Rect2(24,65,572,112),17)
	about.name = "Brief"
	about.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	about.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	prev_tip = button(sheet,"‹","lesson/prev",Rect2(18,199,56,64))
	next_tip = button(sheet,"›","lesson/next",Rect2(546,199,56,64))
	preview_count = text(sheet,"",Rect2(85,181,450,28),16,Color("b3edd9"))
	preview_step = text(sheet,"",Rect2(84,209,452,92),17)
	preview_step.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	read_tip(maxi(0,Guide.MODULES[chapter_id].find(progress)))
	var reason := ""
	if not game:
		button(sheet,"Новый мир","new",Rect2(24,380,572,62),true)
		reason = "Для практики включите обучение при создании мира."
	elif not g.enabled:
		reason = "Обучение отключено в правилах этого мира."
	elif not g.available(chapter_id,game.vitals.mode,game.encounter.mode):
		reason = "В этом мире потребности отключены." if chapter_id=="survival" else "В этом мире охота отключена."
	elif game.visit and chapter_id=="intro":
		reason = "Для вводного урока сначала вернитесь к лагерю."
	else:
		if progress:
			button(sheet,"Продолжить","lesson/begin/"+chapter_id,Rect2(22,307,280,62),true)
			button(sheet,"С начала","lesson/restart/"+chapter_id,Rect2(316,307,280,62))
		else:
			var start := "Повторить урок" if chapter_id in g.seen else "Начать урок"
			button(sheet,start,"lesson/restart/"+chapter_id,Rect2(22,307,574,62),true)
		if current:
			button(sheet,"Пропустить шаг","lesson/skip",Rect2(22,385,280,60)).disabled = not g.active
			button(sheet,"Отложить","lesson/end",Rect2(316,385,280,60)).disabled = not g.active
		else:
			reason = "Есть пропущенные шаги" if chapter_id in g.skipped else "Листайте подсказки. Просмотр не засчитывает действия."
	if reason:
		var line := text(sheet,reason,Rect2(20,382 if game else 300,580,64),16,GOLD)
		line.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART

func read_tip(index: int) -> void:
	var steps: Array = Guide.MODULES[chapter_id]
	lesson_index = clampi(index,0,steps.size()-1)
	preview_count.text = "Шаг %d из %d"%[lesson_index+1,steps.size()]
	preview_step.text = Guide.STEPS[steps[lesson_index]][0]
	prev_tip.disabled = lesson_index==0
	next_tip.disabled = lesson_index==steps.size()-1

func guide_hud(game: Journey) -> void:
	last_step = "?"
	marked = null
	task = button(frame,"…","lesson/start",Rect2(-285,89,570,69),false,Vector2(0.5,0))
	task.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	task.add_theme_font_size_override("font_size",17)
	task.add_theme_color_override("font_color",GOLD)
	marker = text(frame,"▼",Rect2(0,0,40,42),30,GOLD)
	marker.add_theme_color_override("font_outline_color",DARK)
	marker.add_theme_constant_override("outline_size",5)
	marker.mouse_filter = MOUSE_FILTER_IGNORE
	marker.hide()

func highlight(node: Control) -> void:
	if is_instance_valid(marked):
		var old := marked.get_node_or_null("Highlight")
		if old:
			marked.remove_child(old)
			old.queue_free()
	marked = node
	if not marked:
		return
	var edge := Panel.new()
	edge.name = "Highlight"
	edge.mouse_filter = MOUSE_FILTER_IGNORE
	var border := style(Color.TRANSPARENT,90 if marked==stick else 15)
	border.shadow_size = 0
	border.border_color = Color("a9ffdf")
	border.set_border_width_all(4)
	edge.add_theme_stylebox_override("panel",border)
	marked.add_child(edge)
	edge.set_anchors_and_offsets_preset(PRESET_FULL_RECT)

func highlight_action(key: String) -> void:
	for node: Button in frame.find_children("*","Button",true,false):
		if node.get_meta("action","")==key:
			highlight(node)
			return
	highlight(null)

func refresh_guide(game: Journey) -> void:
	var g := game.guide
	task.visible = g.active and not danger.visible and not g.explaining
	if task.visible and enemy.visible:
		# Keep the target readout visible above the task, particularly during a hunt.
		task.position.y = 151
	else:
		task.position.y = 89
	if last_step==g.step and (not g.active or is_instance_valid(marked) and marked.is_inside_tree() or g.STEPS[g.step][1]==""):
		return
	last_step = g.step
	marker.hide()
	if not g.active:
		highlight(null)
		return
	var route: Array = g.MODULES[g.section()]
	task.text = "%d/%d   %s"%[route.find(g.step)+1,route.size(),g.STEPS[g.step][0]]
	var key: String = g.STEPS[g.step][1]
	if g.step in ["axe","pick"] and g.step in game.workshop.tools:
		key = "pack"
		task.text = "Уже есть. Выберите в сумке предмет «"+Journey.Data.TOOLS[g.step]+"»."
	if g.step=="use_slot":
		for item in game.hotbar:
			if item and item!=game.hand:
				key = "hand/"+item
				break
	if g.step in ["hand_hoe","hand_rod","knife","hand_axe","hand_pick"] and game.hand==key.trim_prefix("hand/"):
		task.text = "Предмет уже в руках. Уберите его и снова выберите на панели."
	if g.step=="equip" and game.hand in Journey.Data.Arsenal.LIFE:
		task.text = "Уберите оружие и возьмите его снова. Коснитесь значка дважды."
		key = "hand/"+game.hand
	if key.begins_with("hand/") and key.get_slice("/",1) not in slots:
		key = "pack" if key.get_slice("/",1) in game.equipment() or g.step=="knife" else "journal"
	if g.step=="put_away" and game.hand in slots:
		key = "hand/"+game.hand
	if key=="stick":
		highlight(stick)
	elif key.begins_with("tab/") or key=="cast/plain":
		highlight_action("journal") if key=="tab/craft" else highlight(stock)
	else:
		highlight_action(key)

func guide_book(game: Journey) -> void:
	var g := game.guide
	if not g.active:
		return
	marked = null
	var step := g.step
	var action := "resume"
	var need := ""
	if not g.protected_intro() and page=="craft" and step in ["recipe","cooked","forged"]:
		highlight_action("craft")
		return
	if step in ["axe","pick"]:
		if step in game.workshop.tools:
			action = "pick/"+step if page=="pack" else "tab/pack"
		else:
			need = step+"0"
	elif step=="equip" and page=="gear" and selected in Journey.Data.Arsenal.LIFE:
		action = "equip/"+selected
	elif step in ["board","ore","ingot"]:
		need = step
	elif step.begins_with("hand_") and not game.workshop.tools.has(step.trim_prefix("hand_")):
		need = step.trim_prefix("hand_")+"0"
	if need:
		var station_id: String = game.workshop.recipes[need][1]
		if step=="equip" and page=="build":
			action = "preview" if selected=="bench" else "pick/bench"
		elif step=="equip" and page=="gear" and selected in game.equipment() and selected in Journey.Data.Arsenal.LIFE:
			action = "equip/"+selected
		elif page!="craft":
			action = "tab/craft"
		elif station!=station_id:
			action = "resume"
		elif step=="equip" and selected in game.equipment() and selected in Journey.Data.Arsenal.LIFE:
			action = "gear_item/"+selected
		elif not game.station_ready(station_id):
			action = "station_build/"+station_id
		else:
			action = "craft" if selected==need else "pick/"+need
	elif step.begins_with("hand_") and step.trim_prefix("hand_") not in game.hotbar:
		var tool := step.trim_prefix("hand_")
		action = "equip/"+tool if selected==tool else "pick/"+tool
	elif step in ["placed_camp","switch","placed_fire"]:
		var kind := "camp" if step=="placed_camp" else "fire"
		action = "tab/build" if page!="build" else ("preview" if selected==kind else "pick/"+kind)
	elif step in ["wear","repair"]:
		action = "pick/pick"
		if step=="repair" and selected in game.workshop.tools:
			action = "repair/"+selected
	elif step=="skills":
		action = "hero/skills" if page!="skills" else "pick/logging"
	elif step in ["cast","catch"] and page=="fish":
		action = "cast/plain" if selected=="cast" else "pick/cast"
	elif step in ["recipe","forged","cooked"]:
		action = "craft" if page=="craft" else "preview" if page=="build" else "resume"
	elif step=="site" and page=="build":
		action = "preview"
	highlight_action(action)
	if is_instance_valid(marked) and marked.get_parent()==list:
		list.get_parent().call_deferred("ensure_control_visible",marked)

func explain(game: Journey) -> void:
	var guide := game.guide
	# Keep controls in the safe frame, but cover the entire canvas including cutouts.
	var cover := Control.new()
	cover.name = "Explanation"
	frame.add_child(cover)
	cover.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	var shade := ColorRect.new()
	shade.color = Color("09071062")
	shade.mouse_filter = MOUSE_FILTER_IGNORE
	cover.add_child(shade)
	var align_shade := func() -> void:
		shade.global_position = global_position
		shade.size = size
	align_shade.call()
	cover.resized.connect(align_shade)
	var card := Panel.new()
	card.add_theme_stylebox_override("panel",style(DARK,20))
	var steps: Array = guide.MODULES[guide.section()]
	var tip := "%d/%d   %s"%[steps.find(guide.step)+1,steps.size(),guide.STEPS[guide.step][0]]
	if guide.step=="move":
		tip = "Портрет, здоровье и силы слева. Книга, стройка, сумка и пауза справа. Коснитесь задания для уроков."
	var low := false
	var top := Rect2(frame.global_position+Vector2(frame.size.x/2-295,10),Vector2(590,160))
	if is_instance_valid(marked) and top.intersects(marked.get_global_rect()):
		low = true
	if is_instance_valid(marker) and marker.is_visible_in_tree() and top.intersects(marker.get_global_rect()):
		low = true
	place(cover,card,Vector2(0.5,1 if low else 0),Rect2(-295,-170 if low else 10,590,160))
	var info := text(card,"",Rect2(14,6,562,78),16,CREAM)
	info.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	info.text = tip
	button(card,"Уроки","lesson/start",Rect2(12,88,176,60))
	button(card,"Отложить","lesson/end",Rect2(198,88,140,60))
	button(card,"Продолжить","lesson/go",Rect2(348,88,230,60),true)

func catalogue(worlds: Worlds, index: int, note: String) -> void:
	var card := dialog("Мои миры",552)
	card.position.x -= 208
	card.size.x = 880
	card.get_child(0).position.x += 208
	var entries := worlds.entries
	var start := index - index % ROWS
	var count := entries.size()
	if count:
		for i in range(start,mini(start+ROWS,count)):
			var entry := entries[i]
			var row := button(card,worlds.label(entry),"world/select/%d" % i,Rect2(28,88+72*(i-start),434,62),i==index)
			row.clip_text = true
			row.add_theme_font_size_override("font_size",19)
		button(card,"‹","world/select/%d" % (start-ROWS),Rect2(28,378,124,60)).disabled = start == 0
		text(card,"%d  /  %d" % [index+1,count],Rect2(156,378,178,60))
		button(card,"›","world/select/%d" % (start+ROWS),Rect2(338,378,124,60)).disabled = start+ROWS >= count
		button(card,"Играть","world/play",Rect2(492,88,360,62),true)
		button(card,"Создать копию","world/copy",Rect2(492,160,360,62))
		button(card,"Вернуть резерв как копию","world/restore",Rect2(492,232,360,62)).disabled = not FileAccess.file_exists(entries[index].path+".bak")
		button(card,"Экспорт в файл","world/export",Rect2(492,304,360,62))
		var date := Time.get_datetime_string_from_unix_time(Worlds.modified(entries[index]),true)
		text(card,"Сохранено  ·  %s UTC" % date,Rect2(482,378,380,60),17)
	else:
		text(card,"Здесь появятся ваши миры.\nМожно создать новый или импортировать файл.",Rect2(20,154,840,128),23)
	text(card,note if note else "Импорт и восстановление создают новый слот.",Rect2(16,439,848,42),18,GOLD)
	button(card,"В меню","back",Rect2(28,480,234,58))
	button(card,"Новый мир","new",Rect2(278,480,248,58))
	button(card,"Импорт из файла","world/import",Rect2(542,480,310,58),count==0)

func choose_file(saving: bool, callback: Callable, report: bool=false) -> Error:
	var title := "Экспорт мира" if saving else "Импорт мира"
	var filename := "Lepus-%d.json" % int(Time.get_unix_time_from_system()) if saving else ""
	if report:
		title = "Сохранить диагностику"
		filename = "lepus-graphics-%d.json"%Time.get_unix_time_from_system()
	if DisplayServer.has_feature(DisplayServer.FEATURE_NATIVE_DIALOG_FILE):
		var mode_id := DisplayServer.FILE_DIALOG_MODE_SAVE_FILE if saving else DisplayServer.FILE_DIALOG_MODE_OPEN_FILE
		return DisplayServer.file_dialog_show(title,"",filename,false,mode_id,PackedStringArray(["*.json"]),callback)
	var picker := FileDialog.new()
	picker.title = title
	picker.access = FileDialog.ACCESS_FILESYSTEM
	picker.file_mode = FileDialog.FILE_MODE_SAVE_FILE if saving else FileDialog.FILE_MODE_OPEN_FILE
	picker.add_filter("*.json","Lepus")
	add_child(picker)
	picker.current_file = filename
	picker.file_selected.connect(func(path: String) -> void:
		callback.call(true,PackedStringArray([path]),0))
	picker.canceled.connect(func() -> void: callback.call(false,PackedStringArray(),0))
	picker.popup_centered_ratio(0.85)
	return OK
