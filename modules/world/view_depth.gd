extends RefCounted
# In an orthographic view an object H metres above focus can still enter
# the *bottom* pixel at depth (H + zoom/2*cos(pitch))/sin(pitch).
# The guild ridge is 16 m above the square. At 26°/16 that is >51 m.
# Offset the whole depth interval, never the projected scale or aim point.
const EYE := 54.0
const EXTRA := EYE - 22.0

# Rank cells by projected *volumes*, not distance from the actor. Include the
# next patch of ground and a swept crown volume on the near side of the view.
# The same scorer protects ready neighbours on reversals, within the simulation's
# 9x9 metadata window. Only the best 49 cells can own actual render resources.
const MAX_RESIDENT := 49
const SIDE := 12.
static func plan(world:RefCounted, at:Vector2, view:Vector2, pitch:float, eye:Vector2, lead:Vector2, live:Dictionary)->Dictionary:
	var center:Vector2i=world.chunk_at(at)
	var right:=eye.orthogonal()
	var depth:=view.y*.5/sin(pitch)
	var crest:=9.5/tan(pitch)
	var shore:=3.5/tan(pitch)
	var side:=view.x*.5
	var extent:=SIDE*.5*(absf(eye.x)+absf(eye.y))
	# Even when an orbit reverses, all four edges have a prepared apron.
	# Stable swept footprint for any bearing. The directional extension is
	# needed only at grazing angles. Never churn the apron on an ordinary pan.
	var orbit:=minf(32.,Vector2(side,depth+7.5/tan(pitch)).length()+2.5)
	var ranks:Dictionary[Vector2i,float]={}
	var harbour:Rect2=world.land.PORT.grow(10)
	for x in range(center.x-4,center.x+5):
		for z in range(center.y-4,center.y+5):
			var cell:=Vector2i(x,z)
			var corner:=Vector2(cell)*SIDE
			if x< -world.extent or x>=world.extent or z< -world.extent or z>=world.extent:
				if x>= -4 and not (x<0 and z in [-1,0]) and not harbour.intersects(Rect2(corner,Vector2.ONE*SIDE)):continue
			var offset:=corner+Vector2.ONE*SIDE*.5-at
			var forward:=offset.dot(eye)
			var lateral:=absf(offset.dot(right))-side-extent
			var gap:=maxf(lateral,maxf(forward-crest,-forward-shore)-depth-extent)
			var closest:=(offset.abs()-Vector2.ONE*SIDE*.5).max(Vector2.ZERO).length()
			var keep:=live.has(cell)
			if closest>orbit+(5. if keep else 0.) and not (orbit>=32. and gap<(6. if keep else 2.8)):continue
			var imminent:=gap<2.8
			var advance:=offset.distance_to(lead)
			ranks[cell]=advance+(0. if imminent else 80.+maxf(gap,0.))-(5. if keep else 0.)
	var cells:=ranks.keys()
	cells.sort_custom(func(a:Vector2i,b:Vector2i)->bool:return ranks[a]<ranks[b])
	var chosen:={}
	for i in mini(cells.size(),MAX_RESIDENT):chosen[cells[i]]=ranks[cells[i]]
	return chosen
