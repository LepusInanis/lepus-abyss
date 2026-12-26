extends "res://studio/runtime/press.gd"
## Adult human portrait. The eyelids, iris and lips share the skull surface
## function, so changing the jaw and expression doesn't detach individual parts.
# chin to crown: elevation, transverse radius, front, rear
const SECTION := [
	[-4,1,81,80],[0,20,94,54],[9,37,100,17],[23,58,102,-35],
	[42,78,103,-73],[62,94,104,-93],[83,102,105,-105],
	[102,104,105,-112],[125,105,108,-115],[146,107,105,-115],
	[170,104,96,-110],[196,95,81,-101],[217,76,63,-80],
	[233,52,44,-57],[242,25,19,-33],[245,1,-6,-7]]
var shape:=0.
var mood:=0.
var skin_tone:Color
var ink:Color
var iris:Color
var freckles:=0

func skull(y:float)->Vector3:
	var i:=1
	while i<SECTION.size()-1 and y>SECTION[i][0]:i+=1
	var a:Array=SECTION[i-1]
	var b:Array=SECTION[i]
	var t:=clampf((y-a[0])/(b[0]-a[0]),0.,1.)
	var jaw:=1.-smoothstep(33,119,y)
	return Vector3(lerpf(a[1],b[1],t)*(1.+.106*shape*jaw),
		lerpf(a[2],b[2],t)-shape*jaw*4.,lerpf(a[3],b[3],t))

func bell(x:float,y:float)->float:
	return exp(-x*x-y*y)

func sculpt(x:float,y:float,section:Vector3)->float:
	var q:=absf(x)
	var z:=maxf(0.,1.-pow(q/section.x,2.))**.411
	var cheek:=7.8*bell((q-54.)/34.,(y-78.)/22.)
	var orbit:=6.3*bell((q-46.)/26.,(y-104.)/13.)
	var ridge:=2.8*bell((q-41.)/38.,(y-125.)/14.)
	var bridge:=11.0*bell(q/12.,(y-92.)/30.)
	var tip:=14.8*bell(q/12.,(y-72.)/9.)+7.5*bell((q-11.)/7.,(y-68.)/5.)
	var chin:=2.9*bell(q/17.,(y-16.)/9.)+4.*bell(q/26.,(y-44.)/15.)
	var mid:=(section.y+section.z)*.5
	return mid+z*(section.y-mid+cheek-orbit+ridge+bridge+tip+chin)

func patch(x:float,y:float,d:float,c:Color)->void:
	var sec:=skull(y)
	var z:=sculpt(x,y,sec)
	# The eye socket is concave. Lay every iris layer on the same lens,
	# not behind the chord formed between the upper and lower eyelids.
	if region in [1,14]:
		var q:=absf(x)-44.
		var lid:=100.8-q*.402-q*q*.011-(y-102.)**2*.004
		push(Vector3(x,y,lid+d),Vector3(signf(x)*(.402+q*.022),(y-102.)*.018,1.).normalized(),c)
		return
	var nx:=sculpt(x-1.,y,sec)-sculpt(x+1.,y,sec)
	var ny:=sculpt(x,y-1.,skull(y-1.))-sculpt(x,y+1.,skull(y+1.))
	push(Vector3(x,y,z+d),Vector3(nx,ny,2.).normalized(),c)

func head()->void:
	var first:=points.size()
	var w:int=[64,44,30,24][level]
	var rows:Array=[-4,0,5,11,17,23,32,40,45,50,56,62,65,68,71,75,79,83,89,94,100,107,114,120,125,134,146,158,170,183,196,207,217,226,233,238,242,245]
	if level>1:rows=[-4,1,11,23,42,59,66,72,80,90,100,112,122,143,170,196,217,233,244]
	for y:float in rows:
		var sec:=skull(y)
		for j in w:
			var phi:=TAU*j/w
			var x:=sec.x*sin(phi)
			var mid:=(sec.y+sec.z)*.5
			var z:=sculpt(x,y,sec) if cos(phi)>0. else mid+cos(phi)*(sec.y-mid)
			var flush:=bell((absf(x)-58.)/27.,(y-78.)/14.)+.45*bell(x/14.,(y-68.)/9.)
			var shade:=bell((absf(x)-43.)/31.,(y-110.)/14.)
			var c:=skin_tone.lerp(Color("cd5e63"),.24*flush).darkened(.14*shade) if z>0 else skin_tone
			push(Vector3(x,y,z),Vector3.BACK,c)
	grid(first,w,rows.size(),false,true)
	# Central differences round the jawline without smoothing across the lips.
	for j in rows.size():
		for k in w:
			var id:=first+j*w+k
			var dx:=points[first+j*w+(k+1)%w]-points[first+j*w+(k+w-1)%w]
			var dy:=points[id+w if j<rows.size()-1 else id]-points[id-w if j else id]
			normals[id]=dx.cross(dy).normalized()
	for s:float in [-1.,1.]:
		var start:=points.size()
		for i in 8:
			var phi:=PI*(i+.04)/7.08
			for k in 12:
				var theta:=TAU*k/12.
				var p:=Vector3(s*(99.+18.*sin(phi)*sin(theta)),88.-25.*cos(phi),6.+12.*sin(phi)*cos(theta))
				var n:=(p-Vector3(s*99.,88.,6.)).normalized()
				push(p,n,skin_tone.lerp(Color("ab5243"),.3*smoothstep(.5,1.,n.z)))
		grid(start,12,8,s<0,true)

func disc(x:float,y:float,w:float,h:float,d:float,c:Color)->void:
	var count:=16 if level<2 else 9
	var first:=points.size()
	patch(x,y,d,c)
	for i in count:
		var phi:=i*TAU/count
		patch(x+cos(phi)*w,y+sin(phi)*h,d,c)
		indices.append(first)
		indices.append(first+1+(i+1)%count)
		indices.append(first+1+i)

func eye(s:float)->void:
	var steps:=17 if level<2 else 10
	var lash:=ink.darkened(.44)
	var anger:=maxf(mood,0.)
	var softness:=maxf(-mood,0.)
	var iris_y:=102.9+.6*softness
	var half_h:=12.5+1.6*softness-2.7*anger
	region=1
	# Sclera, lower waterline, swept upper lid, lid fold and brow.
	for stage in 5:
		if stage==3:region=2
		if stage==4:region=13
		var start:=points.size()
		for upper in 2:
			for i in steps:
				var t:=float(i)/(steps-1)
				var wave:=pow(maxf(0.,sin(t*PI)),.72)
				var x:=19.2+51.*t
				var y:=102.+(t-.5)*(4.6+7.8*mood)
				var hi:=y+half_h*wave
				var lo:=y-half_h*.76*wave
				match stage:
					0:patch(x*s,lo if not upper else hi,2.8,Color("fcf5ec").darkened(.13*upper))
					1:patch(x*s,lo-.65*wave if not upper else lo+.55*wave,3.35,lash.lightened(.1))
					2:
						var wing:=smoothstep(.77,1.,t)
						patch(s*(x+8.1*wing),hi+wing*6.+(4.55*wave+1.3*t)*upper-.7*wave,4.68,lash)
					3:patch(s*x,hi+5.+(upper*1.1)*wave,2.,skin_tone.darkened(.11*wave))
					4:
						var arch:=125.+3.7*softness+t*(1.6+12.9*mood)+sin(t*PI)*7.4-anger*8.
						patch(s*(19.+56.*t),arch+upper*(1.+4.8*wave+1.1*(1.-t)),2.1,ink.lightened(t*.065))
		grid(start,steps,2,s<0)
	region=14
	var r:=half_h*(.84+.073*softness)
	var x:=42.7*s
	disc(x,iris_y,12.15,r,4.0,lash)
	dye_slot=5
	disc(x,iris_y-.38,10.47,r*.9,4.8,iris)
	dye_slot=0
	disc(x,iris_y-3.,8.2,r*.57,5.4,iris.lightened(.15))
	disc(x,iris_y+.65,6.26,r*.68,6.,Color("21172c"))
	disc(x-3.8,iris_y+4.,2.86,2.86,6.9,Color.WHITE)
	if level<2:disc(x+4.6,iris_y-4.,1.14,1.14,6.95,Color.WHITE)
	region=2
	var nostril:=skin_tone.lerp(Color("552531"),.65)
	disc(9.*s,65.8,3.1,1.2,1.64,nostril)
	if freckles==1 or (freckles==2 and s>0):
		for spot:Vector2 in [Vector2(55,79),Vector2(63,83),Vector2(65,75),Vector2(46,83),Vector2(71,81)]:
			disc(spot.x*s,spot.y,1.3,1.3,1.85,skin_tone.darkened(.38))
	if freckles==3:
		disc(s*64.,83.,2.55,2.55,1.9,skin_tone.lightened(.69))

func mouth()->void:
	var steps:=21 if level<2 else 11
	var rose:=skin_tone.lerp(Color("c64d5e"),.74)
	for row in 3:
		var start:=points.size()
		for upper in 2:
			for i in steps:
				var u:=2.*i/(steps-1)-1.
				var wave:=1.-u*u
				var x:=u*(24.-mood*3.)
				var center:=42.+(1.72-6.85*mood)*u*u-.7*exp(-u*u*21.)
				match row:
					0:patch(x,center+upper*wave*(6.-2.*exp(-u*u*20.)),2.+1.6*wave,rose.darkened(.14))
					1:patch(x,center-(1.-upper)*wave*7.,2.+2.*wave,rose.lightened(.1))
					2:patch(x,center+(upper-.5)*(.68+1.2*wave),4.9,rose.darkened(.47))
		grid(start,steps,2)

func fit(a:Array,skin:Skin,base:float,look:Dictionary,dyes:Array,brow:float,lod:int)->void:
	begin(a,skin,base,lod)
	shape=[0.,1.,-1.][clampi(look.get("face",0),0,2)]
	mood=brow
	skin_tone=dyes[7]
	ink=Color("31202e").lerp(dyes[6],.37)
	iris=dyes[5]
	freckles=look.get("markings",0)
	head()
	for s:float in [-1.,1.]:eye(s)
	mouth()
	end(a)
