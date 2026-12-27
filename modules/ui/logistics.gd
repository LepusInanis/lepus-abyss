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
	return ("%d/%d ячеек  ·  %.2f / %.1f кг"%[c.cells.size(),c.slots().size(),c.mass(g.inventory,g.workshop.tools)/1000.0,c.limit/1000.0]).replace(".",",")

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
	var width := 704 if all else 464
	var height := 568
	var total := width+376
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
	var p:=Parcel.packet(g,from_slot)
	var source:String=p.get("id","")
	var worn:=from_slot.begins_with("wear:")
	var selected_slot:=from_slot.get_slice(":",1)
	if worn:
		source=g.hand if selected_slot=="hand" else c.worn.get(selected_slot,"")
		if source=="fists":source=""
		p=Card.equipped(g,source)
	var index:=0
	var labels:=["Ткань","Гол.","Плечи","Грудь","Руки","Ноги","Стопы","Плащ","Рюкз.","Пояс","Сумка","Сеть","Хват"]
	for slot: String in Card.Slots:
		var id:String=g.hand if slot=="hand" else c.worn.get(slot,"")
		if id=="fists":id=""
		var addr:="wear:"+slot
		var b:=button(panel,"" if id else labels[index],"cell/"+addr,Rect2(width+index%7*52,11+index/7*53,49,49),addr==from_slot or (not worn and Card.slot(source)==slot))
		b.add_theme_font_size_override("font_size",13)
		b.tooltip_text=Card.Slots[slot]
		boxes[addr]=b
		if id:slot_symbol(b,Card.equipped(g,id),48)
		index+=1
	if p:
		signature(panel,p,Rect2(width+4,127,350,55))
		notes(panel,Card.details(g,p,not worn),Rect2(width+6,194,350,120))
		var left:=width+3
		var id:String=p.id
		if worn:
			button(panel,"Убрать из рук" if selected_slot=="hand" else "Снять","unequip",Rect2(left,331,351,55),true)
		else:
			if p.n>1:
				button(panel,"−","split/down",Rect2(left,322,52,52))
				button(panel,"½   ·   "+str(carry_n),"split/half",Rect2(left+58,322,105,52)).add_theme_font_size_override("font_size",17)
				button(panel,"+","split/up",Rect2(left+169,322,52,52))
			elif "left" in p:
				var cost:=costs(g.inventory,Journey.Balance.REPAIR[p.grade]) if "grade" in p else Cargo.label(Cargo.repair_part(id))
				var repair:=button(panel,"Починить\n"+cost,"mend",Rect2(left,322,220,52))
				repair.add_theme_font_size_override("font_size",15)
				repair.disabled=p.left>=(Journey.Crafting.capacity(p) if "grade" in p else Cargo.limit_of(id))
			button(panel,"Карточка","inspect",Rect2(left+229,322,122,52)).add_theme_font_size_override("font_size",16)
			var label := "Подтвердить" if confirm_drop==from_slot else "Бросить ×%d"%carry_n
			button(panel,label,"discard",Rect2(left+205,381,146,52)).add_theme_font_size_override("font_size",16)
			if id in g.equipment():
				var spare:bool=not g.workshop.instance(c.cells[from_slot]).has("spares") and Cargo.copies(g.workshop.tools[id])>1 if id in Journey.Data.TOOLS else Cargo.ordinal(c.cells[from_slot])>0
				button(panel,"Взять" if spare or g.hand!=id else "Убрать","quick_equip",Rect2(left,381,90,52),true).add_theme_font_size_override("font_size",16)
				button(panel,"Панель","quick_pin",Rect2(left+96,381,103,52)).add_theme_font_size_override("font_size",16)
			elif id in Cargo.ARMOR or id in Cargo.BAGS:
				button(panel,"Заменить" if id in c.worn.values() else "Надеть","outfit",Rect2(left,381,195,52),true)
			elif Card.use_label(g,id):
				button(panel,Card.use_label(g,id),"use",Rect2(left,381,195,52),true)
	else:
		var tip:="Снаряжение и панель\n\nКоснитесь вещи в сумке. Надеть или назначить её можно и перетаскиванием. Чтобы снять вещь, коснитесь её значка сверху."
		if c.excess:tip="Излишки сохранены. Освободите место.\n"+str(c.excess.size())+" видов ждут свободной ячейки."
		notes(panel,tip,Rect2(width+17,179,311,224))
	text(panel,"Панель быстрого доступа",Rect2(width+1,444,350,28),16,JADE)
	for i in g.SLOT_COUNT:
		var addr:="pin:"+str(i)
		var id:=g.hotbar[i]
		var b:=button(panel,str(i+1) if not id else "","cell/"+addr,Rect2(width+14+i*68,478,61,61),id!="" and id==source)
		boxes[addr]=b
		if id:slot_symbol(b,Card.equipped(g,id,true),60)
	var w := (width-32)/2
	for i in 2:
		button(panel,["Собрать","Фильтры"][i],["organize","tab/pack"][i],Rect2(16+i*w,height-105,w-5,51)).add_theme_font_size_override("font_size",16)
	var tip := "Коснитесь стопки или перетащите её"
	if from_slot in c.cells:
		tip = "½ делит стопку. Выберите место для переноса." if c.cells[from_slot][1]>1 else "Сдвиньте текст вверх для сравнения"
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
	if step=="slot":return "cell/pin:"+str(maxi(g.hotbar.find(""),0))
	if step in ["wear_item","port_dress"] and from_slot in g.cargo.cells:return "outfit"
	if step=="remove_item" and from_slot.begins_with("wear:"):return "unequip"
	if step=="consume" and from_slot in g.cargo.cells:return "use"
	if step=="pin_item" and from_slot in g.cargo.cells:
		return "quick_pin"
	if step=="tidy":
		return "organize"
	if step=="move_stack" and from_slot in g.cargo.cells:
		for addr: String in boxes:
			if addr in g.cargo.slots() and addr not in g.cargo.cells:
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
				return "mend" if step=="repair" else "quick_equip"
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
	elif Cargo.limit_of(key):
		wear_bar(host,{"left":p.get("left",Cargo.limit_of(key)),"limit":Cargo.limit_of(key)},Rect2(4,side-9,side-8,4))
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
		label+="\n"+Card.heading(selected_row)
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
	if not note and selected_row:msg=Card.details(g,selected_row,false).replace("\n","   ")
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
		var p:Dictionary=chosen.meta.merged({"id":chosen.id,"n":chosen.n})
		var details:=Card.heading(p)+"\n"+Card.details(g,p,false)
		var time_left := INF
		for uid: String in chosen.ids:
			time_left = minf(time_left,loot.sources[uid].ttl)
		describe(Cargo.label(chosen.id)+"   ·   "+str(ceili(time_left))+" с",details)
		self.details.add_theme_font_size_override("font_size",16)
		self.details.vertical_alignment=VERTICAL_ALIGNMENT_TOP
		self.details.size.y=110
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
				button(panel,("Бережно · %.1f энергии %s"%[price,"✓" if preserve_first else "○"]).replace(".",","),"precision_cut",Rect2(22,420,362,63))
				if not note:
					note="Бережный первый надрез даст ещё один материал выбранной части. Вторую часть снимете обычным способом."
			if not body.skin:
				var parts: Dictionary = loot.CUTS[loot.sources[loot_id].species]
				var title_cut := "Собрать перья" if "feather" in parts else ("Снять чешую" if "scale" in parts else "Снять шкуру")
				act(title_cut+" · −1","skin",1,0)
			if not body.meat:
				act("Отделить мясо · 0" if g.knife_safe(loot_id,"meat") else "Отделить мясо · −1","butcher",1,1)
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
		if game.missing_print(key):continue
		var dish := button(stack,game.workshop.label(key)+"  ·  "+("Уже вложено" if key in game.jobs else costs(game.inventory,r[0])),"cook/"+key,Rect2())
		var problem := game.craft_problem(key)
		dish.disabled = not problem.is_empty()
		dish.text += "\n"+(problem if problem else game.work_label(key))
		dish.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		dish.custom_minimum_size = Vector2(394,82)
		dish.add_theme_font_size_override("font_size",16)
	text(card,note if note else "Выберите доступный рецепт",Rect2(14,401,436,58),17,GOLD)
	button(card,"К залу","back",Rect2(30,472,404,62))

const Card:=preload("res://modules/game/appraisal.gd")

func signature(parent: Control,p:Dictionary,box:Rect2) -> void:
	var ink: Color=Journey.Data.INK[Card.rank_of(p)]
	var label:=text(parent,Cargo.label(p.id),Rect2(box.position,Vector2(box.size.x,28)),19,GOLD)
	label.horizontal_alignment=HORIZONTAL_ALIGNMENT_LEFT
	var sub:=text(parent,Card.heading(p),Rect2(box.position+Vector2(0,27),Vector2(box.size.x,27)),16,ink)
	sub.horizontal_alignment=HORIZONTAL_ALIGNMENT_LEFT

func notes(parent:Control,content:String,box:Rect2)->void:
	var scroll:=ScrollContainer.new()
	place(parent,scroll,Vector2.ZERO,box)
	scroll.horizontal_scroll_mode=ScrollContainer.SCROLL_MODE_DISABLED
	var label:=text(scroll,content,Rect2(),17)
	var width:=box.size.x-21
	var metrics:=label.get_theme_font("font").get_multiline_string_size(content,HORIZONTAL_ALIGNMENT_LEFT,width,17)
	label.clip_text=false
	label.custom_minimum_size=Vector2(width,metrics.y+5.)
	label.vertical_alignment=VERTICAL_ALIGNMENT_TOP
	label.horizontal_alignment=HORIZONTAL_ALIGNMENT_LEFT
	label.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
	scroll.add_child(Swipe.new())

var trade_amount:=1
var trade_scroll:=0
var offer_key:=""
var offer_copy:=""

func bazaar(g:Journey, note:String="")->void:
	clear()
	g.cargo.sync(g.inventory,g.workshop.tools)
	var m:=g.market
	var id:=m.counter(g)
	var goods:Dictionary=m.stalls[id].items
	var title:="Прилив · Площадь"
	if id!="square":
		var owner:Array=g.contracts.PEOPLE[id]
		title="%s  ·  %s"%[owner[0],owner[1]]
	var card:=Panel.new()
	card.add_theme_stylebox_override("panel",VDUI.box(VDUI.PANEL,20))
	place(frame,card,Vector2(.5,.5),Rect2(-532,-285,1064,570))
	text(card,title,Rect2(24,12,460,44),23,VDUI.ACCENT_HI).horizontal_alignment=HORIZONTAL_ALIGNMENT_LEFT
	button(card,"×","back",Rect2(992,12,56,52))
	text(card,"У вас %d мон.     Касса %d мон."%[m.purse,m.funds(id)],Rect2(24,56,300,30),17,JADE).horizontal_alignment=HORIZONTAL_ALIGNMENT_LEFT
	text(card,capacity(g),Rect2(319,56,314,30),16,CREAM)
	var area:=ScrollContainer.new()
	place(card,area,Vector2.ZERO,Rect2(18,96,650,367))
	area.horizontal_scroll_mode=ScrollContainer.SCROLL_MODE_DISABLED
	var stack:=VBoxContainer.new()
	stack.add_theme_constant_override("separation",7)
	area.add_child(stack)
	area.add_child(Swipe.new())
	var shelves:=m.shelves(g)
	if offer_key not in shelves:
		offer_key=""
		offer_copy=""
	for key:String in shelves:
		var p:=m.sample(key)
		var single:=Cargo.stack(p.id)==1
		var copies:Array=m.copies(g,key) if single else []
		var held:int=copies.size() if single else g.inventory.get(key,0)
		var selling:=offer_copy if key==offer_key and offer_copy in copies else ""
		if key in Journey.Data.Folio.GOODS and not held and not goods[key]:continue
		var row:=Panel.new()
		row.custom_minimum_size=Vector2(622,105)
		row.add_theme_stylebox_override("panel",style(Color("39334c" if key==offer_key else "252130"),12))
		stack.add_child(row)
		place(row,Emblem.new(p.id+(":"+str(p.grade) if "grade" in p else "")),Vector2.ZERO,Rect2(9,24,49,49))
		signature(row,p,Rect2(64,7,288,55))
		text(row,"Осталось %d   ·   У вас %d"%[goods[key],held],Rect2(64,65,283,28),16,CREAM).horizontal_alignment=HORIZONTAL_ALIGNMENT_LEFT
		var info:=button(row,"i","info/"+key,Rect2(353,20,55,62),key==offer_key)
		info.tooltip_text="Свойства и сравнение"
		for buy in [true,false]:
			var unit:=m.price(g,key,buy,selling)
			if not buy and unit==0:continue
			var label:=("Купить" if buy else "Продать")+"\n%d мон."%(trade_amount*unit)
			var b:=button(row,label,("trade/buy/" if buy else "trade/sell/")+key,Rect2(417 if buy else 520,15,96,74),buy)
			b.add_theme_font_size_override("font_size",16)
			b.disabled=(buy and (goods[key]<trade_amount or p.id in g.Data.Arsenal.LIFE and not g.encounter.mode)) or (single and trade_amount>1) or (not buy and held<trade_amount)
			if not buy and copies.size()>1 and not selling:
				b.text="Выбор\nчерез i"
				b.disabled=true
	area.set_deferred("scroll_vertical",trade_scroll)
	area.get_v_scroll_bar().value_changed.connect(func(v:float)->void:trade_scroll=int(v))
	button(card,"−","batch/minus",Rect2(20,484,60,60)).disabled=trade_amount==1
	text(card,"× %d"%trade_amount,Rect2(84,490,68,48),20)
	button(card,"+","batch/plus",Rect2(156,484,60,60)).disabled=trade_amount==20
	text(card,note if note else "За снаряжение платят по износу и качеству. Проданные вещи разбирают.",Rect2(230,470,410,83),16,GOLD).autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
	if not offer_key:
		notes(card,"Справка о товаре\n\nНажмите i, чтобы сверить цену и свойства до оплаты. Расход энергии и урон указаны для обычного удара до навыков и сопротивлений.\nВещи в продаже новые. Если своих несколько, выберите нужную перед продажей.",Rect2(696,124,326,350))
		return
	var current:=m.sample(offer_key)
	var variants:=m.copies(g,offer_key)
	if not offer_copy in variants:offer_copy=""
	if offer_copy:current=Parcel.packet(g,offer_copy)
	var emblem:=Emblem.new(current.id)
	emblem.grade=current.get("grade",-1)
	place(card,emblem,Vector2.ZERO,Rect2(674,12,64,64))
	text(card,"Ваш экземпляр" if offer_copy else "На прилавке",Rect2(744,20,224,40),19,JADE)
	signature(card,current,Rect2(682,94,363,55))
	notes(card,Card.details(g,current),Rect2(682,164,361,301))
	if variants and Cargo.stack(current.id)==1:
		var msg:="Мои вещи · 1 из %d"%variants.size() if not offer_copy else "Далее · %d из %d   →"%[variants.find(offer_copy)+1,variants.size()]
		button(card,msg,"next_copy",Rect2(682,486,350,59)).add_theme_font_size_override("font_size",18)

var atlas_view: Chart
var map_hint: Label
var map_side: Panel
var field_notes:=false
var symbols:=false
const FieldBadge:=preload("res://modules/ui/field_badge.gd")

func chart(g:Journey)->void:
	clear()
	var canvas:=Panel.new()
	canvas.add_theme_stylebox_override("panel",style(DARK,18))
	place(frame,canvas,Vector2(.5,.5),Rect2(-508,-300,1016,600))
	atlas_view=Chart.new()
	place(canvas,atlas_view,Vector2.ZERO,Rect2(16,78,654,500))
	atlas_view.bind(g)
	atlas_view.picked.connect(func(key:String)->void:command.emit("atlas/show/"+key))
	symbols=false
	text(canvas,g.depths.TITLE[g.depths.active] if g.depths.active else "Побережье",Rect2(6,10,236,54),20,GOLD).clip_text=true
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
	var region:String=Journey.Island.Land.NAMES[g.island.land.region(g.position)]
	if not field_notes:
		small_button(map_side,"К списку" if symbols else "Знаки","atlas/key",Rect2(192,8,113,48))
		text(map_side,region if symbols else "Цели · "+str(atlas_view.agenda.size()),Rect2(6,9,181,43),19,GOLD).clip_text=true
	else:text(map_side,"Бестиарий",Rect2(5,9,306,43),21,GOLD)
	map_hint=text(map_side,"Север ↑  ·  "+("Наблюдения" if field_notes else "Ваше путешествие"),Rect2(4,55,308,38),16)
	if not field_notes and not symbols:
		show_agenda(g)
		return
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
		var hint:=text(map_side,"Номер — цель, круг — поиск. Золотой номер — мастер. Флажок ставится в центре и снимается повторным нажатием. Масштаб — щипок или колесо.",Rect2(15,333,286,144),17)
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
	if id not in ["mullet","moonfish"]:
		facts.text+="\nИзучение здесь и сейчас · "+Journey.metres(g.local_reach(id))+" для обычной особи в кадре без преград."
	if places:facts.text+="\nОбласти · "+", ".join(places)
	if observed.has("seen") or observed.has("combat"):
		facts.text+="\n"+Journey.Ecology.Frontier.NOTES.get(id,FieldBadge.BEHAVIOR.get(id,""))
	var fieldguide:bool=g.skills.rpg.rank("field_bestiary")>0 and observed.has("seen")
	if (observed.has("loot") or fieldguide) and id in Journey.Ecology.Frontier.ROLES:
		var names:=PackedStringArray()
		for key:String in Journey.Ecology.Frontier.ROLES[id].loot:names.append(Journey.ITEMS[key])
		facts.text+="\nДобыча · "+", ".join(names)
	elif fieldguide and id in g.encounter.loot.CUTS:
		var drops:=PackedStringArray()
		for key:String in g.encounter.loot.CUTS[id]:drops.append(Journey.ITEMS[key])
		facts.text+="\nПри разделке · "+", ".join(drops)
	if observed.has("study") and id in g.line.HABITATS:facts.text+="\n"+g.line.HABITATS[id]

func show_agenda(g:Journey)->void:
	var atlas:=atlas_view
	var key:=atlas.selected
	map_hint.text="Номер на карте открывает цель"
	if not atlas.agenda:
		map_hint.text="Сейчас нет поручений"
		var empty:=text(map_side,"В порту зайдите в гильдию к северу от фонтана. Первое письмо можно взять у доски без снаряжения.",Rect2(17,135,282,181),18,Chart.JOB)
		empty.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
		return
	if key in atlas.agenda:
		var head:Dictionary=atlas.agenda[key]
		var goal:Dictionary=head.goal
		if g.depths.active:
			map_hint.text="Здесь · область поисков" if goal.get("dungeon","")==g.depths.active else "Сначала к выходу"
		elif goal:
			var distance:=ceili(g.position.distance_to(goal.at)-float(goal.radius))
			if goal.radius:map_hint.text="В области поиска" if distance<=0 else "До области · %d м"%distance
			else:map_hint.text="По прямой · %d м"%distance
			if g.town.walk.room:map_hint.text="Этаж %d · "%[g.town.walk.level+1]+map_hint.text
	var area:=ScrollContainer.new()
	area.horizontal_scroll_mode=ScrollContainer.SCROLL_MODE_DISABLED
	place(map_side,area,Vector2.ZERO,Rect2(8,99,302,390))
	var stack:=VBoxContainer.new()
	stack.add_theme_constant_override("separation",7)
	area.add_child(stack)
	area.add_child(Swipe.new())
	for id:String in atlas.agenda:
		var data:Dictionary=atlas.agenda[id]
		var active:=id==key
		var item:=button(stack,"","atlas/show/"+id,Rect2(0,0,284,94))
		item.custom_minimum_size=Vector2(284,94)
		item.add_theme_stylebox_override("normal",style(Color("48375c" if active else "1b1924"),10))
		var ink:=Chart.MARK if data.master else (Chart.MINT if data.ready else Chart.JOB)
		var stamp:=text(item,str(data.number),Rect2(5,7,36,32),21,ink)
		stamp.mouse_filter=Control.MOUSE_FILTER_IGNORE
		var pieces:=[[str(data.title),Rect2(43,3,234,32),18,CREAM],
			[str(data.tip),Rect2(12,33,262,29),16,Color("d4cede")],
			[str(data.progress)+(" · скрыто" if not data.shown else ""),Rect2(12,62,262,27),16,ink]]
		for bit:Array in pieces:
			var line:=text(item,bit[0],bit[1],bit[2],bit[3])
			line.horizontal_alignment=HORIZONTAL_ALIGNMENT_LEFT
			line.text_overrun_behavior=TextServer.OVERRUN_TRIM_ELLIPSIS
			line.clip_text=true
			line.mouse_filter=Control.MOUSE_FILTER_IGNORE
		if not active:continue
		var explanation:=Label.new()
		explanation.custom_minimum_size.x=274
		explanation.text=data.tip+"
"+data.note
		explanation.add_theme_font_size_override("font_size",16)
		explanation.add_theme_color_override("font_color",CREAM)
		explanation.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
		explanation.mouse_filter=Control.MOUSE_FILTER_IGNORE
		stack.add_child(explanation)
		var bar:=HBoxContainer.new()
		stack.add_child(bar)
		var following:bool=g.artisans.route==data.master if data.master else (not g.artisans.route and id==g.contracts.tracking)
		var follow:=small_button(bar,"Снять с мини-карты" if following else "На мини-карту","atlas/follow/"+id,Rect2(),not following)
		follow.custom_minimum_size=Vector2(177,50)
		follow.add_theme_font_size_override("font_size",16)
		if not data.master:
			var hide_pin:=small_button(bar,"Скрыть" if data.shown else "Показать","atlas/mute/"+id,Rect2())
			hide_pin.custom_minimum_size=Vector2(101,50)
		area.call_deferred("ensure_control_visible",item)

func agenda_action(op:String,id:String)->bool:
	var atlas:=atlas_view
	if id not in atlas.agenda:return false
	var g:=atlas.game
	var data:Dictionary=atlas.agenda[id]
	var board:=g.contracts
	var service:String=data.master
	if op=="follow":
		if service:
			g.artisans.route="" if g.artisans.route==service else service
			board.tracking=""
		else:
			g.artisans.route=""
			if board.tracking==id:board.tracking=""
			else:board.track(id,true)
			data.shown=true
	elif op=="mute" and not service:
		if data.shown:board.track(id,false)
		else:board.muted.erase(id)
		data.shown=not data.shown
	atlas.selected=id
	field_notes=false
	symbols=false
	atlas.species=""
	atlas.objective=data.goal if data.shown else {}
	if op=="show" and data.shown:atlas.focus_target()
	atlas.queue_redraw()
	chart_key()
	return op!="show"

func map_action(op:String,id:String="")->bool:
	match op:
		"show","follow","mute":return agenda_action(op,id)
		"key":
			symbols=not symbols
			field_notes=false
			chart_key()
		"out","in":atlas_view.zoom_at(1.35 if op=="in" else 1.0/1.35,atlas_view.size*.5)
		"center":atlas_view.recenter()
		"route":atlas_view.focus_target()
		"pin":
			if atlas_view.game.depths.active:
				map_hint.text="Флажки ставятся на поверхности"
				return false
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
	if merchant and who in g.artisans.REPAIRS:
		button(card,"Ремонт","artisan/repair",Rect2(308,12,157,54)).add_theme_font_size_override("font_size",18)
	if merchant:button(card,"Торговать","counter",Rect2(622,12,184,54),true)
	button(card,"×","back",Rect2(830,12,60,54))
	text(card,"%d мон."%g.market.purse,Rect2(474,12,144,54),16,JADE)
	var greeting:String=board.PEOPLE[who][6] if who else "◆ Текущая цель. «Следить» сменит её на обеих картах. При отказе часть поставки остаётся в зачёте. Возобновить договор можно у заказчика."
	var service:=merchant and who in g.artisans.HOUSES
	if service:
		button(card,"Мой заказ" if who in g.artisans.pending else "Заказать изготовление","artisan/open",Rect2(590,75,300,58),who in g.artisans.pending).add_theme_font_size_override("font_size",18)
	var lead:=text(card,greeting,Rect2(26,68,545 if service else 862,71),16 if service else 18)
	lead.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
	lead.horizontal_alignment=HORIZONTAL_ALIGNMENT_LEFT
	if not choices:
		var info:="В гильдии к северу от фонтана есть заказы.\nДоска слева, смотритель справа от стойки."
		if merchant:
			var offers:=PackedStringArray()
			for key:String in g.market.shelves(g):
				if key in Journey.Data.Folio.GOODS:continue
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
	if (hunt or run or highlighted_order in board.FILES) and not item:goal=job[2]
	var risk:="маршрут" if highlighted_order in board.FILES else "мирный"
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
	text(body,goal,Rect2(87,5,424,36),20,GOLD)
	text(body,"%s   ·   %d мон.   ·   %s"%[stage,job[5],risk],Rect2(87,40,424,34),16,JADE)
	var names:="%s → %s"%[board.PEOPLE[job[0]][0],board.PEOPLE[job[1]][0]]
	if status!=board.DONE:
		var reward:=board.merit(g,job[5])
		names+="   ·   Порт +%d   ·   Доверие +%d   ·   Торг +%d"%[reward.x,reward.y,reward.z]
	text(body,names,Rect2(8,77,518,32),15)
	var explain:=text(body,job[7],Rect2(18,110,499,87),17)
	explain.add_theme_constant_override("line_spacing",1)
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
	if highlighted_order in board.FILES:counts=board.summary(g,highlighted_order)
	var progress:=text(body,counts,Rect2(8,198,518,39),16)
	progress.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
	var controls_note:=note
	if why and not controls_note:controls_note=why
	if status==board.AVAILABLE and who==job[0] and not why:
		if highlighted_order=="lantern" and not details:
			button(body,"Ворота · 19","contract/accept/lantern",Rect2(16,292,242,60),true)
			button(body,"Тракт · 30","contract/far/lantern",Rect2(268,292,244,60))
		else:button(body,"Принять","contract/accept/"+highlighted_order,Rect2(24,292,487,60),true)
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


func field_inspection(job:Dictionary,note:String="")->void:
	client=""
	highlighted_order=job.id
	var card:=dialog("",504)
	card.position.x-=98
	card.size.x=660
	text(card,job.title,Rect2(16,12,548,54),26,GOLD)
	button(card,"×","back",Rect2(576,12,60,54))
	var clue:=text(card,job.clue,Rect2(28,78,604,128),21)
	clue.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
	for i in job.actions.size():
		button(card,job.actions[i],"inspection/%s/%d/%d"%[job.id,job.stage,i],Rect2(32,220+71*i,596,60))
	var help:=text(card,note,Rect2(20,432,620,60),17,JADE)
	help.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART

# Unlike retail stock this view describes a paid, reserved batch.
var own_parts:=false
var product_key:=""

func master_table(g:Journey,note:String="")->void:
	clear()
	var book:=g.artisans
	var master:=client
	var house:Array=book.HOUSES[master]
	var owner:String=g.contracts.PEOPLE[master][0]
	var work:Dictionary=book.pending.get(master,{})
	var card:=Panel.new()
	card.add_theme_stylebox_override("panel",VDUI.box(VDUI.PANEL,20))
	place(frame,card,Vector2(.5,.5),Rect2(-510,-284,1020,568))
	text(card,"%s  ·  %s  ·  На заказ"%[owner,house[0]],Rect2(24,16,648,43),23,VDUI.ACCENT_HI).horizontal_alignment=HORIZONTAL_ALIGNMENT_LEFT
	text(card,"%d мон.   ·   %d/3 мастеров"%[g.market.purse,book.pending.size()],Rect2(671,15,241,50),17,JADE)
	button(card,"×","artisan/close",Rect2(936,12,65,56))
	if work:product_key=work.key
	if product_key not in house[3]:product_key=house[3][0]
	var panel_box:=Panel.new()
	panel_box.add_theme_stylebox_override("panel",style(Color("252130"),15))
	place(card,panel_box,Vector2.ZERO,Rect2(325,82,671,391))
	var choices:=book.offers(g,master,own_parts)
	var current:Dictionary={}
	for i in choices.size():
		var quote:Dictionary=choices[i]
		var key:String=quote.id
		var item:=g.market.sample(key)
		var selected_job:=key==product_key
		if selected_job:current=quote
		var caption:String=Cargo.label(item.id)+(" "+["I","II","III"][item.grade] if "grade" in item else "")
		var pick:=button(card,caption,"artisan/select/"+key,Rect2(20,83+82*i,286,75),selected_job)
		pick.disabled=not work.is_empty() and not selected_job
		pick.add_theme_font_size_override("font_size",17)
		pick.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
		for state in ["normal","hover","pressed","disabled","focus"]:pick.get_theme_stylebox(state).content_margin_left=66
		pick.alignment=HORIZONTAL_ALIGNMENT_LEFT
		place(pick,Emblem.new(item.id+(":"+str(item.grade) if "grade" in item else "")),Vector2.ZERO,Rect2(10,12,50,50))
	var terms:Dictionary=work if work else current
	var q:int=terms.quality if work else current.min_quality
	var sample:=book.packet(g,product_key,q)
	var icon:=Emblem.new(sample.id+(":"+str(sample.grade) if "grade" in sample else ""))
	place(panel_box,icon,Vector2.ZERO,Rect2(19,14,65,65))
	var label:=Cargo.label(sample.id)+(" ×"+str(sample.n) if sample.n>1 else "")
	text(panel_box,label,Rect2(100,10,544,36),21,GOLD).horizontal_alignment=HORIZONTAL_ALIGNMENT_LEFT
	var heading:=Card.heading(sample)
	if q and not work:heading=heading.replace("%d%%"%q,"%d–%d%%"%[q,q+9])
	text(panel_box,heading,Rect2(100,47,544,33),17,Journey.Data.INK[Card.rank_of(sample)]).horizontal_alignment=HORIZONTAL_ALIGNMENT_LEFT
	var about:=Card.details(g,sample,false)
	if sample.n>1:about="На порцию · "+about
	if not work and q:about="При нижней границе качества\n"+about
	notes(panel_box,about,Rect2(23,89,632,111))
	var inputs:=PackedStringArray()
	for id:String in terms.materials:
		inputs.append(Cargo.label(id)+" "+(str(g.inventory.get(id,0))+"/" if terms.own and not work else "×")+str(terms.materials[id]))
	var materials:=("Свои материалы" if terms.own else "Материалы мастера")+" · "+", ".join(inputs)
	var parts:=text(panel_box,materials,Rect2(22,207,629,62),17)
	parts.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
	parts.horizontal_alignment=HORIZONTAL_ALIGNMENT_LEFT
	if not work:
		for i in 2:
			button(panel_box,"Моё сырьё" if i else "Сырьё мастера","artisan/parts",Rect2(18+i*206,278,196,57),own_parts==bool(i)).disabled=own_parts==bool(i)
		text(panel_box,"Срок · %d с игры"%terms.eta,Rect2(442,278,206,57),17,JADE)
		text(panel_box,"Оплата сразу, без отмены. Забрать здесь у мастера.",Rect2(22,344,629,35),16)
		var pay:=button(card,"Оплатить · %d мон."%terms.fee,"artisan/pay/"+terms.token,Rect2(689,486,309,62),true)
		pay.disabled=terms.issue!=""
		if not note:note=terms.issue if terms.issue else "Мастер знает этот способ. Ваш рецепт и станок не нужны."
	else:
		var state:="Готов" if not work.left else ("Принят" if work.left==work.eta else "В работе")
		text(panel_box,"№%d   ·   %s   ·   Оплачено %d монет"%[work.id,state,work.fee],Rect2(15,281,640,43),20,JADE)
		text(panel_box,"Осталось %d с игрового времени. Можно уйти."%ceili(work.left) if work.left else "Заказ будет храниться до получения.",Rect2(15,332,640,39),17)
		button(card,"Забрать заказ","artisan/take/"+str(work.id),Rect2(689,486,309,62),true).disabled=bool(work.left)
		if not note:note="Получение · %s · %s"%[house[0],owner]
	if master in book.collected:
		var last:Dictionary=book.collected[master]
		text(card,"№%d · Получено\n%s"%[last.id,Cargo.label(g.market.base(last.key))],Rect2(19,416,288,57),16,JADE)
	var msg:=text(card,note,Rect2(24,482,646,73),17,GOLD)
	msg.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
	msg.horizontal_alignment=HORIZONTAL_ALIGNMENT_LEFT

func master_repair(g:Journey,note:String="")->void:
	clear()
	var card:=Panel.new()
	card.add_theme_stylebox_override("panel",VDUI.box(VDUI.PANEL,20))
	place(frame,card,Vector2(.5,.5),Rect2(-382,-231,764,462))
	var title:String="Ремонт   ·   "+g.contracts.PEOPLE[client][0]
	text(card,title,Rect2(23,14,452,52),23,GOLD).horizontal_alignment=HORIZONTAL_ALIGNMENT_LEFT
	text(card,"%d мон."%g.market.purse,Rect2(495,15,162,50),18,JADE)
	button(card,"×","artisan/close",Rect2(682,12,60,55))
	var scroll:=ScrollContainer.new()
	place(card,scroll,Vector2.ZERO,Rect2(24,82,720,294))
	scroll.horizontal_scroll_mode=ScrollContainer.SCROLL_MODE_DISABLED
	var rows:=VBoxContainer.new()
	scroll.add_child(rows)
	scroll.add_child(Swipe.new())
	var jobs:=g.artisans.mending(g,client)
	if not jobs:
		var specialty:String={"smith":"ремонт любых инструментов","pilot":"ремонт удочек","joiner":"ремонт инструментов I–II ступени"}[client]
		text(card,"Нет подходящих вещей с износом.\nЗдесь доступен "+specialty+".",Rect2(30,132,700,140),19).autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
	for offer:Dictionary in jobs:
		var row:=Panel.new()
		row.custom_minimum_size=Vector2(686,86)
		row.add_theme_stylebox_override("panel",style(Color("252130"),12))
		rows.add_child(row)
		place(row,Emblem.new(offer.tool+":"+str(offer.grade)),Vector2.ZERO,Rect2(15,13,58,58))
		var label:="%s %s  ·  №%d\nПрочность %d → %d"%[Cargo.label(offer.tool),["I","II","III"][offer.grade],offer.id,offer.left,offer.cap]
		text(row,label,Rect2(92,6,320,74),18).horizontal_alignment=HORIZONTAL_ALIGNMENT_LEFT
		button(row,"Починить  ·  %d мон."%offer.fee,"artisan/mend/"+offer.token,Rect2(408,11,266,64),true).disabled=offer.fee>g.market.purse
	text(card,note if note else "Оплата сразу за один инструмент. Качество сохранится.",Rect2(18,380,724,67),17,JADE)
