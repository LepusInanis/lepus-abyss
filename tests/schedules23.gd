extends SceneTree
# Accelerated checks of the world clock. The independent civic23 test
# measures collision clearances across the full quay.
const Save:=preload("res://modules/core/save_slot.gd")
const Row:=preload("res://modules/world/rowhouse.gd")

func _initialize()->void:
	var save:=Save.new("user://schedules23.json")
	for key:String in ["0","7","Полдень"]:
		var g:=Save.Journey.new(key,7,true)
		g.guide.configure(false)
		assert(g.origin.begin(g,"haven"))
		var quay:=g.town.streets
		var phases:={}
		var names:={}
		var rooms:={}
		for i in quay.ROUTES.size():
			var row:Array=quay.ROUTES[i]
			assert(not names.has(row[0]))
			names[row[0]]=true
			g.clock=fposmod(row[7]+1.,480.)/480.
			g.town.voices[i]=g.town.center+quay.sample(i,g.clock).at
			assert(g.town.news(g,i))
			g.town.voices.clear()
			for beat in range(0,480):
				var t:=(beat+.5)/480.
				var state:=quay.sample(i,t)
				if not state:continue
				phases[state.task]=true
				if state.room:rooms[state.room]=true
				var next:=quay.sample(i,t+2.)
				assert(next and next.at.distance_to(state.at)<.01)
		assert(rooms.has_all(["tavern","fishery","guild"]))
		assert(phases.has_all(["watch","delivery","out","back","visit","home","report"]))
		var fresh:=save.decode_text(save.serialize(g))
		assert(fresh)
		for i in quay.ROUTES.size():
			var at:=quay.sample(i,g.clock)
			var next:=fresh.town.streets.sample(i,fresh.clock)
			assert((not at and not next) or (at and next and next.at.distance_to(at.at)<.01))
		print("Schedules23 · ",key," · ",g.town.center,", ",names.size()," routes, ",phases.keys(),", ",rooms.keys())
	var port:=Node3D.new()
	Row.place(port,Row.Quay.lots(),StandardMaterial3D.new())
	assert(port.get_child_count()==12)
	for node:MeshInstance3D in port.get_children():assert(node.mesh.get_surface_count()==1)
	port.free()
	quit()
