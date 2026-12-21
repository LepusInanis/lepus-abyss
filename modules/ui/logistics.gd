extends "res://modules/ui/living.gd"

const Cargo := Journey.Cargo
var bag_id := "bag.field"
var from_slot := ""
var carry_n := 0
var boxes := {}
var finger_id := -2
var pressed_slot := ""
var loot_id := ""
var quantity := 1
var work_bar: ProgressBar

func capacity(g: Journey) -> String:
	var c := g.cargo
	return "%d/%d ячеек  ·  %.2f / %.1f кг"%[c.cells.size(),c.slots().size(),c.mass(g.inventory,g.workshop.tools)/1000.0,c.limit/1000.0]

func cargo_view(g: Journey, note: String="") -> void:
	page = "cargo"
	book_shell()
	var c := g.cargo
	c.sync(g.inventory,g.workshop.tools)
	if bag_id not in c.worn.values():
		bag_id = c.worn.back
	var bags := {}
	for id: String in c.worn.values():
		if id in Cargo.BAGS:
			bags[id] = Cargo.label(id)
	subtabs(bags,bag_id,"bag/")
	boxes.clear()
	var size: int = Cargo.BAGS[bag_id][1]
	for i in size:
		var addr := bag_id+":"+str(i)
		var rect := Rect2(22+(i%7)*85,166+floori(i/7.0)*80,78,73)
		var b := button(panel,"","cell/"+addr,rect,addr==from_slot)
		boxes[addr] = b
		if addr in c.cells:
			var row: Array = c.cells[addr]
			place(b,Emblem.new(row[0]),Vector2.ZERO,Rect2(12,5,50,50))
			var count := text(b,str(row[1]),Rect2(42,38,34,29),16,DARK if addr==from_slot else GOLD)
			count.mouse_filter = MOUSE_FILTER_IGNORE
			show_wear(g,b,row[0],Rect2(7,64,64,5))
		else:
			b.text = str(i+1)
	text(panel,capacity(g),Rect2(624,165,390,44),19,GOLD)
	var info := "Коснитесь вещи, затем нужной ячейки. Можно перетащить вещь или выбрать другую сумку."
	if from_slot in c.cells:
		var row: Array = c.cells[from_slot]
		info = Cargo.properties(row[0],row[1])
		if row[0] in g.workshop.tools:
			var tool: Dictionary = g.workshop.tools[row[0]]
			info += "\nУровень %d · прочность %d/%d"%[tool.grade+1,tool.left,Journey.Data.GRADES[tool.grade].uses]
		if row[0] in Journey.Data.Arsenal.LIFE:
			info += "\nПрочность %d/%d"%[g.encounter.remaining(row[0]),Journey.Data.Arsenal.LIFE[row[0]]]
		button(panel,"−","split/down",Rect2(638,365,70,60))
		button(panel,"Перенести "+str(carry_n),"split/half",Rect2(715,365,208,60)).add_theme_font_size_override("font_size",17)
		button(panel,"+","split/up",Rect2(930,365,70,60))
		button(panel,"Карточка предмета","inspect",Rect2(638,435,362,59),true)
	elif c.excess:
		info = "Излишки сохранены. Освободите место.\n"
		for key: String in c.excess.keys().slice(0,3):
			info += Cargo.label(key)+" ×"+str(c.excess[key])+"\n"
	text(panel,info,Rect2(627,208,382,150),18).autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	button(panel,"Упорядочить","organize",Rect2(22,497,190,58))
	button(panel,"Снаряжение","tab/gear",Rect2(220,497,190,58))
	text(panel,note if note else "Количество меняется кнопками − и +",Rect2(420,495,590,64),17,GOLD).autowrap_mode = TextServer.AUTOWRAP_WORD_SMART

func cargo_pointer(e: InputEvent) -> bool:
	if not (e is InputEventScreenTouch or e is InputEventMouseButton):
		return false
	if e is InputEventMouseButton and e.button_index!=MOUSE_BUTTON_LEFT:
		return false
	var who: int = e.index if e is InputEventScreenTouch else -1
	if finger_id!=-2 and finger_id!=who:
		return true
	var addr := ""
	for key: String in boxes:
		if boxes[key].get_global_rect().has_point(e.position):
			addr = key
			break
	if e.pressed and addr:
		pressed_slot = addr
		finger_id = who
		return true
	if not e.pressed and finger_id==who:
		finger_id = -2
		if addr:
			command.emit("cell/"+addr if pressed_slot==addr else "drag/"+pressed_slot+"/"+addr)
		return true
	return false

func loot_view(g: Journey, note: String="") -> void:
	page = "loot"
	inset = 0
	book_shell()
	var source := g.stock(loot_id)
	var loot := g.encounter.loot
	var chest := loot_id.begins_with("chest/")
	var kind: String = "chest" if chest else loot.sources[loot_id].kind
	var title: String = {"ground":"На земле","chest":"Сундук","humanoid":"Обыск","corpse":"Туша","cache":"Тайник","monster":"Добыча"}[kind]
	if not chest:
		title += " · %d с"%ceili(loot.sources[loot_id].ttl)
	text(panel,title,Rect2(18,86,355,52),21,GOLD)
	var area := ScrollContainer.new()
	place(panel,area,Vector2.ZERO,Rect2(22,142,362,325))
	list = VBoxContainer.new()
	list.add_theme_constant_override("separation",7)
	area.add_child(list)
	area.add_child(Swipe.new())
	icons.clear()
	var names := {}
	for key: String in source:
		names[key] = Cargo.label(key)+" ×"+str(source[key])
	if names:
		choices(names)
		quantity = clampi(quantity,1,source[selected])
		var details := Cargo.properties(selected,source[selected])
		if selected in Journey.Data.Arsenal.LIFE:
			details += " · Прочность %d/%d"%[Journey.Data.Arsenal.LIFE[selected],Journey.Data.Arsenal.LIFE[selected]]
		describe(Cargo.label(selected),details+"\n"+capacity(g))
		button(panel,"−","count/down",Rect2(418,286,70,58))
		button(panel,"Взять "+str(quantity),"take/part",Rect2(498,286,300,58),true)
		button(panel,"+","count/up",Rect2(807,286,70,58))
		button(panel,"×1","take/one",Rect2(888,286,96,58))
		button(panel,"Взять всё доступное","take/all",Rect2(418,354,565,64),true)
	else:
		selected = ""
		describe(title,"Доступных предметов нет.")
	if chest:
		act("Положить дерево","deposit/wood",1,0)
		act("Положить камень","deposit/stone",1,1)
	elif loot.can_cut(loot_id):
		var why := g.cut_problem(loot_id)
		act(why if why else "Разделать кинжалом","skin",1,-1,not why)
	text(panel,note if note else "Остаток остаётся в источнике. Закройте окно крестиком.",Rect2(18,495,1000,65),18,GOLD).autowrap_mode = TextServer.AUTOWRAP_WORD_SMART

func working(title: String) -> void:
	var card := dialog(title,320)
	work_bar = ProgressBar.new()
	place(card,work_bar,Vector2.ZERO,Rect2(34,105,395,52))
	button(card,"Отмена","back",Rect2(34,200,395,70))

var inn_hint: Label
var oven: Button
var door_marker: Label
var stair_marker: Label

func visit_tag(title: String) -> Label:
	var tag := text(frame,title,Rect2(0,0,98,36),17,GOLD)
	tag.add_theme_stylebox_override("normal",style(GLASS,12))
	tag.mouse_filter = Control.MOUSE_FILTER_IGNORE
	tag.hide()
	return tag

func project_marker(tag: Label, camera: Camera3D, target: Vector3) -> void:
	var pixel := camera.unproject_position(target)
	var p := frame.get_global_transform_with_canvas().affine_inverse()*pixel
	tag.position = (p-tag.size/2).clamp(Vector2(4,98),frame.size-tag.size-Vector2(4,4))


func visit_hud(settings: Settings) -> void:
	clear()
	stick = Glyph.new("stick")
	place(frame,stick,Vector2.ONE if settings.lefty else Vector2.DOWN,Rect2(-222 if settings.lefty else 36,-222,186,186))
	button(frame,"К лагерю","back",Rect2(24,22,173,64))
	button(frame,"?","help",Rect2(210,22,66,64))
	inn_hint = text(frame,"",Rect2(-296,26,592,56),17,CREAM,Vector2(0.5,0))
	inn_hint.add_theme_stylebox_override("normal",style(GLASS,18))
	door_marker = visit_tag("Выход")
	stair_marker = visit_tag("")
	for i in 6:
		button(frame,["↶","↷","−","+","↗","↘"][i],["ccw","cw","down","up","tilt_up","tilt_down"][i],Rect2(-172+76*(i%2),24+76*(i/2),68,66),false,Vector2.RIGHT)
	oven = button(frame,"Приготовить","oven",Rect2(-254 if not settings.lefty else 30,-128,222,80),true,Vector2.ONE if not settings.lefty else Vector2.DOWN)

func kitchen(game: Journey, note: String) -> void:
	var card := dialog("Кулинария" if game.station_ready("fire") else "Мастерская",564)
	var area := ScrollContainer.new()
	place(card,area,Vector2.ZERO,Rect2(22,88,420,306))
	area.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	var stack := VBoxContainer.new()
	area.add_child(stack)
	area.add_child(Swipe.new())
	var workplaces := game.visit.workplaces()
	for key: String in game.workshop.recipes:
		var r: Array = game.workshop.recipes[key]
		if r[1] not in workplaces:
			continue
		var dish := button(stack,game.workshop.label(key)+"  ·  "+costs(game.inventory,r[0]),"cook/"+key,Rect2())
		var problem := game.craft_problem(key)
		dish.disabled = not problem.is_empty()
		dish.text += "\n"+(problem if problem else game.work_label(key))
		dish.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		dish.custom_minimum_size = Vector2(394,82)
		dish.add_theme_font_size_override("font_size",16)
	text(card,note if note else "Выберите доступный рецепт",Rect2(14,401,436,58),17,GOLD)
	button(card,"К залу","back",Rect2(30,472,404,62))
