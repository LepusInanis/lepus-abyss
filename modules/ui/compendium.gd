extends "res://modules/ui/world_menu.gd"

const Encyclopedia := preload("res://modules/game/encyclopedia.gd")
var library: Encyclopedia
var shade_help: ColorRect
var card_help: Panel
var query: LineEdit
var topic: Button
var results: ScrollContainer
var article: Control
var group := 0
var current := ""

func help_key(where: String, kind: String) -> String:
	match where:
		"visit","kitchen": return "inn"
		"break": return "progression" if page=="talents" else "survival" if page in ["stats","effects"] else "hero"
		"rest": return "survival"
		"fish": return "cast"
		"cargo": return "equipment"
		"loot": return "pickup"
		"fire": return "build/fire"
		"place": return "build/"+kind
		"pack":
			match page:
				"build": return "tool/hoe" if selected=="hoe" else "build/"+selected
				"craft": return "recipe/"+selected
				"farm": return "plant/"+selected
				"fish": return "cast" if selected=="cast" else "fish/"+selected
				"skills": return "skill/"+selected
				"gear","pack":
					if page=="gear" and not selected:
						return "equipment"
					if selected in Journey.Data.Arsenal.WEAPONS:
						return "arms/"+selected
					if selected in Journey.Data.TOOLS:
						return "tool/"+selected
					if selected in Journey.ITEMS:
						return "item/"+selected
					return {"camp":"camp","storage":"build/chest","gate":"build/door"}.get(selected,"controls")
	return "controls"

func show_help(game: Journey, where: String, kind: String) -> void:
	library = Encyclopedia.new(game)
	group = 0
	current = help_key(where,kind)
	frame.hide()
	shade_help = ColorRect.new()
	add_child(shade_help)
	shade_help.color = Color("120f19bc")
	shade_help.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	card_help = Panel.new()
	card_help.add_theme_stylebox_override("panel",style(DARK,22))
	place(shade_help,card_help,Vector2(0.5,0.5),Rect2(-502,-280,1004,560))
	text(card_help,"Энциклопедия",Rect2(20,14,340,56),28,GOLD)
	button(card_help,"×","back",Rect2(920,12,64,60))
	query = LineEdit.new()
	query.placeholder_text = "Поиск по названию и тексту"
	query.clear_button_enabled = true
	query.max_length = 64
	query.add_theme_font_size_override("font_size",19)
	query.add_theme_stylebox_override("normal",style(Color("302f39")))
	place(card_help,query,Vector2.ZERO,Rect2(380,16,514,54))
	topic = button(card_help,"…","group",Rect2(22,84,332,54))
	query.text_changed.connect(func(_term: String) -> void: show_results(""))
	show_results(current)

func show_results(pick: String) -> void:
	topic.text = "‹   "+library.groups[group]+"   ›"
	if results:
		results.hide()
		results.queue_free()
	results = ScrollContainer.new()
	results.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	place(card_help,results,Vector2.ZERO,Rect2(22,153,348,385))
	var rows := VBoxContainer.new()
	rows.add_theme_constant_override("separation",6)
	results.add_child(rows)
	results.add_child(Swipe.new())
	var ids := library.search(query.text,group)
	if pick not in ids:
		pick = "" if ids.is_empty() else ids[0]
	for id in ids:
		var data: Dictionary = library.entries[id]
		var row := button(rows,data.title,"article/"+id,Rect2(),id==pick)
		row.custom_minimum_size = Vector2(322,58)
		row.add_theme_font_size_override("font_size",17)
		row.clip_text = true
		if pick==id:
			results.call_deferred("ensure_control_visible",row)
	show_article(pick)

func show_article(id: String) -> void:
	current = id
	if article:
		article.hide()
		article.queue_free()
	article = Panel.new()
	article.add_theme_stylebox_override("panel",style(Color("24212e")))
	place(card_help,article,Vector2.ZERO,Rect2(382,85,598,453))
	if id=="":
		text(article,"Нет совпадений",Rect2(18,100,562,100))
		return
	var item: Dictionary = library.entries[id]
	place(article,Emblem.new(item.icon),Vector2.ZERO,Rect2(22,18,76,76))
	text(article,item.group,Rect2(100,14,470,30),18,Color("cfb7ff"))
	var title := text(article,"",Rect2(104,43,470,58),24,GOLD)
	title.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	title.text = item.title
	var body := RichTextLabel.new()
	body.add_theme_font_size_override("normal_font_size",20)
	body.add_theme_color_override("default_color",CREAM)
	body.text = item.body
	place(article,body,Vector2.ZERO,Rect2(30,119,350 if item.has("map") else 538,173))
	if item.has("map"):
		for i in 9:
			var known := (int(item.map) & (1<<i))!=0
			var tile := ColorRect.new()
			tile.color = GOLD if known else Color("433954")
			place(article,tile,Vector2.ZERO,Rect2(394+56*(i%3),118+56*floori(i/3.0),52,52))
	body.add_child(Swipe.new())
	var y := 304
	for link: String in item.links.slice(0,2):
		var related: Dictionary = library.entries[link]
		var b := button(article,"→   "+related.group+"   ·   "+related.title,"related/"+link,Rect2(22,y,554,59))
		b.add_theme_font_size_override("font_size",18)
		y += 70

func navigate(action: String) -> void:
	match action.get_slice("/",0):
		"group":
			group = (group+1)%library.groups.size()
			show_results("")
		"article":
			show_results(action.trim_prefix("article/"))
		"related":
			query.text = ""
			group = 0
			show_results(action.trim_prefix("related/"))

func close_help() -> void:
	shade_help.hide()
	shade_help.queue_free()
	article = null
	results = null
	library = null
	frame.show()
