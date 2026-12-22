extends "res://modules/ui/handbook.gd"

const Worlds := preload("res://modules/core/worlds.gd")
const ROWS := 4
var task: Button
var marker: Label
var marked: Control
var last_step := "?"

func lesson(game: Journey) -> void:
	var card := dialog("Обучение",502)
	if not game:
		text(card,"Выберите «Новый мир» и включите\nобучение. Выполняйте по одной задаче\nс паузой перед каждым действием.\n\nКоснитесь подсказки, чтобы сделать\nпаузу или пропустить задание.",Rect2(12,90,440,240),19)
		button(card,"Новый мир","new",Rect2(26,342,412,64),true)
	else:
		var g := game.guide
		var label := text(card,"",Rect2(28,77,408,108),19)
		label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		label.text = str(g.STEPS[g.step][0]) if g.step else "Все задания выполнены"
		if not g.enabled:
			label.text = "Обучение отключено в правилах мира."
		else:
			button(card,"Продолжить", "lesson/continue", Rect2(26,195,412,60),true).disabled = not g.step
			button(card,"Пропустить шаг","lesson/skip",Rect2(26,265,412,60)).disabled = not g.step
			button(card,"Сначала","lesson/replay",Rect2(26,335,196,60))
			button(card,"Свободный поиск","lesson/end",Rect2(242,335,196,60)).add_theme_font_size_override("font_size",17)
	button(card,"Назад","back",Rect2(26,412,412,60))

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
	refresh_guide(game)

func highlight(node: Control) -> void:
	if is_instance_valid(marked):
		var old := marked.get_node_or_null("Highlight")
		if old:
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
	if g.result_left>0:
		last_step = "?"
		marker.hide()
		return
	if g.active:
		enemy.hide()
	if last_step==g.step:
		return
	last_step = g.step
	marker.hide()
	if not g.active:
		highlight(null)
		return
	task.text = g.STEPS[g.step][0]
	var key: String = g.STEPS[g.step][1]
	if key.begins_with("hand/") and key.get_slice("/",1) not in slots:
		key = "pack"
	if key=="stick":
		highlight(stick)
	elif key.begins_with("tab/") or key=="cast/plain":
		highlight_action("journal") if key=="tab/craft" else highlight(stock)
	else:
		highlight_action(key)

func guide_book(game: Journey) -> void:
	var g := game.guide
	if not g.active or g.result_left>0:
		return
	marked = null
	var step := g.step
	var action := "resume"
	var need := ""
	if step in ["axe","pick"]:
		if step in game.workshop.tools:
			action = "pick/"+step if page=="pack" else "tab/pack"
		else:
			need = step+"0"
	elif step=="equip":
		need = "club"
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
			action = "station/"+station_id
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
		action = "tab/pack" if page!="pack" else "pick/pick"
		if step=="repair" and selected in game.workshop.tools:
			action = "repair/"+selected
	elif step=="skills":
		action = "hero/skills" if page!="skills" else "pick/logging"
	elif step in ["cast","catch"] and page=="fish":
		action = "cast/plain" if selected=="cast" else "pick/cast"
	elif step=="recipe":
		action = "tab/craft" if page!="craft" else "craft"
		if page=="craft" and not game.station_ready(station):
			action = "hearth" if station=="fire" and game.site.closest(game.position,["fire"])>=0 else "station_build/"+station
		elif page=="build":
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
	var low := false
	var top := Rect2(frame.global_position+Vector2(frame.size.x/2-295,10),Vector2(590,160))
	if is_instance_valid(marked) and top.intersects(marked.get_global_rect()):
		low = true
	if is_instance_valid(marker) and marker.is_visible_in_tree() and top.intersects(marker.get_global_rect()):
		low = true
	place(cover,card,Vector2(0.5,1 if low else 0),Rect2(-295,-170 if low else 10,590,160))
	var info := text(card,"",Rect2(14,6,562,78),18,CREAM)
	info.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	info.text = tip
	button(card,"Пропустить","lesson/skip",Rect2(12,88,176,60))
	button(card,"Скрыть","lesson/end",Rect2(198,88,140,60))
	button(card,"Выполнить","lesson/go",Rect2(348,88,230,60),true)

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
