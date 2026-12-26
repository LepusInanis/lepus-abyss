extends RefCounted
## Only the unhandled event path may begin an orbit. After that ownership is
## by finger ID until release, even if a world label crosses the same pixel.
var fingers:Dictionary={}
var anchor:=Vector2.ZERO
var dragged:=false
var dirty:=false
const MOUSE:=-3

func clear()->void:
	fingers.clear()
	dragged=false

func begin(event:InputEvent)->bool:
	if fingers.size()>=2:return false
	var id:=MOUSE
	if event is InputEventScreenTouch:
		if not event.pressed or MOUSE in fingers:return false
		id=event.index
	elif event is InputEventMouseButton:
		if not event.pressed or event.button_index!=MOUSE_BUTTON_MIDDLE or fingers:return false
	else:return false
	fingers[id]=event.position
	anchor=event.position
	dragged=fingers.size()>1
	return true

func take(event:InputEvent,profile:Vector3,sensitivity:int)->Vector3:
	var id:=MOUSE
	if event is InputEventScreenDrag or event is InputEventScreenTouch:id=event.index
	elif not (event is InputEventMouseMotion or event is InputEventMouseButton):return Vector3.INF
	if id not in fingers:return Vector3.INF
	if event is InputEventScreenTouch or event is InputEventMouseButton:
		if event.pressed or (id==MOUSE and event.button_index!=MOUSE_BUTTON_MIDDLE):return Vector3.INF
		fingers.erase(id)
		if fingers:anchor=fingers.values()[0]
		dragged=false
		return profile
	var point:Vector2=event.position
	var prev:Vector2=fingers[id]
	fingers[id]=point
	var gain:=.27+.09*sensitivity
	if fingers.size()==1:
		if not dragged:
			if point.distance_to(anchor)<11:return profile
			dragged=true
			prev=anchor
		profile.x-=(point.x-prev.x)*gain
		profile.y=clampf(profile.y+(point.y-prev.y)*gain*.49,26,58)
	else:
		var other:Vector2=fingers.values()[0 if fingers.keys()[1]==id else 1]
		var a:=prev-other
		var b:=point-other
		if minf(a.length(),b.length())<34:return profile
		profile.z=clampf(profile.z*a.length()/b.length(),7,16)
		profile.x-=rad_to_deg(a.angle_to(b))
	profile.x=wrapf(profile.x,-180,180)
	dirty=true
	return profile
