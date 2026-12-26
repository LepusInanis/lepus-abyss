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
			if w.has_jig():chip(b,"jig","Оправка",Rect2(322,19,156,56))
			for i in 5:
				var j := 4-i if w.turned() else i
				var delta: int = w.form.die[j]-d.zones[j]
				var msg := "✓" if not delta else "%+d"%delta
				b.detail.label(b,Vector2(243+i*66,263),msg,66,MINT if not delta else GOLD)
			b.motion.hammer(b)
		"batch":
			if w.recipe=="steel":
				chip(b,"prep","Тонкая струя" if d.prep else "Широкая струя",Rect2(16,19,182,56))
		"quench":
			chip(b,"prep","Мягкий отпуск" if d.prep else "Закалка",Rect2(16,19,182,56))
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
			if w.paid.get("fiber",0)>=3:chip(b,"prep","Двойной крой" if d.prep else "В один слой",Rect2(33,266,198,57))
		"stitch":
			chip(b,"joint","Крест" if d.joint else "Строчка",Rect2(33,266,177,57))
		"slice","mix","simmer":
			chip(b,"prep","Размять" if d.prep else "Ломтики",Rect2(23,260,165,57))
	if w.assisted and b.current not in ["strike","wash"]:
		# Leave both ends of a gesture available in assisted mode. In
		# particular the wheel and the cold water used to sit under this chip.
		var box:=Rect2(502,15,150,56)
		if box.grow(45).has_point(b.origin) or box.grow(45).has_point(b.goal):
			box.position.x=225
		chip(b,"press","Подогнать",box,GOLD)

func consume(b: Control, at: Vector2, idx: int, down: bool, move: bool) -> bool:
	if finger==-9:
		if b.finger!=-9 or move or not down:return false
		for id: String in buttons:
			if buttons[id].has_point(at):
				active=id
				if id.begins_with("lane"):
					b.motion.lane_start=at
					b.motion.stroke=0.
					b.plan.form.state.mode=id.right(1).to_int()
					b.stamp=""
					b.refresh()
				finger=idx
				return true
		return false
	if idx!=finger:return true
	if active.begins_with("lane"):
		var delta:Vector2=at-b.motion.lane_start
		if absf(delta.x)>10:
			b.motion.stroke=clampf(at.x,94,554)
			b.plan.form.state.grain=int(delta.x>0)
			b.queue_redraw()
		if not move and not down and absf(delta.x)>266:
			finger=-9
			b.motion.stroke=0.
			if absf(delta.y)>51 or not Rect2(0,0,660,348).has_point(at):
				b.tip.text="Ведите рубанком вдоль одной полосы."
				return true
			b.plan.cut_score=1.
			b.ui.command.emit("work/act")
			return true
		if not move and not down:b.motion.stroke=0.
	if move or down:return true
	finger=-9
	if not buttons.has(active) or not buttons[active].has_point(at):return true
	var w: RefCounted = b.plan
	var d: Dictionary = w.form.state
	if w.leather():
		preload("res://modules/ui/tannery.gd").input(b,active)
		return true
	if w.station=="lab":
		preload("res://modules/ui/still.gd").input(b,active)
		return true
	match active:
		"lane0","lane1","lane2":d.mode=active.right(1).to_int()
		"slice_wood":
			w.cut_score=1
			b.ui.command.emit("work/act")
			return true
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
		"quench":
			b.tip.text="При заломах выбирайте мягкий отпуск. Ровный клинок лучше держит кромку после закалки."
		"batch":
			if w.recipe=="steel":
				b.tip.text="Тонкая струя лучше при чистой руде. Широкая уменьшит потери с примесями. Цель · 85%."
				b.advice.text="Чистота шихты · %d%%"%roundi(w.alloy()*100)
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
	if w.amount>=2 and (w.station in ["fire","furnace"] or w.recipe in ["ash_haft","board","handle","glue","en_planks","en_split","en_haft"]):
		var floor_q:=roundi(100*w.yield_floor())
		b.advice.text="Выход %d из %d · "%[w.amount-w.loss(),w.amount]+("потеря ниже %d%%"%floor_q if floor_q else "без потерь")
		if w.recipe=="flux_iron":b.advice.text="Выход 2 · "+("очищенные" if w.finish()>=w.threshold() else "обычные")+"\nОт 85% очищенные"
	if b.current=="strike":
		if w.has_jig():b.tip.text="Оправка правит до %d участков за %.1f сил. «Править» снимает заломы."%[3 if w.perks.has("sm_draw") else 2,w.effort("fixture")]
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
		var a: float = (8+b.motion.thickness(j,d.zones[j])*8)*ratio
		var z: float = (8+b.motion.thickness(k,d.zones[k])*8)*ratio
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

func lanes(b: Control) -> void:
	var w: RefCounted=b.plan
	var d: Dictionary=w.form.state
	var s: RefCounted=b.surface
	buttons.clear()
	s.rect(0,0,660,348,Color("28212b"))
	for i in 6:s.plank(i*112,0,110,348,Color("463339").darkened((i%3)*.10))
	s.plank(34,58,592,197,Color("c38854") if "ash" in w.paid else Color("af6a45"))
	for i in 3:
		var y:=92+i*60
		for k in 7:
			var start:=y+4*k-15
			for x in range(60,585,32):
				s.line(x,start+sin(x*.024+i)*4,x+32,start+sin((x+32)*.024+i)*4,Color("74391d66"),1.3)
		if w.knot(i):
			var x:int=200+(w.serial*27+i*81)%268
			for n in 4:
				b.draw_set_transform(Vector2(x,y),.25,Vector2(1.7,.8))
				s.disc(Vector2.ZERO,18-n*4,Color("623829").lightened(.08*(n%2)))
				b.draw_set_transform(Vector2.ZERO)
		var selected: bool=i==d.mode
		var hue:=MINT if selected else Color("ffebc799")
		b.draw_dashed_line(Vector2(63,y),Vector2(599,y),hue,4 if selected else 2,11,true,true)
		if selected:
			b.draw_rect(Rect2(48,y-27,569,54),hue,false,2)
			var amount:float=inverse_lerp(94,554,b.motion.stroke) if b.motion.stroke else 0.
			if b.motion.stroke and not d.grain:amount=1.-amount
			b.motion.plane(b,amount,y,bool(d.grain))
		buttons["lane"+str(i)]=Rect2(37,y-28,585,57)
	var left: bool="ash" in w.paid
	var arrow:=195 if left else 462
	s.line(195,30,462,30,GOLD,3)
	for side in [-1,1]:s.line(arrow,30,arrow+(18 if left else -18),30+side*7,GOLD,3)
	b.detail.label(b,Vector2(36,36),"Волокна",146)
	chip(b,"grain","Направо →" if d.grain else "← Налево",Rect2(21,271,184,61))
	chip(b,"cut","Скол · 0,8" if d.cut else "Рубанок · 1,4",Rect2(218,271,182,61))
	chip(b,"slice_wood","Снять стружку",Rect2(416,271,219,61),GOLD)
