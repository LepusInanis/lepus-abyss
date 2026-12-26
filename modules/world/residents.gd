extends RefCounted
## Render only the ground floor resident of the active room.
## Orders, stock, discoveries and standing live on the journey, never on actors.
const Studio:=preload("res://studio/runtime/studio.gd")
const Jobs:=preload("res://modules/game/commissions.gd")
# Work clothes use the same fitted skins as the player. Only residents with
# full professional kits use the Studio kit path (no runtime inventory).
const WARDROBE:={
	"pilot":[{"ears":2,"hair":1,"covering":2,"height":.96,"eyes":2},"neutral","fisher",{}],
	"host":[{"hair":2,"hair_color":3,"face":1,"covering":2,"eyes":3,"build":.47},"cute","",{"belt_l":"bag.pouch"}],
	"smith":[{"crest":1,"horns":3,"covering":5,"build":.85,"height":1.05},"serious","smith",{}],
	"seller":[{"ears":0,"hair":2,"covering":3,"markings":2,"eyes":3},"neutral","",{"extra":"bag.satchel","feet":"boots"}],
	"joiner":[{"face":2,"covering":3,"build":.56,"hair":3},"grim","",{"belt_l":"bag.pouch","arms":"armor.bracers"}],
	"warden":[{"crest":0,"horns":2,"covering":3,"eyes":4,"height":1.04},"serious","",{"cloak":"armor.cloak","shoulders":"armor.pauldrons_leather"}],
	"tailor":[{"ears":1,"hair":3,"face":1,"covering":0,"eyes":4,"height":.94},"cute","",{"belt_l":"bag.pouch"}],
	"herbalist":[{"hair":1,"hair_color":4,"height":.93,"eyes":1,"covering":1},"neutral","",{"back":"bag.field","cloak":"armor.cloak"}]}
var actors:Dictionary[String,Node3D]={}
var current_lod:=-1
# A short return journey to a door should not trigger fresh skinning work.
# Nodes stay parented to the field, so scene changes free this cache too.
var standby:Dictionary[String,Node3D]={}
var attempts:=0
var reused:=0
var cooldown:={}
func take_actor(key:String)->Node3D:
	var model:Node3D=standby.get(key)
	if model:
		standby.erase(key)
		model.process_mode=Node.PROCESS_MODE_INHERIT
		model.show()
		reused+=1
	return model

func park(key:String,actor:Node3D)->void:
	actor.hide()
	actor.process_mode=Node.PROCESS_MODE_DISABLED
	if standby.has(key):standby[key].queue_free()
	standby[key]=actor
	while standby.size()>4:
		var first:String=standby.keys()[0]
		standby[first].queue_free()
		standby.erase(first)

func generate(key:String,view:Dictionary,lod:int,style:Dictionary)->Node3D:
	var cached:=take_actor(key)
	if cached:return cached
	if Time.get_ticks_msec()<cooldown.get(key,0):return null
	attempts+=1
	var actor:=Studio.from_view(view,lod,style)
	if not actor:
		cooldown[key]=Time.get_ticks_msec()+8000
		push_warning("Invalid street rig or motion: "+key)
	return actor

static func performance_clip(state:String)->String:
	# The human rigs have no 'eat' clip (that belongs to fauna).
	# Use their seated break pose, including when a walker changes duty.
	return "rest" if state=="eat" else state


# Small actors cost two skinning passes in daylight. Preserve close shots and
# use hysteresis so a pinch near the switch point cannot keep rebuilding them.
func staff_lod(root:Node3D)->int:
	if root.detail_tier<2:return 2
	if not VDQuality.is_mobile():return 1
	return 1 if root.views[1].z<(7.7 if current_lod==1 else 6.8) else 2

func sync(root: Node3D,g: RefCounted,delta: float) -> void:
	promenade(root,g,delta)
	var walk:RefCounted=g.town.walk
	var next:=""
	if walk.room and walk.level==0 and g.island.land.PORT.has_point(g.position):
		for id:String in Jobs.ROOMS:
			if id!="notice" and Jobs.ROOMS[id]==walk.room:
				next=id
				break
	var target_lod:=staff_lod(root)
	for id:String in actors.keys():
		if id!=next or current_lod!=target_lod:
			park(id+str(current_lod),actors[id])
			actors.erase(id)
	if not next:
		if not root.port and standby:
			for node:Node3D in standby.values():node.queue_free()
			standby.clear()
		current_lod=-1
		return
	current_lod=target_lod
	if next not in actors:
		create(root,g,next,walk.current.plan.base*walk.current.scale)
	if next in actors:
		var dir:Vector2=g.position-g.contracts.address(next)
		if dir.length_squared()>.16:
			var actor:=actors[next]
			actor.rotation.y=lerp_angle(actor.rotation.y,atan2(dir.x,dir.y),1.-exp(-6*delta) if delta else 1.)

func create(root: Node3D, g:RefCounted, id: String, base:float) -> void:
	var row:Array=Jobs.PEOPLE[id]
	var shape:=VDRaces.default_appearance(row[3])
	shape.outfit=row[5]
	var kit:Array=WARDROBE[id]
	shape.merge(kit[0],true)
	var clothes:Dictionary=kit[3]
	var data:={"race":row[3],"rig_id":"CLHumanoid","active":"fists","offhand":"","worn":clothes,"clip":"idle","phase":row[5]*.2}
	var view:={"schema":1,"type":"gear.view" if not kit[2] else "creation.view","context_id":"resident","state_rev":0,"data":data}
	data.look=shape
	var actor:=generate(id+str(current_lod),view,current_lod,{"sex":row[4],"mood":kit[1],"preview":kit[2]})
	if actor:
		var p:Vector2=g.contracts.address(id)
		actor.position=Vector3(p.x,Jobs.Land.QUAY+base,p.y)
		actor.rotation.y=atan2(-row[2].x,-row[2].y)
		if not actor.get_parent():root.add_child(actor)
		actors[id]=actor

# Fixed timetable in saved world time. No simulation, models or animation
# while away. Actors near the camera use the same fitted gear as merchants.
var neighbours:Dictionary[int,Node3D]={}
func promenade(root:Node3D,g:RefCounted,delta:float)->void:
	var town:RefCounted=g.town
	var roster:RefCounted=town.streets
	var near:Dictionary[int,Dictionary]={}
	var budget:int=[4,5,7,9][root.detail_tier]
	var radius:float=[11.,13.,15.,18.][root.detail_tier]
	town.voices.clear()
	if roster.routes and not town.walk.climbing and not town.walk.level and town.center.distance_squared_to(g.position)<54*54:
		for i in roster.ROUTES.size():
			if town.walk.room and roster.routes[i].room!=town.walk.room:continue
			var state:Dictionary=roster.sample(i,g.clock)
			if not state or state.room!=town.walk.room:continue
			state.at+=town.center
			state.distance=state.at.distance_to(g.position)-(1.2 if neighbours.has(i) else 0.)
			if state.distance<radius:
				state.clip=performance_clip(state.clip)
				near[i]=state
	var keys:=near.keys()
	keys.sort_custom(func(a:int,b:int)->bool:return near[a].distance<near[b].distance)
	if keys.size()>budget:keys.resize(budget)
	for i:int in neighbours.keys():
		if not i in keys:
			park(str(i),neighbours[i])
			neighbours.erase(i)
	var spawned:=false
	for i:int in keys:
		var step:Dictionary=near[i]
		var row:Array=roster.ROUTES[i]
		if not i in neighbours:
			if spawned:continue
			var shape:=VDRaces.default_appearance(row[2])
			shape.merge({"outfit":i%4,"covering":i%4,"height":.91+.034*(i%6),"build":.25+.13*(i%5),
				"ears":i%3,"eyes":i%5,"hair":i%4,"horns":i%4,"hair_color":i%5},true)
			var view:={"schema":1,"type":"creation.view","context_id":"passer","state_rev":0,
				"data":{"look":shape,"race":row[2],"clip":step.clip,"phase":(i%7)/7.}}
			spawned=true
			var node:=generate(str(i),view,1 if root.detail_tier==3 and not town.walk.room and step.distance<9. else 2,{"sex":row[3],"preview":row[4]})
			if not node:continue
			if not node.has_meta("pose"):node.set_meta("pose",step.clip)
			node.rotation.y=atan2(step.dir.x,step.dir.y)
			if not node.get_parent():root.add_child(node)
			neighbours[i]=node
		var actor:=neighbours[i]
		if actor.get_meta("pose")!=step.clip:
			Studio.play(actor,step.clip,(i%7)/7.,.16)
			actor.set_meta("pose",step.clip)
		var base:float=town.walk.current.plan.base*town.walk.current.scale if step.room else .025
		actor.position=Vector3(step.at.x,Jobs.Land.QUAY+base,step.at.y)
		actor.rotation.y=lerp_angle(actor.rotation.y,atan2(step.dir.x,step.dir.y),1.-exp(-10*delta))
		if step.at.distance_to(g.position)<1.86:town.voices[i]=step.at
