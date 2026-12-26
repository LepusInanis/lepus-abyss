extends RefCounted
## All coordinates are local to the existing touch workbench. Choices move
## the tools. They never produce an item or award XP directly.
const MINT := Color("a5edd7")
const GOLD := Color("ffce87")
var buttons := {}
var active := ""
var finger := -9

func chip(b: Control, id: String, msg: String, box: Rect2, tint: Color=MINT) -> void:
	buttons[id] = box
	b.draw_rect(box,Color("211d2a"))
	b.draw_rect(box,tint.darkened(.5),2)
	b.draw_string(ThemeDB.fallback_font,Vector2(box.position.x,box.get_center().y+6),msg,HORIZONTAL_ALIGNMENT_CENTER,box.size.x,17,tint)

func paint(b: Control) -> void:
	buttons.clear()
	var w: RefCounted = b.plan
	var d: Dictionary = w.form.state
	match b.current:
		"strike":
			chip(b,"mode",["Раздать +","Вытянуть −","Править"][d.mode],Rect2(14,19,148,56))
			chip(b,"force","Сила ×%d"%d.force if d.mode!=2 else "Точно ×1",Rect2(171,19,142,56))
			chip(b,"face","Далее →",Rect2(502,19,140,56),GOLD)
			if w.skill>=.15:chip(b,"jig","Оправка",Rect2(322,19,156,56))
			for i in 5:
				var j := 4-i if w.turned() else i
				var delta: int = w.form.die[j]-d.zones[j]
				var msg := "✓" if not delta else "%+d"%delta
				b.detail.label(b,Vector2(243+i*66,263),msg,66,MINT if not delta else GOLD)
			if b.held:b.surface.tool(b.cursor)
		"heat","pour","move":
			chip(b,"air","Дутьё · "+["тихое","ровное","сильное"][d.air],Rect2(207,244,179,58))
		"mark","haft","saw","split":
			if w.station=="bench":
				var right: bool = "ash" not in w.paid
				chip(b,"grain","Строгать →" if d.grain else "Строгать ←",Rect2(180,273,162,57))
				chip(b,"cut","Скол" if d.cut else "Рубанок",Rect2(351,273,150,57))
				for y in [128,157,191]:
					var x := 270 if right else 335
					var end := 335 if right else 270
					b.draw_line(Vector2(x,y),Vector2(end,y),GOLD,2)
					for side in [-1,1]:b.draw_line(Vector2(end,y),Vector2(lerpf(end,x,.17),y+side*5),GOLD,2)
		"join","bind":
			if w.station!="hand":chip(b,"joint","Вязка · легче" if d.joint else "Клин · крепче",Rect2(13,21,177,55))
		"pot":
			if "wheat" in w.paid:chip(b,"grain","Сперва корни" if d.grain else "Сперва крупа",Rect2(36,263,174,56))
		"cut":
			chip(b,"prep","Двойной крой" if d.prep else "В один слой",Rect2(33,266,198,57))
		"stitch":
			chip(b,"joint","Крест" if d.joint else "Строчка",Rect2(33,266,177,57))
		"slice","mix","simmer":
			chip(b,"prep","Размять" if d.prep else "Ломтики",Rect2(23,260,165,57))
	if w.assisted and b.current not in ["strike","wash"]:
		chip(b,"press","Подогнать",Rect2(502,15,150,56),GOLD)

func consume(b: Control, at: Vector2, idx: int, down: bool, move: bool) -> bool:
	if finger==-9:
		if b.finger!=-9 or move or not down:return false
		for id: String in buttons:
			if buttons[id].has_point(at):
				active=id
				finger=idx
				return true
		return false
	if finger!=idx or move or down:return true
	finger=-9
	if not buttons.has(active) or not buttons[active].has_point(at):return true
	var w: RefCounted = b.plan
	var d: Dictionary = w.form.state
	if w.station=="lab":
		preload("res://modules/ui/still.gd").input(b,active)
		return true
	match active:
		"mode":d.mode=(int(d.mode)+1)%3
		"air":d.air=(int(d.air)+1)%3
		"force":d.force=3-d.force
		"jig":
			b.stamp=""
			b.ui.command.emit("work/fixture")
			return true
		"face":
			if not d.blows[int(w.turned())]:
				b.tip.text="Сделайте хотя бы один удар по этой стороне."
				return true
			b.ui.command.emit("work/act")
			return true
		"press":
			if not w.ready():
				b.tip.text="Дождитесь нагрева. В этом режиме жар удерживается."
				return true
			w.cut_score=1.0
			b.ui.command.emit("work/act")
			return true
		_:d[active]=1-d[active]
	b.stamp=""
	b.refresh()
	return true

func instructions(b: Control) -> void:
	var w: RefCounted = b.plan
	var d: Dictionary = w.form.state
	match b.current:
		"strike":
			b.hint.text="Коснитесь металла. + расширить, − вытянуть. Совместите края с мятным контуром."
			b.tip.text="Правка снимает заломы и подгоняет выбранный участок за 2,4 силы. «Далее» завершает сторону."
		"move","pour","heat":
			b.tip.text="Сильное дутьё ускоряет плавку, тихое помогает избежать перегрева. Светлая зона — цель."
		"mark","haft","saw","split":
			if w.station=="bench":
				b.tip.text="Следуйте стрелкам волокон. Для твёрдого ясеня нужен рубанок. Скол утомляет и оставляет щепки."
		"cut":
			b.tip.text="Сложите выкройку вдвое. При качестве от 91% сохраните один шнур из трёх или более."
		"stitch":
			b.tip.text="Для кожи выберите крест, для ткани — строчку. Совместите край иглы и выкройку."
		"pot":
			if "wheat" in w.paid:b.tip.text="Корни требуют больше времени. Опустите их в воду раньше крупы."
		"slice","mix","simmer":
			b.tip.text="Разомните мясо или ягоды, остальное режьте ломтиками. При низком качестве теряется порция."
		"join","bind":
			if w.station!="hand":b.tip.text="Клин бережёт прочность, вязка снижает массу и расход сил. Совместите паз с золотой меткой."
	if w.assisted and b.current!="strike" and b.current!="wash":
		b.hint.text=w.STEPS[b.current][1]+" Или нажмите «Подогнать»."
	if w.amount>=2 and (w.station in ["fire","furnace"] or w.recipe in ["ash_haft","board","handle","glue"]):
		b.advice.text="Выход %d из %d · ниже 72%% одна часть уходит в отходы."%[w.amount-w.loss(),w.amount]
	if b.current=="strike":
		if w.skill>=.15:b.tip.text="Оправка выправит до двух участков за 3,4 силы. Для снятия заломов выберите «Править»."
		b.fixes.text="Отметок %d · заломов %d · Δ %d"%[d.blows[int(w.turned())],d.stress,w.form.error()]

# Render an actual piecewise linear profile and its target, then its bevel.
func billet(b: Control, metal: Color) -> void:
	var w: RefCounted = b.plan
	var s: RefCounted = b.surface
	var d: Dictionary = w.form.state
	if w.form.die.is_empty():return
	var large: bool = b.current=="strike"
	var width := 66.0 if large else 39.0
	var ratio := 1.0 if large else 0.6
	var x := 408.0-2.5*width
	for i in 5:
		var j := 4-i if w.turned() else i
		var k := clampi(j+(-1 if w.turned() else 1),0,4)
		var a: float = (8+d.zones[j]*8)*ratio
		var z: float = (8+d.zones[k]*8)*ratio
		var points := [Vector2(x,180-a),Vector2(x+width,180-z),Vector2(x+width,180+z),Vector2(x,180+a)]
		s.poly(points,metal.darkened(.06*(i%2)))
		s.line(x,180+a,x+width,180+z,metal.darkened(.45),5)
		s.line(x,180-a,x+width,180-z,metal.lightened(.4),3)
		if large:
			s.line(x,180-a,x,180+a,metal.darkened(.3))
			for sign_y in [-1,1]:
				var y1: float = 180+sign_y*(8+w.form.die[j]*8)
				var y2: float = 180+sign_y*(8+w.form.die[k]*8)
				s.line(x,y1,x+width,y2,Color("203234"),5)
				s.line(x,y1,x+width,y2,MINT,3)
		if i<d.stress:
			s.line(x+20,171,x+12,182,Color("53262c"),3)
			s.line(x+12,182,x+18,189,Color("53262c"),3)
		if s.done("grind"):s.line(x,177+a,x+width,177+z,Color.WHITE,2)
		x+=width
