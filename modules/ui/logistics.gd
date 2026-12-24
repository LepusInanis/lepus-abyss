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
	clear()
	page = "cargo"
	var c := g.cargo
	c.sync(g.inventory,g.workshop.tools)
	if bag_id!="all" and bag_id not in c.worn.values():
		bag_id = c.worn.get("back","hands")
	var bags := {}
	for id: String in c.active_bags():
		bags[id] = Cargo.label(id)
	if bags.size()>1:
		bags.all = "Все"
	elif bag_id=="all":
		bag_id = c.worn.get("back","hands")
	var all := bag_id=="all"
	var inspect := from_slot in c.cells or not c.excess.is_empty()
	var width := 704 if all else 464
	var height := 568 if all else 484
	var total := width+(340 if inspect else 0)
	panel = Panel.new()
	panel.add_theme_stylebox_override("panel",VDUI.box(VDUI.PANEL,18))
	place(frame,panel,Vector2(1,0.5),Rect2(-total-32,-height/2,total,height))
	text(panel,capacity(g),Rect2(12,6,width-146,27),16,CREAM)
	text(panel,"Кошелёк  ·  %d мон."%g.market.purse,Rect2(12,32,width-146,28),18,GOLD)
	button(panel,"?","help",Rect2(width-124,10,50,48))
	button(panel,"×","back",Rect2(width-66,10,50,48))
	var x := 16
	var stride := (width-32)/bags.size()
	for id: String in bags:
		var tab := button(panel,"","bag/"+id,Rect2(x,68,stride-5,52),bag_id==id)
		tab.tooltip_text = bags[id]
		if id in ["all","hands"] or stride>205:
			tab.text = bags[id]
			tab.add_theme_font_size_override("font_size",17)
		else:
			place(tab,Emblem.new(id),Vector2(0.5,0.5),Rect2(-19,-19,38,38))
		x += stride
	boxes.clear()
	var extra_y := 129
	for id: String in bags:
		if id=="all" or not all and id!=bag_id:
			continue
		var secondary: bool = all and id!=c.worn.get("back","hands")
		var columns := 4 if secondary else 7
		var start_x := 448 if secondary else 17
		var start_y := extra_y if secondary else 129
		if all:
			text(panel,bags[id],Rect2(start_x,start_y,columns*60,24),15,GOLD)
			start_y += 26
		for i in Cargo.size_of(id):
			var addr := id+":"+str(i)
			var rect := Rect2(start_x+i%columns*61,start_y+(i/columns)*59,56,55)
			var b := button(panel,"","cell/"+addr,rect,addr==from_slot)
			boxes[addr] = b
			if addr in c.cells:
				slot_symbol(b,Parcel.packet(g,addr))
			else:
				b.add_theme_stylebox_override("normal",VDUI.box(Color("302b3ba0"),10))
		if secondary:
			extra_y = start_y+ceili(Cargo.size_of(id)/4.0)*59+4
	var info := ""
	if from_slot in c.cells:
		var row: Array = c.cells[from_slot]
		info = Cargo.properties(row[0],row[1])
		if row[0] in g.workshop.tools:
			var tool := g.workshop.instance(row)
			if row.size()==3:
				info += " · №%d"%row[2]
			if tool.has("form"):
				info = "%s  ·  %.2f кг\nКачество %d%%"%[Cargo.label(row[0]),Cargo.tool_grams(row[0],tool)/1000.0,tool.form.quality]
			info += "\nУровень %d · прочность %d/%d"%[tool.grade+1,tool.left,Journey.Crafting.capacity(tool)]
		if row[0] in Journey.Data.Arsenal.LIFE:
			info += "\nПрочность %d/%d"%[Parcel.packet(g,from_slot).left,Journey.Data.Arsenal.LIFE[row[0]]]
		var large := Emblem.new(row[0])
		if row[0] in g.workshop.tools:
			large.grade = g.workshop.instance(row).grade
		place(panel,large,Vector2.ZERO,Rect2(width+134,24,64,64))
		button(panel,"−","split/down",Rect2(width+8,258,56,55))
		button(panel,"½   ·   Выбрано "+str(carry_n),"split/half",Rect2(width+71,258,184,55)).add_theme_font_size_override("font_size",17)
		button(panel,"+","split/up",Rect2(width+262,258,56,55))
		button(panel,"Карточка","inspect",Rect2(width+8,326,128,54),true).add_theme_font_size_override("font_size",17)
		var label := "Подтвердить" if confirm_drop==from_slot else "Выбросить ×%d"%carry_n
		button(panel,label,"discard",Rect2(width+144,326,174,54)).add_theme_font_size_override("font_size",17)
		if row[0] in g.equipment():
			var spare : bool = row.size()==3 and row[2]!=g.workshop.tools[row[0]].serial
			button(panel,"Взять в руки" if spare or g.hand!=row[0] else "Убрать","quick_equip",Rect2(width+8,392,149,56)).add_theme_font_size_override("font_size",16)
			button(panel,"На панель","quick_pin",Rect2(width+165,392,153,56)).add_theme_font_size_override("font_size",16)
	elif c.excess:
		info = "Излишки сохранены. Освободите место.\n"
		for key: String in c.excess.keys().slice(0,3):
			info += Cargo.label(key)+" ×"+str(c.excess[key])+"\n"
	if info:
		text(panel,info,Rect2(width+10,93,306,153),17).autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	var w := (width-32)/2
	for i in 2:
		button(panel,["Собрать","Фильтры"][i],["organize","tab/pack"][i],Rect2(16+i*w,height-105,w-5,51)).add_theme_font_size_override("font_size",16)
	var tip := "Коснитесь стопки или перетащите её"
	if from_slot in c.cells:
		tip = "½ делит стопку. Выберите место для переноса." if c.cells[from_slot][1]>1 else "Выберите свободную ячейку"
	text(panel,note if note else tip,Rect2(14,height-51,width-28,46),16,GOLD).autowrap_mode = TextServer.AUTOWRAP_WORD_SMART

# Reserve the margin above dialogs for a single current instruction. Never
# place an input layer over controls, including during a drag or a timed cast.
func coach(game: Journey, screen: String, completed: String="") -> void:
	var g := game.guide
	if screen not in ["pack","break","view","pause","settings","arrange","cargo","journal","fire","loot","slots","place","kitchen","visit"] or g.explaining:
		return
	if not g.active and not completed:
		return
	var step := g.step if g.active else ""
	var line := str(g.STEPS[step][0]) if step else "✓  "+str(g.CHAPTERS[completed][0])+"  ·  Урок завершён"
	var key := ""
	match screen:
		"pack":
			if not completed:
				return # book_shell already has a two-line instruction slot
		"place":
			key = {"switch":"choose","fuel":"cancel","turn":"rotate","another":"choose"}.get(step,"confirm")
		"fire":
			key = "fire/"+step if step in ["fuel","light"] else "fire/cook" if step=="at_fire" else "resume"
		"loot":
			key = "skin" if step=="cut" else "take/part" if step=="take_drop" else "take/all"
		"break":
			key = {"drink":"break/water","rest":"break/rest","skills":"hero/tracks","attributes":"stat/strength","tracks":"hero/tracks","talents":"hero/talents"}.get(step,"resume")
			if step=="node" and page=="talents":
				key = ""
		"journal":
			key = "help" if step=="notes" else "station/hand"
		"settings": key = "arrange" if step=="layout" else "back"
		"arrange": key = "hud/save"
		"view": key = "turn_right" if step=="camera" else "resume"
		"visit":
			key = "oven" if step=="stall" or step.begins_with("at_") else "back" if step=="home" else ""
		"pause":
			key = {"atlas":"chart","save":"save","preferences":"settings"}.get(step,"resume")
		"cargo":
			key = cargo_tip(game,step)
		"slots":
			key = "assign/"+str(maxi(game.hotbar.find(""),0))
		"kitchen":
			if step in ["loaded","stock","ingot","board"]:
				key = "cook/"+("ingot" if step in ["ingot","loaded"] else "board")
	if key and not completed:
		highlight_action(key)
	var strip := frame.get_node_or_null("GuideTip") as Label
	if not strip:
		var y := 107 if screen=="place" else 3
		var width := minf(frame.size.x-36,1000)
		strip = text(frame,"",Rect2(-width/2,y,width,28),16,Color("bcf4e6"),Vector2(0.5,0))
		if screen=="visit":
			strip.anchor_top = 1
			strip.anchor_bottom = 1
			strip.position.y = frame.size.y-38
			strip.size.x = minf(width,frame.size.x-480)
			strip.position.x = (frame.size.x-strip.size.x)/2
		strip.name = "GuideTip"
		strip.mouse_filter = MOUSE_FILTER_IGNORE
		strip.add_theme_stylebox_override("normal",style(GLASS,10))
	strip.text = line
	if strip.get_theme_font("font").get_string_size(line,HORIZONTAL_ALIGNMENT_LEFT,-1,16).x>strip.size.x-12:
		strip.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		strip.size.y = 58
		if screen=="visit":
			strip.position.y = frame.size.y-66

func cargo_tip(g: Journey, step: String) -> String:
	if step=="pin_item" and from_slot in g.cargo.cells:
		return "quick_pin"
	if step=="tidy":
		return "organize"
	if step=="move_stack" and from_slot in g.cargo.cells:
		for addr: String in boxes:
			if addr not in g.cargo.cells:
				return "cell/"+addr
		return "bag/all"
	if step in ["stack","move_stack","wear","repair","pin_item","find_gear","axe","pick","knife","equip"] or step.begins_with("hand_"):
		var id: String = {"wear":"pick","knife":"dagger"}.get(step,step.trim_prefix("hand/").trim_prefix("hand_"))
		for addr: String in g.cargo.cells:
			var item: String = g.cargo.cells[addr][0]
			var matches := item==id or step in ["stack","move_stack"]
			if step=="equip":
				matches = item in Journey.Data.Arsenal.LIFE
			if step in ["pin_item","find_gear"]:
				matches = item in g.equipment()
			if step=="repair":
				matches = item in g.workshop.tools and g.workshop.tools[item].left<Journey.Crafting.capacity(g.workshop.tools[item])
			if not matches:
				continue
			if addr==from_slot:
				return "inspect" if step=="repair" else "quick_equip"
			return "cell/"+addr if addr in boxes else "bag/all"
	return "back"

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
		if addr and not e.canceled:
			command.emit("cell/"+addr if pressed_slot==addr else "drag/"+pressed_slot+"/"+addr)
		return true
	return false

const Parcel := Journey.Parcel
var confirm_drop := ""

func slot_symbol(host: Button, p: Dictionary, side: int=56) -> void:
	var key: String = p.id
	var emblem := Emblem.new(key)
	emblem.grade = p.get("grade",-1)
	place(host,emblem,Vector2.ZERO,Rect2(6,2,side-11,side-11))
	if p.has("grade"):
		wear_bar(host,p,Rect2(4,side-9,side-8,4))
	elif key in Journey.Data.Arsenal.LIFE:
		wear_bar(host,{"left":p.left,"limit":Journey.Data.Arsenal.LIFE[key]},Rect2(4,side-9,side-8,4))
	elif Cargo.stack(key)>1:
		var count := text(host,str(p.n),Rect2(side-33,side-30,31,26),15,Color.WHITE)
		count.add_theme_constant_override("outline_size",4)
		count.mouse_filter = MOUSE_FILTER_IGNORE

func chest_grid(g: Journey, note: String) -> void:
	var part := Parcel.chest(g,loot_id)
	if not part:
		text(panel,"Сундук недоступен",Rect2(40,120,940,90))
		return
	var c := g.cargo
	c.sync(g.inventory,g.workshop.tools)
	var bags := []
	for addr: String in c.slots():
		var id := addr.get_slice(":",0)
		if id not in bags:
			bags.append(id)
	if bag_id not in bags:
		bag_id = bags[0]
	text(panel,capacity(g),Rect2(300,20,508,56),18,JADE)
	for i in bags.size():
		var w := 471/bags.size()
		var tab := button(panel,"","bag/"+bags[i],Rect2(23+i*w,92,w-6,53),bags[i]==bag_id)
		if w<175:
			place(tab,Emblem.new(bags[i]),Vector2(.5,.5),Rect2(-21,-21,42,42))
		else:
			tab.text = Cargo.label(bags[i])
			tab.add_theme_font_size_override("font_size",17)
	text(panel,"Сундук    %d / %d"%[part.box.size(),Parcel.SLOTS],Rect2(535,94,456,48),21,GOLD)
	boxes.clear()
	var empty := VDUI.box(Color("302b3b"),10,Color("5e556e"))
	var pocket := 0
	for addr: String in c.slots():
		if not addr.begins_with(bag_id+":"):
			continue
		var rect := Rect2(24+pocket%7*67,158+pocket/7*66,61,60)
		var b := button(panel,"","cell/"+addr,rect,addr==from_slot)
		boxes[addr] = b
		if c.cells.has(addr):
			slot_symbol(b,Parcel.packet(g,addr),61)
		else:b.add_theme_stylebox_override("normal",empty)
		pocket += 1
	for i in Parcel.SLOTS:
		var addr := Parcel.PREFIX+str(i)
		var rect := Rect2(557+i%6*74,158+i/6*66,61,60)
		var b := button(panel,"","cell/"+addr,rect,addr==from_slot)
		boxes[addr] = b
		if part.box.has(addr):
			slot_symbol(b,part.box[addr],61)
		else:b.add_theme_stylebox_override("normal",empty)
	var selected_row: Dictionary = part.box.get(from_slot,{}) if Parcel.valid_box(from_slot) else Parcel.packet(g,from_slot)
	if selected_row:
		var label := Cargo.label(selected_row.id)
		if "grade" in selected_row:
			label += " "+["I","II","III"][selected_row.grade]
		if "left" in selected_row:
			label += " · "+str(selected_row.left)+" ед."
		text(panel,label,Rect2(19,425,312,58),17,JADE).autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		button(panel,"−","split/down",Rect2(338,425,58,56))
		button(panel,"½   ·   ×"+str(carry_n),"split/half",Rect2(406,425,144,56))
		button(panel,"+","split/up",Rect2(560,425,58,56))
	else:
		text(panel,"Перетащите вещь или коснитесь двух ячеек",Rect2(20,426,574,56),18,JADE)
	button(panel,"Взять всё доступное","take/all",Rect2(668,425,332,56),true)
	var msg := "Выбор количества   ·   перенос   ·   обмен"
	if part.stock:
		msg = "Остаток из старого мира перейдёт в освободившиеся ячейки"
	text(panel,note if note else msg,Rect2(24,496,978,56),17,GOLD).autowrap_mode = TextServer.AUTOWRAP_WORD_SMART

var preserve_first := false

func loot_view(g: Journey, note: String="") -> void:
	page = "loot"
	inset = 0
	book_shell()
	if loot_id.begins_with("chest/"):
		chest_grid(g,note)
		return
	var source := g.nearby_rows(loot_id)
	var loot := g.encounter.loot
	if not loot_id in loot.sources:
		text(panel,"Источник недоступен",Rect2(34,119,960,64))
		return
	var kind: String = loot.sources[loot_id].kind
	var title: String = {"ground":"На земле","chest":"Сундук","humanoid":"Обыск","corpse":"Туша","cache":"Тайник","monster":"Добыча"}[kind]
	if kind!="ground":
		title += " · %d с"%ceili(loot.sources[loot_id].ttl)
	else:
		title = "Стопки в пределах досягаемости"
	text(panel,title,Rect2(18,86,355,52),16,GOLD)
	var area := ScrollContainer.new()
	place(panel,area,Vector2.ZERO,Rect2(22,142,362,325))
	list = VBoxContainer.new()
	list.add_theme_constant_override("separation",7)
	area.add_child(list)
	area.add_child(Swipe.new())
	icons.clear()
	var names := {}
	for key: String in source:
		var row: Dictionary = source[key]
		icons[key] = row.id+(":"+str(row.meta.grade) if row.meta.has("grade") else "")
		names[key] = Cargo.label(row.id)+(" "+["I","II","III"][row.meta.grade] if "grade" in row.meta else "")+" ×"+str(row.n)
	if names:
		choices(names)
		var chosen: Dictionary = source[selected]
		quantity = clampi(quantity,1,chosen.n)
		var details := Cargo.properties(chosen.id,chosen.n)
		if chosen.id in Journey.Data.Arsenal.LIFE:
			var life: int = Journey.Data.Arsenal.LIFE[chosen.id]
			details += " · Прочность %d/%d"%[chosen.meta.get("left",life),life]
		elif "grade" in chosen.meta:
			if chosen.meta.has("form"):
				details="%.2f кг · качество %d%%"%[Cargo.tool_grams(chosen.id,chosen.meta)/1000.0,chosen.meta.form.quality]
			details += " · Прочность %d/%d"%[chosen.meta.left,Journey.Crafting.capacity(chosen.meta)]
		var time_left := INF
		for uid: String in chosen.ids:
			time_left = minf(time_left,loot.sources[uid].ttl)
		describe(Cargo.label(chosen.id)+"   ·   "+str(ceili(time_left))+" с",details+"\n"+capacity(g))
		button(panel,"−","count/down",Rect2(418,286,70,58))
		button(panel,"Взять "+str(quantity),"take/part",Rect2(498,286,300,58),true)
		button(panel,"+","count/up",Rect2(807,286,70,58))
		button(panel,"×1","take/one",Rect2(888,286,96,58))
		button(panel,"Взять всё доступное","take/all",Rect2(418,354,565,64),true)
	else:
		selected = ""
		describe(title,"Нож теряет единицу прочности за каждую отделённую часть. Заберите материалы вручную." if loot.can_cut(loot_id) else "Доступных предметов нет.")
	if loot.can_cut(loot_id):
		var why := g.cut_problem(loot_id)
		var body: Dictionary = loot.sources[loot_id].get("body",{})
		if why or not body:
			act(why if why else "Разделать ножом","skin",1,-1,not why)
		else:
			if not body.skin and not body.meat:
				area.size.y=268
				var price:=g.cut_cost(loot_id)
				button(panel,"Бережно · %.1f сил %s"%[price,"✓" if preserve_first else "○"],"precision_cut",Rect2(22,420,362,63))
				if not note:
					note="Бережный первый надрез даст ещё один материал выбранной части. Вторую часть снимете обычным способом."
			if not body.skin:
				var parts: Dictionary = loot.CUTS[loot.sources[loot_id].species]
				var title_cut := "Собрать перья" if "feather" in parts else ("Снять чешую" if "scale" in parts else "Снять шкуру")
				act(title_cut+" · −1","skin",1,0)
			if not body.meat:
				act("Отделить мясо · −1","butcher",1,1)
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


var gate_exit:Button

func visit_hud(settings: Settings) -> void:
	clear()
	stick = Glyph.new("stick")
	place(frame,stick,Vector2.ONE if settings.lefty else Vector2.DOWN,Rect2(-222 if settings.lefty else 36,-222,186,186))
	gate_exit=button(frame,"За ворота","back",Rect2(24,22,173,64))
	button(frame,"?","help",Rect2(210,22,66,64))
	button(frame,"Уроки","lesson/start",Rect2(24,96,132,54)).add_theme_font_size_override("font_size",17)
	inn_hint = text(frame,"",Rect2(-296,26,592,56),17,CREAM,Vector2(0.5,0))
	inn_hint.add_theme_stylebox_override("normal",style(GLASS,18))
	door_marker = visit_tag("Выход")
	stair_marker = visit_tag("")
	for i in 6:
		button(frame,["↶","↷","−","+","↗","↘"][i],["ccw","cw","down","up","tilt_up","tilt_down"][i],Rect2(-172+76*(i%2),24+76*(i/2),68,66),false,Vector2.RIGHT)
	oven = world_button("oven")

func kitchen(game: Journey, note: String) -> void:
	var card := dialog(Journey.Data.STATIONS[game.visit.selected_workplace()].title if game.visit.can_work() else "Мастерская",564)
	var area := ScrollContainer.new()
	place(card,area,Vector2.ZERO,Rect2(22,88,420,306))
	area.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	var stack := VBoxContainer.new()
	area.add_child(stack)
	area.add_child(Swipe.new())
	var workplaces := [game.visit.selected_workplace()]
	for key: String in game.workshop.recipes:
		var r: Array = game.workshop.recipes[key]
		if r[1] not in workplaces:
			continue
		var dish := button(stack,game.workshop.label(key)+"  ·  "+("Уже вложено" if key in game.jobs else costs(game.inventory,r[0])),"cook/"+key,Rect2())
		var problem := game.craft_problem(key)
		dish.disabled = not problem.is_empty()
		dish.text += "\n"+(problem if problem else game.work_label(key))
		dish.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		dish.custom_minimum_size = Vector2(394,82)
		dish.add_theme_font_size_override("font_size",16)
	text(card,note if note else "Выберите доступный рецепт",Rect2(14,401,436,58),17,GOLD)
	button(card,"К залу","back",Rect2(30,472,404,62))

var trade_amount:=1
var trade_scroll:=0

func bazaar(g:Journey, note:String="")->void:
	clear()
	var m:=g.market
	var id:=m.counter(g)
	var shop:String=g.contracts.neighbor(g)
	var goods:Dictionary=m.stalls[id].items
	var title:="Прилив · Площадь"
	if shop:
		var owner:Array=g.contracts.PEOPLE[shop]
		title="%s  ·  %s"%[owner[0],owner[1]]
	var card:=Panel.new()
	card.add_theme_stylebox_override("panel",VDUI.box(VDUI.PANEL,20))
	place(frame,card,Vector2(.5,.5),Rect2(-337,-285,674,570))
	text(card,title,Rect2(24,12,470,44),23,VDUI.ACCENT_HI).horizontal_alignment=HORIZONTAL_ALIGNMENT_LEFT
	button(card,"×","back",Rect2(598,12,56,52))
	text(card,"У вас %d мон.     Касса %d мон."%[m.purse,m.funds(id)],Rect2(24,56,326,30),17,Color("afe4cd")).horizontal_alignment=HORIZONTAL_ALIGNMENT_LEFT
	text(card,capacity(g),Rect2(344,56,245,30),16,CREAM)
	# The list scrolls independently of quantity and the outcome of a sale.
	var area:=ScrollContainer.new()
	place(card,area,Vector2.ZERO,Rect2(18,104,640,354))
	area.horizontal_scroll_mode=ScrollContainer.SCROLL_MODE_DISABLED
	var stack:=VBoxContainer.new()
	stack.add_theme_constant_override("separation",6)
	area.add_child(stack)
	area.add_child(Swipe.new())
	for key:String in m.shelves(g):
		var held:=int(key in g.workshop.tools) if key in Journey.Data.TOOLS else int(g.inventory.get(key,0))
		var row:=Panel.new()
		row.custom_minimum_size=Vector2(614,84)
		row.add_theme_stylebox_override("panel",style(Color("252130"),12))
		stack.add_child(row)
		place(row,Emblem.new(key),Vector2.ZERO,Rect2(10,17,50,50))
		text(row,Cargo.label(key),Rect2(74,9,260,32),18).horizontal_alignment=HORIZONTAL_ALIGNMENT_LEFT
		var stock_line:="Осталось %d   ·   У вас %d"%[goods[key],held]
		text(row,stock_line,Rect2(74,42,260,32),16,Color("bdb3ca")).horizontal_alignment=HORIZONTAL_ALIGNMENT_LEFT
		for buy in [true,false]:
			var unit:=m.price(g,key,buy)
			if not buy and unit==0:continue
			var label:=("Купить" if buy else "Продать")+"\n%d мон."%(trade_amount*unit)
			var b:=button(row,label,("trade/buy/" if buy else "trade/sell/")+key,Rect2(340 if buy else 474,9,126,66),buy)
			b.add_theme_font_size_override("font_size",16)
			if buy and goods[key]==0:
				b.text="Раскуплено"
				b.disabled=true
			elif not buy and not held:b.disabled=true
	area.set_deferred("scroll_vertical",trade_scroll)
	area.get_v_scroll_bar().value_changed.connect(func(v:float)->void:trade_scroll=int(v))
	button(card,"−","batch/minus",Rect2(20,484,60,60)).disabled=trade_amount==1
	text(card,"× %d"%trade_amount,Rect2(84,490,68,48),20)
	button(card,"+","batch/plus",Rect2(156,484,60,60)).disabled=trade_amount==20
	var status:=text(card,note if note else "Сумма на кнопке указана за всю партию.",Rect2(238,476,412,76),17,VDUI.ACCENT_HI if note else CREAM)
	status.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
	status.horizontal_alignment=HORIZONTAL_ALIGNMENT_LEFT

var atlas_view: Chart
var map_hint: Label
var map_side: Panel
var field_notes:=false
const FieldBadge:=preload("res://modules/ui/field_badge.gd")

func chart(g:Journey)->void:
	clear()
	var canvas:=Panel.new()
	canvas.add_theme_stylebox_override("panel",style(DARK,18))
	place(frame,canvas,Vector2(.5,.5),Rect2(-508,-300,1016,600))
	atlas_view=Chart.new()
	place(canvas,atlas_view,Vector2.ZERO,Rect2(16,78,654,500))
	atlas_view.bind(g)
	text(canvas,"Карта побережья",Rect2(4,10,246,54),22,GOLD)
	var actions:=["out","in","center","pin","book"]
	for i in actions.size():
		var label:String=["−","+","К герою","Флажок","Животные"][i]
		var x:int=[252,314,378,510,646][i]
		var width:int=[58,58,126,130,171][i]
		button(canvas,label,"atlas/"+actions[i],Rect2(x,10,width,56))
	button(canvas,"?","help",Rect2(830,10,60,56))
	button(canvas,"×","back",Rect2(906,10,85,56))
	map_side=Panel.new()
	map_side.add_theme_stylebox_override("panel",style(Color("252331"),12))
	place(canvas,map_side,Vector2.ZERO,Rect2(684,78,316,500))
	field_notes=false
	chart_key()

func chart_key()->void:
	for node in map_side.get_children():
		map_side.remove_child(node)
		node.queue_free()
	var g:=atlas_view.game
	var region:String=Journey.Island.Land.NAMES[Journey.Island.Land.region(g.position)]
	text(map_side,region,Rect2(5,9,306,43),21,GOLD)
	map_hint=text(map_side,"Север ↑  ·  "+("Наблюдения" if field_notes else "Ваше путешествие"),Rect2(4,55,308,38),16)
	if not field_notes:
		var keys:=[["Герой и знакомые места",Chart.MINT],["Открытые ориентиры",Chart.GOLD],
			["Тропа или настил",Chart.ROUTE],["Луга и леса",Color("669c72")],
			["Вода",Color("568fc5")],["Неизведанная земля",Chart.SKY]]
		for i in keys.size():
			var dot:=ColorRect.new()
			dot.color=keys[i][1]
			place(map_side,dot,Vector2.ZERO,Rect2(19,110+37*i,14,14))
			var caption:=text(map_side,keys[i][0],Rect2(45,96+37*i,262,40),17)
			caption.horizontal_alignment=HORIZONTAL_ALIGNMENT_LEFT
		var objective:=atlas_view.objective
		if objective:
			text(map_side,g.contracts.offer(g.contracts.tracking)[2],Rect2(12,327,292,38),19,Chart.JOB)
			var hint_label:=("Область · " if objective.radius else "◆  ")+str(objective.label)
			if g.depths.active and objective.get("dungeon","")!=g.depths.active:hint_label="◆  Сначала к выходу"
			text(map_side,hint_label,Rect2(12,363,292,43),17)
			if not g.depths.active:
				var metres:=ceili(g.position.distance_to(objective.at)-float(objective.radius))
				if objective.radius:
					map_hint.text="В области поиска" if metres<=0 else "До области · %d м"%metres
				else:map_hint.text="По прямой · %d м"%metres
				small_button(map_side,"Показать цель","atlas/route",Rect2(16,416,284,58),true)
			return
		var hint:=text(map_side,"Совместите прицел с целью и нажмите «Флажок». Повторите для удаления. Двигайте карту пальцем, масштаб меняйте щипком или колесом.",Rect2(15,333,286,144),17)
		hint.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
		return
	if not g.observed:
		var note:=text(map_side,"Подойдите к зверю на открытом месте. Сведения откроются при наблюдении. Охота не требуется.",Rect2(15,134,286,220),18)
		note.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
		return
	var area:=ScrollContainer.new()
	area.horizontal_scroll_mode=ScrollContainer.SCROLL_MODE_DISABLED
	place(map_side,area,Vector2.ZERO,Rect2(11,94,296,130))
	var stack:=VBoxContainer.new()
	area.add_child(stack)
	for kind in g.observed:
		var row:=button(stack,Encyclopedia.NAMES[kind],"atlas/species/"+kind,Rect2(),kind==atlas_view.species)
		row.custom_minimum_size=Vector2(270,58)
		row.add_theme_font_size_override("font_size",17)
		var portrait:=FieldBadge.new()
		portrait.kind=kind
		place(row,portrait,Vector2.ZERO,Rect2(8,5,48,48))
		if kind==atlas_view.species:area.call_deferred("ensure_control_visible",row)
	area.add_child(Swipe.new())
	text(map_side,"Золото — факт   ·   Синий — слух",Rect2(4,230,308,40),16,GOLD)
	var facts:=RichTextLabel.new()
	facts.add_theme_font_size_override("normal_font_size",17)
	facts.add_theme_color_override("default_color",CREAM)
	place(map_side,facts,Vector2.ZERO,Rect2(16,278,286,206))
	facts.add_child(Swipe.new())
	var id:=atlas_view.species
	if id not in g.observed:
		facts.text="Выберите животное, чтобы посмотреть известные области обитания."
		return
	var data:=atlas_view.knowledge(id)
	var observed:Dictionary=g.regions.sightings.get(id,{})
	var places:=PackedStringArray()
	if int(data.fact)&511:places.append("Остров")
	for i in range(1,Journey.Island.Land.NAMES.size()):
		if int(data.fact)&(1<<(i+8)):places.append(Journey.Island.Land.NAMES[i])
	var sources:=PackedStringArray()
	for k:String in observed:sources.append(g.regions.SOURCES[k])
	facts.text=Encyclopedia.NAMES[id]+" · "+", ".join(sources)
	if places:facts.text+="\nОбласти · "+", ".join(places)
	if observed.has("seen") or observed.has("combat"):
		facts.text+="\n"+Journey.Ecology.Frontier.NOTES.get(id,FieldBadge.BEHAVIOR.get(id,""))
	if observed.has("loot") and id in Journey.Ecology.Frontier.ROLES:
		var names:=PackedStringArray()
		for key:String in Journey.Ecology.Frontier.ROLES[id].loot:names.append(Journey.ITEMS[key])
		facts.text+="\nДобыча · "+", ".join(names)
	if observed.has("study") and id in g.line.HABITATS:facts.text+="\n"+g.line.HABITATS[id]

func map_action(op:String,id:String="")->bool:
	match op:
		"out","in":atlas_view.zoom_at(1.35 if op=="in" else 1.0/1.35,atlas_view.size*.5)
		"center":atlas_view.recenter()
		"route":atlas_view.focus_target()
		"pin":
			var pins:=atlas_view.game.island.flags
			var target:=atlas_view.center.round()
			for at in pins:
				if at.distance_to(target)*atlas_view.zoom<14:
					pins.erase(at)
					map_hint.text="Флажок убран"
					atlas_view.queue_redraw()
					return true
			if pins.size()>=32:
				map_hint.text="Все 32 флажка заняты"
				return false
			pins.append(target)
			map_hint.text="Поставлен флажок № "+str(pins.size())
			atlas_view.queue_redraw()
			return true
		"book","species":
			if op=="book":
				field_notes=not field_notes
				atlas_view.species=""
			elif id in atlas_view.game.observed:
				atlas_view.species=id
			chart_key()
			atlas_view.queue_redraw()
	return false

func district_markers(inn:Node3D,camera:Camera3D)->void:
	var w:RefCounted=inn.walk
	if not is_instance_valid(door_marker) or door_marker.get_parent()!=frame:
		door_marker=visit_tag("Выход")
		stair_marker=visit_tag("")
	door_marker.visible=w.level==0
	stair_marker.visible=w.current.plan.has("stairs")
	if door_marker.visible:project_marker(door_marker,camera,inn.to_global(w.doorway(0)))
	if stair_marker.visible:
		stair_marker.text="↑ 2 этаж" if w.level==0 else "↓ 1 этаж"
		project_marker(stair_marker,camera,inn.to_global(w.stair_target()))

var client:=""
var highlighted_order:=""

func commissions(g: Journey, who:String, note:String="", focus:String="")->void:
	client=who
	var board:=g.contracts
	board.refresh(g)
	var choices:=board.visible_orders(who,g)
	var merchant:=who in g.market.STORES and g.at_market()
	var card:=dialog("",556)
	card.position.x-=225
	card.size.x=914
	var title:="Заказы Прилива" if not who else "%s   ·   %s"%[board.PEOPLE[who][0],board.PEOPLE[who][1]]
	text(card,title,Rect2(24,14,568,50),25,GOLD).horizontal_alignment=HORIZONTAL_ALIGNMENT_LEFT
	if merchant:button(card,"Торговать","counter",Rect2(622,12,184,54),true)
	button(card,"×","back",Rect2(830,12,60,54))
	text(card,"%d мон."%g.market.purse,Rect2(474,12,144,54),16,JADE)
	var greeting:String=board.PEOPLE[who][6] if who else "◆ Текущая цель. «Следить» сменит её на обеих картах. При отказе часть поставки остаётся в зачёте. Возобновить договор можно у заказчика."
	var lead:=text(card,greeting,Rect2(26,68,862,66),18)
	lead.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
	lead.horizontal_alignment=HORIZONTAL_ALIGNMENT_LEFT
	if not choices:
		var info:="В гильдии к северу от фонтана есть заказы.\nДоска слева, смотритель справа от стойки."
		if merchant:
			var offers:=PackedStringArray()
			for key:String in g.market.shelves(g):
				offers.append(Cargo.label(key))
			info="В торговле\n"+" · ".join(offers)
		text(card,info,Rect2(28,176,848,201),23,JADE).autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
		return
	highlighted_order=focus if focus in choices else (board.tracking if board.tracking in choices else choices[0])
	var scroll:=ScrollContainer.new()
	place(card,scroll,Vector2.ZERO,Rect2(24,145,318,379))
	scroll.horizontal_scroll_mode=ScrollContainer.SCROLL_MODE_DISABLED
	var rows:=VBoxContainer.new()
	# Five full touch targets in 379 px, without the next title peeking out.
	rows.add_theme_constant_override("separation",6)
	scroll.add_child(rows)
	scroll.add_child(Swipe.new())
	for id:String in choices:
		var name_label:=str(board.offer(id)[2])+"\n"+board.category(id)
		var b:=button(rows,["","◆  " if id==board.tracking else "·  ","✓  "][board.state(id)]+name_label,"contract/view/"+id,Rect2(0,0,290,71),id==highlighted_order)
		b.add_theme_font_size_override("font_size",17)
		b.custom_minimum_size=Vector2(290,71)
		if id==highlighted_order:scroll.call_deferred("ensure_control_visible",b)
	var job:=board.offer(highlighted_order)
	var status:=board.state(highlighted_order)
	var details:Dictionary=board.rows.get(highlighted_order,{})
	var body:=tile(card,Rect2(354,145,535,378))
	var item:String=job[3]
	var run:=board.report(g,highlighted_order)
	var ready:=board.ready(g,highlighted_order)
	var why:=board.available(g,highlighted_order)
	var goal:String=Cargo.label(item)+"   × "+str(job[4]) if item else "Передать письмо"
	var hunt:=highlighted_order=="trail"
	if (hunt or run) and not item:goal=job[2]
	var risk:="мирный"
	if hunt:risk="опасно" if board.edition("trail")>1 else "охота"
	if highlighted_order in board.GOALS:
		risk="высокая опасность" if highlighted_order.begins_with("crypt") else "опасно"
	var stage:String="К сдаче" if ready else ["Предложение","В работе","Выплачено"][status]
	if hunt:
		var animal:=FieldBadge.new()
		animal.kind=board.QUARRY[board.edition("trail")]
		place(body,animal,Vector2.ZERO,Rect2(19,19,59,59))
	else:
		var emblem:="pick" if highlighted_order=="scout" else "sword"
		place(body,Emblem.new(item if item else (emblem if run else "letter")),Vector2.ZERO,Rect2(19,19,59,59))
	text(body,goal,Rect2(87,10,424,44),20,GOLD)
	text(body,"%s   ·   %d мон.   ·   %s"%[stage,job[5],risk],Rect2(87,51,424,35),16,JADE)
	text(body,"От кого    %s       →       Кому    %s"%[board.PEOPLE[job[0]][0],board.PEOPLE[job[1]][0]],Rect2(8,91,518,35),17)
	var explain:=text(body,job[7],Rect2(21,126,493,67),17)
	explain.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
	var remaining:int=job[4]-details.get("given",0)
	var evidence:="    ·    Проверено %d"%details.get("proof",0) if job[6] else ""
	var counts:="Осталось %d    ·    С собой %d%s"%[remaining,g.inventory.get(item,0),evidence] if item else "Письмо занимает место только в журнале"
	if hunt:counts="Охота завершена" if ready or status==board.DONE else "Поиск · "+Encyclopedia.NAMES[board.QUARRY[board.edition("trail")]]
	if run:
		var result:="цель достигнута" if run[board.GOALS[highlighted_order]] else "цель впереди"
		if item:result+=" · печать ×%d"%g.inventory.get(item,0)
		counts="№%d · %s"%[run.cycle,result]
		if details.get("confirmed",false) and details.cycle!=run.cycle:
			counts="№%d · цель сохранена"%details.cycle+(" · нужна печать" if item and not ready else "")
	var progress:=text(body,counts,Rect2(8,198,518,39),16)
	progress.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
	var controls_note:=note
	if why and not controls_note:controls_note=why
	if status==board.AVAILABLE and who==job[0] and not why:
		button(body,"Принять","contract/accept/"+highlighted_order,Rect2(24,292,487,60),true)
	elif status==board.ACCEPTED:
		var key:="/"+highlighted_order
		var following:=board.tracking==highlighted_order
		small_button(body,"Карта","contract/map"+key,Rect2(16,304,122,56),true)
		small_button(body,"Не следить" if following else "Следить","contract/track"+key,Rect2(146,304,176,56))
		small_button(body,"Отказаться","contract/cancel"+key,Rect2(330,304,189,56))
		if who==job[1] and not why and (ready or (item and not run)):
			var split:=item!="" and remaining>1
			if split:small_button(body,"По одному","contract/one"+key,Rect2(16,243,153,52))
			small_button(body,"Сдать" if run or hunt else "Передать","contract/deliver"+key,Rect2(180 if split else 16,243,339 if split else 503,52),true)
			if controls_note:
				# Reuse the progress row for transactional feedback.
				progress.text=controls_note
			return
		if not controls_note:
			var objective:=board.target(g,highlighted_order)
			if objective:controls_note=("Область поиска · " if objective.radius else "◆  ")+str(objective.label)
	elif not controls_note:
		controls_note="Договор оплачен" if status==board.DONE else "Для возобновления вернитесь к заказчику"
	text(body,controls_note,Rect2(13,238,509,55),16,GOLD).autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
