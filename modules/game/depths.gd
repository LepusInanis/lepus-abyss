extends RefCounted
## An instance gets a separate address range so dropped inventory, including
## imported item instances, still has a single owner in the ordinary ledger.
const Ecology := preload("res://modules/game/ecology.gd")
const DAY := 480.0
const DOORS := {"mine":Vector2(-68,0),"crypt":Vector2(-127,-1)}
var doors:=DOORS
var modern:=false
var seed_world:RefCounted
const BASE := {"amber":Vector2(770,0),"roost":Vector2(890,0),"tide":Vector2(1010,0),"mine":Vector2(500,0),"crypt":Vector2(650,0)}
const TITLE := {"amber":"Смоляная обитель","roost":"Гнездо пустельги","tide":"Резонатор прилива","mine":"Шахта отлива","crypt":"Соляной склеп"}
const CACHE := {"amber":Vector2(-10,9),"roost":Vector2(14,-7),"tide":Vector2(-16,-7),"mine":Vector2(11,-6),"crypt":Vector2(-7, -12)}
const MACHINES:={
	"mine":[Vector2(3,8),"Спустить воду","Насос заработал. Бурильщик медленнее выбирается из породы."],
	"crypt":[Vector2(-8,-3),"Погасить свечи","Печать ослабла. Время подготовки удара увеличено."],
	"amber":[Vector2(-3,10),"Вскрыть соты","Мать янтаря теряет смолу. Её удар слабее."],
	"roost":[Vector2(5,-16),"Отпустить стропы","Парус погасил ветер. После пике атакуйте крыло."],
	"tide":[Vector2(-16,6),"Заглушить трубы","Клапан заперт. Противофаза подавляет силу волн."]}
const BONUS:={"mine":{"copper_ore":3,"ore":2},"crypt":{"bone":3,"heart_shard":1},"amber":{"resin":4,"ash":3},
	"roost":{"feather":5,"sinew":2},"tide":{"spring":1,"scale":5}}
const CONTENT:={"mine":{"ore":3,"copper":2,"wrap":1},"crypt":{"moonstone":1,"heart_shard":1,"wrap":2},
	"amber":{"elixir.edge":1,"resin":3,"wrap":1},"roost":{"ash_haft":1,"horn":2,"wrap":2},
	"tide":{"elixir.tide":1,"moonstone":1,"shell":3}}
const TURN:={"mine":"armadillo","crypt":"scribe"}
const RELIC:={"amber":"amber_maul","roost":"roost_spear","tide":"tide_sabre"}
const EXTENSIONS:={
	"mine":[Rect2(1,2,3,7),Rect2(1,6,5,5),Rect2(5,7,5,2)],
	"crypt":[Rect2(-10,-5,4,5),Rect2(-8,-4,7,2),Rect2(-9,-12,2,9)]}
const PLAN := {
	"amber":[Rect2(-3,-3,6,6),Rect2(-11,-1,10,3),Rect2(-13,-3,6,6),
		Rect2(-11,2,3,9),Rect2(-13,6,6,6),Rect2(-9,8,7,2),Rect2(-5,7,4,6),Rect2(-3,2,2,6),
		Rect2(-11,-12,2,10),Rect2(-13,-15,6,6),Rect2(-8,-13,13,3),
		Rect2(2,-16,8,9),Rect2(4,-18,5,13),Rect2(2,-1,5,2),Rect2(5,-6,2,7)],
	"roost":[Rect2(-3,-3,6,6),Rect2(-1,-10,2,9),Rect2(-4,-10,9,6),
		Rect2(3,-8,12,2),Rect2(11,-10,6,6),Rect2(13,-18,2,9),Rect2(10,-22,8,7),
		Rect2(12,-24,4,11),Rect2(-1,-18,3,9),Rect2(-2,-19,10,5),Rect2(6,-18,5,2)],
	"tide":[Rect2(-3,-3,6,6),Rect2(-10,-1,9,2),Rect2(-11,-9,3,18),
		Rect2(-18,-10,10,5),Rect2(-18,4,10,5),Rect2(-18,-7,3,14),
		Rect2(-25,-1,9,3),Rect2(-29,-4,9,9),Rect2(-27,-6,5,13)],
	"mine":[Rect2(-3,-3,6,6),Rect2(2,-1,8,2),Rect2(8,-3,6,6),
		Rect2(10,-7,2,5),Rect2(9,-8,4,3),Rect2(10,2,2,6),Rect2(8,6,6,5),
		Rect2(13,7,7,3),Rect2(18,3,11,11)],
	"crypt":[Rect2(-3,-3,6,6),Rect2(-1,-10,2,8),Rect2(-4,-15,8,7),
		Rect2(-8,-13,5,2),Rect2(-9,-14,4,5),Rect2(3,-13,5,2),
		Rect2(7,-15,6,7),Rect2(9,-10,2,10),Rect2(5,-2,10,10)]
}
# Each row is a fixed slot. The last is always the warden of the district.
const PACK := {
	"amber":[["drone",-9,0],["root",-9,7],["drone",-9,-11],["brood",6,-12]],
	"roost":[["gale",0,-7],["ram",12,-7],["gale",1,-16],["harrier",14,-19]],
	"tide":[["polyp",-8,0],["crab",-13,-7],["polyp",-15,6],["nautilus",-25,1]],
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
const Gallery:=preload("res://modules/game/galleries.gd")
var galleries:Dictionary[String,Gallery]={}
var notice:=""

func shows(cell:Vector2i)->bool:
	return floor_cells[active][cell] is bool or runs[active].get("survey",false)


func configure(world:RefCounted)->void:
	seed_world=world
	modern=world.version>=6
	doors=world.land.doors
	for key:String in doors:
		var cells := {}
		var rooms:Array=PLAN[key]
		if modern:rooms=rooms+EXTENSIONS.get(key,[])
		for box:Rect2 in rooms:
			for x in range(int(box.position.x),int(box.end.x)):
				for y in range(int(box.position.y),int(box.end.y)):
					cells[Vector2i(x,y)]=true
		if world.version>=7:galleries[key]=Gallery.new(world,key,BASE[key],cells)
		floor_cells[key]=cells
		runs[key]={"cycle":1,"visited":false,"found":false,"remaining":0.0,"rows":[]}

func bounds()->Rect2:
	var rect:Rect2=PLAN[active][0]
	for b:Rect2 in PLAN[active]:rect=rect.merge(b)
	if modern:
		for b:Rect2 in EXTENSIONS.get(active,[]):rect=rect.merge(b)
	if active in galleries and runs[active].get("survey",false):rect=rect.merge(galleries[active].bounds)
	return rect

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
	for key:String in doors:
		if p.distance_to(doors[key])<7:known[key]=true
		var r:Dictionary=runs[key]
		if not r.visited:continue
		if active==key and key in galleries and not floor_cells[key].get(Vector2i((p-BASE[key]).floor()),true) is bool:r.survey=true
		r.remaining=maxf(0,r.remaining-dt)
		if not r.remaining and active!=key:
			r.cycle+=1
			r.erase("machine")
			r.erase("script")
			r.visited=false
			r.found=false
			r.rows=[]

func interact(g:RefCounted) -> String:
	if g.visit or g.town.walk.room or g.guide.protected_intro() or g.line.fish:return ""
	if active:
		if g.position.distance_to(BASE[active])<=1.9:return "exit"
		var device:Vector2=BASE[active]+MACHINES[active][0]
		if modern and not runs[active].get("machine",false) and g.position.distance_to(device)<1.86 and g.loot_reachable(g.position,device):return "machine"
		var box:Vector2=BASE[active]+CACHE[active]
		if not runs[active].found and g.position.distance_to(box)<=1.65 and g.loot_reachable(g.position,box):return "cache"
		if active in galleries and runs[active].get("script",0)<5:
			var index:=galleries[active].near(g)
			if index>=0:return "hall"+str(index)
		return ""
	for key:String in doors:
		if g.position.distance_to(doors[key])<=2.15 and g.loot_reachable(g.position,doors[key]):return key
	return ""

func prompt(g:RefCounted) -> Dictionary:
	var id:=interact(g)
	if not id:return {}
	var p:Vector2=BASE[active] if active else doors[id]
	var title:String="Наружу" if active else TITLE[id]
	if id=="machine":
		p+=MACHINES[active][0]
		title=MACHINES[active][1]
	if id=="cache":
		p+=CACHE[active]
		title="Открыть тайник"
	if id.begins_with("hall"):
		var idx:=id.right(1).to_int()
		p+=galleries[active].points[idx]
		title=Gallery.OBJECTS[active][idx]
		if idx==0 and runs[active].get("script",0)==4:title="Снять печать"
	return {"id":id,"kind":"depth","title":title,"at":g.island.point(p)+Vector3.UP*1.65,"key":"depth/"+id}

func interact_now(g:RefCounted,id:String) -> bool:
	if id=="" or id!=interact(g) or g.vitals.health<=0 or g.encounter.target>=0:return false
	if id=="machine":
		runs[active].machine=true
		live.animals.back().silenced=true
		g.encounter.loot.drop(BASE[active]+MACHINES[active][0],BONUS[active],"cache")
	elif id=="cache":
		runs[active].found=true
		var items:Dictionary=CONTENT[active].duplicate()
		g.encounter.loot.drop(BASE[active]+CACHE[active],items,"cache")
	elif id.begins_with("hall"):
		runs[active].survey=true
		var boss:=live.animals.back() as Ecology.Creature
		notice=galleries[active].operate(g,id.right(1).to_int(),runs[active],boss.retired or boss.health<=0)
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
	if modern and index==0 and TURN.has(id):a.kind=TURN[id]
	if modern and index==2 and seed_world.sample(runs[id].cycle,int(BASE[id].x),2311)<.45:
		a.kind={"mine":"armadillo","crypt":"scribe","amber":"root","roost":"ram","tide":"crab"}[id]
	a.regional=true
	a.instance=true
	a.home=BASE[id]+Vector2(spec[1],spec[2])
	a.pos=a.home
	a.elite=index>=2
	if index==PACK[id].size()-1:
		a.boss=id
		a.silenced=runs[id].get("machine",false)
		if RELIC.has(id) and seed_world.sample(runs[id].cycle,int(BASE[id].x),2312)<.16:a.relic=RELIC[id]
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
	if d.known.size()>doors.size() or d.runs.size()!=doors.size() or not d.get("at") is Array:return false
	for key:Variant in d.known:
		if not key is String or key not in doors:return false
		known[key]=true
	for key:String in doors:
		var r:Variant=d.runs.get(key)
		if not r is Dictionary or not r.get("visited") is bool or not r.get("found") is bool or not r.get("rows") is Array:return false
		if not Ecology.bounded(r.get("cycle"),1,1e9) or floorf(r.cycle)!=r.cycle or not Ecology.bounded(r.get("remaining"),0,DAY):return false
		if r.has("machine") and (not modern or not r.visited or not r.machine is bool):return false
		if r.has("survey") and (key not in galleries or not r.survey is bool):return false
		if r.has("script"):
			if not r.visited or not r.get("survey",false) or not Ecology.bounded(r.script,1,5) or floorf(r.script)!=r.script:return false
			if r.script in [3,3.] and key not in ["crypt","tide"]:return false
			if key in ["amber","mine"] and r.script>=2 and not r.get("machine",false):return false
			r.script=int(r.script)
		runs[key]=r
		if r.rows.size()!=(PACK[key].size() if r.visited else 0) or (not r.visited and (r.found or r.remaining)):return false
		for i in r.rows.size():
			var row:Variant=r.rows[i]
			if not row is Array or row.size()!=4:return false
			var a:=creature(key,i)
			if not Ecology.bounded(row[0],450,1068) or not Ecology.bounded(row[1],-30,30) or not walkable(key,Vector2(row[0],row[1]),a.radius):return false
			if not Ecology.bounded(row[2],0,a.max_health()) or not Ecology.bounded(row[3],0,1e9) or floorf(row[2])!=row[2] or floorf(row[3])!=row[3]:return false
		if r.get("script",0)==5 and r.rows.back()[2]>0:return false
		r.cycle=int(r.cycle)
		runs[key]=r
	if d.active=="":
		return d.at.is_empty()
	if d.active not in known or not runs[d.active].visited or d.at.size()!=2 or g.visit or g.line.fish or g.guide.protected_intro():return false
	if not Ecology.bounded(d.at[0],450,1068) or not Ecology.bounded(d.at[1],-30,30):return false
	var pos:=Vector2(d.at[0],d.at[1])
	if not walkable(d.active,pos,g.RADIUS) or g.position.distance_to(doors[d.active])>2.151:return false
	attach(g,d.active,pos)
	return true
