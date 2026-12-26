extends "res://modules/ui/interface.gd"

const Site := Journey.Settlement
const Reel := preload("res://modules/ui/reel.gd")
var gauge: Reel
var reeling := false
var page := "pack"
var selected := ""
var scroll_y := 0
const Emblem := preload("res://modules/ui/emblem.gd")
const FILTERS := ["Все","Материалы","Еда"]
var category := 0
var sorting := 0
var icons := {}
var list: Container
var panel: Panel
var details: Label
var primary: Button
var mode: Button
const HERO := {"stats":"Обзор","tracks":"Развитие","talents":"Таланты","effects":"Эффекты","standing":"Связи","statistics":"Итоги"}
var station := "hand"
var draft_scope:=0
var draft_query:=""
var search_field:LineEdit

var gear_group := "tools"
var inset := 0
var tabs := {"build":"Стройка","craft":"Создание","farm":"Огород","fish":"Рыбалка"}

func book_shell() -> void:
	clear()
	var shade := ColorRect.new()
	shade.color = Color("0c091190")
	add_child(shade)
	move_child(shade, 0)
	shade.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	panel = Panel.new()
	panel.add_theme_stylebox_override("panel", style(DARK, 24))
	place(frame, panel, Vector2(0.5,0.5), Rect2(-518,-286,1036,572))
	var hero := page in HERO
	var menu := HERO if hero else tabs
	if page in ["pack","gear"]:
		menu = {"pack":"Предметы","gear":"Снаряжение"}
	elif page=="loot":
		menu = {}
		text(panel,"Добыча",Rect2(23,20,340,56),26,GOLD)
	elif page=="craft":
		menu = {"craft":"Ручное создание","gear":"Снаряжение","build":"Стройка"}
	if page=="craft" and station!="hand":
		menu = {"craft":"Ремесло","gear":"Снаряжение","build":"Стройка"}
	if page=="gear":
		menu = HERO
		hero = true
	var stride := 139 if hero else 204
	var x := 22
	for key: String in menu:
		var action := ("hero/" if hero else "tab/")+key
		if key=="craft" and page=="craft" and station!="hand":action="station/"+station
		var tab_button := button(panel,menu[key],action,Rect2(x,18,stride-7,62),page==key or page=="gear" and key=="equipment")
		if page==key:
			tab_button.grab_focus()
		tab_button.add_theme_font_size_override("font_size",17 if not hero else 15)
		x += stride
	button(panel,"?","help",Rect2(866,18,66,62))
	button(panel,"×","resume",Rect2(946,18,66,62))

func subtabs(groups: Dictionary, active: String, prefix: String) -> void:
	var stride := 999.0/groups.size()
	var x := 22.0
	for key: String in groups:
		var b := button(panel,groups[key],prefix+key,Rect2(x,91,stride-8,55),key==active)
		b.add_theme_font_size_override("font_size",17)
		x += stride

func open_book(game: Journey, tab: String, pick: String = "", note: String = "") -> void:
	var switch_job: bool = tab=="craft" and pick in game.workshop.recipes and station!=game.workshop.recipes[pick][1]
	if tab=="craft" and (page!="craft" or switch_job or not pick):
		draft_scope=0
		draft_query=""
	if page != tab or pick == "" or switch_job:
		scroll_y = 0
	elif is_instance_valid(list):
		scroll_y = list.get_parent().scroll_vertical
	if tab=="pack" and (page!="pack" or pick in ["storage","gate"]):
		category = 0
	page = tab
	icons.clear()
	selected = pick
	if page=="craft":
		station = game.workshop.recipes[pick][1] if pick in game.workshop.recipes else "hand"
	book_shell()
	inset = 66 if page in ["gear","craft"] else 0
	if page=="craft":
		var title:=text(panel,Journey.Data.STATIONS[station].title,Rect2(22,89,237,57),19,GOLD)
		title.tooltip_text=Journey.Data.STATIONS[station].purpose
		button(panel,["Все рецепты","Известные","Свитки","Запертые"][draft_scope]+"  ›","draft/filter",Rect2(271,89,206,57)).add_theme_font_size_override("font_size",17)
		search_field=LineEdit.new()
		place(panel,search_field,Vector2.ZERO,Rect2(490,90,361,55))
		search_field.placeholder_text="Название или материал"
		search_field.clear_button_enabled=true
		search_field.max_length=40
		search_field.text=draft_query
		search_field.text_submitted.connect(func(_value:String)->void: command.emit("draft/search"))
		button(panel,"Найти","draft/search",Rect2(862,89,148,57),true)

	if page=="gear":
		subtabs(Journey.Data.GEAR,gear_group,"gear/")
	var paper := Panel.new()
	paper.add_theme_stylebox_override("panel",style(Color("24212e"),20))
	place(panel,paper,Vector2.ZERO,Rect2(394,93+inset,618,403-inset+min(inset,14)))
	var scroll := ScrollContainer.new()
	scroll.follow_focus = true
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	place(panel, scroll, Vector2.ZERO, Rect2(22,93+inset,358,403-inset))
	if page in ["pack","gear"]:
		var grid := GridContainer.new()
		grid.columns = 2
		grid.add_theme_constant_override("h_separation",8)
		grid.add_theme_constant_override("v_separation",8)
		list = grid
	else:
		list = VBoxContainer.new()
	list.add_theme_constant_override("separation", 8)
	scroll.add_child(list)
	scroll.add_child(Swipe.new())
	match page:
		"gear","pack": inventory_page(game)
		"build": construction_page(game)
		"craft": craft_page(game)
		"farm": farm_page(game)
		"fish": fish_page(game)
		"skills": skill_page(game)
	scroll.set_deferred("scroll_vertical", scroll_y)
	if scroll_y == 0 and pick != "":
		for row in list.get_children():
			if row.get_meta("item","") == selected:
				scroll.call_deferred("ensure_control_visible",row)
	if page=="pack":
		button(panel,FILTERS[category],"filter",Rect2(22,505,166,55)).add_theme_font_size_override("font_size",17)
		button(panel,["Порядок","По имени","По числу"][sorting],"sort",Rect2(197,505,174,55)).add_theme_font_size_override("font_size",17)
	var status := text(panel,"",Rect2(390,501,620,62),17,GOLD)
	status.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	status.text = "Дерево   %d      Камень   %d" % [game.inventory.wood, game.inventory.stone]
	if page=="pack":
		game.cargo.sync(game.inventory,game.workshop.tools)
		var c := game.cargo
		button(panel,"Сумки · %d/%d · %.1f кг"%[c.cells.size(),c.slots().size(),c.mass(game.inventory,game.workshop.tools)/1000.0],"cargo",Rect2(390,505,300,55)).add_theme_font_size_override("font_size",17)
		status.position.x = 700
		status.size.x = 310
		status.add_theme_font_size_override("font_size",15)
	if page=="gear":
		status.text = "В руках · "+game.hand_name()
	elif page=="craft":
		status.text = (Journey.Yard.conditions(game,station) if station!="hand" else "Ручная работа") if game.station_ready(station) else Journey.Data.STATIONS[station].missing
	elif page=="skills":
		status.text = "Навыки растут по мере практики"
	if game.guide.active and not game.guide.explaining and page!="pack":
		status.text = game.guide.STEPS[game.guide.step][0]
	if note and (not game.guide.active or note!="Готово"):
		status.text = note

func choices(names: Dictionary) -> void:
	if not names.has(selected):
		selected = names.keys()[0]
	for key: String in names:
		var cell := page in ["pack","gear"]
		var row := button(list, names[key], "pick/" + key, Rect2(), selected == key)
		row.custom_minimum_size = Vector2(162,117) if cell else Vector2(332,66)
		row.add_theme_font_size_override("font_size",15 if cell else 18)
		row.clip_text = true
		if page=="craft":
			row.add_theme_font_size_override("font_size",16)
			row.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
			row.custom_minimum_size.y=74
		row.set_meta("item",key)
		var image := Emblem.new(icons.get(key,key))
		if cell:
			for state in ["normal","hover","pressed","disabled","focus"]:
				row.get_theme_stylebox(state).content_margin_top = 48
			place(row,image,Vector2(0.5,0),Rect2(-22,8,44,44))
		else:
			for state in ["normal","hover","pressed","disabled","focus"]:
				row.get_theme_stylebox(state).content_margin_left = 57
			row.alignment = HORIZONTAL_ALIGNMENT_LEFT
			place(row,image,Vector2(0,0.5),Rect2(9,-20,40,40))

func describe(heading: String, info: String, reserve: int=0) -> void:
	place(panel,Emblem.new(icons.get(selected,selected)),Vector2.ZERO,Rect2(417,109+inset,62,62))
	var title := text(panel,"",Rect2(488,106+inset,506-reserve,62),20 if reserve else 23,GOLD)
	title.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	title.text = heading
	details = text(panel, "", Rect2(415,172+inset,575,145-inset/2.0), 18)
	details.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	details.text = info

func act(title: String, action: String, row: int = 0, col: int = -1, enabled: bool = true) -> Button:
	var box := Rect2(417,333+inset/2.0+row*72,572,64) if col < 0 else Rect2(417+col*293,333+inset/2.0+row*72,279,64)
	var b := button(panel, title, action, box, row == 0 and col < 1)
	b.add_theme_font_size_override("font_size", 19)
	b.disabled = not enabled
	return b

func inventory_page(game: Journey) -> void:
	var names := {}
	var quantities := {}
	for item: String in game.inventory:
		if game.inventory[item]<=0:
			continue
		var group := 1
		if item in ["meat","supper","stew","broth"] or item in game.garden.CROPS or item in game.line.SPECIES:
			group = 2
		elif Journey.Data.gear_group(item):
			group = 3
		if (page=="pack" and category in [0,group]) or (page=="gear" and Journey.Data.gear_group(item)==gear_group):
			quantities[item] = game.inventory[item]
			names[item] = "%s\n%s× %d"%[Journey.ITEMS[item],"В руках  " if item==game.encounter.weapon else "",game.inventory[item]]
	if (page=="pack" and category==0) or (page=="gear" and gear_group=="tools"):
		for item: String in game.workshop.tools:
			var t: Dictionary = game.workshop.tools[item]
			icons[item] = item+":"+str(t.grade)
			names[item] = "%s  %s\n%d / %d"%[Journey.Data.TOOLS[item],["I","II","III"][t.grade],t.left,Journey.Crafting.capacity(t)]
	if sorting:
		var keys := names.keys()
		keys.sort_custom(func(a: String,b: String) -> bool:
			if sorting==2 and quantities.get(a,0)!=quantities.get(b,0):
				return quantities.get(a,0)>quantities.get(b,0)
			return names[a]<names[b])
		var sorted := {}
		for id: String in keys:
			sorted[id] = names[id]
		names = sorted
	if page=="pack" and category==0:
		names.merge({"storage":"Сундук","gate":"Дверь"})
	if names.is_empty():
		selected = ""
		if page=="gear":
			var title: String = Journey.Data.GEAR[gear_group]
			match gear_group:
				"weapons","shields":
					if game.encounter.mode:
						describe(title,"Пока пусто. Создайте предмет и вернитесь сюда для экипировки.")
						act("К верстаку" if gear_group=="shields" else "К кузнице","recipe/"+("shield" if gear_group=="shields" else "dagger"))
					else:
						describe(title,"В этом мире охота отключена. Оружие и щиты недоступны.")
				"tools":
					describe(title,"Соберите ветку и создайте первый инструмент.")
					act("Создать инструмент","recipe/axe0")
				_:
					describe(title,"Создайте первый предмет в мастерской.")
					act("К рецепту","recipe/armor.hood")
			return
		describe("Здесь пока пусто","Смените категорию внизу слева или создайте первый предмет.")
		act("Все предметы","all")
		return
	choices(names)
	for cell: Button in list.get_children():
		var id: String = cell.get_meta("item")
		show_wear(game,cell,id,Rect2(12,107,138,6))
	if selected in Journey.Cargo.BAGS or selected in Journey.Cargo.ARMOR:
		var worn := selected in game.cargo.worn.values()
		var info := Journey.Cargo.properties(selected,1)
		if selected in Journey.Cargo.ARMOR:
			var piece:=Journey.Cargo.record(selected,0,game.cargo.pieces,game.encounter.durability,game.encounter.temper)
			piece.id=selected
			var appraisal:=preload("res://modules/game/appraisal.gd")
			info=appraisal.heading(piece)+"\n"+appraisal.details(game,piece,false)
		var progress := game.skills.rpg
		if selected in progress.GEAR:
			info += "\n%s +1"%progress.STATS[progress.GEAR[selected]][0]
		if selected in Journey.Cargo.BAGS:
			info += "\nЯчеек · %d"%Journey.Cargo.BAGS[selected][1]
			if selected=="bag.creel":
				info += " · рыба, наживка и чешуя"
		if worn:
			info += "\nНадето"
		describe(Journey.ITEMS[selected],info)
		act("Снять" if worn else "Надеть","dress/"+selected,0,0)
		act("Ячейки","cargo",0,1)
		if selected=="shirt":
			act("Обзор героя","break/open",1)
		else:
			act("Изготовить сумку" if selected=="bag.field" else "К рецепту","recipe/"+("bag.pouch" if selected=="bag.field" else selected),1)
	elif selected in Journey.Data.Arsenal.WEAPONS:
		var w: Dictionary = Journey.Data.Arsenal.WEAPONS[selected]
		var life := " · %d/%d · %d%%"%[game.encounter.remaining(selected),Journey.Data.Arsenal.LIFE[selected],game.encounter.temper.get(selected,50)]
		describe(w.name+life,Journey.Data.Arsenal.describe(selected))
		var equipped := game.hand==selected
		act("Убрать из рук" if equipped else "Экипировать","equip/"+("fists" if equipped else selected),0,-1,game.encounter.mode!=0)
		if selected in game.workshop.recipes:act("К рецепту","recipe/"+selected,1,0)
		act("На панель","pin",1,1,game.encounter.mode!=0)
	elif selected in Journey.ITEMS:
		var recipes := PackedStringArray()
		for id: String in game.workshop.recipes:
			if selected in game.workshop.recipes[id][0] and not game.missing_print(id):
				recipes.append(game.workshop.label(id))
		var usage := "В рюкзаке   × %d" % game.inventory[selected]
		if selected=="wood":
			usage += "  ·  Ветки и рубка деревьев"
		elif selected=="stone":
			usage += "  ·  Камень с земли или из валунов"
		if recipes:
			usage += "\nМожно сделать — " + ", ".join(recipes.slice(0,3))
		describe(Journey.ITEMS[selected], usage)
		if selected in game.line.SPECIES:
			act("Кулинария · уха","recipe/soup_"+selected)
			if selected=="perch":
				act("Наживка · ручное создание","recipe/roe",1)
			return
		if selected in ["supper","stew","broth"]:
			act("Съесть   ·   +1 к трём добычам", "eat", 1)
		act("К рецептам", "uses/" + selected if recipes else "tab/craft")
	elif selected in Journey.Data.TOOLS:
		var tool: Dictionary = game.workshop.tools[selected]
		var grade: Dictionary = Journey.Data.GRADES[tool.grade]
		var repair := costs(game.inventory,Journey.Balance.REPAIR[tool.grade])
		describe(Journey.Data.TOOLS[selected], "%s · III уровень максимум\nПрочность %d/%d\nРемонт · %s"%[grade.name,tool.left,Journey.Crafting.capacity(tool),repair])
		act("Убрать из рук" if game.hand==selected else "Экипировать","equip/"+("fists" if game.hand==selected else selected),0,0,tool.left>0)
		act("Починить","repair/"+selected,0,1,tool.left<Journey.Crafting.capacity(tool))
		act("К рецепту","recipe/"+selected+str(mini(2,tool.grade+1)),1,0)
		act("На панель","pin",1,1)
	elif selected == "storage":
		var i := game.site.closest(game.position, ["chest"])
		if i < 0:
			describe("Сундук", "Поставьте сундук и подойдите к нему.")
			return
		describe("Сундук","Содержимое сохраняется без таймера.")
		act("Открыть","chest")
	else:
		var i := game.site.closest(game.position, ["door"])
		describe("Дверь", "Выберите действие рядом с дверью." if i >= 0 else "Подойдите к двери.")
		if i >= 0:
			act("Закрыть" if game.site.parts[i].open else "Открыть", "toggle")

func costs(bag: Dictionary, cost: Dictionary) -> String:
	var line := PackedStringArray()
	for item: String in cost:
		line.append("%s  %d/%d" % [Journey.ITEMS[item], bag.get(item,0), cost[item]])
	return "    ·    ".join(line)

var GROUPS := {
	"Все":Site.PIECES.keys(), "Лагерь":["camp","fire","chest"], "Основания":["base","floor"],
	"Стены":["wall","fence"], "Двери и окна":["door","window"], "Крыши":["roof","post"],
	"Станции":["bench","forge","furnace","lab","press","fire"], "Огород":["hoe"]
}
const PURPOSE := {"press":"В пределах 2,8 м даёт +10% к навыку у станции. Под крышей ещё +5%.","post":"Поддерживает крышу в широком зале.","camp":"Место для сна. Костёр ставится отдельно.","base":"Основа для стен и крыши.","floor":"Настил для дома.","wall":"Закрывает проход.","door":"Открывайте у входа.","window":"Стена с проёмом.","fence":"Ограда участка.","roof":"Сон за 3,5 с. Защита от непогоды. У станции под крышей +5% к навыку.","chest":"24 ячейки. Хранит вещи без срока. Перетащите предмет или выберите две ячейки."}
var build_group := 0

func construction_page(game: Journey) -> void:
	if selected!="" and not selected in GROUPS.values()[build_group]:
		build_group = 0
	button(panel,"‹    "+str(GROUPS.keys()[build_group])+"    ›","group",Rect2(22,505,346,55))
	var names := {}
	for key: String in GROUPS.values()[build_group]:
		names[key] = "Грядка" if key=="hoe" else Site.PIECES[key][0]
	choices(names)
	if selected=="hoe":
		describe("Грядка","Возьмите мотыгу и вскопайте землю под ногами.")
		act("Взять мотыгу" if game.workshop.grade("hoe")>=0 else "Создать мотыгу","equip/hoe" if game.workshop.grade("hoe")>=0 else "recipe/hoe0")
		return
	var extra := "Ровная земля. Сетка 2 м."
	if selected in Site.LOOSE:
		extra = "Сетка или свободное размещение."
	elif selected in ["wall","door","window"]:
		extra = "Край фундамента. Поворот меняет сторону."
	elif selected=="roof":
		extra = "Нужен пол. От стены или стойки до 3 секций по ребру."
	elif selected=="post":
		extra = "Поставьте на пол или фундамент."
	var purpose: String = Journey.Data.STATIONS[selected].purpose if selected in Journey.Data.STATIONS else PURPOSE[selected]
	describe(names[selected], costs(game.inventory, game.build_cost(selected)) + "\n"+purpose+"\n"+extra+"\nРазбор вернёт половину вниз, сначала дерево.")
	act("Выбрать место", "preview")
	var index := game.site.closest(game.position, [selected])
	act("Разобрать ближайший модуль" if index >= 0 else "Нет рядом", "salvage", 1, -1, index >= 0)

func hearth(game: Journey, fire: Dictionary, note: String) -> void:
	var card := dialog("Костёр",512)
	text(card,"Горит" if fire.lit else "Потушен",Rect2(12,78,440,42),24,GOLD)
	text(card,"Топливо · %d с     Дерево × %d"%[ceili(fire.fuel),game.inventory.wood],Rect2(12,120,440,44),20)
	button(card,"Добавить дрова · 1 дерево","fire/fuel",Rect2(24,175,416,64))
	button(card,"Потушить" if fire.lit else "Разжечь","fire/out" if fire.lit else "fire/light",Rect2(24,250,416,64),true).disabled = fire.fuel<=0
	button(card,"Готовить","fire/cook",Rect2(24,326,204,62)).disabled = not fire.lit
	button(card,"Выйти","resume",Rect2(236,326,204,62))
	text(card,note if note else ("Согревает и позволяет готовить" if fire.lit else "Добавьте дрова и разожгите огонь"),Rect2(10,400,444,72),18,GOLD)
	button(frame,"?","help",Rect2(-96,22,64,64),false,Vector2.RIGHT)

func place_mode(kind: String) -> void:
	clear()
	button(frame,"?","help",Rect2(-96,22,64,64),false,Vector2.RIGHT)
	details = text(frame, "", Rect2(-360,16,720,80), 20, CREAM, Vector2(0.5,0))
	details.add_theme_stylebox_override("normal", style(GLASS))
	var edge := Vector2(0.5,1)
	button(frame,"Выбор","choose",Rect2(-468,-96,124,67),false,edge)
	button(frame, "Выйти", "cancel", Rect2(324,-96,144,67), false, edge)
	button(frame, "Поворот", "rotate", Rect2(-332,-96,152,67), false, edge)
	mode = button(frame, "Сетка", "snap", Rect2(-168,-96,168,67), false, edge)
	mode.disabled = not kind in Site.LOOSE
	primary = button(frame, "Поставить", "confirm", Rect2(12,-96,300,67), true, edge)

func craft_page(game: Journey) -> void:
	var shop := game.workshop
	var names := {}
	var job: Dictionary = Journey.Data.STATIONS[station]
	for key: String in shop.recipes:
		var r: Array = shop.recipes[key]
		if r[1]!=station:
			continue
		var scroll:=game.missing_print(key)
		var development:=key in Journey.Crafting.Schools.NODES and not game.skills.rpg.rank(key)
		var learnable:=scroll and not Journey.Data.Folio.requirement(game,key)
		if draft_scope==1 and (scroll or development):continue
		if draft_scope==2 and not learnable:continue
		if draft_scope==3 and not (development or scroll and not learnable):continue
		if scroll:
			var page_data:Array=Journey.Data.Folio.SHEETS[key]
			var title:String="Секрет · "+str(page_data[2]) if page_data[4]>=3 else page_data[1]
			if draft_query and title.findn(draft_query)<0:continue
			names[key]="◇ "+title
			icons[key]=page_data[0]
			continue
		var results:String=shop.label(key)+" "+Journey.Cargo.label(r[2])+" "+costs(game.inventory,r[0])
		if draft_query and results.findn(draft_query)<0:continue
		icons[key] = r[2]+(":"+str(r[4]) if r.size()==5 else "")
		names[key] = ("▶ " if key in game.jobs else "")+shop.label(key)
		if key in ["brew_edge","brew_river"] or (r.size()!=5 and r[2] not in Journey.Data.Arsenal.LIFE and station!="lab"):
			names[key] += " · "+str(Journey.ITEMS[r[0].keys()[0]])
	if names.is_empty():
		selected = ""
		describe(job.title,"Не найдено. Выберите другой фильтр или очистите строку и нажмите «Найти».")
		return
	choices(names)
	if game.missing_print(selected):
		var data:Array=Journey.Data.Folio.SHEETS[selected]
		describe("Секретная рукопись" if data[4]>=3 else data[1],Journey.Data.Folio.page(game,selected))
		act("Открыть сумку" if game.inventory.get(data[0],0) else "Нужно найти свиток","cargo",0,-1,game.inventory.get(data[0],0)>0)
		return
	var recipe: Array = shop.recipes[selected]
	var result: String = recipe[2]
	var info: String = job.at+"  ·  "+game.work_label(selected)+"\n"+("Материалы в заготовке №%d"%game.jobs[selected].serial if selected in game.jobs else costs(game.inventory,recipe[0]))
	var offset := 0
	for ingredient: String in recipe[0]:
		place(panel,Emblem.new(ingredient),Vector2.ZERO,Rect2(945-offset,179,37,37))
		offset += 42
	if recipe.size()==5:
		var grade: Dictionary = Journey.Data.GRADES[recipe[4]]
		info += "\n%s  ·  Прочность до %d" % [grade.name,grade.uses]
		if shop.tools.has(result) and shop.tools[result].grade<recipe[4]:
			info += "  ·  прежний в запас"
	elif result in Journey.Data.Arsenal.LIFE:
		var weapon: Dictionary = Journey.Data.Arsenal.WEAPONS[result]
		info += "\nУрон %d  ·  %.2f м  ·  Прочность %d"%[weapon.damage,weapon.reach,Journey.Data.Arsenal.LIFE[result]]
	if station=="lab":
		info+="\n"+game.elixirs.describe(result)
	var preview:=game.make_order(selected,false,false).preview()
	if preview:info+="\n"+preview
	if selected in ["steel","heartwood"]:
		info+="\nНиже 85% выйдет "+("слиток железа" if selected=="steel" else "обычная рукоять")
	var heading := shop.label(selected)
	if selected in Journey.Data.Folio.SHEETS:
		heading+=" → "+Journey.Cargo.label(result)+" ×"+str(recipe[3])
		if station!="lab":info+="\n"+Journey.Data.Folio.SHEETS[selected][5]
	var rarity := Journey.Data.rarity(result,int(recipe[4]) if recipe.size()==5 else 0)
	describe(heading+" · "+Journey.Data.RARITY[rarity],info,offset+12)
	var body_size:=details.get_theme_font("font").get_multiline_string_size(info,HORIZONTAL_ALIGNMENT_LEFT,545,18)
	if body_size.y>96:
		var sc:=ScrollContainer.new()
		place(panel,sc,Vector2.ZERO,Rect2(415,172+inset,575,116))
		sc.horizontal_scroll_mode=ScrollContainer.SCROLL_MODE_DISABLED
		details.reparent(sc,false)
		details.custom_minimum_size=Vector2(545,body_size.y+10)
		details.vertical_alignment=VERTICAL_ALIGNMENT_TOP
		details.horizontal_alignment=HORIZONTAL_ALIGNMENT_LEFT
		sc.add_child(Swipe.new())
	var reason := game.craft_problem(selected)
	var verb := "К заготовке" if selected in game.jobs else str(job.verb)
	act(verb if reason=="" else reason,"craft",0,-1,reason=="")
	var offer := Journey.Yard.repair_offer(game,station)
	if offer:
		act("Ремонт · %s · %d монет"%[Journey.Data.TOOLS[offer.id],offer.fee],"workshop_repair/"+offer.id,1)
	elif not game.station_ready(station):
		if station=="fire" and game.site.closest(game.position,["fire"])>=0:
			act("К костру","hearth",1)
		else:
			act("Стройка · "+str(Site.PIECES[station][0]),"station_build/"+station,1)
	elif reason and not Journey.Yard.supplies(game,selected,false):
		act("Взять недостающее из сундука","workshop_supply",1)
	elif result in game.equipment():
		act("Снаряжение · "+str(Journey.Data.TOOLS.get(result,Journey.ITEMS.get(result,""))),"gear_item/"+result,1)
	else:
		act("Рюкзак","tab/pack",1)

func farm_page(game: Journey) -> void:
	var garden := game.garden
	var names := {}
	for key: String in garden.CROPS:
		names[key] = "%s  ·  семян %d" % [Journey.ITEMS[key],garden.seeds[key]]
	choices(names)
	var i := garden.index(game.position)
	var traits := {"wheat":"Любит солнце, требует мало воды.", "berry":"Растёт и в сумерках, часто просит пить.", "radish":"Быстро созревает на солнце."}
	if i < 0:
		describe("Под ногами", "На ровной земле вскопайте грядку мотыгой.\nДождь насыщает почву, у берега полив нужен реже.\n" + traits[selected])
		if game.guide.active:
			act("Вернуться на участок","resume")
		else:
			act("Вскопать","farm/till")
		act("Рецепт мотыги", "recipe/hoe0", 1)
		return
	var plot := garden.plots[i]
	var label: String = "Грядка" if plot.crop == "" else Journey.ITEMS[plot.crop]
	var info := "Влажность %d%%    ·    Рост %d%%" % [plot.water * 100,plot.growth * 100]
	if plot.crop!="":
		icons[selected] = plot.crop
		info += "\nСтадия %d/4  ·  урожай %d  ·  семян 2"%[garden.stage(plot),garden.yield_size(plot)]
	info += "\n" + str(traits[selected if plot.crop == "" else plot.crop])
	describe(label, info + "\nВернитесь в мир, чтобы время шло.")
	if plot.crop == "":
		act("Посадить  ·  " + str(Journey.ITEMS[selected]), "farm/sow")
		act("Убрать лопатой", "farm/dig", 1)
	else:
		act("Полить", "farm/water", 0, -1, plot.water < 0.95)
		act("Собрать урожай", "farm/harvest", 1, -1, plot.growth >= 1)

func fish_page(game: Journey) -> void:
	var line := game.line
	var names := {"cast":"Заброс"}
	for key: String in line.SPECIES:
		names[key] = "%s   ×%d" % [Journey.ITEMS[key],game.inventory.get(key,0)]
	choices(names)
	if selected != "cast":
		var fish: Array = line.SPECIES[selected]
		var best := "Рекорд · %d см"%line.record[selected] if selected in line.record else "Сведений об улове нет"
		describe(fish[0], "%s  ·  %s\n%s. %s\nДля ухи подойдите к костру." % [fish[1],line.HABITATS[selected],line.HABITS[selected].capitalize(),best])
		act("Кулинария · уха", "recipe/soup_"+selected)
		return
	var water := "Подойдите к воде"
	if line.near_water(game.island, game.position):
		water = line.place_name()
	describe(water, "Верх · кефаль и лунник. Толща · окунь. Дно · форель. Кефаль любит ягоды. Без наживки клюёт редко. За крупную рыбу без рывков получите чешую для масла.\n"+line.retrieve_hint())
	act("Без наживки", "cast/plain", 0, 0)
	act("С наживкой   ×%d" % game.inventory.get("bait",0), "cast/bait", 0, 1, game.inventory.get("bait",0)>0)
	act("Ягода   ×%d"%game.inventory.get("berry",0),"cast/berry",1,0,game.inventory.get("berry",0)>0)
	act("Блесна   ×%d"%game.inventory.get("spinner",0),"cast/spinner",1,1,game.inventory.get("spinner",0)>0)
	act("Сделать удочку или приманку", "tab/craft", 2)

var rod_meter: Reel.Meter
var cast_button: Button
var cast_bait := false
var cast_rig := "plain"

func fishing(line: Journey.Angling, aiming: bool=false) -> void:
	clear()
	reeling = false
	gauge = Reel.new()
	gauge.line = line
	gauge.aim = aiming
	gauge.mouse_filter = MOUSE_FILTER_IGNORE
	place(frame,gauge,Vector2.ZERO,Rect2(Vector2.ZERO,frame.size))
	var bar := Panel.new()
	bar.add_theme_stylebox_override("panel",style(GLASS,22))
	place(frame,bar,Vector2(0.5,1),Rect2(-345,-147 if aiming else -203,690,134 if aiming else 190))
	details = text(bar,"",Rect2(10,4,670,51),19)
	details.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	if aiming:
		button(bar,"Назад","back",Rect2(17,58,130,62))
		button(bar,line.LAYERS[line.layer],"water_layer",Rect2(155,58,224,62))
		cast_button = button(bar,"Забросить","send_line",Rect2(387,58,285,62),true)
		return
	rod_meter = Reel.Meter.new()
	rod_meter.line = line
	place(bar,rod_meter,Vector2.ZERO,Rect2(38,55,614,50))
	var end := line.phase=="landed"
	button(bar,"Отпустить" if end else "Смотать","release_fish" if end else "stop_fishing",Rect2(18,114,158,64))
	gauge.pull = button(bar,"Взять улов","keep_fish",Rect2(190,114,482,64),true)
	gauge.hook = button(bar,"Подсечь","set_hook",Rect2(190,114,482,64),true)
	gauge.left = button(bar,"◀","",Rect2(190,114,97,64))
	gauge.right = button(bar,"▶","",Rect2(575,114,97,64))
	gauge.reel_button = button(bar,"Подмотка · Пробел","",Rect2(300,114,262,64),true)
	for b in [gauge.left,gauge.right,gauge.reel_button]:
		b.focus_mode = FOCUS_NONE
	gauge.reel_button.button_down.connect(func() -> void: reeling = true)
	gauge.reel_button.button_up.connect(func() -> void: reeling = false)
	gauge.left.button_down.connect(func() -> void: gauge.press_left = true)
	gauge.left.button_up.connect(func() -> void: gauge.press_left = false)
	gauge.right.button_down.connect(func() -> void: gauge.press_right = true)
	gauge.right.button_up.connect(func() -> void: gauge.press_right = false)
	details.text = gauge.update_state()

func skill_page(game: Journey) -> void:
	var skills := game.skills
	var names := {}
	for key: String in skills.SKILLS:
		names[key] = "%s   ·   %d" % [skills.SKILLS[key][0],skills.level(key)]
	choices(names)
	describe(names[selected], "%s\nСейчас   %s\nСледующий уровень   %s"%[skills.SKILLS[selected][1],skills.benefit(selected),skills.benefit(selected,1)])
	var level := skills.level(selected)
	var base := skills.floor_xp(selected)
	var bar := ProgressBar.new()
	bar.max_value = skills.next(selected) - base
	bar.value = skills.xp[selected] - base
	bar.show_percentage = false
	bar.add_theme_stylebox_override("fill",style(GOLD,8))
	bar.add_theme_stylebox_override("background",style(Color("413352"),8))
	place(panel,bar,Vector2.ZERO,Rect2(438,350,530,20))
	text(panel,"Опыт   %d / %d" % [bar.value,bar.max_value], Rect2(432,383,540,60),21,GOLD)

func jobs_menu() -> void:
	var card := dialog("Журнал занятий",570)
	for i in Journey.Data.STATIONS.size():
		var key: String = Journey.Data.STATIONS.keys()[i]
		var job: Dictionary = Journey.Data.STATIONS[key]
		var entry := button(card,job.title,"station/"+key,Rect2(22,74+i*58,420,53),i==0)
		entry.add_theme_font_size_override("font_size",19)
		place(entry,Emblem.new("axe" if key=="hand" else key),Vector2.ZERO,Rect2(13,5,44,44))
	button(card,"Огород","tab/farm",Rect2(22,426,206,58))
	button(card,"Рыбалка","tab/fish",Rect2(236,426,206,58))
	button(card,"Справочник","help",Rect2(22,492,204,60))
	button(card,"Закрыть","back",Rect2(236,492,206,60))
