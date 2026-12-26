extends RefCounted
## Deliberate workbench gestures. This object never retains the panel or its
## game. Until release no XP, mark, item, serial or saved quantity is mutated.
const CENTER := Vector2(365,178)
const WASH := Vector2(388,127)
const SLAG := [Vector2(288,137),Vector2(476,76),Vector2(421,198)]
const CLEAN := Vector2(562,286)
const MINT := Color("98efcb")
const WOOD := Color("b17c57")
const INK := Color("271f2b")
const LIGHT := Color("f4d192")
const COPPER := Color("d68656")
const PLATE := Color("838899")
const HELP := {
	"wash":["Уберите серые камешки из лотка, затем нажмите «Дальше».","Можно пропустить очистку. Примеси ухудшат качество металла."],
	"pour":["Зажмите тигель. Отпустите, когда металл дойдёт до края формы.","Лить горячее — быстрее. Убавьте огонь в светлой зоне перед заливкой."],
	"strike":["Коснитесь светлой полосы на металле. Нанесите удар там, где толще.","Смещённый удар оставит дефект. Остыло — верните в горн."],
	"flip":["Нажмите на левый край слитка, чтобы повернуть его щипцами.","После поворота выровняйте противоположное плечо."],
	"mark":["Отметьте линию реза на дереве по золотой мерке сверху.","Припуск на торце зависит от детали. Неточность исправима в конце."],
	"saw":["Пропилите обе заготовки сверху вниз вдоль отметки.","Проведите пилу от зубьев до нижнего края. Кривой рез снижает выход."],
	"fit":["Приложите стамеску вдоль шипа. Укажите направление на дуге.","Можно коснуться деления или повернуть инструмент. Угол подбирайте по светлому пазу."],
	"bind":["Поверните головку по пазу. Затем отпустите, чтобы затянуть обвязку.","Укажите направление по золотой риске. Не попали — разверните и попробуйте снова."],
	"join":["Соедините половинки замка. Поверните ключ к золотой риске.","Коснитесь деления на дуге или поверните ключ, затем отпустите."],
	"simmer":["Поставьте котелок ближе к огню или на край углей.","Рыбе нужен слабый жар слева, мясу — сильный справа. Для овощей выберите середину."],
	"heat":["Нажмите на мехи, чтобы начать нагрев.","Передержали — уберите огонь. Во время нагрева мехи можно сжать ещё раз."]
}
var slag := 0
var gauge := 0.0
var angle := 0.0
var target := 0.0
var travel := 0.0
var cut := 0.0
var cooking := 0.0
var op := ""
var source := Vector2.ZERO
var line_x := 0.0
var pump_wait := 0.0

func setup(board: Control) -> void:
	op = board.current
	source = board.origin
	slag = board.plan.form.state.slag
	gauge = 0
	angle = 0
	target = 0
	travel = 0
	cut = 0
	pump_wait = 0
	var w: RefCounted = board.plan
	line_x = 411 if board.recipe=="board" else (363 if board.recipe=="shield" else 322)
	if "ash" in w.paid: line_x -= 26
	cooking = 531 if "meat" in w.paid else 457 if "wheat" in w.paid else 380
	if op in ["join","bind","fit"]:
		target = -0.72 if op=="bind" else 0.85 if op=="join" else 0.12
		angle = target+1.3

func active() -> bool:
	return op in HELP

func purity(board: Control) -> float:
	return board.plan.wash_grade()

func tick(board: Control, dt: float) -> void:
	pump_wait = maxf(0,pump_wait-dt)
	if op!="pour" or not board.held:
		return
	if board.plan.ready() and board.cursor.distance_to(source)<90:
		gauge = minf(1.35,gauge+dt*board.plan.heat/board.plan.ideal*0.84)
		board.queue_redraw()

func input(board: Control, at: Vector2, idx: int, down: bool, move: bool) -> void:
	if board.finger!=-9 and board.finger!=idx:
		return
	if down and not move and board.finger==-9:
		board.finger = idx
		board.held = true
		board.cursor = at
		source = at
		travel = 0
		cut = 0
	if board.finger!=idx:
		return
	if op=="saw":
		var d := absf(at.y-board.cursor.y)
		travel += d
		cut += absf(at.x-line_x)*d
	if op in ["join","bind","fit"] and at.distance_to(CENTER)>40:
		angle = CENTER.angle_to_point(at)
	board.cursor = at
	board.queue_redraw()
	if down or move:
		return
	board.finger = -9
	board.held = false
	if not Rect2(0,0,660,348).has_point(at):
		board.tip.text = "Действие отменено. Повторите на рабочей поверхности."
		return
	if board.plan.hot_step() and at.distance_to(Vector2(93,273))<44:
		if pump_wait<=0:
			pump_wait = 0.5
			board.motion.pump=0.
			board.plan.pump()
			board.tip.text = "Мехи · следите за температурой"
		return
	if not board.plan.ready():
		board.tip.text = "Металл слишком тёмный. Подогрейте его."
		return
	var error := 0.0
	var score := 1.0
	var tolerance := float(board.plan.precision)
	match op:
		"wash":
			if at.distance_to(CLEAN)>68:
				for i in 3:
					if at.distance_to(SLAG[i])<=44:
						slag |= 1<<i
						board.plan.form.state.slag=slag
				board.tip.text = "Чистота %d%% · уберите серые вкрапления или продолжайте."%roundi(purity(board)*100)
				return
			score = purity(board)
		"heat":
			if minf(source.distance_to(board.origin),at.distance_to(board.origin))>72:
				return
		"pour":
			if source.distance_to(board.origin)>74 or gauge<0.35:
				board.tip.text = "Зажмите именно тигель до заполнения формы."
				gauge = 0
				return
			error = board.plan.pour_error(gauge)
		"strike":
			if Rect2(243,104,330,163).has_point(at):
				board.success_at=at
				board.flash=1
				board.stamp=""
				board.ui.command.emit("work/shape"+str(floori((at.x-243)/66.0)))
			return
		"flip":
			var point := Vector2(361,178) if op=="flip" else Vector2(board.goal.x,178)
			if absf(at.y-point.y)>51 or absf(at.x-point.x)>82:
				board.tip.text = "Цель — светлая часть металла, на наковальне."
				return
			error = absf(at.x-point.x)
		"mark":
			if not Rect2(166,95,316,168).has_point(at): return
			error = absf(at.x-line_x)
		"saw":
			if source.y>145 or absf(source.x-line_x)>89 or at.y<220 or travel<85:
				board.tip.text = "Начните над доской и ведите пилу вниз через обе половины."
				return
			error = cut/travel
		"join","fit","bind":
			error = 96*absf(angle_difference(angle,target))
			if op=="fit" and board.plan.perks.has("dowel"):
				tolerance += 96*deg_to_rad(15)
			if at.distance_to(CENTER)<53 or error>tolerance+70:
				board.tip.text = "Поверните острие к золотой риске. Можно коснуться её сразу."
				return
		"simmer":
			if not Rect2(322,159,266,155).has_point(at): return
			error = absf(at.x-cooking)*0.64
			tolerance=board.plan.simmer_tolerance()
	board.plan.cut_score = clampf(score-maxf(0,error-tolerance)/82.0,0.28,1)
	board.success_at = at
	board.ui.command.emit("work/act")

func label(b: Control, p: Vector2, s: String, width: float, tint: Color=LIGHT) -> void:
	b.draw_string(ThemeDB.fallback_font,p,s,HORIZONTAL_ALIGNMENT_CENTER,width,17,tint)

func paint(b: Control) -> void:
	var point := b.cursor as Vector2
	var part: RefCounted = b.surface
	match op:
		"wash":
			b.draw_set_transform(WASH,0,Vector2(1.48,1))
			part.disc(Vector2.ZERO,111,Color("8e6352"))
			part.disc(Vector2.ZERO,103,INK)
			part.disc(Vector2.ZERO,99,Color("3e6577"))
			b.draw_set_transform(Vector2.ZERO)
			for i in 12:
				part.stone(WASH+Vector2.from_angle(i*2.3)*(i*5+4),.76,COPPER if b.recipe=="copper" else Color("593b35"))
			for i in 3:
				if not (slag & (1<<i)): part.stone(SLAG[i],1.52,PLATE)
			part.plank(492,257,140,58,Color("567653"))
			label(b,Vector2(492,291),"Дальше →",140)
			label(b,Vector2(258,267),"Чистота %d%%"%roundi(purity(b)*100),201)
		"heat":
			b.draw_arc(b.origin,44,0,TAU,34,MINT,4,true)
			label(b,Vector2(233,28),"Сжать мехи",179)
		"pour":
			b.draw_arc(b.origin,49,0,TAU,32,MINT,4,true)
			label(b,Vector2(42,59),"Зажать",177)
			if b.held and source.distance_to(b.origin)<74:
				var flow:=minf(gauge*5.,1.)
				var end:=Vector2(456,194)
				var start:=Vector2(164,105).lerp(Vector2(421,117),flow)
				var p:=start
				for i in 12:
					var f:float=(i+1)/12.
					var q:=Vector2(lerpf(start.x,end.x,f),lerpf(start.y,end.y,f*f))
					part.line(p.x,p.y,q.x,q.y,Color("fc732d"),10)
					part.line(p.x,p.y,q.x,q.y,Color("ffe7a8"),4)
					p=q
				b.draw_set_transform(start,flow*.9)
				part.disc(Vector2(-35,0),37,Color("8e6461"))
				part.disc(Vector2(-35,0),31,INK)
				part.disc(Vector2(-35,0),30-15*minf(1,gauge),Color("ffb64b"))
				part.line(-67,0,-125,0,PLATE,8)
				b.draw_set_transform(Vector2.ZERO)
			part.rect(346,79,204,19,INK)
			part.rect(348,81,gauge*145,15,Color("ffa967"))
			part.line(493,70,493,108,MINT,4)
			label(b,Vector2(348,57),"Форма %d%%"%roundi(gauge*100),201)
			if gauge>0:
				if b.recipe in ["copper_ring","sm_cast"]:
					for i in 2:b.draw_arc(Vector2(442+69*i,206),26,-PI/2,-PI/2+TAU*minf(1,gauge),25,Color("ffbe56"),9,true)
				else:part.rect(417,222-32*minf(1,gauge),120,32*minf(1,gauge),Color("ffa967"))
		"flip":
			var x := 361.0 if op=="flip" else float(b.goal.x)
			part.rect(x-15,156,30,42,Color("ffc95d"))
			for i in 3: part.line(x-13,158+i*11,x+11,167+i*11,Color("fff2ca"),3)
			if b.held: part.tool(point)
			label(b,Vector2(304,121),"Поворот" if op=="flip" else "Здесь толще",198)
		"mark","saw":
			part.plank(179,79,287,25,Color("ddba7b"))
			for i in 28:
				part.line(183+i*10,80,183+i*10,91+8*int(i%5==0),INK)
			part.line(line_x,68,line_x,110,LIGHT,6)
			if op=="saw":
				b.draw_dashed_line(Vector2(line_x,118),Vector2(line_x,235),MINT,3,7)
				var y := clampf(point.y,89,246) if b.held else 111.0
				if b.held: part.line(source.x,145,point.x,y,INK,4)
				part.tool(Vector2(point.x if b.held else line_x,y))
				label(b,Vector2(line_x-77,61),"↓ распил",142)
			elif b.held:
				part.line(point.x,113,point.x,215,MINT,3)
		"join","bind","fit":
			b.draw_arc(CENTER,120,0,TAU,50,INK,8,true)
			b.draw_arc(CENTER,120,-1.6,1.6,40,PLATE,3,true)
			b.draw_arc(CENTER,120,target-0.18,target+0.18,14,LIGHT,14,true)
			var end := CENTER+Vector2.from_angle(target)*138
			part.disc(end,6,LIGHT)
			b.draw_set_transform(CENTER,angle)
			part.plank(-35,-12,142,26,WOOD)
			part.rect(79,-13,30,26,PLATE)
			if op=="fit":
				part.rect(100,-7,38,15,Color("bbc8d6"))
			elif op=="bind":
				part.rect(75,-35,34,71,PLATE)
				part.line(75,36,109,36,Color("bccddb"),6)
			else:
				part.rect(98,-21,25,42,Color("bccddb"))
				part.rect(108,-10,16,20,INK)
			part.disc(Vector2.ZERO,14,INK)
			part.disc(Vector2.ZERO,8,MINT)
			b.draw_set_transform(Vector2.ZERO)
			if op in ["join","bind"]:b.motion.joint(b,angle,target)
		"simmer":
			for i in 3:
				var x := 380+76*i
				part.disc(Vector2(x,235),35,Color("f16636").darkened(.52-.24*i))
				for j in i+1: part.disc(Vector2(x+13*j-6*i,235),5,LIGHT)
			if b.held:
				part.disc(point,47,INK)
				part.disc(point,39,Color("c27841"))
				for k in 6:
					var v:=Vector2.from_angle(k+b.beat)*22
					part.disc(point+v,5,LIGHT)
					part.disc(point+v+Vector2.UP*49*fposmod(k*.67+b.beat*1.7,1),6,Color("fff3dc70"))
			label(b,Vector2(340,299),"Тихий    Средний    Сильный",263)
