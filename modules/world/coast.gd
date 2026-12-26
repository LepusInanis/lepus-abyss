extends RefCounted
## A single resolved coastline per world. No shared "current seed". The
## chart can sample a second instance without changing the streamed world.
const Old := preload("res://modules/world/frontier.gd")
const QUAY := Old.QUAY
const NAMES := Old.NAMES
var CITY := Old.CITY
var WEST := Old.WEST
var TURN := Old.TURN
var JUNCTION := Old.JUNCTION
var PORT := Old.PORT
var PATROL := Old.PATROL
var GATE := Old.GATE
var GUARD := Old.GUARD
var RUIN := Old.RUIN
var LAKE := Old.LAKE
var WALLS := Old.WALLS
var MINES := Old.MINES
var doors := {"mine":Vector2(-68,0),"crypt":Vector2(-127,-1)}
var modern := false
var streets: Array[Vector2] = []
var spurs: Array[Vector2] = []
var limits := Vector4.ZERO
var verge: Array[Vector2] = []
var ore := Vector2(-65,-3)
var route_sign := -1.0

func _init(w:RefCounted=null) -> void:
	if not w or w.version<6:return
	modern=true
	# Harbour at the mouth of one of two sheltered channels. The entire
	# footprint lies outside both the island and old mainland shore.
	route_sign=1.0 if w.sample(0,0,2310)<.5 else -1.0
	CITY=Vector2(-14+floorf(w.sample(0,1,2310)*22),route_sign*(86+floorf(w.sample(0,2,2310)*61)))
	PORT=Rect2(CITY-Vector2(34,34),Vector2(68,68))
	PATROL=PORT.grow(4)
	WEST=CITY+Vector2(-34,0)
	TURN=Vector2(JUNCTION.x,CITY.y)
	GATE=Vector2(-98-floorf(w.sample(1,1,2310)*9),0)
	GUARD=Rect2(GATE-Vector2(11,10),Vector2(22,20))
	LAKE=GATE+Vector2(3,18+floorf(w.sample(1,2,2310)*12))
	RUIN=Vector2(-173-floorf(w.sample(2,1,2310)*44),-32-floorf(w.sample(2,2,2310)*49))
	WALLS=[]
	for box:Rect2 in Old.WALLS:
		WALLS.append(Rect2(box.position-Old.RUIN+RUIN,box.size))
	limits=Vector4(135+roundf(w.sample(3,0,2310)*53),120+roundf(w.sample(3,1,2310)*55),
		335+roundf(w.sample(3,2,2310)*245),41+roundf(w.sample(3,3,2310)*34))
	var crypt:=Vector2(GATE.x-26-floorf(w.sample(4,0,2310)*17),-3-floorf(w.sample(4,1,2310)*10))
	var mine:=Vector2(-68-floorf(w.sample(5,0,2310)*13),-1)
	var amber:=Vector2(crypt.x-24-floorf(w.sample(6,0,2310)*38),58+floorf(w.sample(6,1,2310)*38))
	var roost:=Vector2(crypt.x+16+floorf(w.sample(7,0,2310)*29),-limits.x-floorf(w.sample(7,1,2310)*17))
	var tide:=Vector2(-68-floorf(w.sample(8,0,2310)*9),-route_sign*(81+floorf(w.sample(8,1,2310)*59)))
	doors={"mine":mine,"crypt":crypt,"amber":amber,"roost":roost,"tide":tide}
	streets=[Vector2(-63,0),mine,GATE,GATE+Vector2(-16,0),crypt]
	var approach:=RUIN+Vector2(0,13)
	# Dry connections to remote sites are not paved and do not appear on
	# the map. Only busy roads get a surface. The ruin's sole gap is south.
	spurs=[crypt,approach,approach,RUIN,crypt,roost,crypt,amber,
		Vector2(-66,0),tide,Vector2(-66,0),Vector2(-66,CITY.y)]
	ore=mine+Vector2(-1,-3)
	MINES={ore:"ore",mine+Vector2(-5,-3):"ore",Vector2(-74,4):"copper_ore",
		Vector2(-81,4):"ash",RUIN+Vector2(0,-4):"moonstone",RUIN+Vector2(-5,-3):"ore"}
	for x:float in [-68.,-75.,-82.]:
		verge.append(Vector2(x,1.52))

	if w.version>=7:survey_shelters(w)

# Natural shallow shelters. Store only a small index of dry mountain
# sites. Rock meshes, ore, plants and visibility stay chunk-owned.
var grottos:Dictionary[Vector2i,Vector2]={}
var shelter_extent:=Rect2()
const PARTS:=[Rect2(-3.4,-2.62,6.8,1.4),Rect2(-3.4,-1.22,1.94,2.4),Rect2(1.46,-1.22,1.94,2.4)]

func survey_shelters(w:RefCounted)->void:
	for u in range(-85,-20,8):
		for v in range(-39,38,7):
			var cell:=Vector2i(u+int(w.sample(u,v,2640)*4),v+int(w.sample(u,v,2641)*4))
			var c:=Vector2(cell)*12.+Vector2.ONE*6.
			if not region(c) in [4,5] or height(w,c)<2.05 or c.distance_to(RUIN)<48:continue
			var foot:=height(w,c+Vector2.DOWN*4.)
			if foot<.65 or foot-height(w,c)>1.:continue
			var area:=Rect2(c-Vector2(3.5,2.7),Vector2(7.,4.))
			shelter_extent=area if not grottos else shelter_extent.merge(area)
			grottos[cell]=c

func sign_index()->int:
	var delta:Vector2=RUIN-GATE
	return posmod(roundi(absf(delta.x)+absf(delta.y)),3)

func covered(p:Vector2)->bool:
	var cell:=Vector2i((p/12.).floor())
	return grottos.has(cell) and Rect2(-1.45,-1.2,2.9,1.96).has_point(p-grottos[cell])

func passage(p:Vector2,q:Vector2)->bool:
	if not grottos or not shelter_extent.intersects(Rect2(p,q-p).abs(),true):return true
	# All parts stay inside one 12 m cell. Include any intermediate
	# cells for a long ray or a shot across a corner.
	var lo:=Vector2i((p.min(q)/12.).floor())
	var hi:=Vector2i((p.max(q)/12.).floor())
	for x in range(lo.x,hi.x+1):
		for z in range(lo.y,hi.y+1):
			var cell:=Vector2i(x,z)
			if not grottos.has(cell):continue
			var c:=grottos[cell]
			for stone:Rect2 in PARTS:
				var a:=stone.position+c
				if AABB(Vector3(a.x,-1,a.y),Vector3(stone.size.x,2,stone.size.y)).intersects_segment(Vector3(p.x,0,p.y),Vector3(q.x,0,q.y))!=null:return false
	return true

func region(p:Vector2) -> int:
	if not modern:return Old.region(p)
	if PATROL.has_point(p):return 2
	if p.x> -48:return 0
	if p.x> -60:return 1
	if RUIN.distance_squared_to(p)<121:return 7
	var wave:=sin(p.x*.054+limits.y)*7
	if p.y< -limits.x+wave:return 5
	if p.y>limits.y+wave:return 6
	if p.x< -limits.z+wave or p.y< -limits.w+wave:return 4
	if p.x<GATE.x-24 or p.y>39+wave:return 3
	return 2

func bridge(p:Vector2) -> bool:
	if not modern:return Old.bridge(p)
	if absf(p.x-JUNCTION.x)<1.32 and p.y*route_sign>=0 and absf(p.y)<=absf(TURN.y)+1.32:return true
	if p.x>= -64 and p.x<=WEST.x+.1 and absf(p.y-TURN.y)<1.32:return true
	return p.x<= -16 and p.x>= -64 and absf(p.y)<1.28

func distance(p:Vector2,path:Array[Vector2],step:int) -> float:
	var best:=INF
	for i in range(0,path.size()-1,step):
		var a:=path[i]
		var b:=path[i+1]
		if p.x<minf(a.x,b.x)-6 or p.x>maxf(a.x,b.x)+6:continue
		if p.y<minf(a.y,b.y)-6 or p.y>maxf(a.y,b.y)+6:continue
		best=minf(best,p.distance_to(Geometry2D.get_closest_point_to_segment(p,a,b)))
	return best

func road(p:Vector2) -> float:
	if not modern:return Old.road(p)
	return distance(p,streets,1) if p.x< -61 and p.x> -158 and absf(p.y)<20 else INF

func spur(p:Vector2) -> float:
	if not modern or p.x< -233 or p.x> -60 or absf(p.y)>215:return INF
	return distance(p,spurs,2)

func protected(p:Vector2) -> bool:
	return GUARD.has_point(p) or PATROL.has_point(p)

func obstruction(p:Vector2,radius:float) -> bool:
	if not modern:return Old.obstruction(p,radius)
	if grottos:
		var cell:=Vector2i((p/12.).floor())
		if grottos.has(cell):
			for stone:Rect2 in PARTS:
				if stone.grow(radius).has_point(p-grottos[cell]):return true
	if PATROL.has_point(p):
		return Old.obstruction(p-CITY+Old.CITY,radius)
	if p.distance_squared_to(RUIN)<170:
		for wall:Rect2 in WALLS:
			if wall.grow(radius).has_point(p):return true
	return absf(p.x-GATE.x)<.84+radius and absf(absf(p.y)-2)<.88+radius

func height(w:RefCounted,p:Vector2) -> float:
	if not modern:return Old.height(w,p)
	if not Old.BOUNDS.has_point(p):return -3
	var n:float=w.noise(p/38,606)
	var s:float=w.noise(p/9,607)
	var shelf:=minf(minf(-60-p.x,p.x+1068),504-absf(p.y))
	var beach:=minf((shelf+3.5*(s-.5))*.33,(p.distance_to(LAKE)-6.5)*.32)
	var upland:=maxf(smoothstep(limits.z-75,limits.z+75,-p.x),smoothstep(limits.x-72,limits.x+46,-p.y))
	var low:=smoothstep(limits.y-56,limits.y+53,p.y)
	var ponds:=smoothstep(.62-.24*low,.93-.26*low,w.noise(p/54,608))*4.6
	var h:=.38+1.5*n+s*.39+6*upland*smoothstep(.32,.88,n)-ponds*smoothstep(130,180,p.length())
	if w.version>=7 and upland>0:
		# Folded ridges cut by wandering, continuous stream ravines. Suppress
		# the relief at approach trails rather than making them impassable.
		var strength:=upland*smoothstep(2.,11.,spur(p))*smoothstep(3.,16.,shelf)
		var neck:=absf(sin(.039*p.x+.021*p.y+5.*n+limits.z))
		var ledge:=1.0-absf(2.*s-1.)
		var gully:=1.-smoothstep(.04,.31,neck)
		h+=strength*(1.9*ledge*ledge*smoothstep(.31,.77,n)-gully*minf(3.6,maxf(0,h-.68)))
	if grottos:
		var cell:=Vector2i((p/12.).floor())
		if grottos.has(cell):
			var d:=p-grottos[cell]
			# The vault sits on the same level as the centre sample.
			var level:float=height(w,grottos[cell]) if d!=Vector2.ZERO else h
			h=lerpf(level,h,smoothstep(3.55,5.92,maxf(absf(d.x),absf(d.y))))
	h=minf(h,beach)
	h=lerpf(.58,h,smoothstep(1.35,4.,road(p)))
	# Graded uplands keep their altitude. The trail is passable even when
	# a pond would span the whole approach. No flattening of the biome.
	h=lerpf(maxf(.55,h),h,smoothstep(1.6,4.7,spur(p)))
	h=lerpf(1.35,h,smoothstep(10,17,RUIN.distance_to(p)))
	h=lerpf(.59,h,smoothstep(6,10,p.distance_to(GATE)))
	# One gently sloping landing at each mainland end of the pier.
	for z:float in [0.,CITY.y]:
		if absf(p.y-z)<=3 and p.x>= -67:
			h=lerpf(h,.53,smoothstep(60,64,-p.x)*(1.-smoothstep(65,67,-p.x))*(1.-smoothstep(1,3,absf(p.y-z))))
	return h

func deposits(w:RefCounted,cell:Vector2i) -> Array:
	if grottos.has(cell):
		var c:=grottos[cell]
		return [[c+Vector2(-1.8,2.79),"stone",.81],[c+Vector2(1.56,2.62),"ore" if w.sample(cell.x,cell.y,2642)<.68 else "copper_ore",.74]]
	return Old.deposits(w,cell)
