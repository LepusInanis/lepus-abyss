extends RefCounted
## Pure, local placement for generator 7. A given territory must generate
## identically after harvesting, a save/restore, or travel from either side.
const LAND:=preload("res://modules/world/frontier.gd")
const SIZE:=22
const WIDTH:=5
const COUNT:=WIDTH*WIDTH*2
const UNSET:=Vector2i(999,999)
const ZONES:={
	2:["rabbit","deer","deer","fox","boar","rabbit","marmot"],
	3:["rabbit","deer","deer","fox","marten","stagbug","elder","wolf","boar","lynx","rabbit"],
	4:["ibex","ibex","marmot","fox","deer","borer","hyena","marmot","stagbug"],
	5:["ibex","ibex","marmot","ram","marmot","wolf","revenant","gale","ibex","lynx"],
	6:["crane","tortoise","heron","ooze","deer","ray","crane","marten","rabbit"]
}

static func position(hero:Vector2)->Vector2i:
	return Vector2i((hero/SIZE).floor())

static func slot(cell:Vector2i,index:int)->int:
	return 2*(posmod(cell.x,WIDTH)+WIDTH*posmod(cell.y,WIDTH))+index

static func key(cell:Vector2i,index:int)->int:
	return ((cell.x+64)*128+cell.y+64)*2+index

static func find(w:RefCounted,cell:Vector2i,index:int,fixed:Array,limit:int)->Array:
	var origin:=Vector2(cell)*SIZE
	if not LAND.BOUNDS.intersects(Rect2(origin,Vector2.ONE*SIZE)):return []
	var density:float=w.noise(origin/55,2480)
	var roll:float=w.sample(cell.x,cell.y,2481+index)
	# The old tip already has abundant authored encounters.
	if roll>((.45 if index else .98)*smoothstep(.06,.43,density)) or (origin.x> -300 and absf(origin.y)<200 and roll>.25):return []
	for j in 4:
		var s:=2490+index*16+j*2
		var p:=origin+Vector2(2+index*11+7*w.sample(cell.x,cell.y,s),2+18*w.sample(cell.x,cell.y,s+1))
		var zone:int=w.land.region(p)
		if not zone in ZONES or w.land.protected(p) or w.land.road(p)<3.2 or w.land.spur(p)<2.1:continue
		if w.ground(p)<.44 or w.land.obstruction(p,.5):continue
		var clear:=true
		for i in limit:
			if p.distance_squared_to(fixed[i].home)<12.:clear=false;break
		if not clear:continue
		for row:Array in w.land.deposits(w,w.chunk_at(p)):
			if p.distance_squared_to(row[0])<1.6:clear=false;break
		if not clear:continue
		var list:Array=ZONES[zone]
		var kind:String=list[mini(list.size()-1,int(w.sample(cell.x,cell.y,2530+index)*list.size()))]
		if kind=="ray" and w.ground(p)>1.3:kind="tortoise"
		var elite:bool=kind in ["stagbug","borer","wolf","lynx","ram","revenant","gale"] and w.sample(cell.x,cell.y,2533+index)<.029
		return [kind,p,elite]
	return []
