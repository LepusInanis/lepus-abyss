extends "res://modules/ui/compendium.gd"

const LOOK_NAMES := [
	["Путник","Фермер","Шахтёр","Рыболов","Бездна"],
	["Снежный","Кремовый","Пепельный","Ореховый","Какао","Чернильный","Сумерки"],
	["Прямые","Висячие","Раздвоенные"]
]

func profile(look: Array) -> void:
	clear()
	var card := Panel.new()
	card.add_theme_stylebox_override("panel",style(GLASS,24))
	place(frame,card,Vector2(1,0.5),Rect2(-474,-240,448,480))
	button(frame,"?","help",Rect2(28,28,64,64))
	text(card,"Путник",Rect2(16,18,416,52),30,GOLD)
	for i in 3:
		var prefix: String = ["Наряд","Мех","Уши"][i]
		button(card,prefix+"    ‹   "+LOOK_NAMES[i][look[i]]+"   ›","look/"+str(i),Rect2(24,88+78*i,400,64))
	button(card,"Сохранить","look/apply",Rect2(24,372,204,68),true)
	button(card,"Отмена","back",Rect2(240,372,184,68))

func break_menu(game: Journey, note: String, section: String="stats") -> void:
	page = section
	selected = ""
	book_shell()
	var v := game.vitals
	var card := Control.new()
	card.mouse_filter = Control.MOUSE_FILTER_IGNORE
	place(panel,card,Vector2.ZERO,Rect2(90,12,856,550))
	match page:
		"talents":
			progression(game,"tree",note)
			return
		"statistics":
			var counts := {"Работа инструментом":game.uses,"Забросы":game.line.casts,"Посещённые участки":game.skills.visited.size(),"Изученные виды":game.observed.size(),"Рекорд числа построек":game.skills.record}
			var y := 120
			for name_id: String in counts:
				text(card,name_id,Rect2(70,y,490,60),22)
				text(card,str(counts[name_id]),Rect2(590,y,174,60),24,GOLD)
				y += 72
			return
		"effects":
			var effects := PackedStringArray()
			if game.meals:
				effects.append("Сытость  ·  +1 к добыче ещё %d раз"%game.meals)
			if game.encounter.grace>0:
				effects.append("Защита  ·  %d с"%ceili(game.encounter.grace))
			if game.sheltered():
				effects.append("Укрытие  ·  доступен сон")
			if game.by_fire():
				effects.append("Тепло костра")
			text(card,"Действующие эффекты",Rect2(20,110,816,72),26,GOLD)
			text(card,"\n\n".join(effects) if effects else "Сейчас эффектов нет",Rect2(20,182,816,308),21)
			return
	var r := game.skills.rpg
	var who := text(card,"%s   ·   %s   ·   Ур. %d   ·   %d / %d опыта"%[game.identity.hero_name,VDRaces.get_def(StringName(game.identity.race)).name,r.level(),r.experience,20*r.level()*r.level()],Rect2(4,70,850,42),19,GOLD)
	who.clip_text = true
	var metrics := PackedStringArray()
	for id in ["strength","agility","endurance","vitality"]:
		metrics.append(r.STATS[id][0]+" +"+str(r.spent.get(id,0)))
	text(card,"    ".join(metrics),Rect2(2,112,850,33),16)
	var labels := ["Здоровье","Выносливость","Сытость","Запас воды","Бодрость"]
	var values := [v.health,v.stamina,v.food,v.water,100-v.fatigue]
	for i in 5:
		var y := 150+i*43
		var value: float = values[i]
		text(card,labels[i],Rect2(22,y,200,42),19)
		var bar := ProgressBar.new()
		bar.value = value
		bar.show_percentage = false
		bar.add_theme_stylebox_override("background",style(Color("302940"),9))
		bar.add_theme_stylebox_override("fill",style(Color("69d8b1") if value>25 else GOLD,9))
		place(card,bar,Vector2.ZERO,Rect2(222,y+12,132,18))
		text(card,str(roundi(value)),Rect2(355,y,62,42),18)
	text(card,"Температура   %d °C" % roundi(v.temperature),Rect2(20,365,386,42),20,GOLD)
	text(card,v.MODES[v.mode]+" · "+game.encounter.MODES[game.encounter.mode],Rect2(432,149,396,42),17,GOLD)
	button(card,"Выпить воды у берега","break/water",Rect2(432,196,396,51))
	button(card,"Перекусить","break/eat",Rect2(432,254,396,51))
	button(card,"Отдохнуть","break/rest",Rect2(432,312,396,51))
	button(card,"Поспать" if game.sheltered() else "Сон · лагерь или огонь","break/sleep",Rect2(432,370,396,51))
	var visit := button(card,"В трактир","visit",Rect2(16,480,194,56))
	var city := button(card,"В город","city",Rect2(219,480,194,56))
	visit.disabled = not game.sheltered() or game.guide.protected_intro()
	city.disabled = visit.disabled
	var hint := "Потребности отключены" if v.mode==0 else "Холод усиливает голод. Костёр и крыша согревают."
	if visit.disabled:
		hint = "Для поездки подойдите к лагерю или огню после обучения"
	text(card,note if note else hint,Rect2(16,440,824,40),18,GOLD)
	button(card,"Уровень %d  ·  Очки %d  →"%[game.skills.rpg.level(),game.skills.rpg.available()],"rpg/stats",Rect2(432,480,396,56),true)

func resting(sleeping: bool) -> void:
	clear()
	var message_text := "Сон у огня" if sleeping else "Передышка"
	var caption := text(frame,message_text,Rect2(-144,35,288,56),22,GOLD,Vector2(0.5,0))
	caption.add_theme_stylebox_override("normal",style(GLASS))
	button(frame,"?","help",Rect2(-90,22,64,64),false,Vector2.RIGHT)
	button(frame,"Встать","back",Rect2(-124,-100,248,68),true,Vector2(0.5,1))

func progression(game: Journey, section: String, note: String="") -> void:
	page = {"stats":"attributes","tree":"talents"}.get(section,section)
	book_shell()
	if section=="tree":
		talent_page(game,note)
		return
	var r := game.skills.rpg
	text(panel,"%s   ·   Ур. %d   ·   Опыт %d / %d   ·   Очки характеристик %d"%[game.identity.hero_name,r.level(),r.experience,20*r.level()*r.level(),r.available()],Rect2(25,88,985,46),19,GOLD)
	var scroll := ScrollContainer.new()
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	place(panel,scroll,Vector2.ZERO,Rect2(22,142,994,355))
	var content := Control.new()
	content.mouse_filter = Control.MOUSE_FILTER_PASS
	scroll.add_child(content)
	scroll.add_child(Swipe.new())
	var y := 0
	var hint := "Получайте опыт за новые открытия, работу и охоту."
	match section:
		"stats":
			hint = "Выберите +, чтобы навсегда вложить свободное очко."
			for key: String in r.STATS:
				var n: int = r.spent.get(key,0)
				text(content,"%s   %d     ·     %s"%[r.STATS[key][0],n,r.STATS[key][1]],Rect2(12,y,756,64),20)
				button(content,"+","invest/"+key,Rect2(790,y,156,57)).disabled = r.available()<1
				y += 68
		"tracks":
			var i := 0
			for key: String in r.TRACKS:
				var x := (i%2)*482
				var dy := (i/2)*96
				var level: int = r.level(key)
				var xp: int = r.tracks[key]
				var bg := Panel.new()
				bg.add_theme_stylebox_override("panel",style(VDUI.PANEL_2,14))
				place(content,bg,Vector2.ZERO,Rect2(x,dy,469,88))
				place(bg,Emblem.new(TRACK_ICONS[key]),Vector2.ZERO,Rect2(13,13,60,60))
				text(bg,r.TRACKS[key],Rect2(76,5,275,31),18)
				text(bg,"Ур. %d"%level,Rect2(354,5,95,31),18,GOLD)
				var bar := VDBar.new(VDUI.ACCENT,368,8)
				place(bg,bar,Vector2.ZERO,Rect2(82,40,368,8))
				var start := 10*(level-1)*(level-1)
				bar.set_value(100.0*(xp-start)/(10*level*level-start))
				text(bg,"%d / %d опыта    ·    Очков %d"%[xp,10*level*level,r.available(key)],Rect2(73,51,384,30),16,VDUI.TEXT_DIM)
				i += 1
				y = dy+95
		"standing":
			if not r.standing:
				text(content,"Пока нет знакомств с фракциями.",Rect2(10,64,940,78),22)
			for key: String in r.standing:
				text(content,key+"   ·   "+str(r.standing[key]),Rect2(5,y,932,54),19)
				y += 58
	content.custom_minimum_size = Vector2(960,maxi(y,210))
	text(panel,note if note else hint,Rect2(24,502,985,57),18,GOLD)

const TRACK_ICONS := {"gather":"pick","smith":"forge","nature":"berry","logistics":"bag.field","engineer":"bench",
	"adventure":"sword","process":"hide","hunt":"bow","builder":"camp","farmer":"radish","angler":"rod",
	"mage":"quartz","alchemist":"potion_heal","merchant":"chest","cook":"fire"}
const TalentView := preload("res://modules/visual_direction/menus/vd_talent_view.gd")
var graph: TalentView
var talent_id := ""
var talent_pane: Panel
var talent_query := ""
var filter_track := -1
var filter_state := -1
var filter_type := ""

func talent_page(g: Journey, note: String) -> void:
	var r := g.skills.rpg
	var rows := []
	var positions := {}
	var topics := []
	var layout := {"pack":[-215,-100],"soil":[-215,0],"line":[-215,100],
		"survey":[0,0],"wind":[210,-68],"temper":[210,64]}
	var icons_by_id := {"pack":"bag.field","soil":"radish","line":"bag.creel","survey":"board","wind":"potion_heal","temper":"ingot_iron"}
	var themes := []
	for id: String in r.TREE:
		var t: Dictionary = r.TREE[id]
		if t.track not in themes:
			themes.append(t.track)
			topics.append({"id":t.track,"color":"bda5ff","title":r.TRACKS[t.track]})
		var links := []
		for route in t.routes:
			for parent in route:
				links.append({"talent":parent})
		var ranks := []
		for n in t.cap:
			ranks.append({"cost":1,"requires":{"any":links}})
		rows.append({"id":id,"title":t.name,"tags":["keystone" if t.type=="key" else t.type],"topic":t.track,"ranks":ranks,"icon_id":icons_by_id.get(id,TRACK_ICONS.get(t.track,""))})
		positions[id] = layout.get(id,[(rows.size()%5)*190,260+(rows.size()/5)*110])
	graph = TalentView.new()
	graph.rpg = r
	place(panel,graph,Vector2.ZERO,Rect2(20,153,652,385))
	graph.load_track({"talents":rows,"layout":{"topics":topics,"positions":positions},"progress":r.ranks})
	var search := LineEdit.new()
	search.placeholder_text = "Поиск талантов"
	search.text = talent_query
	place(panel,search,Vector2.ZERO,Rect2(20,93,204,49))
	var jobs := OptionButton.new()
	jobs.add_item("Все направления")
	for track in themes:
		jobs.add_item(r.TRACKS[track])
	jobs.selected = filter_track+1
	place(panel,jobs,Vector2.ZERO,Rect2(234,93,232,49))
	var filters := MenuButton.new()
	filters.text = "Фильтры ▾"
	var pop := filters.get_popup()
	for label in ["Все таланты","Доступные","Изученные","Закрытые","Активные","Пассивные","Ключевые"]:
		pop.add_item(label)
	pop.add_theme_constant_override("v_separation",28)
	place(panel,filters,Vector2.ZERO,Rect2(470,93,135,49))
	var center := VDUI.button("⊙")
	place(panel,center,Vector2.ZERO,Rect2(610,93,60,49))
	center.pressed.connect(graph.fit_all)
	var matches := text(panel,"",Rect2(22,532,644,32),15,VDUI.TEXT_DIM)
	graph.matches_changed.connect(func(count: int) -> void:
		if not graph.filtering():
			matches.text = "Коснитесь узла   ·   Масштаб двумя пальцами или колесом"
			return
		matches.text = "Найдено %d   ·   Перетаскивайте карту и меняйте масштаб"%count if count else "Совпадений нет. Измените запрос или фильтры.")
	graph.set_filter("topic",filter_track)
	graph.set_filter("type",filter_type)
	graph.set_filter("state",filter_state)
	graph.set_search(talent_query)
	jobs.item_selected.connect(func(i: int) -> void:
		filter_track = i-1
		graph.set_filter("topic",filter_track)
		graph.next_match())
	search.text_changed.connect(func(s: String) -> void:
		talent_query = s
		graph.set_search(s)
		graph.next_match())
	search.text_submitted.connect(func(_s: String) -> void: graph.next_match())
	pop.id_pressed.connect(func(i: int) -> void:
		filter_state = [-1,1,2,0,-1,-1,-1][i]
		filter_type = ["","","","","active","passive","keystone"][i]
		graph.set_filter("type",filter_type)
		graph.set_filter("state",filter_state)
		if not i:
			jobs.selected = 0
			filter_track = -1
			graph.set_filter("topic",-1)
		graph.next_match())
	graph.node_selected.connect(func(i: int) -> void: talent_detail(g,i,""))
	var selected_i := maxi(0,graph.ids.find(talent_id))
	graph.select(selected_i)
	# Programmatic preselection must not complete the discovery lesson.
	graph.node_selected.connect(func(_i: int) -> void: command.emit("talent_selected"))
	if note:
		talent_detail(g,selected_i,note)
	button(panel,"Вернуть очки талантов","refund",Rect2(684,500,330,54)).disabled = r.ranks.is_empty()

func talent_detail(g: Journey, i: int, note: String) -> void:
	if is_instance_valid(talent_pane):
		talent_pane.hide()
		talent_pane.queue_free()
	talent_pane = Panel.new()
	talent_pane.add_theme_stylebox_override("panel",style(VDUI.PANEL_2))
	place(panel,talent_pane,Vector2.ZERO,Rect2(684,92,330,398))
	if i<0:
		return
	talent_id = graph.ids[i]
	var r := g.skills.rpg
	var node: Dictionary = r.TREE[talent_id]
	var rank := r.rank(talent_id)
	var category: String = {"active":"Активный","passive":"Пассивный","key":"Ключевой"}[node.type]
	text(talent_pane,node.name,Rect2(8,8,314,42),23,GOLD)
	text(talent_pane,"%s  ·  %d/%d"%[category,rank,node.cap],Rect2(8,49,314,33),17)
	text(talent_pane,r.TRACKS[node.track]+"  ·  Очки "+str(r.available(node.track)),Rect2(6,84,318,38),16,GOLD)
	text(talent_pane,node.effect,Rect2(14,125,302,93),17).autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	var req := "Требуется "+r.requires(talent_id) if node.routes else "Без предварительных талантов"
	text(talent_pane,req,Rect2(14,219,302,76),16,VDUI.TEXT_DIM).autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	text(talent_pane,note,Rect2(8,291,314,39),15,GOLD)
	if talent_id=="wind" and rank:
		button(talent_pane,"%d с"%ceili(r.cooldown) if r.cooldown else "Применить","wind",Rect2(12,333,306,54),true).disabled = r.cooldown>0 or g.vitals.stamina>=100
	else:
		button(talent_pane,"Изучено" if rank==node.cap else "Изучить · 1 очко","invest/"+talent_id,Rect2(12,333,306,54),true).disabled = not graph.can_learn(i)
