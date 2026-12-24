extends RefCounted
## Render only the ground floor resident of the active room.
## Orders, stock, discoveries and standing live on the journey, never on actors.
const Studio:=preload("res://studio/runtime/studio.gd")
const Jobs:=preload("res://modules/game/commissions.gd")
var actors:Dictionary[String,Node3D]={}

func sync(root: Node3D,g: RefCounted,delta: float) -> void:
	var walk:RefCounted=g.town.walk
	var next:=""
	if walk.room and walk.level==0 and Jobs.Land.PORT.has_point(g.position):
		for id:String in Jobs.ROOMS:
			if id!="notice" and Jobs.ROOMS[id]==walk.room:
				next=id
				break
	for id:String in actors.keys():
		if id!=next:
			actors[id].hide()
			actors[id].queue_free()
			actors.erase(id)
	if not next:return
	if next not in actors:
		create(root,next,walk.current.plan.base*walk.current.scale)
	if next in actors:
		var dir:Vector2=g.position-Jobs.location(next)
		if dir.length_squared()>.16:
			var actor:=actors[next]
			actor.rotation.y=lerp_angle(actor.rotation.y,atan2(dir.x,dir.y),1.-exp(-6*delta) if delta else 1.)

func create(root: Node3D, id: String, base:float) -> void:
	var row:Array=Jobs.PEOPLE[id]
	var shape:=VDRaces.default_appearance(row[3])
	shape.outfit=row[5]
	shape.covering=Jobs.PEOPLE.keys().find(id)%4
	var clothes:Dictionary={"smith":{"chest":"armor.cuirass_leather"},"pilot":{"profession":"bag.creel"},
		"joiner":{"belt_l":"bag.pouch"},"warden":{"cloak":"armor.cloak"},"seller":{"extra":"bag.satchel"}}.get(id,{})
	var data:={"race":row[3],"rig_id":"CLHumanoid","active":"fists","offhand":"","worn":clothes,"clip":"idle","phase":row[5]*.2}
	var view:={"schema":1,"type":"gear.view","context_id":"resident","state_rev":0,"data":data}
	var actor:=Studio.from_view(view,1 if root.detail_tier>=2 else 2,{"sex":row[4],"look":shape})
	if actor:
		var p:=Jobs.location(id)
		actor.position=Vector3(p.x,Jobs.Land.QUAY+base,p.y)
		actor.rotation.y=atan2(-row[2].x,-row[2].y)
		root.add_child(actor)
		actors[id]=actor
