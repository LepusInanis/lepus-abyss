extends SceneTree
## Sample openings over a patrol cycle. Normal speed, no command playback.
## This deliberately uses the same fixed-step clock as the client.
const G:=preload("res://modules/game/journey.gd")
func _initialize()->void:
	var g:=G.new("Прилив",7,true)
	g.encounter.mode=2
	g.vitals.mode=1
	g.guide.configure(false)
	g.position=g.depths.doors.mine+Vector2.DOWN*1.65
	g.town.align(g.position)
	g.island.stream_around(g.position)
	assert(g.depths.interact_now(g,"mine"))
	var e:=g.ecology
	var origin:=g.position
	for id:String in g.depths.doors:
		for i in 3:
			var guard:=g.depths.creature(id,i)
			for point in guard.route:assert(g.depths.walkable(id,point,guard.radius))
	var windows:=0
	var blocked:=0
	for wait in range(0,200,2):
		for j in 4:e.animals[j]=g.depths.creature("mine",j)
		e.ticks=0
		e.elapsed=0
		e.last_step=origin
		e.noise=0.
		var p:=Vector2.ZERO
		var path:=[Vector2(1,-.56),Vector2(10.65,-.56),Vector2(10.65,-5.7)]
		var seen:=false
		for i in range(98+wait):
			if i>=wait:
				while path and p.distance_to(path[0])<.2:path.pop_front()
			var move:=Vector2.ZERO
			if i>=wait and path:
				var next:Vector2=path[0]
				var speed:=1.63 if p.x>3.9 else 3.7
				move=p.direction_to(next)*speed*.05
			for sub in 2:
				p+=move
				e.advance(.05,.5,p+origin,g.site)
				for a in e.animals:
					if a.alarm>0 or (e.notices(a,p+origin) and e.passage(a.pos,p+origin)):
						seen=true
						break
				if seen:break
			if seen:break
		if seen:blocked+=1
		else:
			windows+=1
			print("Gap ",wait," final ",p," guard ",e.animals[0].pos-origin)
	print("Survey ",windows," gaps / ",blocked," alerts")
	assert(windows>0 and blocked>0)
	quit()
