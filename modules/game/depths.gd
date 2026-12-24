extends RefCounted
## An instance gets a separate address range so dropped inventory, including
## imported item instances, still has a single owner in the ordinary ledger.
const Ecology := preload("res://modules/game/ecology.gd")
const DAY := 480.0
const DOORS := {"mine":Vector2(-68,0),"crypt":Vector2(-127,-1)}
const BASE := {"mine":Vector2(500,0),"crypt":Vector2(650,0)}
const TITLE := {"mine":"Шахта отлива","crypt":"Соляной склеп"}
const CACHE := {"mine":Vector2(11,-6),"crypt":Vector2(-7, -12)}
const PLAN := {
	"mine":[Rect2(-3,-3,6,6),Rect2(2,-1,8,2),Rect2(8,-3,6,6),
		Rect2(10,-7,2,5),Rect2(9,-8,4,3),Rect2(10,2,2,6),Rect2(8,6,6,5),
		Rect2(13,7,7,3),Rect2(18,3,11,11)],
	"crypt":[Rect2(-3,-3,6,6),Rect2(-1,-10,2,8),Rect2(-4,-15,8,7),
		Rect2(-8,-13,5,2),Rect2(-9,-14,4,5),Rect2(3,-13,5,2),
		Rect2(7,-15,6,7),Rect2(9,-10,2,10),Rect2(5,-2,10,10)]
}
# Each row is a fixed slot. The last is always the warden of the district.
const PACK := {
	"mine":[["ooze",8.8,.0],["borer",11,7],["borer",16,8.5],["borer",23,8.5]],
	"crypt":[["revenant",0,-8],["ooze",-6,-11],["revenant",8,-12],["sentinel",10,2]]
}
var active := ""
var known := {}
var runs := {}
var entrance := Vector2.ZERO
var surface: Ecology
var live: Ecology
var floor_cells := {}

func _init() -> void:
	for key:String in DOORS:
		var cells := {}
		for box:Rect2 in PLAN[key]:
			for x in range(int(box.position.x),int(box.end.x)):
				for y in range(int(box.position.y),int(box.end.y)):
					cells[Vector2i(x,y)]=true
		floor_cells[key]=cells
		runs[key]={"cycle":1,"visited":false,"found":false,"remaining":0.0,"rows":[]}

func walkable(key:String,p:Vector2,r:float) -> bool:
	var q:Vector2=p-BASE[key]
	for offset:Vector2 in [Vector2(-r,-r),Vector2(r,r),Vector2(r,-r),Vector2(-r,r)]:
		if not floor_cells[key].has(Vector2i((q+offset).floor())):return false
	return true

func snapshot() -> void:
	if not active:return
	var rows:Array=[]
	for a in live.animals:
		rows.append([a.pos.x,a.pos.y,0 if a.retired else a.health,a.sequence])
	runs[active].rows=rows

func report(id:String) -> Dictionary:
	if active==id:snapshot()
	var r:Dictionary=runs[id]
	var clear:bool=r.visited
	for row:Array in r.rows:
		if row[2]>0:clear=false
	return {"cycle":r.cycle,"visited":r.visited,"found":r.found,"remaining":ceili(r.remaining),
		"boss":not r.rows.is_empty() and r.rows.back()[2]==0,"clear":clear}

func status(id:String) -> String:
	var r:=report(id)
	if not r.visited:return TITLE[id]
	var result:="Зачищено" if r.clear else ("Босс побеждён" if r.boss else "В пути")
	if r.remaining<=0:return result+" · обновится после выхода"
	return "%s · %02d:%02d"%[result,int(r.remaining/60.),int(r.remaining)%60]

func advance(dt:float,p:Vector2) -> void:
	for key:String in DOORS:
		if p.distance_to(DOORS[key])<7:known[key]=true
		var r:Dictionary=runs[key]
		if not r.visited:continue
		r.remaining=maxf(0,r.remaining-dt)
		if not r.remaining and active!=key:
			r.cycle+=1
			r.visited=false
			r.found=false
			r.rows=[]

func interact(g:RefCounted) -> String:
	if g.visit or g.town.walk.room or g.guide.protected_intro() or g.line.fish:return ""
	if active:
		if g.position.distance_to(BASE[active])<=1.9:return "exit"
		var box:Vector2=BASE[active]+CACHE[active]
		if not runs[active].found and g.position.distance_to(box)<=1.65 and g.loot_reachable(g.position,box):return "cache"
		return ""
	for key:String in DOORS:
		if g.position.distance_to(DOORS[key])<=2.15 and g.loot_reachable(g.position,DOORS[key]):return key
	return ""

func prompt(g:RefCounted) -> Dictionary:
	var id:=interact(g)
	if not id:return {}
	var p:Vector2=BASE[active] if active else DOORS[id]
	var title:String="Наружу" if active else TITLE[id]
	if id=="cache":
		p+=CACHE[active]
		title="Открыть тайник"
	return {"id":id,"kind":"depth","title":title,"at":g.island.point(p)+Vector3.UP*1.65,"key":"depth/"+id}

func interact_now(g:RefCounted,id:String) -> bool:
	if id=="" or id!=interact(g) or g.vitals.health<=0 or g.encounter.target>=0:return false
	if id=="cache":
		runs[active].found=true
		var items:Dictionary={"ore":3,"copper":2,"wrap":1} if active=="mine" else {"moonstone":1,"heart_shard":1,"wrap":2}
		g.encounter.loot.drop(BASE[active]+CACHE[active],items,"cache")
	elif id=="exit":
		leave(g)
	else:
		attach(g,id,BASE[id])
	return true

func creature(id:String,index:int) -> Ecology.Creature:
	var a:=Ecology.Creature.new()
	var spec:Array=PACK[id][index]
	a.id=index
	a.kind=spec[0]
	a.regional=true
	a.instance=true
	a.home=BASE[id]+Vector2(spec[1],spec[2])
	a.pos=a.home
	a.elite=index>=2
	if index==PACK[id].size()-1:a.boss=id
	a.health=a.max_health()
	return a

func attach(g:RefCounted,key:String,p:Vector2) -> void:
	g.encounter.cancel()
	g.encounter.rests.clear()
	surface=g.ecology
	entrance=g.position
	g.position=p
	g.town.align(p)
	active=key
	g.island.room_base=BASE[key]
	g.island.room_floor=floor_cells[key]
	known[key]=true
	live=Ecology.new(g.island,true)
	g.ecology=live
	var r:Dictionary=runs[key]
	if not r.visited:
		r.visited=true
		r.remaining=DAY
	for i in PACK[key].size():
		var a:=creature(key,i)
		if r.rows:
			var row:Array=r.rows[i]
			a.pos=Vector2(row[0],row[1])
			a.sequence=int(row[3])
			if row[2]==0:
				a.retired=true
				a.absent=145
			else:a.health=int(row[2])
		live.animals.append(a)
	snapshot()

func leave(g:RefCounted) -> void:
	if not active:return
	snapshot()
	g.contracts.confirm_run(g)
	g.encounter.cancel()
	g.encounter.rests.clear()
	g.ecology=surface
	g.position=entrance
	surface=null
	live=null
	active=""
	g.island.room_floor={}
	g.town.align(entrance)
	advance(0,entrance)

func encode(p:Vector2)->Dictionary:
	snapshot()
	return {"known":known.keys(),"active":active,"runs":runs,"at":[p.x,p.y] if active else []}

func restore(g:RefCounted,d:Variant)->bool:
	if not d is Dictionary or not d.get("active") is String or not d.get("known") is Array or not d.get("runs") is Dictionary:return false
	if d.known.size()>DOORS.size() or d.runs.size()!=DOORS.size() or not d.get("at") is Array:return false
	for key:Variant in d.known:
		if not key is String or key not in DOORS:return false
		known[key]=true
	for key:String in DOORS:
		var r:Variant=d.runs.get(key)
		if not r is Dictionary or not r.get("visited") is bool or not r.get("found") is bool or not r.get("rows") is Array:return false
		if not Ecology.bounded(r.get("cycle"),1,1e9) or floorf(r.cycle)!=r.cycle or not Ecology.bounded(r.get("remaining"),0,DAY):return false
		if r.rows.size()!=(PACK[key].size() if r.visited else 0) or (not r.visited and (r.found or r.remaining)):return false
		for i in r.rows.size():
			var row:Variant=r.rows[i]
			if not row is Array or row.size()!=4:return false
			var a:=creature(key,i)
			if not Ecology.bounded(row[0],450,700) or not Ecology.bounded(row[1],-30,30) or not walkable(key,Vector2(row[0],row[1]),a.radius):return false
			if not Ecology.bounded(row[2],0,a.max_health()) or not Ecology.bounded(row[3],0,1e9) or floorf(row[2])!=row[2] or floorf(row[3])!=row[3]:return false
		r.cycle=int(r.cycle)
		runs[key]=r
	if d.active=="":
		return d.at.is_empty()
	if d.active not in known or not runs[d.active].visited or d.at.size()!=2 or g.visit or g.line.fish or g.guide.protected_intro():return false
	if not Ecology.bounded(d.at[0],450,700) or not Ecology.bounded(d.at[1],-30,30):return false
	var pos:=Vector2(d.at[0],d.at[1])
	if not walkable(d.active,pos,g.RADIUS) or g.position.distance_to(DOORS[d.active])>2.151:return false
	attach(g,d.active,pos)
	return true
