extends Node3D
## Body with tail and two alternating diagonal limb batches. Each spindle
## follows a line of action, with tapered ends and shared vertex colours.
const LOOK := {
# colour, trim, halfwidth, spine height, half length, walking pairs
	"marmot":["ac7743","efd19a",.19,.25,.29,2],
	"ibex":["aa8567","f2deac",.23,.67,.43,2],
	"crane":["adbabe","b43638",.15,.59,.24,1],
	"marten":["80432b","ffb74e",.12,.21,.31,2],
	"tortoise":["335950","ecbb55",.31,.2,.39,2],
	"lynx":["7d7797","f9d895",.24,.5,.5,2],
	"heron":["266c89","f3ae36",.2,.65,.3,1],
	"stagbug":["77472e","d6a467",.29,.34,.43,3],
	"ray":["246494","7bffd7",.38,.49,.4,0],
	"hyena":["b46944","352b44",.25,.56,.45,2],
	"moth":["4c3b75","8afee0",.125,.82,.22,0],
	"armadillo":["725d79","be9eff",.36,.26,.56,2],
	"scribe":["28334c","5afdec",.28,.83,.26,0],
	"drone":["753030","ffc154",.17,.9,.29,0],
	"root":["753a29","e6ab55",.27,.39,.27,4],
	"brood":["9b4239","ffc653",.45,1.08,.72,0],
	"gale":["7f504b","f2e4ad",.19,.76,.35,0],
	"ram":["495275","fcc079",.35,.67,.51,2],
	"harrier":["314765","e1ad5a",.45,1.24,.67,0],
	"polyp":["743474","f695bc",.31,.69,.32,0],
	"crab":["a64d31","ff9952",.46,.37,.31,3],
	"nautilus":["18677b","7bffe1",.58,.81,.61,0]
}
var tool:SurfaceTool
var paint:StandardMaterial3D
var count:int
var wing:=false
var gait:=0.
var cadence:=0.
var joints:=0
var species:=""
var settle:=0.
const BEATS:={"moth":15.5,"drone":19.,"gale":8.1,"harrier":5.3,"ray":3.4,"brood":9.2}

var clock:=0.
var walk:=0.
var thrust:=0.
var span:=0.
var bones:Array[Node3D]=[]
var pose:Node3D
var shade:=Color("221c31")

func part(p:Vector3)->void:
	tool=SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	var node:=MeshInstance3D.new()
	node.position=p
	pose.add_child(node)
	bones.append(node)

func done()->void:
	tool.index()
	var node:=bones.back() as MeshInstance3D
	node.mesh=tool.commit()
	node.material_override=paint
	tool=null

func spindle(a:Vector3,b:Vector3,r:float,h:float,ink:Color,tip:=.06)->void:
	var axis:=(b-a).normalized()
	var x:=axis.cross(Vector3.UP if absf(axis.y)<.9 else Vector3.FORWARD).normalized()
	var y:=axis.cross(x)
	var prev:=PackedVector3Array()
	var loop:=0
	var rings:=[Vector2(0,.1),Vector2(.23,.94),Vector2(.55,1),Vector2(.84,.72),Vector2(1,tip)] if count>=7 else [Vector2(0,.1),Vector2(.38,1.),Vector2(.77,.85),Vector2(1,tip)]
	for pair:Vector2 in rings:
		var ring:=PackedVector3Array()
		for i in count:
			var t:=TAU*i/count
			ring.append(a.lerp(b,pair.x)+(x*(cos(t)*r)+y*(sin(t)*h))*pair.y)
		if loop:
			for i in count:
				var j:=(i+1)%count
				var n:=(prev[j]-prev[i]).cross(ring[i]-prev[i]).normalized()
				for v:Vector3 in [prev[i],ring[i],prev[j],prev[j],ring[i],ring[j]]:
					tool.set_color(ink.lightened(maxf(0,n.y)*.07))
					tool.set_normal(n)
					tool.add_vertex(v)
		prev=ring
		loop+=1

func build(k:String,lod:int)->void:
	paint=StandardMaterial3D.new()
	paint.vertex_color_use_as_albedo=true
	paint.vertex_color_is_srgb=true
	paint.roughness=.82
	count=[9,7,5][lod]
	pose=Node3D.new()
	add_child(pose)
	var row:Array=LOOK[k]
	var skin:=Color(row[0])
	var trim:=Color(row[1])
	var w:float=row[2]
	var h:float=row[3]
	var l:float=row[4]
	var legs:int=row[5]
	span=h
	species=k
	joints=legs
	cadence=BEATS.get(k,4.)
	# Preserve a planted half-cycle over about one limb length. Small
	# animals bound, heavy shells roll. No extra meshes or joints.
	gait=clampf(PI/(h*1.35),3.1,10.2)
	pose.position.y=h
	var up:=Vector3.UP
	var head:=Vector3(0,w*.51,l*.92)
	var beak:=k in ["crane","heron","harrier","gale"]
	var insect:=k in ["brood","drone","moth","stagbug"]
	wing=legs==0 and k not in ["polyp","nautilus","scribe"]
	part(Vector3.ZERO)
	spindle(Vector3(0,0,-l),Vector3(0,.01,l),w,w*(.54 if k in ["ray","crab"] else .88),skin)
	if beak and legs:
		var bend:=Vector3(0,.29,l*.51)
		head+=up*.47
		spindle(Vector3(0,0,l*.6),bend,.061,.061,skin)
		spindle(bend,head,.05,.05,skin)
	if k in ["ram","ibex"]:
		head+=up*.17
		spindle(Vector3(0,0,l*.3),head,.16,.17,skin)
	if k in ["polyp","root","crab","ray","nautilus"]:head.y=0
	spindle(head-Vector3(0,0,.7*w),head+Vector3(0,0,.89*w),.68*w,.69*w,skin.lightened(.14))
	if beak:
		spindle(head,head+Vector3(0,-.102,.53 if k=="heron" else .28),w*.36,w*.3,trim)
	else:
		spindle(head,head+Vector3(0,-.21*w,.98*w),w*.46,w*.35,trim.darkened(.13))
	if k in ["marten","hyena","lynx","marmot","ray","armadillo"]:
		spindle(Vector3(0,0,-l*.66),Vector3(0,w*.55,-l*(2.5 if k in ["marten","ray"] else 1.52)),w*.41,w*.42,skin)
	if k in ["tortoise","armadillo"]:
		for n in 6:
			var z:float=(float(n)-2.5)*.24
			var size:=w*(1.-z*z)
			spindle(Vector3(-size,w*.31,l*z),Vector3(size,w*.31,l*z),l*.19,w*.49,skin.lightened(.14) if n%2 else trim.darkened(.16))
	if k=="hyena" or k=="lynx":
		for n in 7:
			var p:=Vector3(0,w*.6,(n-3)*l*.18)
			spindle(p,p+Vector3(0,.15+.019*n,-.09),.069,.07,trim)
	if k=="scribe":
		spindle(Vector3(0,-h*.8,0),Vector3(0,h*.36,0),w*.85,w*.92,skin)
		for j in 7:
			var p:=Vector3(-.25+j*.084,.02,.22)
			spindle(p,p+up*(.44-.021*abs(j-3)),.062,.056,trim.darkened(.06*abs(j-3)))
	if k=="nautilus":
		for j in 24:
			var t:=j*.51
			var p:=Vector3(0,.28,.0)+Vector3(0,cos(t),sin(t))*(.12+t*.041)
			spindle(p-Vector3.RIGHT*.37,p+Vector3.RIGHT*.37,.21,.17,skin.lightened(.14) if j%3 else trim)
	if k in ["brood","drone","polyp"]:
		for n in 3:
			spindle(Vector3(-w*.8,0,-l*.36*n),Vector3(w*.8,.02,-l*.36*n),w*.35,w*.91,trim if n%2==0 else shade)
	for side:float in [-1.,1.]:
		var eye:=head+Vector3(w*.44*side,.17*w,.46*w)
		spindle(eye,eye+Vector3(side*.1*w,.08*w,.37*w),w*.154,w*.18,shade)
		spindle(eye+Vector3(0,0,.16*w),eye+Vector3(side*.11*w,.08*w,.44*w),w*.084,w*.097,Color("ffe3a2"))
		var ear:=head+Vector3(w*.36*side,w*.32,0)
		if k in ["ram","ibex","stagbug"]:
			var top:=ear+Vector3(side*w,.32 if k!="ram" else .16,-.03)
			spindle(ear,top,.09,.09,trim,.55)
			spindle(top,top+Vector3(0,-.31 if k=="ram" else .14,.28 if k=="stagbug" else -.3),.067,.064,trim)
		elif insect or k in ["marten","marmot","lynx","hyena","scribe"]:
			spindle(ear,ear+Vector3(side*w*.35,w*1.12,-.07),w*(.094 if insect else .32),w*.22,trim)
		if k=="root":
			spindle(ear,ear+Vector3(.32*side,.81,-.2),.12,.11,trim)
			spindle(ear+up*.25,ear+Vector3(.36*side,.42,.1),.072,.09,skin)
	done()
	for side:float in [-1.,1.]:
		part(Vector3(side*w*.48,0,0))
		if wing:
			var length:=w*(3.25 if k in ["moth","gale","harrier"] else 2.45)
			var knuckle:=Vector3(side*length*.46,w*.55,.08)
			spindle(Vector3.ZERO,knuckle,.56*l,.22*w,skin)
			for j in 6:
				var end:=Vector3(side*length*(1.-j*.061),w*(1.71 if k=="moth" else .53)-.022*j,l*(.28-j*.33))
				spindle(knuckle,end,w*.32,w*.105,trim if j%3==0 else skin.lightened(.16))
		elif not legs:
			for j in 4:
				var end:=Vector3(side*w*(.41+j*.23),-h*(.89-.08*j),.18*j)
				spindle(Vector3.ZERO,end,w*.18,w*.21,trim if j%2 else skin)
		for j in legs:
			var z:=0. if legs==1 else (float(j)/(legs-1)-.5)*l*1.15
			var rail:=side if j%2==0 else -side
			var socket:=Vector3((rail-side)*w*.48,0,z)
			var joint:=socket+Vector3(rail*w*(1.32 if legs>2 else .28),h*(.23 if legs>2 else -.44),-.06 if j%2==0 else .04)
			var foot:=Vector3(socket.x+rail*w*(1.71 if legs>2 else .275),-h+.018,z+.04)
			var size:=w*(.135 if legs==1 else .27)
			spindle(socket,joint,size*1.37,size*1.48,skin,.57)
			spindle(joint,foot,size*.72,size*.85,trim if legs==1 else skin.darkened(.18),.48)
			spindle(foot-Vector3(0,0,size*.74),foot+Vector3(0,0,size*1.67),size*.86,.032,shade)
		if k=="crab":
			spindle(Vector3.ZERO,Vector3(side*w,.1,l),.09,.1,skin)
			for j in [-1,1]:
				spindle(Vector3(side*w,.1,l),Vector3(side*w+.12*j,.21,l+.35),.12,.12,trim)
		done()

func advance(dt:float,a:RefCounted)->void:
	clock+=dt
	var speed:float=a.speed
	walk=fposmod(walk+dt*clampf(gait*speed,0.,17.),TAU)
	thrust=move_toward(thrust,1. if a.winding else 0.,dt*(2.6 if a.winding else 9.))
	settle=move_toward(settle,1. if a.state=="sleep" else 0.,dt*2.)
	var stride:=clampf(speed*.33,0.,.49 if joints<3 else .29)
	var step:=sin(walk)*stride
	var bounce:=absf(step)*minf(.077,span*.16)
	var beat:=sin(clock*cadence)
	var sway:=sin(clock*1.88)
	var dip:=.12*thrust
	var arch:=.0
	var roll:=.0
	var wave:=.0
	if wing:
		bounce=beat*.035+sin(clock*2.7)*.043
		wave=beat*(.21 if species=="ray" else .52)
		roll=sway*(.15 if species=="ray" else .06)
		arch=-.14*stride
	elif not joints:
		wave=.17*sin(clock*3.1)+thrust*.25
		bounce=.026*beat
		roll=.042*sway
	elif species in ["crane","heron"]:
		dip=.38*thrust
		arch=.08*step+.043*sway
	elif species in ["ram","ibex","stagbug"]:
		dip=.31*thrust
		arch=.10*step
	elif species in ["marten","lynx","hyena","marmot"]:
		bounce*=1.28
		arch=-.075*step
		roll=.098*step
	else:
		roll=.145*step
		arch=.035*sway
	var lift:float=span*.36*settle
	pose.position=Vector3(0,span+bounce+.004*sway-lift,-.17*thrust)
	pose.rotation=Vector3(dip+arch-.08*settle,0,roll)
	for j in [1,2]:
		var side:=1 if j==1 else -1
		var limb:=bones[j]
		limb.rotation.x=-side*step
		limb.rotation.z=side*wave
		if joints:
			var recovery:=maxf(0.,-side*cos(walk))*stride*span*.25
			limb.position.y=lift*.43+recovery
			limb.scale.y=1.-.21*settle
