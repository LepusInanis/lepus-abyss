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
			text(card,"Таланты профессий",Rect2(20,175,816,64),28,GOLD)
			text(card,"Деревья талантов ещё в разработке. Практический опыт виден в навыках.",Rect2(20,248,816,56),19)
			button(card,"Посмотреть навыки","hero/skills",Rect2(250,326,356,62),true)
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
	text(card,"Экипировано · "+game.hand_name(),Rect2(16,483,410,52),18)
	var hint := "Потребности отключены" if v.mode==0 else "Холод усиливает голод. Костёр и крыша согревают."
	text(card,note if note else hint,Rect2(16,440,824,40),18,GOLD)
	button(card,"Вернуться","resume",Rect2(432,480,396,56),true)

func resting(sleeping: bool) -> void:
	clear()
	var message_text := "Сон у огня" if sleeping else "Передышка"
	var caption := text(frame,message_text,Rect2(-144,35,288,56),22,GOLD,Vector2(0.5,0))
	caption.add_theme_stylebox_override("normal",style(GLASS))
	button(frame,"?","help",Rect2(-90,22,64,64),false,Vector2.RIGHT)
	button(frame,"Встать","back",Rect2(-124,-100,248,68),true,Vector2(0.5,1))
