extends RefCounted
## A leatherworker hardens or softens the blank, then matches its three
## mounting points to the backing. The paid piece stores every pin.
const WAX:=Color("ffcc82")
const THREAD:=Color("a7f4e1")
const DARK:=Color("271920")

static func input(b: Control, name: String)->void:
	var w:RefCounted=b.plan
	var d:Dictionary=w.form.state
	match name:
		"soften":d.prep=1
		"harden":d.prep=0
		"thread":d.joint=1-d.joint
		"finish":
			if b.current=="stitch" and d.zones.count(4)!=3:
				b.tip.text="Поставьте три крепления. Лишнее снимите касанием."
				return
			b.ui.command.emit("work/act")
			return
		_:
			var i:=name.right(1).to_int()
			d.zones[i]=3 if d.zones[i]==4 else 4
	b.stamp=""
	b.refresh()

static func instructions(b:Control)->void:
	var w:RefCounted=b.plan
	b.assist.visible=false
	if b.current=="cut":
		b.hint.text="Подберите выделку шкур под назначение детали."
		b.tip.text="Для обуви и стёганки кожу разминают. Для жёстких доспехов уплотняют."
		b.advice.text="Нужен сгиб" if w.flexible() else "Нужна жёсткость"
	else:
		b.hint.text="Установите три заклёпки напротив золотых проушин. Выберите шов и закрепите."
		b.tip.text="Снимите лишнее повторным касанием. Крест надёжнее удерживает кожу."
		b.advice.text="Совмещено · %d из 3"%w.eyelet_fit()
		b.fixes.text="Заклёпок · %d / 3"%w.form.state.zones.count(4)

static func paint(b:Control)->void:
	var w:RefCounted=b.plan
	var d:Dictionary=w.form.state
	var j:RefCounted=b.jig
	var s:RefCounted=b.surface
	j.buttons.clear()
	s.rect(0,0,660,348,DARK)
	for i in 6:s.plank(4+i*110,0,108,348,Color("483539"))
	var leather:=Color("c98257") if d.prep else Color("944e35")
	# Raw skin and the paper template are separate outlines.
	if b.current=="cut":
		var skin:=[Vector2(45,28),Vector2(124,48),Vector2(203,19),Vector2(341,44),Vector2(524,21),Vector2(623,55),Vector2(592,122),Vector2(627,199),Vector2(510,236),Vector2(414,216),Vector2(282,239),Vector2(208,217),Vector2(53,249),Vector2(71,155)]
		s.poly(skin,leather)
		for i in 16:
			var x:=91+29*i
			var wave:=13*sin(i*1.9) if d.prep else 2.
			s.line(x,67,x+wave,124,leather.darkened(.17),5)
			s.line(x+wave,124,x,201,leather.darkened(.17),5)
		var pattern:=PackedVector2Array([Vector2(137,69),Vector2(524,69),Vector2(486,187),Vector2(341,209),Vector2(175,187),Vector2(137,69)])
		if w.flexible():
			pattern[2]=Vector2(547,192)
			pattern[4]=Vector2(137,213)
		b.draw_colored_polygon(pattern.slice(0,5),Color("fae3b559"))
		b.draw_polyline(pattern,WAX,4,true)
		for i in 5:s.disc(pattern[i],8,DARK)
		j.chip(b,"soften","Размять",Rect2(18,266,185,59),THREAD if d.prep else WAX)
		j.chip(b,"harden","Уплотнить",Rect2(216,266,185,59),THREAD if not d.prep else WAX)
		j.chip(b,"finish","Вырезать",Rect2(433,266,205,59),THREAD)
	else:
		s.plank(33,38,592,84,Color("5e392d"))
		s.plank(33,140,592,108,leather)
		for i in 5:
			var x:=105+i*112
			var ready:bool=d.zones[i]==4
			var marked:bool=i in w.eyelets()
			var color:=WAX if marked else DARK
			var point:=Vector2(x,188)
			j.buttons["pin"+str(i)]=Rect2(x-49,95,98,152)
			s.disc(Vector2(x,80),23,DARK)
			b.draw_arc(Vector2(x,80),17,0,TAU,24,color,5,true)
			if ready:
				for side in [-1,1]:
					s.line(x+side*12,88,x+side*(-12 if d.joint else 12),182,THREAD if marked else WAX,5)
				s.disc(point,28,DARK)
				s.disc(point,23,WAX)
				s.disc(point-Vector2(6,7),7,Color("ffeac4"))
			else:
				s.disc(point,20,DARK)
				b.draw_arc(point,29,0,TAU,24,THREAD,2,true)
		j.chip(b,"thread","Крест" if d.joint else "Строчка",Rect2(18,266,203,59))
		j.chip(b,"finish","Закрепить",Rect2(433,266,205,59),THREAD)
