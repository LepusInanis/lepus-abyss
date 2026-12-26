extends RefCounted
## Low-cost cross section of a fictional still. Touching a sample reveals
## its property. All changes remain reversible until the next operation.
const Alembic := preload("res://modules/game/alembic.gd")
const Data := preload("res://modules/game/catalog.gd")
const GOLD := Color("ffce87")
const MINT := Color("9bf1e8")
const INK := Color("1b2330")
const LIGHT := Color("dceef4")

static func input(b: Control, name: String) -> void:
	var w: RefCounted=b.plan
	var d: Dictionary=w.form.state
	if name=="next":
		if b.current=="assay" and w.saw_sample!=3:
			b.tip.text="Изучите обе пробы. Коснитесь каждого образца."
			return
		b.ui.command.emit("work/act")
		return
	var i:=name.right(1).to_int()
	match b.current:
		"assay":
			w.saw_sample|=1<<i
			d.grain=i
		"infuse":d.zones[0]=1+i
		"strain":d.mode=i
	b.stamp=""
	b.refresh()

static func instructions(b: Control) -> void:
	var w: RefCounted=b.plan
	var id: String=b.current
	b.assist.visible=false
	b.fixes.text=w.sample_issue() if id!="assay" or w.saw_sample==3 else "Изучено проб · %d / 2"%int(w.saw_sample>0)
	b.correct.text="Убрать примесь · %.1f сил"%w.effort("correct")
	b.hint.text=w.STEPS[id][1]
	b.tip.text="Примите из сумки. Одновременно действуют одно масло и один настой. Кнопка «?» — правила."
	match id:
		"assay":b.tip.text="Коснитесь двух образцов. Начните со звенящей пробы. Сменить выбор можно до смешивания."
		"infuse":b.tip.text="Коснитесь нужной дозы под колбой. Чем дальше от золотой черты, тем больше осадка."
		"strain":b.tip.text="Мелкие искры проходят сквозь шёлк, средние — через сетку, крупные — через сито."
		"bottle":b.tip.text="Доза и выбор фильтра уже учтены. При запечатывании чистота и выход фиксируются."
	var grade:=roundi(100*w.threshold())
	b.advice.text="Густой состав от %d%%\n%s"%[grade,w.recipe_tip if w.recipe_tip else "Проба пополнит журнал"]
	if id in ["bottle","claim"]:
		var rich: bool=w.finish()+.000001>=w.threshold()
		var result: String="elixir."+w.solution+(".prime" if rich else "")
		b.advice.text=Alembic.describe(result)

static func text(b: Control,x: float,y: float,span: int,msg: String,tint: Color=LIGHT,px: int=17) -> void:
	b.draw_string(ThemeDB.fallback_font,Vector2(x,y),msg,HORIZONTAL_ALIGNMENT_CENTER,span,px,tint)

static func flask(b: Control, pos: Vector2, factor: float, tint: Color, level: float, sealed: bool) -> void:
	var s: RefCounted=b.surface
	b.draw_set_transform(pos,0,Vector2.ONE*factor)
	s.disc(Vector2(5,5),69,Color("070d1666"))
	s.rect(-22,-104,44,55,Color("7295a1"))
	s.rect(-15,-104,30,55,INK)
	s.disc(Vector2.ZERO,69,Color("83a6b0"))
	s.disc(Vector2.ZERO,63,Color("1a3742"))
	var fill:=Color(tint)
	for i in 23:
		var y:=59-i*5.25
		if y<level:break
		var r:=sqrt(60*60-y*y)
		s.line(-r,y,r,y,fill.darkened(.26+y*.003),5.5)
	var chord:=sqrt(maxf(0,3600-level*level))
	s.line(-chord,level,chord,level,fill.lightened(.38),3)
	for i in 11:
		var t:=fposmod(b.beat*.33+i*.16,1)
		s.disc(Vector2(sin(i*1.73)*25,lerpf(49,level,t)),1.6+i%3,Color("ffffff55"))
	b.draw_arc(Vector2.ZERO,54,PI,PI*1.36,20,Color("ffffff85"),5,true)
	s.rect(-26,-110,52,10,Color("b1d6e0"))
	if sealed:s.plank(-19,-127,38,19,Color("ac7854"))
	b.draw_set_transform(Vector2.ZERO)

static func paint(b: Control) -> void:
	var s: RefCounted=b.surface
	var w: RefCounted=b.plan
	var d: Dictionary=w.form.state
	var j: RefCounted=b.jig
	var hue:=Color(Alembic.COLOR[Alembic.KINDS.find(w.solution)])
	var goal: Array=w.profile()
	j.buttons.clear()
	s.rect(0,0,660,350,Color("17222e"))
	for i in 8:
		s.plank(i*87-23,0,86,262,Color("34404b").darkened((i%3)*.07))
	for i in 3:
		s.plank(0,231+i*39,660,38,Color("68483e").darkened(.1*i))
	for x in [18,638]:
		s.rect(x,9,5,220,Color("ac835a"))
		for y in [30,200]:s.disc(Vector2(x+2,y),5,GOLD)
	var action: String={"assay":"Смешать","infuse":"Влить","strain":"Процедить","bottle":"Запечатать","claim":"Забрать"}[b.current]
	match b.current:
		"assay":
			for i in 2:
				var x:=120+i*211
				var revealed: bool=bool(w.saw_sample & (1<<i))
				var selected: bool=i==d.grain and revealed
				var color:=hue if i==0 else GOLD
				flask(b,Vector2(x,144),1,color,-5,false)
				if selected:b.draw_arc(Vector2(x,144),80,.1,PI-.1,36,MINT,4,true)
				var msg := "Проба закрыта" if not revealed else ("Звенит · начало" if goal[0]==i else "Тихая · следом")
				text(b,x-99,34,198,msg,MINT if revealed else LIGHT)
				var label: String=Data.ITEMS[w.paid.keys()[i]]
				j.chip(b,"v"+str(i),label,Rect2(x-91,266,182,62),MINT if selected else LIGHT)
				j.buttons["v"+str(i)]=Rect2(x-91,45,182,283)
			s.ring(Vector2(537,119))
			s.disc(Vector2(537,119),22,hue.darkened(.4))
			s.line(537,115,584,58,GOLD,11)
			text(b,443,190,195,"Начать с")
			text(b,443,215,195,Data.ITEMS[w.paid.keys()[d.grain]] if w.saw_sample else "…",MINT)
		"infuse","strain":
			var filtering: bool=b.current=="strain"
			var level: float=44-24*d.zones[0]
			flask(b,Vector2(184,155),1.2,hue,level,false)
			if not filtering:
				for i in 3:
					var y:=155+1.2*(20-i*24)
					s.line(240,y,284,y,GOLD if i+1==goal[1] else LIGHT,5 if i+1==goal[1] else 2)
					text(b,288,y+6,30,str(i+1))
				for i in 3:
					var pos:=Vector2(372+78*i,127)
					var tint:=hue if d.zones[0]>i else INK
					s.disc(pos,23,tint)
					s.poly([pos+Vector2(-20,-10),pos+Vector2(0,-50),pos+Vector2(20,-10)],tint)
					s.disc(pos-Vector2(8,3),5,LIGHT)
				text(b,315,199,271,"Крепость · %d / 3"%d.zones[0],MINT,19)
			else:
				s.poly([Vector2(343,79),Vector2(574,79),Vector2(470,164),Vector2(446,164)],Color("714733"))
				for k in range(354,574,10+int(d.mode)*9):
					s.line(k,78,458+(k-458)*.08,160,GOLD,2)
				for k in 6:
					s.disc(Vector2(380+k*32,55+5*sin(b.beat*3+k)),4+goal[2]*4,hue)
				text(b,322,204,280,["Мелкие искры","Средние искры","Крупные искры"][goal[2]],MINT,20)
			for i in 3:
				var active: bool=i==int(d.mode if filtering else d.zones[0]-1)
				j.chip(b,"v"+str(i),Alembic.MESH[i] if filtering else "Капли ×"+str(i+1),Rect2(18+i*140,266,130,62),MINT if active else LIGHT)
		_:
			flask(b,Vector2(183,153),1.14,hue,-19,true)
			for i in w.bad_samples():s.disc(Vector2(163+19*i,205),7,INK)
			text(b,307,61,305,"Оценка · %.0f%%"%(w.finish()*100),hue,23)
			var rich: bool=w.finish()+.000001>=w.threshold()
			text(b,298,107,333,"Густой состав" if rich else "Обычный состав",MINT if rich else GOLD,21)
			text(b,300,155,323,"Выход ×%d"%(w.amount+int(w.finish()>=.95 and w.perks.get("decant",0)>0)))
			text(b,300,194,323,"Примесей · %d"%w.bad_samples())
			text(b,8,303,415,"Изучено · "+Alembic.NAMES[Alembic.KINDS.find(w.solution)],MINT)
	j.chip(b,"next",action,Rect2(450,266,193,62),GOLD)
