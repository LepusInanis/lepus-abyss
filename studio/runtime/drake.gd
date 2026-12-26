extends "res://studio/runtime/press.gd"
## The river drake. A tapered wedge skull with paired cheek sails and a
## dorsal keel repeated on the tail and throat. All dimensions in mm.
# height, width, cheek depth, nose, rear of skull
const RINGS := [
	[-20,22,64,90,36],[-12,58,55,167,-26],[0,81,51,209,-57],[17,103,42,237,-83],
	[33,114,34,247,-96],[44,119,30,249,-105],[49,120,29,248,-107],
	[53,121,28,254,-108],[68,124,24,263,-112],[79,124,22,261,-115],
	[89,122,19,249,-117],[97,120,18,212,-118],[104,119,15,181,-119],
	[114,118,12,158,-119],[124,118,9,149,-118],[135,117,6,143,-117],
	[146,117,4,139,-114],[159,116,3,133,-110],[174,115,1,124,-105],
	[190,108,-2,115,-99],[208,99,-5,98,-91],[223,84,-7,81,-80],
	[238,59,-8,54,-64],[245,38,-8,32,-46],[249,1,-8,-6,-10]]
const TRAIL := [
	Vector4(0,945,-46,111),Vector4(0,944,-132,127),Vector4(0,875,-226,115),
	Vector4(0,759,-346,93),Vector4(0,643,-454,78),Vector4(16,554,-566,70),
	Vector4(53,487,-685,62),Vector4(117,431,-810,53),Vector4(207,403,-926,45),
	Vector4(306,409,-1006,34),Vector4(394,452,-1050,25),
	Vector4(466,515,-1062,18),Vector4(510,560,-1059,1)]
var female:=false
var hide:Color
var keel:Color
var enamel:Color
var horn:=Color("edc281")
var iris:Color
var ink:=Color("241b30")
var face_scale:=1.
var length:=1.
var horn_form:=0
var crest_form:=0
var markings:=0
var brows:=0.
var rings:Array[Vector4]=[]

func section(y:float)->Vector4:
	var j:=1
	while j<rings.size()-1 and y>RINGS[j][0]:j+=1
	return rings[j-1].lerp(rings[j],clampf(inverse_lerp(RINGS[j-1][0],RINGS[j][0],y),0.,1.))

func face_z(x:float,y:float)->float:
	var sec:=section(y)
	var u:=absf(x/sec.x)
	var edge:=sqrt(maxf(0.,1.-u*u))
	# Pinch the muzzle at its bridge instead of shrinking the whole head.
	var bevel:=lerpf(.52,.17,smoothstep(93.,125.,y))
	return sec.y+(sec.z-sec.y)*edge*(1.-bevel*u*u)

func skull()->void:
	var first:=points.size()
	var w:int=[52,36,24,16][level]
	for sec:Array in RINGS:
		var y:float=sec[0]
		var width_factor:=1.+(face_scale-1.)*(1.-smoothstep(65,170,y))
		var front:float=sec[3]*lerpf(length,1.,smoothstep(86.,127.,y))
		rings.append(Vector4(sec[1]*width_factor,sec[2],front,sec[4]))
	for j in rings.size():
		var sec:=rings[j]
		var y:float=RINGS[j][0]
		for i in w:
			var a:=TAU*i/w
			var x:=sec.x*sin(a)
			var z:=face_z(x,y) if cos(a)>0 else sec.y+(sec.y-sec.w)*cos(a)
			var muzzle:=smoothstep(19,100,z)
			var curve:=13.*smoothstep(25,80,absf(x))*muzzle + (1.-smoothstep(0.,45.,absf(x)))*2.
			var p:=Vector3(x,y+curve*(1.-smoothstep(0,37,absf(y-49.))),z)
			var c:=hide
			var blaze:=smoothstep(100,175,y)*(1.-smoothstep(4,29,absf(x)))*muzzle
			c=c.lerp(enamel,.31*blaze)
			if y<=44:
				c=c.lerp(enamel,.94*smoothstep(-8.,83.,z)).darkened(.17*smoothstep(28.,44.,y))
			if y==49:c=c.lerp(ink,smoothstep(63,112,z))
			if y==53:c=c.darkened(.30*muzzle)
			if y>=68 and y<=97:c=c.lerp(enamel,.20*muzzle)
			if markings>0 and y>=89 and y<=124 and (markings!=2 or x>0):
				var line:=1.-smoothstep(.0,9.,absf(absf(x)-.6*y))
				c=c.lerp(enamel if markings==3 else keel,.92*line)
			push(p,Vector3.BACK,c)
	grid(first,w,rings.size(),false,true)
	for j in rings.size():
		for k in w:
			var id:=first+j*w+k
			var dx:=points[first+j*w+(k+1)%w]-points[first+j*w+(k+w-1)%w]
			var dy:=points[id+w if j<rings.size()-1 else id]-points[id-w if j else id]
			normals[id]=dx.cross(dy).normalized()

# Raised elliptical keels swept along a spine. Smooth normals include slope
# of each section, keeping both the base and the tip out of hard black shadow.
func spine(route:Array,tones:Array,w:=10,flat:=1.,lift:=Vector3.RIGHT)->void:
	var start:=points.size()
	if level>1:w=4
	for j in route.size():
		var v:Vector4=route[j]
		var prev:Vector4=route[maxi(0,j-1)]
		var following:Vector4=route[mini(route.size()-1,j+1)]
		var axis:=Vector3(following.x-prev.x,following.y-prev.y,following.z-prev.z)
		var taper:=(prev.w-following.w)/maxf(1.,axis.length())
		axis=axis.normalized()
		var forward:=lift.cross(axis).normalized()
		var across:=axis.cross(forward)
		for k in w:
			var a:=TAU*k/w
			var c:Color=tones[j]
			var radius_vec:=across*sin(a)+forward*cos(a)*flat
			var n:=(across*sin(a)+forward*cos(a)/flat+axis*taper).normalized()
			push(Vector3(v.x,v.y,v.z)+v.w*radius_vec,n,c.darkened(.14*absf(sin(a))))
	grid(start,w,route.size(),false,true)

func pin(x:float,y:float,z:float,w:float,h:float,slope:float,tint:Color)->void:
	var start:=points.size()
	var steps:=20 if level==0 else 12
	var normal:=Vector3(slope,.03,1.).normalized()
	push(Vector3(x,y,z),normal,tint)
	for k in steps:
		var a:=TAU*k/steps
		var dx:=w*cos(a)
		push(Vector3(x+dx,y+h*sin(a),z-dx*slope),normal,tint)
		indices.append(start)
		indices.append(start+1+(k+1)%steps)
		indices.append(start+k+1)

func gaze(s:float)->void:
	region=1
	var step:=16 if level<2 else 9
	var slope:=1.08*s
	var rise:=9.+brows*10.
	var c:=iris
	var opening:=(17. if female else 15.)-2.*brows
	for k in 4:
		var start:=points.size()
		for upper in 2:
			for j in step:
				var u:=float(j)/(step-1)
				var wave:=pow(maxf(0.,sin(PI*u)),.74)
				var x:=43.+56.*u
				var y:=135.+rise*(u-.45)
				var z:=face_z(x,135.)+5.5
				var col:=ink
				match k:
					0:y+=(opening+3.)*wave*(1. if upper else -.88)
					1:
						y+=opening*wave*(1. if upper else -.87)
						z+=1.5
						col=c.darkened(.28) if upper else c.lightened(.36)
					2:
						y+=opening*wave+2.+(8.8*wave+2.)*upper
						z+=3.
						col=keel if not upper else hide.lightened(.06)
					3:
						y-=(opening+2.)*.86*wave+wave*4.*(1.-upper)
						z+=2.2
						col=enamel
				push(Vector3(s*x,y,z),Vector3(slope,.04,1.).normalized(),col)
		grid(start,step,2,s<0)
	region=14
	var z:=face_z(68.,135.)+10.
	dye_slot=5
	pin(s*68,135,z,9.,opening*.9,slope,c)
	dye_slot=0
	pin(s*68,135,z+1.,5.,opening*.94,slope,ink)
	pin(s*68-3.,140.,z+6.,2.89,3.2,slope,Color.WHITE)
	region=2
	var nx:=32.*face_scale
	var nz:=face_z(nx,81.)+1.
	pin(s*nx,81,nz,7.,5.2,s*.92,keel)
	pin(s*nx,81,nz+2.,4.9,3.4,s*.92,ink)

# Raised kite-shaped brow plates and diamond scutes, attached to the cheek
# curve. Touching corners echo the cut of the gorget and the pointed cuffs.
func scute(cx:float,cy:float,w:float,h:float,rise:float,tint:Color,peak:float)->void:
	var start:=points.size()
	var s:=signf(cx)
	for k in 3:
		for i in 5:
			var u:=i*.5-1.
			var t:=k-1.
			var x:=cx+u*w
			var y:=cy+rise*s*u+h*t*(1.-absf(u)*.86)
			var z:=face_z(x,y)+2.+peak*(1.-absf(u))*(1.-absf(t))
			var light:=tint.darkened(.24*(1.-t)*.5)
			if t>0:light=tint.lightened(.19)
			var slope:=(face_z(x-1,y)-face_z(x+1,y))*.5
			push(Vector3(x,y,z),Vector3(slope+u*.34,t*.59,1.).normalized(),light)
	grid(start,5,3)

func crown()->void:
	region=2
	for s:float in [-1.,1.]:
		scute(73.*s,163.,36.,12.,7.+brows*8.,keel,10.)
		scute(59.*s,186.,23.,16.,13.,hide.lerp(keel,.52),5.)
		scute(83.*s,99.,17.,8.,11.,hide.lerp(enamel,.47),4.)
		if level<2:
			scute(36.*s,207.,19.,12.,14.,keel,6.)
			scute(34.*s,172.,12.,7.,11.,enamel.darkened(.13),4.)
			scute(92.*s,77.,12.,6.,8.,keel,4.)
	for i in 4:
		scute(0.,127.+27.*i,10.+4.*i,12.+1.5*i,0.,hide.lerp(enamel,.69-.10*i),11.+i*2.)
	spine([Vector4(0.,211.,46.,25.),Vector4(0.,253.,25.,18.),Vector4(0.,285.,-20.,10.),Vector4(0.,302.,-65.,1.)],
		[keel,hide,enamel,horn],9,.92)

func horns(s:float)->void:
	region=15
	var turn:=float(horn_form==1)
	var spread:=float(horn_form==2)
	var broken:=s<0 and horn_form==3
	var radius_scale:=.82 if female else 1.
	var path:Array=[]
	var pattern:Array=[]
	var n:=19 if level<2 else 10
	for j in n:
		var t:=float(j)/(n-1)
		var f:=t*.54 if broken else t
		var x:=64.+94.*sin(f*2.68)+spread*147.*f*f
		var y:=184.+242.*f+16.*sin(f*PI*1.8)
		var z:=-11.-227.*f+19.*sin(f*TAU)+turn*264.*f*f
		if female:
			x-=37.*f*f
			y+=33.*f*f
		var r:=lerpf(42.,1.2,f)*(1.+.101*cos(f*TAU*8.))*radius_scale
		var c:=keel.lerp(horn,smoothstep(.07,.77,f)).lightened(.45*smoothstep(.67,.99,f))
		if j in [1,2,4] and level<2:c=Color("c28a51")
		path.append(Vector4(s*x,y,z,r))
		pattern.append(c)
	if broken:
		var tip:Vector4=path.back()
		path.append(Vector4(tip.x,tip.y+2.,tip.z,1.))
		pattern.append(horn)
	spine(path,pattern,12,.79)
	# Throat-facing jaw talons.
	region=2
	for j in 2:
		var x:float=(66.+13.*j)*face_scale
		var z:=face_z(x,45.)+1.
		var h:=18. if female else 27.
		spine([Vector4(s*x,40,z-7,7),Vector4(s*x,54,z+2,5.8),Vector4(s*x,54+h-j*9,z+6,1.)],[horn.darkened(.3),horn,horn.lightened(.43)],7)

func fin(s:float)->void:
	# Swept sail with scalloped membrane between the ribs.
	region=6
	if crest_form==2:return
	var reach:=1.17 if crest_form==1 else .83
	var span:=.74 if female else .94
	var start:=points.size()
	var w:=5
	var h:=21 if level<2 else 13
	var p:Vector3
	for j in h:
		var u:=float(j)/(h-1)
		var notch:float=1.-pow(absf(sin(PI*u*4.)),.61)*.22
		var tone:=keel.lerp(Color("19616d"),.32+.26*(1.-u))
		for i in w:
			var v:=float(i)/(w-1)
			var length_factor:=reach*v*notch
			var x:=81.+length_factor*span*(92.+24.*sin(u*PI)) + 22.*sin(v*PI)
			var y:=68.+92.*u+length_factor*((u-.5)*101.+58.)
			var z:=53.-length_factor*(151.+(82. if female else 31.)*u)-79.*v
			p=Vector3(s*x,y,z)
			var n:=Vector3(s*.92,(u-.5)*.5,.45)
			var c:=tone.lerp(enamel,.54*smoothstep(.77,.99,notch)*v)
			push(p,n,c)
	grid(start,w,h,s<0)
	grid(start,w,h,s>0)
	for j in 4:
		var u:=float(j)/3.
		var y:=44.+34.*j
		spine([Vector4(s*83.,y,77,19),Vector4(s*119.,y+12.,22.,15.),Vector4(s*(142.+14.*reach),y+(u-.5)*50.+20.,-58.-u*29.,1.)],[hide,keel.lerp(hide,.45),enamel],7,.56,Vector3.UP)

func throat()->void:
	region=10
	var start:=points.size()
	var w:=24 if level<2 else 14
	var h:=12
	for j in h:
		var u:=float(j)/(h-1)
		joint=bind.chest if u<.55 else bind.neck
		other=bind.neck if u<.55 else bind.head
		blend=smoothstep(.13,.55,u) if u<.55 else smoothstep(.55,.93,u)
		var radius_x:=(107. if female else 123.)-27.*sin(u*PI)
		var radius_z:=78.+18.*u-10.*sin(u*PI)
		for k in w:
			var a:=TAU*k/w
			var lit:=smoothstep(.57,.91,cos(a))
			var radius_z2:=radius_z+8.*lit*float(j%2)
			var p:=Vector3(sin(a)*radius_x,lerpf(-155.,69.,u)-lit*9.,cos(a)*radius_z2+u*18.-2.)
			var color:=hide.lerp(enamel,.78*lit)
			push(p,Vector3(sin(a),.08,cos(a)),color.darkened(.13*float(j%2)*lit))
	grid(start,w,h,false,true)

# The naked arm generator uses longitudinal UVs. Seat each row of
# imbricated scales on the bent arm itself and copy its four influences.
# Distant models retain the graded pigmentation without tiny triangles.
func shoulders(anchors:Dictionary)->void:
	if level>1:return
	origin=Vector3.ZERO
	region=11
	dye_slot=7
	var sides:int=preload("res://studio/runtime/armature.gd").SEGMENTS[level]
	var count:=points.size()
	for i in count:
		if roundi(tags[i].x*16.)!=11 or roundi(tags[i].y*16.)!=7:continue
		var texture:=tex[i]*8.
		var t:=(texture.y-floorf(texture.y)-.085)/.39
		if t<-.08 or t>.70:continue
		var col:=roundi((texture.x-floorf(texture.x)-.05)*sides/.9)
		if col<0 or col>=sides:continue
		var k:=i*4
		if bones[k] not in [bind.upper_arm_l,bind.upper_arm_r]:continue
		var side:=1. if bones[k]==bind.upper_arm_l else -1.
		var n:=normals[i].normalized()
		if n.x*side<-.16:continue
		if col%2==int((t>.02 and t<.17) or (t>.4 and t<.6)):continue
		var p:=points[i]*1000.
		if i+sides+1>=count:continue
		var prev:=maxi(0,i-sides-1)
		var along:=(points[i+sides+1]-points[prev]).slide(n).normalized()
		var edge:=n.cross(along).normalized()
		var r:=lerpf(23.,13.,smoothstep(.24,.74,t))
		var color:=hide.lerp(keel,.12+.42*(1.-smoothstep(.0,.68,t)))
		var first:=points.size()
		for j in 3:
			for dx in [-1.,0.,1.]:
				var peak:float=1.-absf(dx)
				var forward:float=[-.82,-.08,.69][j]+.61*peak*float(j==2)
				var height:float=[-3.,1.,-3.][j]+peak*[0.,5.6,3.9][j]
				var a:Vector3=p+along*forward*r+edge*r*dx+n*height
				var shade:Color=color.lerp(enamel,.16*float(j==2)).darkened(.12*(1.-peak))
				push(a,(n+edge*dx*.41+along*(j-1)*.29).normalized(),shade)
				anchors[points.size()-1]=i
				var start:=bones.size()-4
				for h in 4:
					bones[start+h]=bones[k+h]
					weights[start+h]=weights[k+h]
		grid(first,3,3,true)
	dye_slot=0

func rail_weights(u:float)->void:
	if u<3.7:
		joint=bind.tail
		other=bind.tail_mid
		blend=smoothstep(2.2,3.7,u)
	else:
		joint=bind.tail_mid
		other=bind.tail_end
		blend=smoothstep(5.7,7.9,u)

func trail()->void:
	region=5
	origin=Vector3.ZERO
	var w:int=[20,16,12,8][level]
	var h:=25 if level<2 else 13
	var start:=points.size()
	for j in h:
		var u:=12.*j/(h-1)
		var k:=mini(11,int(u))
		var q:=u-k
		var a:Vector4=TRAIL[maxi(0,k-1)]
		var b:Vector4=TRAIL[k]
		var c:Vector4=TRAIL[k+1]
		var d:Vector4=TRAIL[mini(12,k+2)]
		var sample:Vector4=.5*(2.*b+(-a+c)*q+(2.*a-5.*b+4.*c-d)*q*q+(-a+3.*b-3.*c+d)*q*q*q)
		var axis:=Vector3(c.x-b.x,c.y-b.y,c.z-b.z).normalized()
		var up:=Vector3.RIGHT.cross(axis).normalized()
		var side:=axis.cross(up).normalized()
		var center:=Vector3(sample.x,sample.y,sample.z)
		var r:=sample.w*(.92 if female else 1.)
		rail_weights(u)
		for i in w:
			var theta:=TAU*i/w
			var cos_t:=cos(theta)
			var n:=side*sin(theta)+up*cos_t
			var ridge:=smoothstep(.83,1.,cos_t)
			var flare:=smoothstep(9.,11.,u)
			var p:=center+n*r+up*ridge*(9.+13.*sin(u*PI*.5)+40.*flare)*smoothstep(1.,4.,u)*(1.-smoothstep(11.2,12.,u))
			var tone:=hide.lerp(keel,ridge*.92).lerp(enamel,.75*smoothstep(.23,.88,-cos_t))
			# The laced root surround follows all tail-width settings.
			if u<1.75:
				tone=Color("283649") if u<1.49 else Color("b28154")
				p+=n*6.
			elif level<2:
				var chevron:=.5+.5*cos(theta*6.+PI*(j%2))
				tone=tone.lerp(keel,.29*chevron*(1.-ridge))
				p+=n*(3.8*chevron*r/100.)
			if j%2==0:tone=tone.darkened(.075)
			push(p,n,tone)
	grid(start,w,h,false,true)
	for j in range(3,12):
		var a:Vector4=TRAIL[j]
		var r:float=a.w*(.92 if female else 1.)
		var center:=Vector3(a.x,a.y,a.z)
		var rise:=Vector3.UP.lerp(Vector3(0.,.42,-.94),smoothstep(8.,11.,j))
		var offset:=rise*r*.84
		var tip:=center+offset+rise*54.+Vector3(14,-2,-50)
		var root:=center+offset*.43
		rail_weights(j)
		spine([Vector4(root.x,root.y,root.z,25.),Vector4(center.x+offset.x,center.y+offset.y,center.z+offset.z,18.),Vector4(tip.x,tip.y,tip.z,1.)],[hide,keel,keel.lerp(enamel,.43)],7,.9)

func fit(a:Array,skin:Skin,base:float,look:Dictionary,dyes:Array,brow:float,lod:int,is_female:bool,anchors:Dictionary)->PackedInt32Array:
	begin(a,skin,base,lod)
	female=is_female
	hide=dyes[7]
	enamel=dyes[8]
	keel=hide.darkened(.35).lerp(Color("102039"),.46)
	iris=dyes[5]
	var shape:=clampi(look.get("face",0),0,2)
	face_scale=[1.,.92,1.07][shape]*(.90 if female else 1.)
	length=[1.,1.075,.90][shape]*(.94 if female else 1.03)
	horn_form=look.get("horns",0)
	crest_form=look.get("crest",0)
	markings=look.get("markings",0)
	brows=brow
	dye_slot=7
	skull()
	dye_slot=0
	crown()
	for s:float in [-1.,1.]:
		gaze(s)
		horns(s)
		fin(s)
	throat()
	shoulders(anchors)
	var last:=points.size()
	trail()
	end(a)
	return PackedInt32Array(range(last,points.size()))
