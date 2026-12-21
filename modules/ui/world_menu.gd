extends "res://modules/ui/handbook.gd"

const Worlds := preload("res://modules/core/worlds.gd")
const ROWS := 4
const LESSONS := [
	["Первые шаги","Двигайтесь левым джойстиком или WASD.\nЗолотое кольцо отмечает ближайшую цель.\n\nКнопка с топором или E даёт дерево\nи камень даже без инструментов."],
	["Своя стоянка","Два дерева и камень нужны для лагеря.\nНажмите на палатку или клавишу C.\n\nВ «Стройке» выберите деталь и место.\nБирюзовый силуэт означает, что можно\nстроить. Красный означает препятствие."],
	["Дальше решаете вы","Откройте рюкзак кнопкой сверху или I.\nВ «Ремесле» сделайте мотыгу или удочку.\n\nНа рыбалке удерживайте и отпускайте\nкнопку, чтобы остаться в зелёной зоне.\nИгра сохраняет каждый мир отдельно."]
]

func lesson(index: int) -> void:
	var card := dialog(LESSONS[index][0],470)
	text(card, "%d  /  %d" % [index+1,LESSONS.size()],Rect2(0,72,464,36),18,GOLD)
	text(card, LESSONS[index][1],Rect2(10,118,444,212),19)
	var last := index == LESSONS.size()-1
	button(card,"Играть" if last else "Дальше","lesson/end" if last else "lesson/next",Rect2(24,363,204,68),true)
	button(card,"Назад" if last else "Пропустить","lesson/back" if last else "lesson/end",Rect2(238,363,202,68))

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

func choose_file(saving: bool, callback: Callable) -> Error:
	var title := "Экспорт мира" if saving else "Импорт мира"
	var filename := "Lepus-%d.json" % int(Time.get_unix_time_from_system()) if saving else ""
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
