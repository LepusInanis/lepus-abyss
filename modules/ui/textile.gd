extends RefCounted
## Tailor and rope-maker operations use a continuous path in the cloth's
## coordinates. Measure sideways deviation by distance, not event count.
## A start/end tap pair remains available for limited dexterity.
const INK:=Color("241925")
const THREAD:=Color("ffe2a4")
const HEM:=Color("a7ffdc")
const CLOTH:=Color("855080")
const START:=107.
const SPAN:=440.
var amount:=0.
var deviation:=0.
var last:=Vector2.ZERO

func supported(w:RefCounted)->bool:
	return not w.leather() and w.current() in ["cut","stitch","strip","twist"]

func prepare(b:Control)->void:
	amount=0.
	deviation=0.
	b.origin=path(b,0.)
	b.goal=path(b,1.)

func path(b:Control,t:float)->Vector2:
	var h:float
	match b.current:
		"stitch":
			h=148.+(36. if b.plan.recipe.begins_with("bag.") else -34.)*sin(t*PI)
		"strip":
			h=163.-30.*t
		"twist":
			h=157.+31.*sin(t*TAU)
		_:
			h=164.-32.*sin(t*PI)-13.*sin(t*TAU)
	return Vector2(START+t*SPAN,h)

func instructions(b:Control)->void:
	match b.current:
		"stitch":b.hint.text="Проведите иглу по кромке слева направо. По ткани ведите строчку, кожу шейте крестом."
		"cut":b.hint.text="Режьте ножницами вдоль контура. Двойной крой экономит шнур, но требует аккуратности."
		"strip":b.hint.text="Подцепите край слева и снимите ленту луба по волокнам."
		"twist":b.hint.text="Ведите веретено по изгибу. Витки скручивают полосы в прочный шнур."
	b.tip.text="Проведите от катушки слева к узлу справа. Можно коснуться сначала начала, затем конца."
	if b.current=="cut":
		if b.plan.paid.get("fiber",0)>=3:
			b.tip.text="Двойной крой и качество от %d%% вернут один шнур."%(81 if b.plan.perks.has("warp") else 91)
		else:
			b.hint.text="Режьте вдоль светлой выкройки. Отдельные детали сойдутся у кромки."
	if b.current=="strip":b.tip.text="Полосы пойдут на шнур. Не отрывайте палец до конца разметки."
	if b.chosen:b.tip.text="Коснитесь узла справа, чтобы закрепить конец."

func input(b:Control,p:Vector2,idx:int,down:bool,move:bool)->void:
	if b.finger==-9:
		if move or not down:return
		if b.chosen and p.distance_to(b.goal)<60:
			b.finger=idx
			last=b.goal
			return
		if p.distance_to(b.origin)>60:return
		b.finger=idx
		b.held=true
		b.chosen=false
		amount=0.
		deviation=0.
		last=b.origin
	if idx!=b.finger:return
	if b.held:
		var t:=clampf((p.x-START)/SPAN,0,1)
		if t>amount:
			var delta:=t-amount
			var offset:=absf(p.y-path(b,t).y)
			deviation+=delta*maxf(0.,offset-b.plan.precision*.6)
			last=p
			amount=t
		b.queue_redraw()
	if move or down:return
	b.finger=-9
	b.held=false
	if p.distance_to(b.goal)<=59 and (amount>.81 or b.chosen):
		b.plan.cut_score=clampf(1.-deviation/62.,.3,1.)
		b.success_at=b.goal
		b.chosen=false
		b.ui.command.emit("work/act")
	else:
		b.chosen=amount<.1 and p.distance_to(b.origin)<60
		amount=0.
		b.stamp=""
		b.refresh()

func draw(b:Control)->void:
	var s:RefCounted=b.surface
	var rope:bool=b.current in ["strip","twist"]
	var sewing:bool=b.current=="stitch"
	var state:Dictionary=b.plan.form.state
	s.rect(0,0,660,348,INK)
	for i in 6:s.plank(112*i,0,110,348,Color("48303a").darkened((i%3)*.09))
	if not rope:
		s.plank(61,56,536,191,CLOTH.darkened(.41))
		if state.prep:s.plank(72,49,526,193,CLOTH.lightened(.12))
		s.plank(72,45,520,186,CLOTH)
		for i in 25:
			s.line(75+21*i,49,75+21*i,224,Color("e4caff23"),1)
		for i in 14:s.line(77,51+12*i,582,51+12*i,Color("e4caff20"),1)
	elif b.current=="strip":
		s.plank(65,92,530,126,Color("994e32"))
		for i in 9:
			s.line(70,128+i*10,586,90+i*10,Color("eca961"),2)
	for i in 40:
		var t:=i/40.
		var a:=path(b,t)
		var z:=path(b,t+.025)
		var worked:bool=t<amount
		if rope:
			for side:int in [-1,1]:
				var y:=side*13.
				var q:=y
				if worked and b.current=="twist":
					y=side*cos(44.*t)*7.
					q=side*cos(44.*(t+.025))*7.
				if worked and b.current=="strip" and side<0:
					y-=24.
					q-=24.
				s.line(a.x,a.y+y,z.x,z.y+q,THREAD.darkened(.19 if side>0 else 0.),7)
		else:
			if worked and not sewing:
				s.line(a.x,a.y,z.x,z.y,INK,7)
				s.line(a.x,a.y+6,z.x,z.y+6,THREAD,2)
			elif sewing:
				s.line(a.x,a.y,z.x,z.y,INK,4)
				if worked:
					s.line(a.x,a.y-7,z.x,z.y+7,THREAD,3)
					if state.joint:s.line(a.x,a.y+7,z.x,z.y-7,THREAD,3)
		if not worked and i%2==0:s.line(a.x,a.y,z.x,z.y,HEM,3)
	for t in [0.,1.]:
		b.draw_arc(path(b,t),34,0,TAU,32,INK,9,true)
		b.draw_arc(path(b,t),34,0,TAU,32,HEM if t==1. else THREAD,3,true)
	var at:=path(b,amount)
	b.draw_set_transform(at)
	if rope:
		s.plank(-7,-51,14,103,Color("9e562f"))
		for i in 7:s.line(-16,-23+7*i,15,-18+7*i,THREAD,7)
	elif sewing:
		s.line(-32,-26,14,11,Color("d3f0ff"),4)
		b.draw_arc(Vector2(-32,-26),6,0,TAU,18,Color("cbe4fa"),3,true)
		b.draw_arc(Vector2(-56,-7),32,-1.,2.,24,THREAD,3,true)
	else:
		for side:int in [-1,1]:
			var angle:=side*(.29+.17*sin(44.*amount))
			b.draw_set_transform(at,angle)
			s.line(-40,0,47,0,Color("c6d3e2"),6)
			b.draw_arc(Vector2(-40,0),12,0,TAU,24,THREAD,6,true)
		s.disc(Vector2.ZERO,6,INK)
	b.draw_set_transform(Vector2.ZERO)
	if b.held:
		s.line(at.x,at.y,last.x,last.y,Color("ffd797"),2)
		b.detail.label(b,Vector2(373,304),"Точность · %d%%"%roundi(100.*clampf(1.-deviation/62.,.3,1.)),249,HEM)
	b.jig.paint(b)
