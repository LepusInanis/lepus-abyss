extends RefCounted
## A visual trace sampled from the live workbench geometry. Never dispatches
## input, owns the blank, changes a timer, or invokes a production command.
const HAND:=preload("res://modules/ui/handwork.gd")
const GOLD:=Color("ffe093")
const SHADOW:=Color("261c32d0")

static func zone(w:RefCounted)->int:
	var index:=0
	var width:=-1
	for i:int in w.form.die.size():
		var gap:int=absi(w.form.die[i]-w.form.state.zones[i])
		if gap>width:
			width=gap
			index=i
	return index

static func explain(b:Control)->String:
	var w:RefCounted=b.plan
	if w.carpentry():return "Избегайте сучка. Для ясеня ведите рубанок влево, для обычного дерева вправо."
	if w.hot_step() and not w.ready():return "Горн греет металл. Включите нагрев, у светлой полосы уберите огонь. Заготовка остывает."
	match b.current:
		"heat":return "Мехи подают воздух под угли. Следите за жаром и уберите огонь в светлой зоне."
		"pour":return "В тигле расплав. Удерживайте его до заполнения формы, затем отпустите. Перелив портит отливку."
		"move":return "Перетащите металл на наковальню. Остывшую деталь верните в горн кнопкой «Подогреть»."
		"wash":return "Шлак и примеси мешают чистой плавке. Уберите три серые частицы и продолжайте."
		"flip":return "Коснитесь заготовки у щипцов. После переворота порядок участков изменится."
		"quench":return "Вода упрочняет ровную кромку. Если есть заломы, выберите мягкий отпуск."
		"strike":
			var i:=zone(w)
			var gap:int=w.form.die[i]-w.form.state.zones[i]
			if w.form.state.stress:return "Есть залом. Выберите «Править» и ударьте по кривому краю. Металл остывает."
			if not gap:return "Контур совпал. Обработайте вторую сторону в режиме правки или нажмите «Далее»."
			return "Выберите «%s». Разница %d. Один удар меняет ширину на выбранную силу. Не перегревайте."%["Раздать" if gap>0 else "Вытянуть",absi(gap)]
		"assay":return "Сначала откройте обе пробы. Коснитесь звенящей ещё раз, чтобы она вошла в смесь первой."
		"infuse":return "Выберите число капель по золотому делению. Лишняя капля оставит осадок."
		"strain":return "Мелкие искры требуют шёлка, средние сетки, крупные сита. Сверьте фильтр перед очисткой."
		"bottle":return "Перед запечатыванием можно очистить смесь за энергию. Выход зависит от чистоты."
		"cut":
			if w.leather():return "Для этой выкройки выберите «%s». Неподходящая выделка снижает качество."%["Размять" if w.flexible() else "Уплотнить"]
			return "Следуйте кромке. Двойной крой экономит ткань, но требует аккуратности."
		"stitch":
			if w.leather():return "Совместите три крепления с золотыми кольцами. Исправьте лишние и скрепите крестом."
			return "Строчка бережёт ткань. Ведите иглу по кромке, следите за натяжением."
		"join","bind","fit":return "Поверните остриё к золотой риске. При ошибке правка требует энергии."
		"simmer":return "У края слабый огонь для рыбы. Корни требуют среднего жара, мясо сильного."
		"slice","mix":return "Разомните ягоды и мясо. Для остальных продуктов выберите ломтики."
		"saw":return "Начните над меркой и пилите до нижнего края. Не уводите пилу вбок."
		"mark":return "Отметьте центр золотой риски по мерке. Припуск зависит от детали."
		"pot":return "Положите корни раньше крупы. Корни прогреваются медленнее."
	return "Золотое кольцо показывает движение. Повторите его сами или коснитесь обоих концов."

static func cursor(b:Control,t:float)->Vector2:
	var w:RefCounted=b.plan
	if b.textile.supported(w):return b.textile.path(b,t)
	if w.carpentry():
		var lane:=1 if not w.knot(1) else (0 if not w.knot(0) else 2)
		return Vector2(lerpf(94,554,1.-t if "ash" in w.paid else t),92+lane*60)
	if w.hot_step() and not w.ready():return Vector2(93,273)
	match b.current:
		"heat","pour":return b.origin
		"wash":
			for i in 3:
				if not (b.detail.slag&(1<<i)):return HAND.SLAG[i]
			return HAND.CLEAN
		"strike":
			if not w.form.error() and not w.form.state.stress and w.form.state.blows[int(w.turned())]:return Vector2(572,46)
			var i:=zone(w)
			return Vector2(276+66*(4-i if w.turned() else i),lerpf(94,180,t))
		"flip":return Vector2(361,178)
		"mark":return Vector2(b.detail.line_x,165)
		"saw":return Vector2(b.detail.line_x,lerpf(101,245,t))
		"bind","join","fit":return HAND.CENTER+Vector2.from_angle(lerpf(b.detail.target+1.3,b.detail.target,t))*118
		"simmer":return Vector2(b.detail.cooking,230)
		"assay":
			var side:int=w.profile()[0] if w.saw_sample==3 else int(bool(w.saw_sample&1))
			return Vector2(120+211*side,149)
		"infuse":return Vector2(83+140*(w.profile()[1]-1),297)
		"strain":return Vector2(83+140*w.profile()[2],297)
		"bottle":return Vector2(546,297)
		"cut":
			if w.leather():return Vector2(110 if w.flexible() else 300,296)
		"stitch":
			for i in 5:
				if (i in w.eyelets())!=(w.form.state.zones[i]==4):return Vector2(105+i*112,188)
			return Vector2(119 if not w.form.state.joint else 533,296)
	return b.origin.lerp(b.goal,t)

static func show_move(b:Control)->void:
	var phase:=fposmod(float(b.beat),2.1)
	var t:=smoothstep(.26,1.56,phase)
	var p:=cursor(b,t)
	if phase>1.92:return
	var previous:=cursor(b,maxf(0,t-.3))
	for i in range(1,7):
		var next:=cursor(b,lerpf(maxf(0,t-.3),t,i/6.))
		if next!=previous:b.draw_line(previous,next,Color(GOLD,i*.12),6,true)
		previous=next
	var size:=20.+3.*sin(phase*8.)
	b.draw_arc(p,size,0,TAU,32,SHADOW,7,true)
	b.draw_arc(p,size,0,TAU,32,GOLD,3,true)
	b.draw_circle(p,6,SHADOW)
	b.draw_circle(p,4,GOLD)
