extends RefCounted
## Working tools share the bench's 660 × 348 canvas. No nodes, textures,
## persistent timers or extra render passes for the moving parts. Observe
## accepted changes only; a lagging render never commits a second action.
const BRASS:=Color("e7b05e")
const SHADE:=Color("29212a")
const IRON:=Color("66718a")
const POLISH:=Color("cbe4ed")
const WOOD:=Color("a95936")
const HOT:=Color("ffb649")
const COPPER:=Color("e38455")
const MINT:=Color("b8f8dc")
const CONTACT:=.094
var last_index:=-1
var last_blows:=-1
var zones:Array=[]
var before:Array=[]
var hit:=-1
var swing:=1.
var step_age:=1.
var previous:=""
var was_hot:=0.
var pump:=1.
var timber_row:=0
var timber_right:=true
var shavings:=1.
var lane_start:=Vector2.ZERO
var stroke:=0.
var new_pin:=-1
var lace:=1.

func observe(b:Control)->void:
	var w:RefCounted=b.plan
	var d:Dictionary=w.form.state
	if last_index>=0 and last_index!=w.index:
		previous=w.steps[last_index]
		step_age=0
		if previous=="heat":pump=0.
		if previous in ["split","staff","haft"] and w.station=="bench":
			timber_row=d.mode
			timber_right=d.grain
			shavings=0.
	if w.heat>25:was_hot=w.heat/w.ideal
	var blows:int=d.blows[0]+d.blows[1]
	if last_blows>=0 and last_blows!=blows and w.current()=="strike":
		before=zones
		hit=clampi(floori((b.success_at.x-243.)/66.),0,4)
		# An automatic fixture can work more than one zone in one stroke.
		for i in 5:
			if d.zones[i]!=before[i]:
				hit=4-i if w.turned() else i
				break
		swing=0.
	if zones!=d.zones:
		if w.leather() and zones:
			for i in 5:
				if d.zones[i]!=zones[i] and d.zones[i]==4:
					new_pin=i
					lace=0.
					break
		zones=d.zones.duplicate()
	last_index=w.index
	last_blows=blows

func tick(dt:float)->bool:
	var moving:=swing<.58 or step_age<.85 or pump<.58 or shavings<.65 or lace<.36
	swing+=dt
	step_age+=dt
	pump+=dt
	shavings+=dt
	lace+=dt
	return moving

func thickness(at:int,value:int)->float:
	if swing>=.20 or before.is_empty():return value
	return lerpf(before[at],value,smoothstep(CONTACT*.82,CONTACT+.07,swing))

func blower(b:Control)->float:
	var w:RefCounted=b.plan
	var hand:=sin(PI*minf(1,pump/.50))
	var rate:float=[3.,5.,8.][w.form.state.air]
	var force:float=[.37,.62,.9][w.form.state.air]
	var auto_wave:=force*(.5+.5*sin(b.beat*rate)) if w.heating else 0.
	return maxf(hand,auto_wave)

func bellows(b:Control,at:Vector2,scale_factor:float,aim:Vector2)->void:
	var s:RefCounted=b.surface
	var push:=blower(b)
	if b.held and b.cursor.distance_to(at)<67:push=1.
	var spread:=28.-push*18.
	var span:=at.distance_to(aim)/scale_factor
	b.draw_set_transform(at,at.angle_to_point(aim),Vector2.ONE*scale_factor)
	s.poly([Vector2(12,-10),Vector2(54,-5),Vector2(54,5),Vector2(12,10)],IRON)
	s.line(18,-7,51,-4,POLISH,3)
	s.line(40,-6,39,6,BRASS,6)
	s.poly([Vector2(-35,-spread),Vector2(27,-8),Vector2(27,8),Vector2(-35,spread)],Color("603243"))
	for i in range(-2,3):
		s.line(-35,i*spread/2.,24,i*3.6,Color("be6552") if i%2 else Color("8a4247"),3)
	for side in [-1,1]:
		s.line(-59,side*spread*1.14,25,side*9,SHADE,12)
		s.line(-59,side*spread*1.14,25,side*9,WOOD.lightened(.13),8)
		s.line(-45,side*spread-3,23,side*9-3,BRASS,2)
		for x in [-34,-15,3]:
			s.disc(Vector2(x,side*lerpf(spread,9.,(x+34)/59.)),2.4,BRASS)
	s.disc(Vector2(24,0),10,SHADE)
	s.disc(Vector2(24,0),6,BRASS)
	if push>.06:
		for i in 5:
			var t:=fposmod(b.beat*2.7+.23*i,1.)
			var x:=lerpf(54,span,t)
			var y:float=(i-2)*(1+7*t)
			s.line(x,y,x+12+push*18,y*1.26,Color(POLISH,push*(1-t)),2.5)
	b.draw_set_transform(Vector2.ZERO)

func sparks(b:Control,from:Vector2,time:float)->void:
	if time<0 or time>.43:return
	var s:RefCounted=b.surface
	var progress:=time/.43
	s.disc(from,14*(1.-progress),Color("fff4b6",.75*(1.-progress)))
	for i in 14:
		var air:=Vector2.UP.rotated(-1.35+.215*i)
		var offset:=air*(.67+fposmod(3.43*i,.55))*progress*113+Vector2.DOWN*62*progress*progress
		var point:=from+offset
		var trail:=point+air*(6+4*sin(3.41*i))
		s.line(point.x,point.y,trail.x,trail.y,Color(HOT.lerp(Color.WHITE,.8*float(i%2)),1.-progress),2.6)

func hammer(b:Control)->void:
	var s:RefCounted=b.surface
	var w:RefCounted=b.plan
	var d:Dictionary=w.form.state
	var pressing:bool=b.held and Rect2(243,104,330,163).has_point(b.cursor)
	var place:=hit
	if pressing:place=clampi(floori((b.cursor.x-243.)/66.),0,4)
	if place<0:return
	var j:=4-place if w.turned() else place
	var a:=thickness(j,d.zones[j])
	var k:=clampi(j+(-1 if w.turned() else 1),0,4)
	var h:=lerpf(a,thickness(k,d.zones[k]),.5)
	var contact:=Vector2(276+place*66,172-h*8)
	var left:=place>2
	var sign_x:=-1 if left else 1
	var strength:=1.12 if d.force==2 else 1.
	var down:=smoothstep(0,CONTACT,swing)*(1.-smoothstep(CONTACT+.023,.39,swing))
	if pressing:down=.07
	if not pressing and swing>.41:return
	var angle:float=(down-1.)*.41
	var head:=contact+Vector2(sign_x*28*(1.-down),-22-strength*66*(1.-down))
	b.draw_set_transform(head,angle*sign_x,Vector2(sign_x,1))
	# Oak handle passes through the eye and widens at the wrapped grip.
	s.line(-25,7,131,28,SHADE,17)
	s.line(-25,6,130,27,WOOD,12)
	s.line(-24,2,130,23,BRASS,2)
	for i in 7:s.line(79+i*7,10+i,75+i*7,28+i,Color("542b31"),4)
	s.poly([Vector2(-18,-31),Vector2(12,-31),Vector2(16,-14),Vector2(16,6),Vector2(25,16),Vector2(24,22),Vector2(-26,22),Vector2(-26,14),Vector2(-18,6)],SHADE)
	s.poly([Vector2(-16,-28),Vector2(10,-28),Vector2(14,-7),Vector2(14,7),Vector2(22,16),Vector2(-22,16),Vector2(-16,6)],IRON)
	s.rect(-22,15,44,6,POLISH)
	s.line(-14,-26,9,-26,POLISH,3)
	s.line(-13,-21,-14,6,IRON.lightened(.32),4)
	s.disc(Vector2(-1,-5),7,SHADE)
	s.disc(Vector2(-1,-5),4,BRASS)
	b.draw_set_transform(Vector2.ZERO)
	if not pressing:sparks(b,contact,swing-CONTACT)

func quench(b:Control)->void:
	var s:RefCounted=b.surface
	var steam:=previous=="quench" and step_age<.8
	if b.current!="quench" and not steam:return
	var p:=Vector2(410,180)
	if steam:p=Vector2(578,282).lerp(p,smoothstep(.15,.55,step_age))
	elif b.held:p=b.cursor
	var lift:=smoothstep(0,1,clampf(p.distance_to(Vector2(410,180))/179,0,1))
	if lift>.12:
		s.ingot(p,42,IRON.lerp(HOT,(1.-smoothstep(0,.31,step_age))*was_hot if steam else b.plan.heat/b.plan.ideal))
	# Scissor tongs pivot with the moving blank.
	for side in [-1,1]:
		s.line(p.x-112,p.y-48+side*16,p.x-44,p.y-12-side*8,SHADE,10)
		s.line(p.x-112,p.y-48+side*16,p.x-44,p.y-12-side*8,IRON,6)
		s.line(p.x-44,p.y-12-side*8,p.x-19,p.y-side*15,POLISH,6)
	s.disc(p+Vector2(-71,-27),6,BRASS)
	if steam:
		var t:=step_age/.8
		for i in 16:
			var wisp:=Vector2(578+sin(i*4.12+t*7)*(13.+24*t),276-(64+fposmod(13.*i,61.))*t)
			s.disc(wisp,(4+7*t)*(.9+.3*cos(i)),Color(POLISH,.42*(1.-t)))
		b.draw_arc(Vector2(578,284),11+25*t,.3,TAU-.4,24,Color(MINT,.9*(1.-t)),2,true)

func plane(b:Control,progress:float,y:float,right:bool)->void:
	var s:RefCounted=b.surface
	var start:=94 if right else 554
	var x:=lerpf(start,648-start,progress)
	var orientation:=1 if right else -1
	s.line(start,y,x,y,Color("ffd89b70"),16)
	s.line(start,y+7,x,y+7,Color("77391d"),2)
	b.draw_set_transform(Vector2(x,y),0,Vector2(orientation,1))
	s.plank(-48,-14,96,23,Color("783e2d"))
	s.rect(-45,6,90,4,POLISH)
	s.line(-15,-35,5,8,IRON,12)
	s.line(-21,-37,0,7,POLISH,3)
	s.line(-32,-13,-37,-31,BRASS,10)
	s.disc(Vector2(31,-19),11,WOOD.darkened(.3))
	s.disc(Vector2(31,-23),9,WOOD.lightened(.33))
	if progress>.01 and progress<1:
		for i in 12:
			var f:=fposmod(i*.42+progress*4,1)
			var point:=Vector2(-5.-f*(50.+7*i),-22.-sin(f*PI)*58.+64*f*f)
			b.draw_arc(point,3.+4*f,2.*PI*f,2.*PI*f+4.4,12,Color(BRASS.lightened(.23),1.-f),3,true)
	b.draw_set_transform(Vector2.ZERO)

func cut_end(b:Control)->void:
	if shavings>=.65 or b.current not in ["saw","fit","wind","carve","knap","grind"]:return
	var s:RefCounted=b.surface
	var t:=shavings/.65
	for i in 18:
		var point:=Vector2(172+17*i+sin(i*3.8)*t*54,123+timber_row*30+89*t+sin(t*PI)*42*sin(i*3.9))
		b.draw_arc(point,3+6*fposmod(i*.5,.92),6*t,6*t+4.5,12,Color(BRASS.lightened(.27),1.-t),3,true)
	if t<.69:plane(b,t/.69,168.,timber_right)

func joint(b:Control,angle:float,target:float)->void:
	# Rotation seats a tenon into a tapered mortise. Displacement is a
	# function of angle, so the two halves visibly separate on a bad fit.
	var s:RefCounted=b.surface
	var fit:=1.-smoothstep(.0,.9,absf(angle_difference(angle,target)))
	var origin:=Vector2(365,178)
	var shift:=lerpf(51,1,fit)
	b.draw_set_transform(origin,target)
	s.plank(-114,-20,93,40,WOOD)
	s.rect(-37,-10,17,20,SHADE)
	s.line(-40,-20,-40,20,BRASS,6)
	var tint:=IRON if b.plan.station=="forge" or "stone" in b.plan.paid else WOOD.lightened(.25)
	s.plank(-21+shift,-20,70,40,tint)
	s.rect(-36+shift,-8,18,16,tint)
	s.line(-11+shift,-18,-11+shift,19,POLISH,2)
	s.disc(Vector2(12+shift,0),7,SHADE)
	s.disc(Vector2(12+shift,0),4,BRASS)
	if fit>.95:s.line(-21,-17,-21,18,MINT,3)
	b.draw_set_transform(Vector2.ZERO)

func lace_pin(b:Control)->void:
	if lace>=.36 or new_pin<0:return
	var x:=105+112*new_pin
	var t:=smoothstep(0,.36,lace)
	var y:=lerpf(76,190,t)
	b.draw_arc(Vector2(x-12,y),17*(1.-t)+1.,-2,2,16,BRASS,4,true)
	b.draw_line(Vector2(x-6,y-29),Vector2(x+4,y+12),POLISH,4,true)

func filter_sparks(b:Control,tint:Color,filter:int)->void:
	# Correct mesh passes luminous motes, wrong mesh leaves darker residue.
	var good:bool=b.plan.form.state.mode==filter
	var s:RefCounted=b.surface
	for i in 7:
		var fall:=fposmod(b.beat*1.36+i*.137,1.)
		var x:=lerpf(374.+28*i,457.,smoothstep(.25,.79,fall))
		var y:=lerpf(37,177 if good else 119,fall)
		s.disc(Vector2(x,y),3.+2*filter,Color(tint if good else COPPER,1.-fall*.59))

func chopping(b:Control)->void:
	var s:RefCounted=b.surface
	var t:=smoothstep(0,.40,step_age) if previous=="slice" else 0.
	if b.current=="slice":
		t=clampf(1.-b.cursor.distance_to(b.goal)/164.,0,1) if b.held else 0.
	elif previous!="slice" or step_age>.4:return
	if t<=0:return
	var x:=197.+65.*t
	var h:=181.+absf(sin(PI*3.*t))*28.
	if b.plan.form.state.prep:
		s.line(x,h-64,x,h-5,WOOD,16)
		s.plank(x-24,h-12,48,18,Color("824031"))
		s.line(x-20,h+4,x+20,h+4,BRASS,3)
	else:
		s.line(x-5,h-25,x+60,h-46,SHADE,14)
		s.line(x-5,h-25,x+60,h-46,WOOD,9)
		s.poly([Vector2(x-8,h-31),Vector2(x+36,h-42),Vector2(x+23,h+14),Vector2(x-8,h+15)],IRON)
		s.line(x-7,h-25,x-7,h+14,POLISH,4)
	for i in roundi(9*t):
		var chip:=Vector2(x-i*6,232+sin(i*4.2)*18)
		s.disc(chip,5,COPPER if "meat" in b.plan.paid else BRASS)

func ladle(b:Control)->void:
	if b.current!="serve":return
	var s:RefCounted=b.surface
	var pos:Vector2=b.cursor if b.held else b.origin
	var fill:=clampf(1.-pos.distance_to(b.goal)/167.,0,1)
	s.disc(b.goal,48,SHADE)
	s.disc(b.goal-Vector2(0,6),44,BRASS)
	s.disc(b.goal-Vector2(0,6),38,WOOD.darkened(.55))
	s.disc(b.goal-Vector2(0,6),37*fill,Color("be7637"))
	if b.held and fill>.15:
		b.draw_line(pos,b.goal,Color("f6ae57"),6,true)
	s.line(pos.x,pos.y,pos.x+43,pos.y-87,SHADE,13)
	s.line(pos.x,pos.y,pos.x+43,pos.y-87,IRON,9)
	s.line(pos.x+25,pos.y-50,pos.x+43,pos.y-87,WOOD,17)
	s.disc(pos,24,POLISH)
	s.disc(pos,19,IRON)
	s.disc(pos,18*(1.-fill),COPPER)

func stone_chips(b:Control)->void:
	var s:RefCounted=b.surface
	if previous=="knap" and step_age<.45:
		var t:=step_age/.45
		for i in 12:
			var p:=Vector2(422,168)+Vector2.from_angle(2.4*i)*(42+50*t)+Vector2.DOWN*79*t*t
			s.stone(p,.45*(1.-t),IRON.lightened(.3))
		sparks(b,Vector2(422,173),step_age)
