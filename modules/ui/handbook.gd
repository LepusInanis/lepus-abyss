extends "res://modules/ui/interface.gd"

const Site := Journey.Settlement
const Reel := preload("res://modules/ui/reel.gd")
var gauge: Reel
var reeling := false
var page := "pack"
var selected := ""
var scroll_y := 0
var list: VBoxContainer
var panel: Panel
var details: Label
var primary: Button
var mode: Button
var tabs := {"pack":"Рюкзак", "build":"Стройка", "craft":"Ремесло", "farm":"Огород", "fish":"Рыбалка", "skills":"Навыки"}

func open_book(game: Journey, tab: String, pick: String = "", note: String = "") -> void:
	if page != tab or pick == "":
		scroll_y = 0
	elif is_instance_valid(list):
		scroll_y = list.get_parent().scroll_vertical
	page = tab
	selected = pick
	clear()
	var shade := ColorRect.new()
	shade.color = Color("071d2e90")
	add_child(shade)
	move_child(shade, 0)
	shade.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	panel = Panel.new()
	panel.add_theme_stylebox_override("panel", style(DARK, 24))
	place(frame, panel, Vector2(0.5,0.5), Rect2(-487,-274,974,548))
	var x := 22
	for key: String in tabs:
		var tab_button := button(panel, tabs[key], "tab/" + key, Rect2(x,18,132,62), page == key)
		tab_button.add_theme_font_size_override("font_size", 18)
		x += 139
	button(panel, "×", "resume", Rect2(887,18,66,62))
	var scroll := ScrollContainer.new()
	scroll.follow_focus = true
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	place(panel, scroll, Vector2.ZERO, Rect2(22,93,342,388))
	list = VBoxContainer.new()
	list.add_theme_constant_override("separation", 8)
	scroll.add_child(list)
	scroll.add_child(Swipe.new())
	match page:
		"pack": inventory_page(game)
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
	var status := text(panel, note if note else "Дерево   %d      Камень   %d" % [game.inventory.wood, game.inventory.stone], Rect2(15,489,944,44), 19, GOLD)
	status.clip_text = true

func choices(names: Dictionary) -> void:
	if not names.has(selected):
		selected = names.keys()[0]
	for key: String in names:
		var row := button(list, names[key], "pick/" + key, Rect2(), selected == key)
		row.custom_minimum_size = Vector2(313,64)
		row.add_theme_font_size_override("font_size", 20)
		row.clip_text = true
		row.set_meta("item",key)

func describe(heading: String, info: String) -> void:
	text(panel, heading, Rect2(385,96,558,52), 27, GOLD)
	details = text(panel, "", Rect2(390,153,548,157), 19)
	details.clip_text = true
	details.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	details.text = info

func act(title: String, action: String, row: int = 0, col: int = -1, enabled: bool = true) -> Button:
	var box := Rect2(395,321+row*76,535,63) if col < 0 else Rect2(395+col*272,321+row*76,263,63)
	var b := button(panel, title, action, box, row == 0 and col < 1)
	b.add_theme_font_size_override("font_size", 19)
	b.disabled = not enabled
	return b

func inventory_page(game: Journey) -> void:
	var names := {"camp":"Лагерь", "storage":"Сундук", "gate":"Дверь"}
	for item: String in game.inventory:
		if game.inventory[item] > 0:
			names[item] = "%s  ×%d" % [Journey.ITEMS[item],game.inventory[item]]
	for item: String in game.workshop.tools:
		names[item] = "%s  ·  %d" % [Journey.Data.TOOLS[item],game.workshop.tools[item].left]
	if game.encounter.mode:
		names.fists = "Кулаки"
	choices(names)
	if selected in Journey.Data.Arsenal.WEAPONS:
		var w: Dictionary = Journey.Data.Arsenal.WEAPONS[selected]
		describe(w.name,Journey.Data.Arsenal.describe(selected))
		var equipped := game.encounter.weapon==selected
		act("В руках" if equipped else "Экипировать","equip/"+selected,0,-1,not equipped and game.encounter.mode!=0)
	elif selected == "camp":
		describe("Лагерь", "2 дерева  ·  1 камень\nПалатка и тёплый свет костра.\nМесто выбирается рядом с вами.")
		act("Поставить лагерь", "camp")
		act("Модульное строительство", "tab/build", 1)
	elif selected in Journey.ITEMS:
		var recipes := PackedStringArray()
		for id: String in game.workshop.recipes:
			if selected in game.workshop.recipes[id][0]:
				recipes.append(game.workshop.label(id))
		var usage := "В рюкзаке   × %d" % game.inventory[selected]
		if recipes:
			usage += "\n\nМожно сделать — " + ", ".join(recipes.slice(0,3))
		describe(Journey.ITEMS[selected], usage)
		if selected in ["supper","stew"]:
			act("Съесть   ·   +1 к трём добычам", "eat", 1)
		act("К рецептам", "uses/" + selected if recipes else "tab/craft")
	elif selected in Journey.Data.TOOLS:
		var tool: Dictionary = game.workshop.tools[selected]
		var grade: Dictionary = Journey.Data.GRADES[tool.grade]
		describe(Journey.Data.TOOLS[selected], "Класс %d  ·  %s\nПрочность %d/%d\nПрименяется автоматически." % [tool.grade+1, grade.name, tool.left, grade.uses])
		act("К рецептам", "tab/craft")
	elif selected == "storage":
		var i := game.site.closest(game.position, ["chest"])
		if i < 0:
			describe("Сундук", "Поставьте сундук и подойдите к нему.")
			return
		var stock: Dictionary = game.site.parts[i].stock
		describe("Ближайший сундук", "Дерево   %d     Камень   %d" % [stock.get("wood",0), stock.get("stone",0)])
		act("Положить дерево", "put/wood", 0, 0)
		act("Положить камень", "put/stone", 0, 1)
		act("Забрать дерево", "take/wood", 1, 0)
		act("Забрать камень", "take/stone", 1, 1)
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

func construction_page(game: Journey) -> void:
	var names := {}
	for key: String in Site.PIECES:
		names[key] = Site.PIECES[key][0]
	choices(names)
	var extra := "Совмещается с сеткой 2 м."
	if selected in Site.LOOSE:
		extra = "Можно отключить привязку к сетке."
	if selected == "roof":
		extra = "Нужны основание и стена."
	describe(names[selected], costs(game.inventory, Site.PIECES[selected][1]) + "\n" + extra + "\nДемонтаж возвращает половину с округлением вниз.")
	act("Выбрать место", "preview")
	var index := game.site.closest(game.position, [selected])
	act("Разобрать ближайший модуль" if index >= 0 else "Нет рядом", "salvage", 1, -1, index >= 0)

func place_mode(kind: String) -> void:
	clear()
	details = text(frame, "", Rect2(-340,24,680,62), 20, CREAM, Vector2(0.5,0))
	details.add_theme_stylebox_override("normal", style(GLASS))
	var edge := Vector2(0.5,1)
	button(frame, "Назад", "cancel", Rect2(-394,-96,144,67), false, edge)
	button(frame, "Поворот", "rotate", Rect2(-238,-96,165,67), false, edge)
	mode = button(frame, "Сетка", "snap", Rect2(-61,-96,176,67), false, edge)
	mode.disabled = not kind in Site.LOOSE
	primary = button(frame, "Поставить", "confirm", Rect2(127,-96,267,67), true, edge)

func craft_page(game: Journey) -> void:
	var shop := game.workshop
	var names := {}
	for key: String in shop.recipes:
		if shop.recipes[key].size() == 5:
			names[key] = shop.label(key)
	for key: String in shop.recipes:
		if key in Journey.Data.Arsenal.WEAPONS and not game.encounter.mode:
			continue
		if not names.has(key):
			names[key] = shop.label(key) + "  ·  " + str(Journey.ITEMS[shop.recipes[key][0].keys()[0]])
	choices(names)
	var recipe: Array = shop.recipes[selected]
	var info := costs(game.inventory, recipe[0]) + "\n" + str(Journey.Data.STATIONS[recipe[1]])
	if recipe.size() == 5:
		var grade: Dictionary = Journey.Data.GRADES[recipe[4]]
		info += "\n%s  ·  Прочность %d" % [grade.name,grade.uses]
		if shop.tools.has(recipe[2]) and shop.grade(recipe[2]) < recipe[4]:
			info += "\nЗаменит старый инструмент"
	describe(names[selected], info)
	var reason := shop.problem(selected,game.inventory,game.by_bench(),game.by_fire())
	act("Создать" if reason == "" else reason, "craft", 0, -1, reason == "")
	act("Рюкзак", "tab/pack", 1)

func farm_page(game: Journey) -> void:
	var garden := game.garden
	var names := {}
	for key: String in garden.CROPS:
		names[key] = "%s  ·  семян %d" % [Journey.ITEMS[key],garden.seeds[key]]
	choices(names)
	var i := garden.index(game.position)
	var traits := {"wheat":"Любит солнце, требует мало воды.", "berry":"Растёт и в сумерках, часто просит пить.", "radish":"Быстро созревает на солнце."}
	if i < 0:
		describe("Под ногами", "На ровной земле вскопайте грядку мотыгой.\nРядом с водой влага уходит медленнее.\n" + traits[selected])
		act("Вскопать", "farm/till")
		act("Ремесло", "tab/craft", 1)
		return
	var plot := garden.plots[i]
	var label: String = "Грядка" if plot.crop == "" else Journey.ITEMS[plot.crop]
	var info := "Влажность %d%%    ·    Рост %d%%" % [plot.water * 100,plot.growth * 100]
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
		describe(fish[0], "%s\nЦенность   %d\nДля ухи подойдите к костру." % [fish[1],fish[2]])
		act("К рецептам", "tab/craft")
		return
	var water := "Подойдите к воде"
	if line.near_water(game.island, game.position):
		water = "Залив" if line.gulf else "Открытый берег"
	describe(water, "Зажимайте и отпускайте кнопку, чтобы удерживать метку в зелёной зоне. Красная зона опасна. Ночью встречается лунник. Наживка повышает шанс.")
	act("Без наживки", "cast/plain", 0, 0)
	act("С наживкой   ×%d" % game.inventory.get("bait",0), "cast/bait", 0, 1, game.inventory.get("bait",0)>0)
	act("Сделать удочку или наживку", "tab/craft", 1)

func fishing(line: Journey.Angling) -> void:
	clear()
	reeling = false
	var bar := Panel.new()
	bar.add_theme_stylebox_override("panel", style(GLASS,24))
	place(frame,bar,Vector2(0.5,1),Rect2(-302,-250,604,226))
	details = text(bar, "Держите метку в зелёной зоне",Rect2(0,8,604,52),21)
	gauge = Reel.new()
	gauge.line = line
	place(bar,gauge,Vector2.ZERO,Rect2(32,66,540,60))
	var hold := button(bar,"Тянуть   ·   Пробел","",Rect2(210,140,362,64),true)
	hold.focus_mode = FOCUS_NONE
	hold.button_down.connect(func() -> void: reeling = true)
	hold.button_up.connect(func() -> void: reeling = false)
	button(bar,"Завершить","stop_fishing",Rect2(32,140,164,64))

func skill_page(game: Journey) -> void:
	var skills := game.skills
	var names := {}
	for key: String in skills.SKILLS:
		names[key] = "%s   ·   %d" % [skills.SKILLS[key][0],skills.level(key)]
	choices(names)
	describe(names[selected], skills.SKILLS[selected][1])
	var level := skills.level(selected)
	var base := 10 * (level-1) * (level-1)
	var bar := ProgressBar.new()
	bar.max_value = skills.next(selected) - base
	bar.value = skills.xp[selected] - base
	bar.show_percentage = false
	bar.add_theme_stylebox_override("fill",style(GOLD,8))
	bar.add_theme_stylebox_override("background",style(Color("30505c"),8))
	place(panel,bar,Vector2.ZERO,Rect2(408,342,520,18))
	text(panel,"Опыт   %d / %d" % [bar.value,bar.max_value], Rect2(395,375,535,60),21,GOLD)
