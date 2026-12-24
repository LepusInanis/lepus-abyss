extends RefCounted
## Close avatars only. Spawn one at a time, with separate load/unload distances.
## Orders, stock, discoveries and standing live on the journey, never on actors.
const Studio:=preload("res://studio/runtime/studio.gd")
const Jobs:=preload("res://modules/game/commissions.gd")
var actors:Dictionary[String,Node3D]={}
var until:=0.

func sync(root: Node3D,g: RefCounted,delta: float) -> void:
	if not actors and not Jobs.Land.PATROL.has_point(g.position):return
	until-=delta
	if until>0 and delta>0:return
	until=.15
	var nearest:=13.
	var next:=""
	for key:String in Jobs.PEOPLE:
		var point:=Jobs.location(key)
		var d:float=point.distance_to(g.position)
		if key in actors:
			var actor:=actors[key]
			if d>17:
				actor.hide()
				actor.queue_free()
				actors.erase(key)
				continue
			actor.visible=not g.town.walk.room
			actor.process_mode=Node.PROCESS_MODE_INHERIT if d<8 and actor.visible else Node.PROCESS_MODE_DISABLED
			var dir:Vector2=(g.position if d<3.8 else Jobs.Land.CITY)-point
			actor.rotation.y=lerp_angle(actor.rotation.y,atan2(dir.x,dir.y),.46)
		elif d<nearest and not g.town.walk.room:
			next=key
			nearest=d
	if next:create(root,next)

func create(root: Node3D, id: String) -> void:
	var row:Array=Jobs.PEOPLE[id]
	var shape:=VDRaces.default_appearance(row[3])
	shape.outfit=row[5]
	shape.covering=Jobs.PEOPLE.keys().find(id)%4
	var clothes:Dictionary={"smith":{"chest":"armor.cuirass_leather"},"pilot":{"profession":"bag.creel"},
		"joiner":{"belt_l":"bag.pouch"},"warden":{"cloak":"armor.cloak"},"seller":{"extra":"bag.satchel"}}.get(id,{})
	var data:={"race":row[3],"rig_id":"CLHumanoid","active":"fists","offhand":"","worn":clothes,"clip":"idle","phase":row[5]*.2}
	var view:={"schema":1,"type":"gear.view","context_id":"resident","state_rev":0,"data":data}
	var actor:=Studio.from_view(view,2,{"sex":row[4],"look":shape})
	if actor:
		var p:=Jobs.location(id)
		actor.position=Vector3(p.x,Jobs.Land.QUAY,p.y)
		actor.rotation.y=atan2(-row[2].x,-row[2].y)
		root.add_child(actor)
		actors[id]=actor
