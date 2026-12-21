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
	var labels := ["Здоровье","Выносливость","Сытость","Запас воды","Бодрость"]
	var values := [v.health,v.stamina,v.food,v.water,100-v.fatigue]
	for i in 5:
		var y := 80+i*57
		var value: float = values[i]
		text(card,labels[i],Rect2(22,y,200,42),19)
		var bar := ProgressBar.new()
		bar.value = value
		bar.show_percentage = false
		bar.add_theme_stylebox_override("background",style(Color("254957"),9))
		bar.add_theme_stylebox_override("fill",style(Color("69d8b1") if value>25 else GOLD,9))
		place(card,bar,Vector2.ZERO,Rect2(222,y+12,132,18))
		text(card,str(roundi(value)),Rect2(355,y,62,42),18)
	text(card,"Температура   %d °C" % roundi(v.temperature),Rect2(20,365,386,42),20,GOLD)
	text(card,v.MODES[v.mode]+" · "+game.encounter.MODES[game.encounter.mode],Rect2(432,82,396,62),17,GOLD)
	button(card,"Выпить воды у берега","break/water",Rect2(432,155,396,62))
	button(card,"Перекусить","break/eat",Rect2(432,228,396,62))
	button(card,"Отдохнуть","break/rest",Rect2(432,301,396,62))
	button(card,"Поспать" if game.sheltered() else "Сон · лагерь или огонь","break/sleep",Rect2(432,374,396,62))
	var visit := button(card,"В трактир","visit",Rect2(16,480,194,56))
	var city := button(card,"В город","city",Rect2(219,480,194,56))
	visit.disabled = not game.sheltered() or game.guide.active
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
	page = "talents"
	book_shell()
	subtabs({"stats":"Характеристики","tracks":"Направления","tree":"Таланты","standing":"Репутация"},section,"rpg/")
	var r := game.skills.rpg
	text(panel,"%s   ·   Ур. %d   ·   Опыт %d / %d   ·   Очки характеристик %d"%[game.identity.hero_name,r.level(),r.experience,20*r.level()*r.level(),r.available()],Rect2(25,148,985,46),19,GOLD)
	var scroll := ScrollContainer.new()
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	place(panel,scroll,Vector2.ZERO,Rect2(22,198,994,299))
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
			for key: String in r.TRACKS:
				text(content,r.TRACKS[key],Rect2(0,y,312,56),19,GOLD)
				text(content,"Ур. %d    ·    Опыт %d / %d    ·    Очков талантов %d"%[r.level(key),r.tracks[key],10*r.level(key)*r.level(key),r.available(key)],Rect2(322,y,630,56),18)
				y += 60
		"standing":
			if not r.standing:
				text(content,"Пока нет знакомств с фракциями.",Rect2(10,64,940,78),22)
			for key: String in r.standing:
				text(content,key+"   ·   "+str(r.standing[key]),Rect2(5,y,932,54),19)
				y += 58
		"tree":
			hint = "Заработайте очко в указанном направлении. Для выбора коснитесь +."
			for key: String in r.TREE:
				var t: Dictionary = r.TREE[key]
				text(content,"%s  %d/%d"%[t.name,r.rank(key),t.cap],Rect2(4,y,290,37),19,GOLD)
				text(content,"%s  ·  очков %d"%[r.TRACKS[t.track],r.available(t.track)],Rect2(4,y+32,290,35),16)
				var details: String = t.effect
				if t.routes:
					details += "\nНужно  ·  "+r.requires(key)
				text(content,details,Rect2(298,y,472,66),16)
				if key=="wind" and r.rank(key):
					button(content,"%d с"%ceili(r.cooldown) if r.cooldown else "Применить","wind",Rect2(783,y+3,166,58)).disabled = r.cooldown>0 or game.vitals.stamina>=100
				else:
					button(content,"+","invest/"+key,Rect2(783,y+3,166,58)).disabled = r.available(t.track)<1 or r.rank(key)>=t.cap or not r.routes_met(t)
				y += 73
			button(content,"Вернуть все очки талантов бесплатно","refund",Rect2(126,y,700,60)).disabled = r.ranks.is_empty()
			y += 70
	content.custom_minimum_size = Vector2(960,maxi(y,210))
	text(panel,note if note else hint,Rect2(24,502,985,57),18,GOLD)
