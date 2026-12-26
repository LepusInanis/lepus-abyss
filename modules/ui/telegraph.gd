extends Node2D
## Draw the same locked hit geometry used by Encounter.contacts, not a
## tracking reticle. A broken inner ring is the safe core of a shockwave.
const Journey := preload("res://modules/game/journey.gd")
var state: Journey
var lens: Camera3D

# Trace the parallel sightline against the existing local building envelopes.
# An occluded player gets a small bearing, without cutting the facade or its shadow.
var covered:=false

func behind_house()->bool:
	if state.town.walk.room or state.depths.active or not state.island.land.PORT.has_point(state.position):return false
	var local:=state.position-state.town.center
	var from:=Vector3(local.x,1.08,local.y)
	var to:=from+lens.global_basis.z*16.
	for h:Dictionary in state.town.walk.homes:
		var low:=Vector3(-h.half.x,0,-h.half.y)
		var size:=Vector3(h.half.x*2.,1.4+h.plan.floors.size()*2.75,h.half.y*2.)
		if AABB(low,size).intersects_segment(h.inv*from,h.inv*to)!=null:return true
	for rect:Rect2 in state.town.walk.private_lots:
		var bounds:=AABB(Vector3(rect.position.x,0,rect.position.y),Vector3(rect.size.x,3.8,rect.size.y))
		if bounds.intersects_segment(from,to)!=null:return true
	return false

func project(p: Vector2) -> Vector2:
	return to_local(lens.unproject_position(state.island.point(p)+Vector3.UP*.12))

func _draw() -> void:
	if not state or not is_instance_valid(lens):return
	if covered:
		var hero:=to_local(lens.unproject_position(state.island.point(state.position)+Vector3.UP*1.08))
		var dir:=state.direction
		var forward:=(project(state.position+dir)-project(state.position)).normalized()
		var right:=forward.orthogonal()
		var arrow:=PackedVector2Array([hero+forward*15,hero-forward*11+right*10,hero-forward*6,hero-forward*11-right*10,hero+forward*15])
		draw_polyline(arrow,Color("221c31"),6,true)
		draw_colored_polygon(arrow,Color("e2beff"))
		draw_polyline(arrow,Color("fff5fa"),1.5,true)
	draw_cues()
	for z:Dictionary in state.encounter.pending.values():
		var points:=PackedVector2Array()
		var o:Vector2=z.origin
		var axis:Vector2=z.axis
		if z.shape=="line":
			var side:=axis.orthogonal()*float(z.width)
			for p:Vector2 in [o-side-axis*.16,o+side-axis*.16,o+axis*z.length+side,o+axis*z.length-side]:
				points.append(project(p))
		else:
			var angle:=acos(.25) if z.shape=="arc" else PI
			if z.shape=="arc":points.append(project(o))
			for i in (33 if z.shape=="arc" else 32):
				points.append(project(o+axis.rotated(lerpf(-angle,angle,i/32.0))*z.length))
		var color:=Color("ff684b") if z.time<.35 else Color("ffbb62")
		for disk:Vector3 in z.get("echoes",[]):
			var contour:=PackedVector2Array()
			for i in 25:
				contour.append(project(Vector2(disk.x,disk.y)+Vector2.RIGHT.rotated(TAU*i/24.)*disk.z))
			draw_polyline(contour,color,2,true)
		points.append(points[0])
		draw_polyline(points,color,2.5,true)
		if z.inside>0:
			for i in 18:
				var from:=axis.rotated(i*TAU/18)*float(z.inside)
				draw_line(project(o+from),project(o+from.rotated(.21)),Color("93edca"),3,true)
		var center:=project(o)
		draw_arc(center,14,-PI*.5,TAU*(1-z.time/z.total)-PI*.5,30,color,4,true)

func has_cues()->bool:
	var c:=state.encounter
	return c.pending.size()>0 or c.target>=0 or c.flash>0 or c.guard>0 or (state.depths.active and c.mode==2)

func sector(origin:Vector2,axis:Vector2,length:float,width:float,tint:Color)->void:
	var arc:=PackedVector2Array([project(origin)])
	for i in 13:arc.append(project(origin+axis.rotated(lerpf(-width,width,i/12.))*length))
	arc.append(arc[0])
	draw_polyline(arc,tint,2,true)

# Retain only world coordinates, never actor references or projected
# pixels. Patrols turn at 5 Hz. Re-project the current contour every
# rendered frame but trace the floor only on a change of heading.
var cones:Dictionary[int,Dictionary]={}

func sightline(a:Journey.Ecology.Creature,patrol:Journey.Ecology)->PackedVector2Array:
	var reach:=patrol.sight(a) if patrol.noise<.16 else .87
	var record:Dictionary=cones.get(a.id,{})
	if record and record.owner==patrol.get_instance_id() and record.pos==a.pos and record.dir==a.dir and record.reach==reach:
		return record.points
	var arc:=acos(patrol.VISION)
	var points:=PackedVector2Array([a.pos])
	var samples:=18 if reach>1. else 6
	for i in samples+1:
		var axis:=a.dir.rotated(lerpf(-arc,arc,float(i)/samples))
		var length:=.0
		while length<reach:
			var next:=minf(reach,length+.23)
			if not state.island.clear_at(a.pos+axis*next,.04):break
			length=next
		points.append(a.pos+axis*length)
	points.append(a.pos)
	cones[a.id]={"owner":patrol.get_instance_id(),"pos":a.pos,"dir":a.dir,"reach":reach,"points":points}
	return points

func draw_cues()->void:
	var c:=state.encounter
	if state.depths.active and c.mode==2:
		var patrol:=state.ecology
		for a in patrol.animals:
			if a.retired or a.absent or a.winding or state.position.distance_squared_to(a.pos)>85:continue
			if not patrol.passage(state.position,a.pos):continue
			if a.alarm>0:
				var p:=project(a.pos)+Vector2.UP*33
				var tint:=Color("ff8368") if a.search<.1 else Color("efbd89")
				draw_line(p,p+Vector2.UP*8,tint,3,true)
				draw_circle(p+Vector2.DOWN*5,1.85,tint)
			else:
				# Small facing wedge even while moving. On a quiet approach,
				# draw the full sector clipped against dungeon walls.
				var path:=PackedVector2Array()
				for mark in sightline(a,patrol):path.append(project(mark))
				draw_polyline(path,Color("f7c581ad"),1.7,true)
	if c.guard>0 and c.facing_guard:
		sector(state.position,c.facing_guard,1.04,acos(.12 if c.Arsenal.family(c.weapon)=="shield" else .46),Color("83edc7"))
	if c.target>=0:
		sector(state.position,c.aim,c.reach,acos(c.sector),Color("ffda77") if c.heavy else Color("a6cfff"))
	if c.flash>0:
		var burst:=project(c.last_spot)+Vector2.UP*29
		var t:=c.flash/.145
		for i in 7:
			var dir:=Vector2.RIGHT.rotated(TAU*i/7.)
			draw_line(burst+dir*(18-15*t),burst+dir*(24-6*t),Color(1,.86,.54,t),2.5,true)
