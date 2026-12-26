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

func sync(root: Node3D,g: RefCounted,delta: float) -> void:
	var walk:RefCounted=g.town.walk
	var next:=""
	if walk.room and walk.level==0 and g.island.land.PORT.has_point(g.position):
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
	var actor:=Studio.from_view(view,1 if root.detail_tier>=2 else 2,{"sex":row[4],"mood":kit[1],"preview":kit[2]})
	if actor:
		var p:Vector2=g.contracts.address(id)
		actor.position=Vector3(p.x,Jobs.Land.QUAY+base,p.y)
		actor.rotation.y=atan2(-row[2].x,-row[2].y)
		root.add_child(actor)
		actors[id]=actor
