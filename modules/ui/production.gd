extends Control
## A transient work surface shared by field and C02 workshops. Pointer events
## are ordinary UI actions, so controller focus and keyboard activation work too.
const Journey := preload("res://modules/game/journey.gd")
const Emblem := preload("res://modules/ui/emblem.gd")
var recipe: String
var plan: Journey.Production
var action: Button
var warm: Button
var hint: Label
var readout: Label
var step: Label
var question: Label
var stamp := ""
var beat := 0.0
var flash := 0.0
var fuel := false
var anvil := false
var current := ""

func open(ui: Control, game: Journey) -> void:
	plan = game.workpiece
	recipe = game.order
	var r: Array = game.workshop.recipes[recipe]
	anvil = r[1]=="forge"
	fuel = anvil or r[1]=="furnace"
	var card: Panel = ui.dialog(plan.craft_type,486)
	card.position.x -= 119
	card.size.x = 702
	card.get_child(0).position.x += 119
	ui.place(card,self,Vector2.ZERO,Rect2(20,72,662,198))
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	step = ui.text(card,"",Rect2(24,22,116,44),20)
	ui.button(card,"?","work/help",Rect2(605,14,72,54))
	var recipe_text := game.workshop.label(recipe)
	var result: Label = ui.text(card,recipe_text,Rect2(280,89,394,40),22)
	result.clip_text = true
	var items := PackedStringArray()
	for key: String in r[0]:
		items.append("%s ×%d"%[Journey.ITEMS[key],r[0][key]])
	var material: Label = ui.text(card," · ".join(items),Rect2(290,130,378,68),17)
	material.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	readout = ui.text(card,"",Rect2(280,203,394,45),18,Color("dacaf8"))
	ui.place(card,Emblem.new(r[2]),Vector2.ZERO,Rect2(57,112,96,96))
	hint = ui.text(card,"",Rect2(24,276,654,60),19)
	hint.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	question = ui.text(card,"",Rect2(16,428,670,43),16,Color("d4cae5"))
	question.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	action = ui.button(card,"","work/act",Rect2(329,348,347,69),true)
	warm = ui.button(card,"В горн","work/warm",Rect2(165,348,150,69))
	ui.button(card,"Отмена","back",Rect2(24,348,128,69))
	refresh()

func explain() -> void:
	if question.text.begins_with("Отмена"):
		question.text = "Лиловая отметка повышает качество. Выше — остановите нагрев и дайте остыть. Ниже — подогрейте." if fuel else "Сверху указан текущий шаг. Подготовьте материалы по порядку. Последнее действие выдаст результат."
	else:
		question.text = "Отмена возвращает все материалы."

func refresh() -> void:
	var id := plan.current()
	if not id:
		return
	if current!=id:
		current = id
		step.text = "%d / %d"%[plan.index+1,plan.steps.size()]
		flash = 1
		question.text = "Отмена возвращает все материалы."
		stamp = ""
	var state := str([current,plan.heating,plan.ready()])
	if state!=stamp:
		stamp = state
		action.text = plan.STEPS[id][0]
		action.disabled = not plan.ready()
		hint.text = plan.STEPS[id][1]
		warm.visible = plan.hot_step()
		warm.text = "Убрать огонь" if plan.heating else "Подогреть"
		warm.add_theme_font_size_override("font_size",17)
		if not plan.ready():
			hint.text = "Дождитесь рабочей температуры. Цель — %d °C."%int(plan.ideal) if plan.heating else "Заготовка остыла. Подогрейте её в горне."
		if plan.hot_step() and plan.heating and plan.ready():
			hint.text = "Действуйте, пока метка в лиловой зоне. Перегрели? Уберите огонь."
	if plan.hot_step():
		readout.text = "%d °C   ·   цель %d °C   %s"%[int(plan.heat),int(plan.ideal),"↑" if plan.heating else "↓"]
	elif plan.marks:
		readout.text = "Обработка %d%%"%roundi(plan.finish()*100)
	else:
		readout.text = "Впереди · "+str(plan.STEPS[plan.steps[plan.index+1]][0]).to_lower() if plan.index+1<plan.steps.size() else "Последний шаг"

func _process(dt: float) -> void:
	beat += dt
	flash = maxf(0,flash-dt*3)
	if flash or plan.hot_step() or flash==0 and beat<1:
		queue_redraw()

func _draw() -> void:
	draw_rect(Rect2(0,0,662,198),Color("181621"))
	for i in plan.steps.size():
		var stride := 654.0/plan.steps.size()
		draw_rect(Rect2(4+i*stride,0,stride-3,5),Color("ceadff") if i<=plan.index else Color("463b59"))
	var metal := Color("83829a").lerp(Color("ff9947"),clampf(plan.heat/plan.ideal,0,1))
	var p := Vector2(188,120)
	draw_rect(Rect2(135,126,115,9),Color("504764"))
	if fuel:
		if anvil:
			draw_colored_polygon(PackedVector2Array([Vector2(123,106),Vector2(246,106),Vector2(246,123),Vector2(204,124),Vector2(220,150),Vector2(154,150),Vector2(173,126)]),Color("545467"))
			var tilt := 0.16 if "flip" in plan.steps and plan.index>plan.steps.find("flip") else -0.15
			draw_set_transform(Vector2(182,98),tilt)
			draw_rect(Rect2(-44,-6,88,11),metal)
			draw_rect(Rect2(-44,-6,88,3),metal.lightened(0.28))
			draw_set_transform(Vector2(185,48+34*flash),0.48-0.58*flash)
			draw_rect(Rect2(-7,-4,80,9),Color("bd8356"))
			draw_rect(Rect2(-15,-13,28,32),Color("bcb7cb"))
			draw_set_transform(Vector2.ZERO)
		else:
			draw_rect(Rect2(158,118,76,18),Color("726673"))
			var poured := current=="mold"
			if poured:
				draw_rect(Rect2(165,118,62,7),metal)
				draw_line(Vector2(182,66),Vector2(193,118),metal,5)
			draw_set_transform(Vector2(161,61),0.8 if poured else 0.0)
			draw_colored_polygon(PackedVector2Array([Vector2(-24,-11),Vector2(26,-11),Vector2(16,20),Vector2(-16,20)]),Color("897475"))
			draw_rect(Rect2(-24,-13,50,7),metal)
			draw_set_transform(Vector2.ZERO)
		if plan.hot_step():
			var x := 20+clampf(plan.heat/plan.ideal,0,1.2)*198
			draw_rect(Rect2(20,169,238,10),Color("494555"))
			draw_rect(Rect2(174,169,84,10),Color("846443"))
			draw_rect(Rect2(202,169,32,10),Color("bc9aff"))
			draw_line(Vector2(x,163),Vector2(x,185),Color.WHITE,4)
	else:
		for i in 3:
			draw_rect(Rect2(142+i*9,95+i*10,76-i*6,8),Color("bd865e").lightened(i*0.09))
		var knife := current in ["slice","cut","haft","carve","staff","saw","split"]
		draw_set_transform(p+Vector2(0,-66+24*flash),0.3)
		if knife:
			draw_colored_polygon(PackedVector2Array([Vector2(-49,-9),Vector2(12,-9),Vector2(12,8),Vector2(-32,8)]),Color("bdc9d1"))
			draw_rect(Rect2(12,-6,35,10),Color("bb7748"))
		else:
			draw_circle(Vector2.ZERO,25,Color("ab94ce"),false,5)
			draw_arc(Vector2.ZERO,12,0,TAU*0.85,18,Color("e0cfff"),6)
		draw_set_transform(Vector2.ZERO)
