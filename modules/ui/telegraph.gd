extends Node2D
## Draw the same locked hit geometry used by Encounter.contacts, not a
## tracking reticle. A broken inner ring is the safe core of a shockwave.
const Journey := preload("res://modules/game/journey.gd")
var state: Journey
var lens: Camera3D

func project(p: Vector2) -> Vector2:
	return to_local(lens.unproject_position(state.island.point(p)+Vector3.UP*.12))

func _draw() -> void:
	if not state or not is_instance_valid(lens):return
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
		points.append(points[0])
		draw_polyline(points,color,2.5,true)
		if z.inside>0:
			for i in 18:
				var from:=axis.rotated(i*TAU/18)*float(z.inside)
				draw_line(project(o+from),project(o+from.rotated(.21)),Color("93edca"),3,true)
		var center:=project(o)
		draw_arc(center,14,-PI*.5,TAU*(1-z.time/z.total)-PI*.5,30,color,4,true)
