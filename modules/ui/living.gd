extends "res://modules/ui/world_menu.gd"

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
	text(card,"Путник",Rect2(16,18,416,52),30,GOLD)
	for i in 3:
		var prefix: String = ["Наряд","Мех","Уши"][i]
		button(card,prefix+"    ‹   "+LOOK_NAMES[i][look[i]]+"   ›","look/"+str(i),Rect2(24,88+78*i,400,64))
	button(card,"Сохранить","look/apply",Rect2(24,372,204,68),true)
	button(card,"Отмена","back",Rect2(240,372,184,68))
