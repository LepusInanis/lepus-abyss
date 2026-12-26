extends "res://studio/runtime/press.gd"
## Binding, folded waistband and split collar. The same fitted surface as
## the tunic underneath drives the front edge of the collar.
var brass:=Color("cd9158")
var piping:=Color("f2d294")
var slate:=Color("203348")
var silk:=Color("345564")
var drake:=false
var female:=false
var waist:=1.
var hips:=1.
var hare:=false

func sash()->void:
	# Bind to the two bones controlling the trouser seam and the tunic.
	# Fold the top and bottom edges under, with a small overlap at the knot.
	region=12
	var start:=points.size()
	var n:int=[44,32,24,16][level]
	var rows:=[[-.05,-.011,slate],[-.046,.001,slate],[-.040,.003,brass],[-.035,.0035,slate],
		[-.01,.001,silk],[-.005,.006,silk.lightened(.18)],[.015,.002,slate],[.023,.004,brass],[.026,-.008,slate]]
	var belt:=1.+.70*(waist/hips-1.)
	var z_radius:=.166 if hare else .154
	var x_radius:=.209 if hare else .194
	joint=bind.hips
	other=bind.spine
	for row:Array in rows:
		for i in n:
			var a:=TAU*i/n
			var forward:=cos(a)
			var flap:=.016*sin(a)*smoothstep(.04,.9,forward)
			var notch:=.046*smoothstep(.49,.9,-forward) if drake else .012*smoothstep(.46,.95,-forward)
			var y:float=belt+row[0]+flap+notch
			var breadth:float=x_radius-.47*(y-belt)+row[1]+(.005 if drake else .0)
			var depth:float=z_radius-.217*(y-belt)+row[1]
			var p:=Vector3(sin(a)*breadth,y,forward*depth)
			blend=smoothstep(.075,waist/hips-1.,y-1.)
			var accent:float=smoothstep(.86,1.,forward)*(1.-smoothstep(.0,.056,absf(p.x-.033)))
			var c:Color=row[2]
			push(p*hips*1000.,Vector3(sin(a),.16,forward),c.lerp(brass,.34*accent))
	grid(start,n,rows.size(),false,true)

func collar(dressed:bool,armored:bool)->void:
	region=12
	var n:int=[48,36,24,16][level]
	var start:=points.size()
	# A vented standing collar with a stepped shoulder line and low front
	# point. Shorten under a breastplate, keep the throat and arms free.
	var trim:=[slate,brass,piping,silk,slate,silk,slate,brass,piping,slate]
	var row_y:=[1.493,1.496,1.505,1.517,1.53,1.568,1.581,1.594,1.601,1.601]
	var radius_x:=[.243,.262,.265,.250,.230,.137,.127,.133,.134,.103]
	var radius_z:=[.149,.165,.168,.161,.156,.122,.116,.115,.113,.095]
	joint=bind.chest
	other=bind.neck
	for j in trim.size():
		for i in n:
			var a:=TAU*i/n
			var z:=cos(a)
			var x:=sin(a)
			var panel:=pow(maxf(z,0.),3.)*(1.-absf(x)*.74)
			var band:=1.-smoothstep(1.,6.,j)
			var factor:=.90 if dressed else .76
			if armored:factor=.16
			var y:float=row_y[j]+(1.-factor)*.053*band-panel*band*.14*factor
			var wide:float=lerpf(.121,radius_x[j],factor)
			var deep:float=lerpf(.119,radius_z[j],factor)
			var p:=Vector3(x*wide*(.92 if female else 1.),y,z*(deep+band*panel*(.012 if dressed else .044)*factor))
			blend=.43*smoothstep(1.53,1.61,p.y)
			var c:Color=trim[j]
			var stitch:=pow(absf(cos(a*7.)),10.)*band
			if j in [3,4,5]:c=c.lerp(brass,.63*stitch)
			var normal:=Vector3(x,.28+band,z)
			push(p*1000.,normal,c)
	grid(start,n,trim.size(),false,true)

func cut(a:Array,skin:Skin,race:String,under:bool,worn:Array,lod:int,is_female:bool,dyes:Array,hip:float,mid:float)->PackedInt32Array:
	begin(a,skin,0.,lod)
	drake=race=="draconid"
	hare=race=="lepus"
	female=is_female
	hips=hip
	waist=mid
	var start:=points.size()
	if drake:
		if not under:
			silk=Color("206677").lerp(dyes[1],.4)
			slate=Color("152234").lerp(dyes[2],.18)
		if not under:collar(not under,"Plate" in worn or "Cuirass" in worn or "Mail" in worn)
	else:
		slate=Color("2f293e")
		silk=Color("645673").lerp(dyes[1],.28)
		brass=Color("af8f7f")
	if under and "Plate" not in worn and "Cuirass" not in worn and "Mail" not in worn:sash()
	end(a)
	return PackedInt32Array(range(start,points.size()))
