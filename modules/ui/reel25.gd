extends Control
## A deterministic, silent replay. Poses come from Studio, outcomes from paired
## game actions. No reference to a live Journey, clock, input map or world RNG.
const DATA:=preload("res://modules/ui/footage25.gd").CLIPS
const R:=preload("res://modules/game/progression.gd")
const Catalog:=preload("res://modules/game/catalog.gd")
const DURATION:=4.8
const VIOLET:=Color("c7abff")
const GOLD:=Color("ffd19a")
const MINT:=Color("90f1d0")
const TEXT:=Color("f1ebfe")
const DARK:=Color("161520")
const INK:=Color("292739")
const STONE:=["stone","pick","ore","copper_ore","quartz","geode","vein","seam","shale"]
const BEASTS:=["deer","boar","rabbit","wolf","fox","sentinel"]
const WATER:=["banks","field_bankwatch","field_dam","field_reeds","field_ring","field_tidebook"]
const RAIN:=["an_drizzle","field_lee","field_rain","damp_cloak","rain_rest","field_furrows"]
const CHANCE:=["night_line","brace","wedge"]
const DRILL:=["field_bud","field_picktip","field_faces","field_point","field_glow","field_backcut"]
var id:=""
var track:=""
var cue:Array
var node:Dictionary
var textures:Dictionary={}
var symbol:Texture2D
var actor:=""
var other:=""
var sky:=""
var event:=""
var elapsed:=0.
var paused:=false
var suspended:=false
var selected:=1
var adjacent:=false
var pause_button:Button
var step_button:Button
var rank_button:Button
var frame_serial:=0
var font:Font

func reel(key:String)->Texture2D:
	if not textures.has(key):textures[key]=load("res://modules/ui/reels/"+key+".webp")
	return textures[key]

func configure(ui:Control,key:String,owned:int,art:String)->void:
	id=key
	node=R.TREE[id]
	track=node.track
	selected=clampi(owned+1,1,node.cap)
	cue=DATA[key]
	font=get_theme_default_font()
	symbol=VDUI.icon(art)
	var subject:String=cue[1]
	actor="give"
	sky="day"
	other=""
	var story:Dictionary={
		"smith":"Обработка металла","engineer":"Верстак","builder":"Стройка","merchant":"Лавка",
		"adventure":"В пути","hunt":"Схватка","nature":"Наблюдение","cook":"У очага",
		"farmer":"Грядка","alchemist":"Лаборатория","angler":"Проводка","process":"Разделка","gather":"Добыча"}
	event=story[track]
	match track:
		"nature":
			actor="idle"
			other=subject if subject in BEASTS else ("rabbit" if key.begins_with("field_") else "deer")
			if id in WATER or id in ["birdsong","plume","field_pinion"]:other=""
			if id=="watch":event="Олень в 6 м  ·  ясный день"
			elif id=="recognise":event="Редкий окрас"
			elif id=="scars":event="Элитный зверь"
			elif id=="oldstone":event="Под землёй"
		"gather":
			actor="pick" if subject in STONE or id in STONE or id in ["streak","coldrock","field_picktip","field_gravel","field_faces","field_quarry","field_frost","field_chips","field_salts","field_grip","field_point","field_glow","field_panning"] else "axe"
			if id=="pack":actor="walk"
		"angler":actor="give" if cue[0]=="Рецепт" else "rod"
		"builder","smith","engineer":actor="hammer"
		"merchant":other="shop"
		"farmer":actor="hoe" if id in ["soil","soilbed","mulch","furrow","field_terrace"] else "plant"
		"adventure":
			actor="walk"
			if id in ["camping","forage","bivouac","rain_rest","dry_hearth","quilt"]:actor="rest"
			if id in ["breathe","cross_step"]:actor="dodge"
			if id in ["poultice","linen","knots","restitch","field_medic","trail_wrap","below","canteen","cork","salt_tab","cold_spring","wind","ascent","olympus","deep_draw","second_watch","spring","brink"]:actor="give"
			if id=="brace_again":actor="shield"
		"process":actor="skinning_knife"
		"hunt":
			actor={"battleaxe":"maul","dirk":"dagger","warpick":"maul","club":"maul","sabre":"sword"}.get(subject,subject)
			if id in ["sidestep","h_slip"]:actor="dodge"
			elif id in ["parry","pivot","riposte"]:actor="shield"
			other="sentinel" if id in ["h_anchor","h_ribs"] else "boar"
	if key in ["night_line","night_eye","coldrock","field_tidebook","field_glow","field_lichen","oldstone","dew","canopy","bivouac","below","flue","bank_fire"]:sky="night"
	if key in ["dawn","dusk"]:sky=key
	if key in RAIN:sky="rain"
	if key in ["field_frost","field_hothouse","quilt","cold_stride"]:sky="snow"
	if key=="field_wool":
		actor="axe"
		other=""
		event="Дерево с гнездом  ·  25 % мест"
		symbol=VDUI.icon("feather")
	if key in ["flue","bank_fire"]:event="Костёр  ·  остаток от 50 с"
	if key in CHANCE:event+="  ·  20 равных интервалов"
	elif key!="watch" and subject in Catalog.ITEMS and cue[0]!="Рецепт":
		var title:String=Catalog.ITEMS[subject]
		if title.length()<25:event+="  ·  "+title
	if key.begins_with("field_") and track=="farmer":event+="  ·  время сжато"
	if id=="broker":event="50 поставок  ·  время сжато"
	reel(actor)
	if other:reel(other)
	if actor not in ["walk","idle","rest"]:reel("idle")
	mouse_filter=MOUSE_FILTER_STOP
	ui.text(self,node.name,Rect2(94,8,425,52),24,TEXT).horizontal_alignment=HORIZONTAL_ALIGNMENT_LEFT
	ui.text(self,event,Rect2(523,9,487,50),18,VIOLET).horizontal_alignment=HORIZONTAL_ALIGNMENT_RIGHT
	var desc:Label=ui.text(self,node.effect,Rect2(26,422,984,74),18,TEXT)
	desc.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
	pause_button=ui.small_button(self,"Пауза","reel/pause",Rect2(22,502,145,54))
	ui.small_button(self,"С начала","reel/again",Rect2(179,502,145,54))
	if node.cap>1:
		rank_button=ui.small_button(self,"","reel/rank",Rect2(346,502,163,54))
		step_button=ui.small_button(self,"","reel/step",Rect2(522,502,270,54))
		set_rank(selected)
	ui.small_button(self,"К дереву","reel/close",Rect2(832,502,181,54),true)
	pause_button.grab_focus()

func left_rank()->int:return selected-1 if adjacent else 0
func set_rank(n:int)->void:
	selected=clampi(n,1,node.cap)
	if selected==1:adjacent=false
	if rank_button:
		rank_button.text="Ранг %d / %d  ›"%[selected,node.cap]
		step_button.disabled=selected==1
		step_button.text="Сравнить с нулём" if adjacent else "С предыдущим рангом"
	elapsed=0
	queue_redraw()

func control(action:String)->void:
	match action:
		"pause":paused=not paused
		"again":
			elapsed=0
			paused=false
		"rank":
			adjacent=false
			set_rank(selected%node.cap+1)
		"step":
			adjacent=not adjacent
			set_rank(selected)
	pause_button.text="Продолжить" if paused else "Пауза"
	queue_redraw()

func _notification(what:int)->void:
	if what in [NOTIFICATION_APPLICATION_PAUSED,NOTIFICATION_APPLICATION_FOCUS_OUT]:suspended=true
	if what in [NOTIFICATION_APPLICATION_RESUMED,NOTIFICATION_APPLICATION_FOCUS_IN]:suspended=false

func _process(dt:float)->void:
	if paused or suspended or not is_visible_in_tree():return
	elapsed=fmod(elapsed+minf(.15,dt),DURATION)
	queue_redraw()

static func format_value(amount:Variant)->String:
	if amount is bool:return "Да" if amount else "Нет"
	if amount is String:return amount
	return String.num(float(amount),4).replace(".",",")

func label(t:String,x:float,y:float,width:float,px:int,color:Color)->void:
	while px>13 and font.get_string_size(t,HORIZONTAL_ALIGNMENT_LEFT,-1,px).x>width:px-=1
	draw_string(font,Vector2(x,y),t,HORIZONTAL_ALIGNMENT_CENTER,width,px,color)

func line(x:float,y:float,u:float,v:float,c:Color,w:float=2)->void:
	draw_line(Vector2(x,y),Vector2(u,v),c,w,true)

func oval(x:float,y:float,r:float,h:float,c:Color)->void:
	var points:=PackedVector2Array()
	for i in 28:points.append(Vector2(x,y)+Vector2(r,h)*Vector2.RIGHT.rotated(i*TAU/28.))
	draw_colored_polygon(points,c)

func stamp(t:String,x:float,y:float,height:float,phase:float,tone:=Color.WHITE)->void:
	var f:=clampi(floori(phase*16),0,15)
	var tex:=reel(t)
	var tile:=tex.get_size()*.25
	draw_texture_rect_region(tex,Rect2(x-height*.5,y-height*.925,height,height),Rect2(Vector2(f%4,f/4)*tile,tile),tone)

func badge(x:float,y:float,w:float)->void:
	if symbol:
		draw_texture_rect(symbol,Rect2(x-w/2,y-w/2,w,w),false)
	else:draw_circle(Vector2(x,y),w*.35,VIOLET,true,-1,true)

func pinetree(x:float,y:float,h:float,c:Color)->void:
	line(x,y,x,y-h*.78,c,3.)
	for i in 3:
		var w:=h*(.27-i*.042)
		var b:=y-h*(.12+i*.21)
		draw_colored_polygon(PackedVector2Array([Vector2(x-w,b),Vector2(x,b-h*.46),Vector2(x+w,b)]),c)

func landscape(t:float)->void:
	var night:=sky=="night"
	var indoors:=track in ["cook","alchemist","smith","engineer","merchant"]
	var color:Color={"night":Color("262744"),"day":Color("537e91"),"rain":Color("435772"),"snow":Color("718294"),"dusk":Color("b27675"),"dawn":Color("d7987d")}[sky]
	if indoors:color=Color("563b47")
	for i in 17:draw_rect(Rect2(0,40+i*10,490,11),color.lerp(Color("e5bd9b") if not night else Color("695484"),i*.032))
	if not indoors:
		draw_circle(Vector2(368,92),25,Color("ffe5ba8a"),true,-1,true)
		if night:draw_circle(Vector2(378,85),22,color,true,-1,true)
		for j in 2:
			var ridge:=PackedVector2Array([Vector2(0,228)])
			for i in 50:
				var x:=10.*i
				ridge.append(Vector2(x,139+j*31+25*sin(i*.27+j)+8*sin(i*.75)+4*cos(i*2.7)))
			ridge.append(Vector2(490,228))
			draw_colored_polygon(ridge,Color("535674") if j==0 else Color("30465a"))
		for i in 14:
			pinetree(25+i*34+sin(i*3.)*10,211,38.+(i*57)%87,Color("20394a"))
	else:
		for i in 10:draw_rect(Rect2(i*49,40,47,160),Color("32243990"))
		for i in 2:
			var x:=20+i*361
			draw_rect(Rect2(x,62,90,90),Color("352738"))
			for j in 4:draw_rect(Rect2(x+8+38*(j%2),70+38*(j/2),35,35),Color("fdb07f"))
		for i in 3:
			draw_rect(Rect2(142,80+i*49,203,9),Color("342334"))
			for k in 6:
				var x:=159+k*32
				var y:=70+i*49
				draw_rect(Rect2(x-3,y-17,6,9),Color("c99e78"))
				draw_circle(Vector2(x,y),9,Color("6d9097") if (k+i)%2 else Color("b76f50"),true,-1,true)
	draw_rect(Rect2(0,205,490,79),Color("4b3944") if indoors else Color("39544d"))
	for i in 16:
		var x:=float((i*71)%425)
		line(x,215+i*4,x+18+i,215+i*4,Color("efd1982d"))
	if sky in ["snow","rain"]:
		for i in 70:
			var x:=fmod(i*113.+t*412,480.)
			var y:=fmod(i*83.+t*721,205.)+44.
			line(x,y,x+3,y+(11 if sky=="rain" else 2),Color("cbecff8a"),1.4)

func workbench(t:float,p:float,done:float,amount:float)->void:
	var x:=256.
	if track in ["engineer","builder","angler"]:
		for i in 4:
			var y:=218-i*13.
			var drift:=(1.-smoothstep(.2+i*.08,.37+i*.08,t))*54
			draw_rect(Rect2(x-58+drift,y,135,12),Color("aa694f"))
			line(x-58+drift,y,x+75+drift,y,GOLD)
		for i in 4:
			line(x-50,166+i*13,x-50,166+i*13+3,Color("312733"),3)
		if track=="builder":
			for j in 2:draw_rect(Rect2(210+j*98,147,10,89),Color("6b4142"))
	else:
		oval(269,230,98,13,Color("17152280"))
		for i in 9:
			var z:=sin(i*31.4+i+t*29.)
			oval(215+i*14,207,12,16+z*6,Color("ed7143"))
			oval(215+i*14,209,6,9+z*4,Color("ffc868"))
		if track=="smith":
			draw_rect(Rect2(222,178,92,44),Color("2a2533"))
			draw_rect(Rect2(193,168,139,15),Color("7e7685"))
			var length:=50.+done*clampf(amount,5,50)
			draw_rect(Rect2(210,155,length,13),Color("fa653b").lerp(GOLD,done))
			line(211,155,210+length,155,Color("ffe1ac"),3)
		else:
			oval(272,175,67,35,Color("342d3f"))
			oval(272,155,69,14,Color("aa7e76"))
			oval(272,155,63,10,MINT if track=="alchemist" else GOLD)
			for i in 5:
				var f:=fmod(i*.46+t*4,1.)
				draw_circle(Vector2(253+38*sin(i*7.+t*7),157-f*68),f*9,Color(1,.9,.8,.67*(1-f)))
	if p>0:
		for i in 12:
			line(x+cos(i*4.)*p*43,153-p*(93-i*5)+p*p*46,x+cos(i*4.)*p*42,157-p*(93-i*5)+p*p*46,Color(1,.82,.4,1-p),2.6)

func pond(t:float,landed:float,amount:float)->void:
	var x:=386.-landed*(42.+clampf(amount,0,35))
	draw_rect(Rect2(204,199,286,85),Color("295b71"))
	for i in 12:
		var u:=219.+fmod(i*43.+t*71.,219.)
		line(u,207+i*6,u+29,207+i*6,Color("79afbb66"))
	if actor=="rod":
		line(186,110,x,211+sin(t*22)*3,Color("fff3cfaf"),1)
		draw_circle(Vector2(x,212+sin(t*22)*3),6,Color("ff9580"),true,-1,true)
	oval(x,234+4*sin(t*16),26,9,Color("cae5da"))
	line(x+21,232,x+34,224+sin(t*34)*5,MINT,6)
	line(x+21,234,x+34,242+sin(t*34)*5,MINT,6)
	draw_circle(Vector2(x-16,233),2,DARK)
	if actor=="rod":
		draw_arc(Vector2(x,211),10.+fmod(t*80,31.),0,TAU,32,Color("ffffff50"),1.4)
		var width:=clampf(35+amount*.85,36,90)
		line(297,110,440,110,DARK,10)
		line(368-width*.5,110,368+width*.5,110,MINT,6)
		draw_circle(Vector2(368+57*sin(t*13),110),6,GOLD,true,-1,true)

func side(index:int,t:float)->void:
	var trained:=index==1
	var rank:=selected if trained else left_rank()
	var value:Variant=cue[rank+2]
	var amount:=float(value) if value is not String else 0.
	var colour:=MINT if trained else GOLD
	var step:=smoothstep(.41,.6,t)
	var p:=clampf((t-.404)*3.9,0,1)
	var phase:=clampf((t-.16)*2.02,0,.998)
	var push:=smoothstep(.01,.29,t)
	var x:=104.+push*24.
	var y:=240.
	var pose:=actor
	if actor in ["walk","idle","rest","rod"]:phase=fmod(t*(4. if actor in ["walk","rod"] else 1.65),1.)
	if actor=="walk":x=96.+t*(62. if id in ["pack","pack_lace"] else 264.)
	if actor=="dodge":x=168.-step*78.
	if cue[0]=="Рецепт" and not value:pose="idle"
	if t<.16 and actor not in ["walk","idle","rest"]:pose="idle"
	landscape(t)
	if (track in ["smith","builder","engineer","cook","alchemist"] and cue[0]!="Рецепт") or (cue[0]=="Рецепт" and value):
		workbench(t,p,step,amount)
	if track=="merchant":
		stamp(other,375,242,208,fmod(t*1.6,1.))
		draw_rect(Rect2(189,186,148,48),Color("623b3f"))
		draw_rect(Rect2(178,171,170,16),Color("c48a5a"))
		var pay:bool=cue[0]=="Покупка"
		for j in 6:
			var a:=smoothstep(.19+j*.044,.52+j*.044,t)
			var pos:=Vector2(lerpf(175,332,a if pay else 1.-a),159.-sin(a*PI)*64-j*3)
			draw_circle(pos,9,Color("d68c49"),true,-1,true)
			draw_circle(pos,6,GOLD,true,-1,true)
		badge(lerpf(289,206,step if pay else 1.-step),144,46)
		if cue[0] in ["Покупка","Продажа"] and t>.4:
			label("Кошелёк   "+str(200+int(amount*step)*(-1 if pay else 1)),213,82,219,19,colour)
	if (track=="angler" and cue[0]!="Рецепт") or id in WATER:pond(t,step,amount)
	if track=="nature" and id!="field_wool":
		if other:
			var distance:=317.
			if cue[0]=="Бегство, м":distance+=smoothstep(.25,.65,t)*maxf(0,amount-2.)*45.
			oval(distance,222,58,9,Color("10172865"))
			stamp(other,distance,231,236,fmod(t*1.78,1.))
		if id in ["birdsong","plume","field_pinion","field_bankwatch","field_reeds"]:
			var flight:=sin(t*31)*11.
			var drift:=smoothstep(.31,.67,t)*maxf(0,amount-1.9)*42. if id=="birdsong" else 0.
			line(336+drift,125,312+drift,115+flight,TEXT,4)
			line(336+drift,125,358+drift,115+flight,TEXT,4)
		var reach:bool=cue[0]=="Дальность, м"
		if reach:
			var target:=6. if id=="watch" else minf(cue[3],cue[2]+2.)
			var end:=125.+184.*amount/target
			line(125,244,minf(end,464),244,colour,4)
			for i in int(target)+1:
				var u:=125+184.*i/target
				line(u,238,u,251,TEXT)
			label("%s м"%format_value(target),271,271,80,18,TEXT)
			if t>.4:
				label("Запись в бестиарии" if amount>=target else "Далеко для записи",8,80,295,18,colour)
		draw_arc(Vector2(319,158),92.-push*34,0,TAU,60,Color("ebeaec96"),1.8,true)
	if (track=="gather" or id=="field_wool") and actor!="walk":
		if actor=="pick":
			for j in 3:
				oval(249+j*32,204+step*8,32,44-absf(j-1)*15,Color("7d8293"))
				line(233+j*32,210+step*8,253+j*32,177+step*8,Color("c6d9db"),4)
		else:
			var lean:=sin(p*PI)*4
			line(258,228,258+lean,94,Color("6b433d"),24)
			line(254,225,249+lean,96,Color("926451"),6)
			for j in 3:
				oval(236+j*28+lean,108-27*(j%2),43,35,Color("2a6555") if j!=1 else Color("58865c"))
		if id=="field_wool":
			oval(287,140+sin(t*12)*2,23,9,Color("674235"))
			line(261,136,302,145,GOLD)
			line(296,133,273,143,GOLD)
		for j in 8:
			var direction:=Vector2.from_angle(PI*j/7+PI)
			var chip:=Vector2(245,174)+direction*p*75+Vector2(0,p*p*55)
			draw_circle(chip,4,Color(.99,.78,.62,1-p))
	if track=="farmer":
		for j in 3:
			var h:=21.+step*(32.+minf(43,amount))
			var u:=246.+69*j
			oval(u,228,36,13,Color("8b5a48"))
			line(u,224,u,224-h,MINT,4)
			for k in 4:
				var leaf:=1 if k%2 else -1
				line(u,220-h*k*.2,u+leaf*19,209-h*k*.21,Color("aad578"),7)
			draw_circle(Vector2(u,224-h),5+step*7,Color("f49e62"))
	if track=="hunt":
		var gap:=89. if actor=="bow" else (51. if actor=="spear" else 0.)
		var target:=300.+gap+sin(p*PI)*19.
		oval(target,227,71,11,Color("18202faa"))
		stamp(other,target,235,219,fmod(t*1.8,1.),Color.WHITE.lerp(Color("ff8970"),sin(p*PI)))
		if actor=="bow":line(198+step*136,155,232+step*136,151,GOLD,3)
		if cue[0]=="Урон":
			line(target-54,96,target+54,96,DARK,9)
			line(target-54,96,target+54-minf(amount*3.,108.)*step,96,Color("ee807e"),6)
		if p>0:draw_arc(Vector2(248+gap,165),7.+p*48.,-.9,3.8,34,Color(1,.92,.72,1-p),4)
	if track=="process" and (cue[0]!="Рецепт" or value):
		oval(281,226,93,15,Color("2b2735"))
		oval(277,201,74,25,Color("976045"))
		for j in 6:
			var u:=235+j*19.
			line(u,186,u+8,213,Color("c88b6d") if j<step*6 else Color("754941"),4)
	if track=="adventure" and actor=="rest":
		for j in 6:
			oval(236+j*12,221,14,24+9*cos(t*25+j),Color("fc844c"))
			oval(236+j*12,229,9,14+5*sin(t*24+j),GOLD)
	oval(x,229,61,10,Color("12192672"))
	stamp(pose,x,y,216,phase)
	if id in CHANCE:
		for j in 20:
			var trial:=(j*7%20+.5)*5.
			var at:=Vector2(47+j*21,264)
			draw_circle(at,6,DARK)
			if t*27.>=j:draw_circle(at,5,colour if trial<amount else Color("75788a"))
	elif track=="adventure" or node.type=="active":
		for j in 6:
			var ang:=TAU*j/6.+t*3.
			draw_circle(Vector2(x,165)+Vector2.from_angle(ang)*(37+step*28),2.+step*2,colour)
	if t>.40 and (track not in ["nature","merchant"] or id=="field_wool"):
		var qty:=clampi(int(amount),0,5) if cue[0] in ["Добыча","Урожай","Порции","Добавка","Семена"] else int(not (value is bool and not value))
		for j in qty:
			badge(418-j*32,189-step*52+sin(t*15+j)*4,44)
	if t>.4 and id not in CHANCE:
		outcome(t,rank,value)
		if value is not bool:instrument(t,rank,amount)
	draw_rect(Rect2(0,0,490,43),INK)
	label(("С талантом" if trained else ("Без таланта" if not rank else "Предыдущий ранг"))+"    ·    "+str(rank),0,29,490,19,colour)
	draw_rect(Rect2(0,284,490,53),INK)
	label(cue[0],8,318,262,19,TEXT)
	var result:=format_value(value)
	if id in ["an_reeds","an_soft"]:result="Сход" if value else "На леске"
	if id=="caution":result="Нападает" if value else "Не нападает"
	if cue[0]=="Рецепт":result="Доступен" if value else "Закрыт"
	label(result if t>=.40 else "…",270,319,204,24,colour)

func _draw()->void:
	if not id:return
	frame_serial+=1
	draw_rect(Rect2(Vector2.ZERO,size),DARK)
	badge(56,34,49)
	var t:=elapsed/DURATION
	for index in 2:
		draw_set_transform(Vector2(22+index*502,68))
		side(index,t)
	draw_set_transform(Vector2.ZERO)
	line(22,418,1014,418,INK,4)
	line(22,418,22+992*t,418,VIOLET,4)

# Results are sampled from both arms of the same experiment. The dial
# represents a measured delay; pips are discrete items, never percentages.
func outcome(t:float,rank:int,value:Variant)->void:
	var meter:String=cue[0]
	var flash:=smoothstep(.40,.58,t)
	var ink:=Color("171626e8")
	var at:=Vector2(429,94-(1.-flash)*15.)
	if value is bool:
		var succeeds:bool=not value if id in ["an_reeds","an_soft","caution"] else value
		draw_circle(at,25,ink,true,-1,true)
		var p:=at.x
		var h:=at.y
		if succeeds:
			line(p-11,h,p-3,h+9,MINT,5)
			line(p-3,h+9,p+13,h-11,MINT,5)
		else:
			line(p-9,h-9,p+9,h+9,Color("ff979c"),4)
			line(p-9,h+9,p+9,h-9,Color("ff979c"),4)
		if meter=="Рецепт" and rank:
			var row:Array=preload("res://modules/game/balance.gd").RECIPES[id]
			draw_rect(Rect2(167,52,224,45),ink)
			label("До %d  ·  %s"%[row[3],Catalog.ITEMS.get(row[2],row[2])],173,80,212,17,MINT)
	elif meter.ends_with(", с") or meter=="Пауза ×":
		var maximum:=maxf(.001,maxf(float(cue[2]),float(cue[-1])))
		draw_circle(at,25,ink,true,-1,true)
		var tip:=TAU*flash*float(value)/maximum
		if tip>.001:draw_arc(at,18,-PI/2,tip-PI/2,35,GOLD,4,true)
		var b:=at+Vector2.UP.rotated(tip)*15
		line(at.x,at.y,b.x,b.y,TEXT,2)
	elif meter in ["Энергия","Цена энергии","ОЗ","Усталость","Вода","Сытость","Прочность","Расход","Удар","Удар +","Опыт","Чистота","Точность","Точность, %","Жар, °","Влага, %","Рост, %","Интерес","Чистота, %","Путь","Температура, °"]:
		var tone:Color={"ОЗ":Color("ff8686"),"Энергия":GOLD,"Цена энергии":GOLD,"Вода":Color("7edaff"),"Жар, °":Color("ff7958"),"Усталость":VIOLET}.get(meter,MINT)
		var upper:=maxf(.001,maxf(absf(float(cue[2])),absf(float(cue[-1]))))
		var r:=clampf(absf(float(value))/upper,0,1)
		# Pair-relative scale with both endpoints marked (not the hero's max).
		var height:=55.*flash*r
		draw_rect(Rect2(431,67,23,65),ink)
		draw_rect(Rect2(435,127-height,15,height),tone)
		line(431,72,454,72,TEXT)
		line(431,127,454,127,TEXT)
		if meter=="Жар, °":draw_circle(Vector2(442,132),12,tone,true,-1,true)
	if node.type=="active":
		var use:Dictionary={"wind":"Восстановление 90 с","poultice":"−1 ягода  ·  50 с","cross_step":"−12 энергии  ·  32 с","brace_again":"−8 энергии  ·  26 с"}
		draw_rect(Rect2(141,242,248,35),ink)
		label(use.get(id,"") if rank else "Приём закрыт",146,265,238,17,MINT if rank else GOLD)

# Object-space action cues. Dials and rulers have the same endpoints on
# both sides; a small difference gets a magnified inset with real tick labels.
func instrument(t:float,rank:int,amount:float)->void:
	var name_id:String=cue[0]
	var flash:=smoothstep(.405,.65,t)
	var ink:=Color("171626e8")
	var maximum:=maxf(.001,maxf(absf(float(cue[2])),absf(float(cue[-1]))))
	var part:=absf(amount)/maximum
	if name_id=="Топливо, с" and id in ["flue","bank_fire"]:
		var rate:=(50.-amount)*flash
		for i in 5:
			oval(242+i*11,160.,7.,16.+sin(t*39+i)*6.,Color("ffd17d"))
		line(188,241,383,241,ink,13)
		line(188,241,383-rate*140.,241,GOLD,8)
		label("Сгорело "+format_value(50.-amount)+" с",170,270,240,16,TEXT)
		return
	if name_id in ["Предел, кг","Нагрузка, %"]:
		# Field pack with the measured carrying capacity. The player
		# attempts the same load at the first new limit on both sides.
		var at:=Vector2(310,169+12*sin(t*4.))
		draw_rect(Rect2(at-Vector2(41,36),Vector2(82,90)),Color("674235"))
		for j in 2:draw_rect(Rect2(at+Vector2(-30+50*j,-38),Vector2(9,90)),GOLD)
		var fits:=amount>=float(cue[3]) if id=="pack" else amount<=float(cue[3])
		var pos:=Vector2(309,93).lerp(at+Vector2(0,-29) if fits else Vector2(412,217),flash)
		badge(pos.x,pos.y,55)
		if id=="pack":label("Груз "+format_value(cue[3])+" кг",216,75,183,17,TEXT)
		return
	if name_id in ["Дальность, м","Реакция, м","Бегство, м","Дальность +м","Заброс, м","Путь, м"]:
		if track=="nature" and name_id=="Дальность, м":return
		var distance:=part*294.
		var right:=94.+distance*flash
		line(94,260,388,260,ink,8)
		for j in 11:line(94+29.4*j,255,94+29.4*j,266,TEXT)
		line(94,260,right,260,MINT,4)
		line(right,260,right,206,GOLD)
		draw_circle(Vector2(right,206),6,GOLD,true,-1,true)
		return
	if name_id in ["Операции","Запас ресурса","Выход","Навык","Заметки","Наживка","Ножи","Запас","Сила зелья","Бесплатно","Репутация","Ремонт","Награда","Импульсы","Тепло","Мастерская","Заказ ×6 · сверху","Плодородие","Режим","Напряжение","Форма"] and maximum<=9 and is_equal_approx(roundf(amount),amount):
		var num:=int(maximum)
		for j in num:
			var x:=322.+(j-(num-1)*.5)*32.
			draw_circle(Vector2(x,256),14,ink,true,-1,true)
			if j<int(amount) and t>.42+j*.04:
				draw_circle(Vector2(x,256),14,GOLD,true,-1,true)
				badge(x,256,23)
		return
	if name_id.begins_with("Допуск") or name_id.begins_with("Точность"):
		# Two jaws of the same guide. A common moving tool crosses both.
		var a:=80.*part
		line(146,254,338,254,ink,20)
		for d:int in [-1,1]:
			var x:=242.+d*a*flash
			line(x,244,x,264,MINT,5)
		var mark:=242.+cos((t-.42)*12.)*88
		line(mark,238,mark,270,GOLD,4)
		return
	if name_id in ["Заказ ×6 · сверху","Касса","Поставки ×50","Покупка","Продажа","Стоимость"]:
		var n:=clampi(roundi(part*25),0,25)
		for i in n:
			if flash*25.>=i:
				var pos:=Vector2(228+18*(i%5),225-6*(i/5))
				oval(pos.x,pos.y+2,8,4,Color("a75f36"))
				oval(pos.x,pos.y,8,4,GOLD)
		if absf(float(cue[-1])-float(cue[2]))>=maximum*.04:return
	if name_id in ["Добыча","Урожай","Добавка","Семена","Порции"] and maximum<=5:return
	if name_id in ["Без износа, %","Лунник, %","Урон"] or name_id.ends_with(", с") or name_id=="Пауза ×":return
	if node.type=="active":return
	if name_id in ["Энергия","Цена энергии","ОЗ","Усталость","Вода","Сытость","Прочность","Расход","Удар","Удар +","Опыт","Чистота","Влага, %","Рост, %","Интерес","Чистота, %","Путь","Температура, °"] and absf(float(cue[3])-float(cue[2]))>maximum*.14:return
	# Graduated close-up. No invented health bars or implied win rates.
	var lo:=minf(float(cue[2]),float(cue[-1]))
	var hi:=maxf(float(cue[2]),float(cue[-1]))
	for i in range(3,cue.size()-1):
		lo=minf(lo,float(cue[i]))
		hi=maxf(hi,float(cue[i]))
	var w:=maxf(.000001,hi-lo)
	var v:=lerpf((float(cue[2])-lo)/w,(amount-lo)/w,flash)
	var x:=223.+134.*v
	draw_rect(Rect2(130,236,319,41),ink)
	label(format_value(lo),132,263,84,17,TEXT)
	label(format_value(hi),364,263,82,17,TEXT)
	for j in 11:
		var y:=223.+13.4*j
		line(y,248 if j%5==0 else 254,y,264,Color("a69bbd"))
	var hue:=Color("ff9762") if name_id in ["Жар, °","Жара, %","Температура, °"] else MINT
	line(x,245,x,268,hue,4)
	draw_circle(Vector2(x,246),5,hue,true,-1,true)
